using System.Diagnostics;
using System.Drawing.Imaging;

namespace UMM.UI;

// Guided calibration and visual test only. Opening this form pauses Auto Loot.
internal sealed class LootPreviewForm : Form
{
    private enum Step { Capture, Prompt, Icon, Review, Ready }
    private readonly VisualCalibrationProfiles<LootCalibration> _profiles;
    private readonly LootImageCanvas _canvas = new() { Dock = DockStyle.Fill };
    private readonly Label _title = new() { AutoSize = true, Font = new Font("Segoe UI", 15, FontStyle.Bold) };
    private readonly Label _hint = new() { AutoSize = true };
    private readonly Label _resolution = new() { AutoSize = true };
    private readonly Label _status = new() { AutoSize = true };
    private readonly FlowLayoutPanel _steps = new() { AutoSize = true, Dock = DockStyle.Fill, WrapContents = true };
    private readonly FlowLayoutPanel _actions = new() { AutoSize = true, Dock = DockStyle.Fill, WrapContents = true };
    private readonly Button _primary = new() { AutoSize = true };
    private readonly Button _back = new() { Text = "Back", AutoSize = true };
    private readonly Button _restart = new() { Text = "Recalibrate", AutoSize = true };
    private readonly System.Windows.Forms.Timer _timer = new() { Interval = 20 };
    private readonly System.Windows.Forms.Timer _countdown = new() { Interval = 1000 };
    private readonly LootStatusOverlay _overlay = new();
    private readonly LootMatchGate _gate = new();
    private readonly LootVerticalTracker _tracker = new();
    private readonly VisualLayoutSearch<LootCalibration> _layouts = new();
    private readonly Stopwatch _paintClock = Stopwatch.StartNew();
    private readonly Color _accent = Color.FromArgb(42, 133, 111);
    private LootCalibration? _calibration; // Last saved calibration; never overwritten by unfinished steps.
    private LootCalibration? _draft;
    private LootBox? _promptDraft;
    private LootBox? _iconDraft;
    private Bitmap? _screenshot;
    private Bitmap? _buffer;
    private Rectangle _lastClient;
    private nint _game;
    private Step _step;
    private int _seconds;
    private bool _running;
    private bool _disposed;

