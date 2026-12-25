using System.Diagnostics;
using System.Buffers;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;

namespace UMM.UI;

internal static class LootPreviewCapture
{
    [StructLayout(LayoutKind.Sequential)] private struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] private struct NativePoint { public int X, Y; }
    [DllImport("user32.dll")] internal static extern nint GetForegroundWindow();
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(nint hwnd, out uint pid);
    [DllImport("user32.dll")] private static extern bool GetClientRect(nint hwnd, out Rect rect);
    [DllImport("user32.dll")] private static extern bool ClientToScreen(nint hwnd, ref NativePoint point);
    [DllImport("user32.dll")] private static extern bool IsIconic(nint hwnd);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(nint hwnd);

    public static nint FindForegroundGame()
    {
        var hwnd = GetForegroundWindow();
        GetWindowThreadProcessId(hwnd, out var pid);
        try
        {
            using var process = Process.GetProcessById((int)pid);
            return process.ProcessName.Equals("GenshinImpact", StringComparison.OrdinalIgnoreCase) ||
                process.ProcessName.Equals("YuanShen", StringComparison.OrdinalIgnoreCase) ? hwnd : 0;
        }
        catch (Exception e) when (e is ArgumentException or InvalidOperationException or System.ComponentModel.Win32Exception)
        { return 0; }
    }

    public static nint FindRunningGame()
    {
        var foreground = FindForegroundGame();
        if (foreground != 0) return foreground;
        foreach (var name in new[] { "GenshinImpact", "YuanShen" })
        {
            foreach (var process in Process.GetProcessesByName(name))
            {
                using (process)
                {
                    try
                    {
                        var window = process.MainWindowHandle;
                        if (window != 0 && IsWindowVisible(window) && !IsIconic(window)) return window;
                    }
                    catch (Exception e) when (e is InvalidOperationException or System.ComponentModel.Win32Exception)
                    { /* The game closed while its window was being inspected. */ }
                }
            }
        }
        return 0;
    }

    public static Rectangle ClientBounds(nint hwnd)
    {
        if (hwnd == 0 || IsIconic(hwnd) || !IsWindowVisible(hwnd) || !GetClientRect(hwnd, out var rect))
            throw new InvalidOperationException("The game window is unavailable or minimized.");
        var origin = new NativePoint();
        if (!ClientToScreen(hwnd, ref origin) || rect.Right < 1 || rect.Bottom < 1)
            throw new InvalidOperationException("Cannot locate the game client area.");
        return new Rectangle(origin.X, origin.Y, rect.Right, rect.Bottom);
    }

    public static Rectangle Region(LootCalibration c, Size size)
    {
        if (!c.Supports(size.Width, size.Height))
            throw new InvalidOperationException("The loot detector no longer fits the game window.");
        var x = (int)Math.Round(c.X * size.Width);
        var y = (int)Math.Round(c.Y * size.Height);
        var w = Math.Clamp((int)Math.Round(c.RegionWidth * size.Width), 1, size.Width - x);
        var h = Math.Clamp((int)Math.Round(c.RegionHeight * size.Height), 1, size.Height - y);
        if (w is < 4 or > 4096 || h is < 4 or > 16384 || (long)w * h > 16 * 1024 * 1024)
            throw new InvalidOperationException("Search strip is too large. Recalibrate with small F and icon boxes.");
        return new Rectangle(x, y, w, h);
    }

    public static Bitmap Capture(Rectangle bounds)
    {
        var bitmap = new Bitmap(bounds.Width, bounds.Height, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        try { Copy(bounds, bitmap); return bitmap; }
        catch { bitmap.Dispose(); throw; }
    }

    public static void Copy(Rectangle bounds, Bitmap bitmap)
    {
        // Copy only the visible desktop pixels. Occluded / exclusive-fullscreen output
        // must be checked by the user; there is no fallback to game internals.
        using var graphics = Graphics.FromImage(bitmap);
        graphics.CopyFromScreen(bounds.Location, Point.Empty, bounds.Size, CopyPixelOperation.SourceCopy);
    }

    public static (int R, int G, int B) Sample(Bitmap bitmap, double u, double v)
    {
        var x = Math.Clamp((int)Math.Round(u * (bitmap.Width - 1)), 0, bitmap.Width - 1);
        var y = Math.Clamp((int)Math.Round(v * (bitmap.Height - 1)), 0, bitmap.Height - 1);
        var r = 0; var g = 0; var b = 0; var n = 0;
        for (var yy = Math.Max(0, y - 1); yy <= Math.Min(bitmap.Height - 1, y + 1); yy++)
        for (var xx = Math.Max(0, x - 1); xx <= Math.Min(bitmap.Width - 1, x + 1); xx++)
        { var color = bitmap.GetPixel(xx, yy); r += color.R; g += color.G; b += color.B; n++; }
        return (r / n, g / n, b / n);
    }

    public static LootColorRule.SearchResult FindMatch(Bitmap bitmap, LootCalibration c, int preferredOffset = 0, int preferredResource = 0, LootVerticalTracker? tracker = null)
    {
        var data = bitmap.LockBits(new Rectangle(Point.Empty, bitmap.Size),
            System.Drawing.Imaging.ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        byte[]? pixels = null;
        try
        {
            var stride = bitmap.Width * 4;
            pixels = ArrayPool<byte>.Shared.Rent(stride * bitmap.Height);
            for (var row = 0; row < bitmap.Height; row++)
                Marshal.Copy(data.Scan0 + row * data.Stride, pixels, row * stride, stride);
            return c.Saturation is null ? LootColorRule.SearchResult.NoMatch :
                tracker is null ? LootSaturationRule.Find(pixels, bitmap.Width, bitmap.Height, stride, c.Saturation, preferredOffset) :
                tracker.Find(pixels, bitmap.Width, bitmap.Height, stride, c.Saturation);
        }
        finally
        {
            if (pixels is not null) ArrayPool<byte>.Shared.Return(pixels);
            bitmap.UnlockBits(data);
        }
    }

    public static bool Match(Bitmap bitmap, LootCalibration c) => FindMatch(bitmap, c).Matched;

    public static int[] CapturePromptMask(Bitmap bitmap, LootBox box)
    {
        // Only copy the selected F box, even when setup displays a 4K screenshot.
        var p = box.Pixels(bitmap.Width, bitmap.Height);
        using var crop = bitmap.Clone(new Rectangle(p.X, p.Y, p.W, p.H),
            System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        var pixels = new byte[crop.Width * crop.Height * 4];
        var data = crop.LockBits(new Rectangle(Point.Empty, crop.Size),
            System.Drawing.Imaging.ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        try
        {
            for (var y = 0; y < crop.Height; y++)
                Marshal.Copy(data.Scan0 + y * data.Stride, pixels, y * crop.Width * 4, crop.Width * 4);
        }
        finally { crop.UnlockBits(data); }
        return LootSaturationRule.CapturePrompt(pixels, crop.Width, crop.Height, crop.Width * 4, new LootBox(0, 0, 1, 1));
    }
}

// Letterboxed image canvas: coordinates are always converted back to image pixels.
internal sealed class LootImageCanvas : Control
{
    public Bitmap? Image { get; private set; }
    public List<LootColorAnchor> Anchors { get; set; } = new();
    public Rectangle Selection { get; set; }
    public Rectangle PromptBox { get; set; }
    public Rectangle IconBox { get; set; }
    public event Action<Point>? ImageClicked;
    public event Action<Rectangle>? RegionSelected;
    public bool SelectRegion { get; set; }
    public string EmptyText { get; set; } = "";
    private Point? _start;
    private Point? _magnifiedPoint;

    public LootImageCanvas()
    {
        DoubleBuffered = true;
        BackColor = Color.FromArgb(18, 21, 29);
        Cursor = Cursors.Cross;
    }

    public void SetImage(Bitmap? image)
    {
        var old = Image; Image = image; _magnifiedPoint = null; old?.Dispose(); Invalidate();
    }

    private RectangleF ImageArea()
    {
        if (Image is null) return RectangleF.Empty;
        var scale = Math.Min((float)ClientSize.Width / Image.Width, (float)ClientSize.Height / Image.Height);
        return new RectangleF((ClientSize.Width - Image.Width * scale) / 2,
            (ClientSize.Height - Image.Height * scale) / 2, Image.Width * scale, Image.Height * scale);
    }

    private Point? ToImage(Point point, bool clamp = false)
    {
        var area = ImageArea();
        if (Image is null || area.Width <= 0 || area.Height <= 0 || (!clamp && !area.Contains(point))) return null;
        return new Point(Math.Clamp((int)((point.X - area.X) * Image.Width / area.Width), 0, Image.Width - 1),
            Math.Clamp((int)((point.Y - area.Y) * Image.Height / area.Height), 0, Image.Height - 1));
    }

    protected override void OnMouseDown(MouseEventArgs e)
    {
        base.OnMouseDown(e);
        if (e.Button != MouseButtons.Left) return;
        var point = ToImage(e.Location);
        if (point is null) return;
        if (SelectRegion) { _start = point; Capture = true; Selection = Rectangle.Empty; }
        else ImageClicked?.Invoke(point.Value);
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        base.OnMouseMove(e);
        _magnifiedPoint = SelectRegion ? ToImage(e.Location) : null;
        Invalidate();
        if (_start is not Point start || ToImage(e.Location, true) is not Point end) return;
        Selection = Rectangle.FromLTRB(Math.Min(start.X, end.X), Math.Min(start.Y, end.Y),
            Math.Max(start.X, end.X) + 1, Math.Max(start.Y, end.Y) + 1);
        Invalidate();
    }

    protected override void OnMouseLeave(EventArgs e)
    {
        base.OnMouseLeave(e);
        _magnifiedPoint = null;
        Invalidate();
    }

    protected override void OnMouseUp(MouseEventArgs e)
    {
        base.OnMouseUp(e);
        if (_start is null) return;
        OnMouseMove(e); _start = null; Capture = false;
        RegionSelected?.Invoke(Selection);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        if (Image is null)
        {
            TextRenderer.DrawText(e.Graphics, EmptyText, Font, ClientRectangle, Color.FromArgb(200, 210, 225),
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.WordBreak);
            return;
        }
        var area = ImageArea();
        e.Graphics.InterpolationMode = InterpolationMode.NearestNeighbor;
        e.Graphics.PixelOffsetMode = PixelOffsetMode.Half;
        e.Graphics.DrawImage(Image, area);
        using var pen = new Pen(Color.FromArgb(100, 225, 190), 2);
        foreach (var (box, label, color) in new[] { (PromptBox, "F", Color.FromArgb(110, 183, 255)),
            (IconBox, "Icon", Color.FromArgb(100, 225, 190)) })
            if (!box.IsEmpty)
            {
                var left = area.X + box.X * area.Width / Image.Width;
                var top = area.Y + box.Y * area.Height / Image.Height;
                using var boxPen = new Pen(color, 2);
                e.Graphics.DrawRectangle(boxPen, left, top,
                    box.Width * area.Width / Image.Width, box.Height * area.Height / Image.Height);
                var labelSize = e.Graphics.MeasureString(label, Font);
                var labelTop = Math.Max(0, top - labelSize.Height - 4);
                using var brush = new SolidBrush(color);
                e.Graphics.FillRectangle(brush, left, labelTop, labelSize.Width + 8, labelSize.Height + 4);
                e.Graphics.DrawString(label, Font, Brushes.Black, left + 4, labelTop + 2);
            }
        if (!Selection.IsEmpty)
            e.Graphics.DrawRectangle(pen, area.X + Selection.X * area.Width / Image.Width,
                area.Y + Selection.Y * area.Height / Image.Height,
                Selection.Width * area.Width / Image.Width, Selection.Height * area.Height / Image.Height);
        for (var i = 0; i < Anchors.Count; i++)
        {
            var anchor = Anchors[i];
            var x = area.X + (float)(anchor.X * (Image.Width - 1) + .5) * area.Width / Image.Width;
            var y = area.Y + (float)(anchor.Y * (Image.Height - 1) + .5) * area.Height / Image.Height;
            e.Graphics.DrawEllipse(pen, x - 6, y - 6, 12, 12);
            e.Graphics.DrawString((i + 1).ToString(), Font, Brushes.White, x + 7, y - 14);
        }
        if (SelectRegion && _magnifiedPoint is Point pixel && ClientSize.Width >= 210 && ClientSize.Height >= 210)
        {
            const int sourceSize = 30;
            const int zoomSize = 150; // 5 screen pixels for each image pixel.
            var crop = new Rectangle(
                Math.Clamp(pixel.X - sourceSize / 2, 0, Math.Max(0, Image.Width - sourceSize)),
                Math.Clamp(pixel.Y - sourceSize / 2, 0, Math.Max(0, Image.Height - sourceSize)),
                Math.Min(sourceSize, Image.Width), Math.Min(sourceSize, Image.Height));
            var pointerOnRight = PointToClient(MousePosition).X > ClientSize.Width / 2;
            var destination = new Rectangle(pointerOnRight ? 14 : ClientSize.Width - zoomSize - 14,
                14, zoomSize, zoomSize);
            using var background = new SolidBrush(Color.FromArgb(19, 23, 33));
            using var border = new Pen(Color.FromArgb(155, 188, 255), 2);
            e.Graphics.FillRectangle(background, destination);
            e.Graphics.DrawImage(Image, destination, crop, GraphicsUnit.Pixel);
            e.Graphics.DrawRectangle(border, destination);
            var crossX = destination.X + (pixel.X - crop.X + .5f) * zoomSize / crop.Width;
            var crossY = destination.Y + (pixel.Y - crop.Y + .5f) * zoomSize / crop.Height;
            e.Graphics.DrawLine(border, crossX - 9, crossY, crossX + 9, crossY);
            e.Graphics.DrawLine(border, crossX, crossY - 9, crossX, crossY + 9);
            TextRenderer.DrawText(e.Graphics, "5×", Font, new Point(destination.Left + 4, destination.Bottom + 2),
                Color.FromArgb(155, 188, 255));
        }
    }

    protected override void Dispose(bool disposing) { if (disposing) SetImage(null); base.Dispose(disposing); }
}

internal sealed class LootStatusOverlay : Form
{
    private readonly Label _label = new() { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleLeft, Padding = new Padding(10) };
    public LootStatusOverlay()
    {
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; TopMost = true; Opacity = .92;
        StartPosition = FormStartPosition.Manual; AutoScaleMode = AutoScaleMode.Dpi;
        BackColor = Color.FromArgb(22, 27, 36); ForeColor = Color.White;
        Font = new Font("Segoe UI", 10); ClientSize = new Size(350, 54);
        Controls.Add(_label);
    }
    protected override bool ShowWithoutActivation => true;
    protected override CreateParams CreateParams
    {
        get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x80 | 0x20; return p; }
    }
    protected override void WndProc(ref Message m)
    {
        if (m.Msg == 0x84) { m.Result = new nint(-1); return; }
        base.WndProc(ref m);
    }
    public void Present(Rectangle game, Rectangle roi, string text, bool match)
    {
        var candidates = new[] { new Point(game.Left + 12, game.Top + 12),
            new Point(game.Left + 12, game.Bottom - Height - 12),
            new Point(game.Right - Width - 12, game.Top + 12) };
        var found = false;
        foreach (var point in candidates)
        {
            var bounds = new Rectangle(point, Size);
            if (game.Contains(bounds) && !bounds.IntersectsWith(roi)) { Location = point; found = true; break; }
        }
        if (!found) { Hide(); return; }
        _label.Text = text;
        _label.ForeColor = match ? Color.FromArgb(113, 237, 186) : Color.White;
        if (!Visible) Show();
    }
}
