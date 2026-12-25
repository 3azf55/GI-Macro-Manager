using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

namespace UMM.UI;

internal sealed class AutoDialogueService : IDisposable
{
    private readonly System.Windows.Forms.Timer _timer = new() { Interval = 20 };
    private readonly VisualCalibrationProfiles<DialogueCalibration> _profiles;
    private readonly Func<bool> _blocked;
    private readonly VisualLayoutSearch<DialogueCalibration> _layouts = new();
    private bool _enabled, _macroRunning;
    private int _consecutive, _sent;
    private long _nextPress;
    private Rectangle _bounds;
    private nint _game;
    public bool IsDetecting { get; private set; }
    public string Status { get; private set; } = "Off — set up the dialogue indicator first.";

    public AutoDialogueService(string directory, Func<bool> blocked)
    {
        _profiles = new VisualCalibrationProfiles<DialogueCalibration>(directory, "dialogue-calibration");
        _blocked = blocked;
        _timer.Tick += (_, _) => Scan();
    }

    public void Synchronize(IReadOnlyDictionary<string, string> state)
    {
        if (state.TryGetValue("macroRunning", out var running))
            _macroRunning = running is "1" or "true";
        if (_macroRunning) Pause();
        if (!state.TryGetValue("autoDialogueEnabled", out var value)) return;
        var enabled = value is "1" or "true";
        if (_enabled == enabled) return;
        _enabled = enabled; Pause(); _sent = 0;
        if (!enabled) { _timer.Stop(); Status = "Off"; return; }
        _timer.Start();
    }

    public bool HasCalibration => _profiles.HasAny();

    internal static int[] Sample(Bitmap source)
    {
        using var normalized = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        using (var graphics = Graphics.FromImage(normalized))
        {
            graphics.InterpolationMode = InterpolationMode.HighQualityBilinear;
            graphics.DrawImage(source, new Rectangle(0, 0, 32, 32));
        }
        var values = new int[1024];
        for (var y = 0; y < 32; y++) for (var x = 0; x < 32; x++)
        {
            var p = normalized.GetPixel(x, y);
            values[y * 32 + x] = (p.R * 299 + p.G * 587 + p.B * 114) / 1000;
        }
        return values;
    }

    internal static bool Detect(DialogueCalibration c, Rectangle client)
    {
        if (!c.Supports(client.Width, client.Height))
            throw new InvalidOperationException("The dialogue detector no longer fits the game window.");
        var b = c.Region.Pixels(client.Width, client.Height);
        if (b.W < 6 || b.H < 6 || b.W > 1024 || b.H > 1024 || b.X + b.W > client.Width || b.Y + b.H > client.Height)
            throw new InvalidOperationException("Indicator area is out of bounds. Recalibrate.");
        using var image = LootPreviewCapture.Capture(new Rectangle(client.X + b.X, client.Y + b.Y, b.W, b.H));
        return DialogueVisualRule.Matches(c.Samples, Sample(image));
    }

    private void Scan()
    {
        if (!_enabled) return;
        if (_macroRunning || _blocked())
        {
            Pause(); _timer.Interval = 200;
            Status = "Paused — macro, editor or calibration is active.";
            return;
        }
        var game = LootPreviewCapture.FindForegroundGame();
        if (game == 0) { Pause(); _timer.Interval = 200; Status = $"Waiting for the game. F sent: {_sent}."; return; }
        _timer.Interval = 20;
        try
        {
            var bounds = LootPreviewCapture.ClientBounds(game);
            if (game != _game || bounds != _bounds)
            {
                Pause(); _game = game; _bounds = bounds;
                _layouts.Reset(_profiles.Resolve(bounds.Size, DialogueCalibration.ProjectLayouts));
            }
            if (_layouts.Current is not { } calibration)
            {
                Status = $"No usable Auto Dialogue reference for {bounds.Width} × {bounds.Height}. Open setup.";
                _timer.Interval = 200;
                return;
            }
            var found = Detect(calibration, bounds);
            if (LootPreviewCapture.GetForegroundWindow() != game || LootPreviewCapture.ClientBounds(game) != bounds)
            { Pause(); return; }
            IsDetecting = found;
            _consecutive = found ? Math.Min(2, _consecutive + 1) : 0;
            _layouts.Observe(found);
            if (!found) { _nextPress = 0; Status = $"Waiting for dialogue indicator. F sent: {_sent}."; return; }
            Status = $"{(_consecutive < 2 ? "Checking indicator" : "Dialogue detected")}. F sent: {_sent}.";
            if (_consecutive < 2 || Environment.TickCount64 < _nextPress || AutoLootService.ModifiersOrManualFDown()) return;
            if (LootPreviewCapture.GetForegroundWindow() != game || _blocked()) { Pause(); return; }
            if (AutoLootService.SendF(out var error))
            {
                _sent++;
                _nextPress = Environment.TickCount64 + Random.Shared.Next(20, 201);
                Status = $"Skipping dialogue. F sent: {_sent}.";
            }
            else { Pause(); Status = "Input failed — " + error; _timer.Interval = 200; }
        }
        catch (Exception e) when (e is ArgumentException or InvalidOperationException or ExternalException or System.ComponentModel.Win32Exception)
        { Pause(); _timer.Interval = 200; Status = "Paused — " + e.Message; }
    }

    public void Pause() { IsDetecting = false; _consecutive = 0; _nextPress = 0; _game = 0; }
    public void Dispose() { _timer.Stop(); _timer.Dispose(); Pause(); }
}