    public LootPreviewForm(string settingsDirectory, bool lightTheme, string rootDirectory)
    {
        _profiles = new VisualCalibrationProfiles<LootCalibration>(settingsDirectory, "loot-preview-calibration",
            value => value.WithVerticalSearch());
        Text = "Auto Loot · Setup";
        Font = new Font("Segoe UI", 10);
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(950, 720); MinimumSize = new Size(720, 570);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = lightTheme ? Color.FromArgb(245, 246, 250) : Color.FromArgb(23, 27, 36);
        ForeColor = lightTheme ? Color.FromArgb(25, 30, 40) : Color.FromArgb(232, 236, 245);
        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(18), ColumnCount = 1, RowCount = 7 };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        for (var i = 0; i < 7; i++) layout.RowStyles.Add(new RowStyle(i == 4 ? SizeType.Percent : SizeType.AutoSize, i == 4 ? 100 : 0));
        layout.Controls.Add(_steps, 0, 0);
        layout.Controls.Add(_title, 0, 1);
        layout.Controls.Add(new CalibrationGuide(rootDirectory, "auto-loot.png", _hint,
            lightTheme ? Color.FromArgb(226, 233, 244) : Color.FromArgb(35, 43, 59), ForeColor), 0, 2);
        layout.Controls.Add(_resolution, 0, 3);
        layout.Controls.Add(_canvas, 0, 4);
        layout.Controls.Add(_status, 0, 5);
        layout.Controls.Add(_actions, 0, 6);
        Controls.Add(layout);
        foreach (var button in new[] { _back, _primary, _restart })
        {
            button.FlatStyle = FlatStyle.Flat;
            button.Padding = new Padding(10, 5, 10, 5);
            button.BackColor = BackColor; button.ForeColor = ForeColor;
            _actions.Controls.Add(button);
        }
        _primary.BackColor = _accent; _primary.ForeColor = Color.White;
        _primary.Click += (_, _) => Guard(PrimaryAction);
        _back.Click += (_, _) => Guard(GoBack);
        _restart.Click += (_, _) => Guard(() => { StopLive(); BeginCapture(); });
        _canvas.RegionSelected += rectangle => Guard(() => SelectBox(rectangle));
        _timer.Tick += (_, _) => Scan();
        _countdown.Tick += (_, _) => CountdownTick();
        Resize += (_, _) =>
        {
            foreach (var label in new[] { _hint, _resolution, _status })
                label.MaximumSize = new Size(Math.Max(200, ClientSize.Width - (label == _hint ? 225 : 48)), 0);
        };
        foreach (var label in new[] { _hint, _resolution, _status })
            label.MaximumSize = new Size(ClientSize.Width - (label == _hint ? 225 : 48), 0);
        LoadCalibration();
        SetStep(_calibration?.Saturation is null ? Step.Capture : Step.Ready);
        FormClosing += (_, e) =>
        {
            if (e.CloseReason == CloseReason.UserClosing && _draft is not null &&
                MessageBox.Show(this, "Discard these unfinished steps? Your saved calibration will be kept.",
                    "Auto Loot setup", MessageBoxButtons.OKCancel, MessageBoxIcon.Question) != DialogResult.OK)
                e.Cancel = true;
        };
    }

    private void Guard(Action action)
    {
        if (_seconds > 0) return;
        try { action(); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or InvalidOperationException or
            ArgumentException or System.ComponentModel.Win32Exception or System.Runtime.InteropServices.ExternalException)
        { StopLive(); _status.Text = e.Message; }
    }

    private void SetStep(Step step)
    {
        _step = step;
        var names = new[] { "1  Capture", "2  F key", "3  Icon", "4  Save & test" };
        foreach (Control control in _steps.Controls.Cast<Control>().ToArray()) control.Dispose();
        var active = Math.Min((int)step, 3);
        for (var i = 0; i < names.Length; i++)
            _steps.Controls.Add(new Label { Text = names[i], AutoSize = true, Padding = new Padding(8),
                Margin = new Padding(0, 0, 6, 12), BackColor = i == active ? _accent : BackColor,
                ForeColor = i == active ? Color.White : ForeColor });
        _title.Text = step switch
        {
            Step.Capture => "1. Show a resource in the game",
            Step.Prompt => "2. Outline the F key",
            Step.Icon => "3. Outline the resource icon",
            Step.Review => "4. Save and test",
            _ => "Your detector is ready to test"
        };
        _hint.Text = step switch
        {
            Step.Capture => "Stand in front of a resource in the game until F and its icon appear. Switch to this app, click Capture, then return to the game within 3 seconds. The example shows what to select.",
            Step.Prompt => "Drag around the black F with a small white margin. The area under the pointer is magnified 5× while you select. Leave out the arrow and scenery.",
            Step.Icon => "Drag around the colored icon beside that F on the same row. Use the 5× magnifier; leave out the gold border, text and quantity.",
            Step.Review => "Check the blue F box and green icon box. Back lets you correct them.\nSave & test, then switch to the game. Testing sends no keys.",
            _ => "Saved profiles are selected automatically for the game window size. Test short and long lists; use Recalibrate to correct this layout."
        };
        var c = _draft ?? _calibration;
        _resolution.Text = c is null ? "Resolution is read from your game automatically." :
            $"{(_draft is null ? "Reference" : "Captured")}: {c.Width} × {c.Height} · {Aspect(c.Width, c.Height)}  |  The detector adjusts to the game window.";
        _back.Visible = step is Step.Prompt or Step.Icon or Step.Review;
        _restart.Visible = step == Step.Ready;
        _primary.Visible = step is Step.Capture or Step.Review or Step.Ready;
        _primary.Text = step == Step.Capture ? "Capture (3s)" : step == Step.Review ? "Save & test" : _running ? "Stop test" : "Test in game";
        _canvas.SelectRegion = step is Step.Prompt or Step.Icon;
        _canvas.Selection = Rectangle.Empty;
        _canvas.EmptyText = step == Step.Capture ? "F  +  resource icon\nShow them in the game, then capture." :
            "Calibration saved\nClick Test in game to see the detector.";
        _canvas.Invalidate();
        _status.Text = step is Step.Prompt or Step.Icon ? "Drag on the image — the next step opens automatically." :
            step == Step.Review ? "Search covers the full window height automatically. Click Save & test to save." : "Auto Loot is paused while this window is open.";
    }

    private static string Aspect(int width, int height)
    {
        var a = width; var b = height;
        while (b != 0) { var next = a % b; a = b; b = next; }
        return $"{width / a}:{height / a}";
    }

    private void PrimaryAction()
    {
        if (_step == Step.Capture) BeginCapture();
        else if (_step == Step.Review) SaveDetector();
        else if (_step == Step.Ready) { if (_running) StopLive(); else StartLive(); }
    }

    private void BeginCapture()
    {
        StopLive();
        _seconds = 3; _actions.Enabled = false; _canvas.Enabled = false;
        _status.Text = "Capture in 3 seconds — switch to the game and keep a resource visible.";
        _countdown.Start();
    }

    private void CountdownTick()
    {
        _seconds--;
        if (_seconds > 0) { _status.Text = $"Capture in {_seconds} seconds — keep the game visible."; return; }
        _countdown.Stop(); _actions.Enabled = true; _canvas.Enabled = true;
        Guard(() =>
        {
            _game = LootPreviewCapture.FindForegroundGame();
            if (_game == 0) throw new InvalidOperationException("Game not visible. Click Capture again and switch to Genshin within 3 seconds.");
            var client = LootPreviewCapture.ClientBounds(_game);
            if (client.Width is < 320 or > 16384 || client.Height is < 200 or > 16384)
                throw new InvalidOperationException("Unsupported game window size.");
            using var screenshot = LootPreviewCapture.Capture(client);
            if (LootPreviewCapture.GetForegroundWindow() != _game)
                throw new InvalidOperationException("Focus changed. Capture again with the game visible.");
            _screenshot?.Dispose(); _screenshot = (Bitmap)screenshot.Clone();
            _draft = new LootCalibration(client.Width, client.Height, 0, 0, 1, 1, 18, new());
            _promptDraft = null; _iconDraft = null;
            ClearBoxes(); _canvas.SetImage((Bitmap)screenshot.Clone());
            SetStep(Step.Prompt);
        });
        if (!IsDisposed) { Show(); Activate(); }
    }

    private void ClearBoxes()
    {
        _canvas.PromptBox = Rectangle.Empty; _canvas.IconBox = Rectangle.Empty;
        _canvas.Selection = Rectangle.Empty;
    }

    private void SelectBox(Rectangle rectangle)
    {
        if (_canvas.Image is null || _draft is null) return;
        if (_step is not (Step.Prompt or Step.Icon)) return;
        if (rectangle.Width is < 6 or > 128 || rectangle.Height is < 6 or > 128)
            throw new InvalidOperationException("Draw a small box around the requested shape (6–128 pixels per side).");
        var image = _canvas.Image;
        var box = new LootBox((double)rectangle.X / image.Width, (double)rectangle.Y / image.Height,
            (double)rectangle.Width / image.Width, (double)rectangle.Height / image.Height);
        if (_step == Step.Prompt)
        {
            var mask = LootPreviewCapture.CapturePromptMask(image, box);
            if (mask.Count(x => x == 1) < 20 || mask.Count(x => x == -1) < 6)
                throw new InvalidOperationException("Include both the black F and some white space around it. Draw the F box again.");
            _promptDraft = box; _iconDraft = null;
            _canvas.PromptBox = rectangle; _canvas.IconBox = Rectangle.Empty; SetStep(Step.Icon);
        }
        else
        {
            if (_promptDraft is null || box.X < _promptDraft.X + _promptDraft.Width)
                throw new InvalidOperationException("Select the icon to the right of the F box, without overlapping it.");
            var prompt = _promptDraft.Pixels(image.Width, image.Height);
            if (rectangle.Bottom <= prompt.Y || rectangle.Top >= prompt.Y + prompt.H)
                throw new InvalidOperationException("Select the icon on the same row as the F box.");
            _iconDraft = box; _canvas.IconBox = rectangle; SetStep(Step.Review);
        }
    }

    private void GoBack()
    {
        if (_step == Step.Prompt)
        {
            _draft = null; _promptDraft = null; _iconDraft = null;
            _screenshot?.Dispose(); _screenshot = null;
            _canvas.SetImage(null); ClearBoxes(); SetStep(Step.Capture);
        }
        else if (_step == Step.Icon)
        {
            _promptDraft = null; _iconDraft = null; ClearBoxes(); SetStep(Step.Prompt);
        }
        else if (_step == Step.Review)
        {
            _iconDraft = null; _canvas.IconBox = Rectangle.Empty; SetStep(Step.Icon);
        }
    }

    private void SaveDetector()
    {
        if (_draft is null || _screenshot is null || _promptDraft is null || _iconDraft is null) return;
        var mask = LootPreviewCapture.CapturePromptMask(_screenshot, _promptDraft);
        var detector = new LootSaturationSettings(_promptDraft, _iconDraft, mask, _calibration?.Saturation?.MinColorPercent ?? 25);
        var next = (_draft with { Saturation = detector }).WithVerticalSearch();
        if (!next.IsValid) throw new InvalidOperationException("Check both boxes. F needs a black letter and white margin; the icon belongs to its right.");
        _profiles.Save(next);
        _calibration = next; _draft = null; _promptDraft = null; _iconDraft = null;
        _screenshot?.Dispose(); _screenshot = null;
        SetStep(Step.Ready); StartLive();
    }

    private void LoadCalibration()
    {
        _calibration = _profiles.All().FirstOrDefault(value => value.Saturation is not null);
        var game = LootPreviewCapture.FindRunningGame();
        if (game == 0) return;
        try
        {
            var size = LootPreviewCapture.ClientBounds(game).Size;
            _calibration = _profiles.SelectSaved(size, value => value.Saturation is not null) ?? _calibration;
        }
        catch (InvalidOperationException) { /* Keep the saved reference if the game is unavailable. */ }
    }

    private void StartLive()
    {
        if (_calibration?.Saturation is null) throw new InvalidOperationException("Complete setup first.");
        _lastClient = Rectangle.Empty;
        _running = true; _gate.Reset(); _tracker.Reset(); _timer.Interval = 20; _timer.Start();
        _primary.Text = "Stop test";
        _status.Text = "Switch to the game. Check resources and white icons; this test sends no keys.";
    }

    private void StopLive()
    {
        _running = false; _timer.Stop(); _gate.Reset(); _tracker.Reset(); _overlay.Hide();
        _buffer?.Dispose(); _buffer = null;
        if (_step == Step.Ready) _primary.Text = "Test in game";
        _status.Text = "Test stopped. The image shows the last result.";
    }

    private void Scan()
    {
        if (!_running) return;
        try
        {
            var foreground = LootPreviewCapture.GetForegroundWindow();
            if (foreground != _game || _game == 0)
            {
                _gate.Reset(); _tracker.Reset();
                _lastClient = Rectangle.Empty;
                _game = LootPreviewCapture.FindForegroundGame();
                if (_game == 0)
                {
                    _timer.Interval = 250;
                    _gate.Reset(); _tracker.Reset(); _overlay.Hide();
                    _status.Text = "Test paused — switch to the game. The image shows the last result.";
                    return;
                }
            }
            _timer.Interval = 20;

            var client = LootPreviewCapture.ClientBounds(_game);
            if (_lastClient != client)
            {
                _gate.Reset(); _tracker.Reset(); _lastClient = client;
                _layouts.Reset(_profiles.Resolve(client.Size, LootCalibration.ProjectLayouts,
                    value => value.Saturation is not null));
            }
            if (_layouts.Current is not { } calibration)
            {
                _status.Text = $"No usable reference for {client.Width} × {client.Height}. Use Recalibrate to create one.";
                _timer.Interval = 250;
                _overlay.Hide();
                return;
            }
            var region = LootPreviewCapture.Region(calibration, client.Size);
            region.Offset(client.Location);
            if (_overlay.Visible && _overlay.Bounds.IntersectsWith(region)) _overlay.Hide();
            if (_buffer is null || _buffer.Size != region.Size)
            { _buffer?.Dispose(); _buffer = new Bitmap(region.Width, region.Height, PixelFormat.Format32bppArgb); _gate.Reset(); _tracker.Reset(); }
            LootPreviewCapture.Copy(region, _buffer);
            if (LootPreviewCapture.GetForegroundWindow() != _game || LootPreviewCapture.ClientBounds(_game) != client) { _gate.Reset(); _tracker.Reset(); _overlay.Hide(); return; }
            var found = LootPreviewCapture.FindMatch(_buffer, calibration, tracker: _tracker);
            if (LootPreviewCapture.GetForegroundWindow() != _game || LootPreviewCapture.ClientBounds(_game) != client)
            { _gate.Reset(); _tracker.Reset(); _overlay.Hide(); return; }
            var raw = found.Matched;
            var confirmed = _gate.Observe(raw, found.OffsetY, found.ResourceIndex);
            _layouts.Observe(found.PromptFound);

            if (_paintClock.ElapsedMilliseconds < 100) return;
            _paintClock.Restart();
            // Enlarge the detected row for inspection; the detector still scans
            // the full-height buffer, independent of this display-only crop.
            var view = new Rectangle(Point.Empty, _buffer.Size);
            if (found.PromptFound && calibration.Saturation is { } detector)
            {
                var prompt = detector.Prompt.Pixels(_buffer.Width, _buffer.Height);
                var viewHeight = Math.Min(_buffer.Height, Math.Max(160, prompt.H * 7));
                var viewTop = Math.Clamp(prompt.Y + found.OffsetY + prompt.H / 2 - viewHeight / 2,
                    0, _buffer.Height - viewHeight);
                view = new Rectangle(0, viewTop, _buffer.Width, viewHeight);
            }
            _canvas.SetImage(_buffer.Clone(view, PixelFormat.Format32bppArgb));
            ShowDetectedPoints(calibration, _buffer, found, view.Y);
            var state = confirmed ? "MATCH" : raw ? "Checking..." : found.PromptFound ? "IGNORED" : "NO MATCH";
            _status.Text = $"Test: {state} · {client.Width} × {client.Height} · Search column X: {region.X - client.X}. Try scrolling lists and white interaction icons.";
            _overlay.Present(client, region, $"PREVIEW ONLY · {state}\nReturn to setup to stop", confirmed);
        }
        catch (Exception e) when (e is ArgumentException or InvalidOperationException or
            System.ComponentModel.Win32Exception or System.Runtime.InteropServices.ExternalException)
        { StopLive(); _status.Text = "Capture stopped: " + e.Message; }
    }

    private static Rectangle BoxRectangle(LootBox box, Bitmap image, int shift = 0)
    {
        var p = box.Pixels(image.Width, image.Height);
        return new Rectangle(p.X, p.Y + shift, p.W, p.H);
    }

    private void ShowDetectedPoints(LootCalibration calibration, Bitmap image, LootColorRule.SearchResult found, int viewTop)
    {
        _canvas.Anchors = new();
        var detector = calibration.Saturation;
        _canvas.PromptBox = found.PromptFound && detector is not null ? BoxRectangle(detector.Prompt, image, found.OffsetY - viewTop) : Rectangle.Empty;
        _canvas.IconBox = found.PromptFound && detector is not null ? BoxRectangle(detector.Icon, image, found.OffsetY - viewTop) : Rectangle.Empty;
        _canvas.Invalidate();
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing && !_disposed)
        {
            _disposed = true; _timer.Stop(); _countdown.Stop();
            _timer.Dispose(); _countdown.Dispose(); _buffer?.Dispose(); _overlay.Dispose();
            _screenshot?.Dispose();
        }
        base.Dispose(disposing);
    }
}
