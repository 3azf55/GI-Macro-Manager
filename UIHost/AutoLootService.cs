using System.Runtime.InteropServices;

namespace UMM.UI;

// Visual detection and focus-checked input live in the same process. AHK owns
// the opt-in toggle/hotkey; this service never sends input unless that state is on.
internal sealed class AutoLootService : IDisposable
{
    [StructLayout(LayoutKind.Sequential)]
    private struct NativeInput { public uint Type; public InputData Data; }
    [StructLayout(LayoutKind.Explicit)]
    private struct InputData
    {
        [FieldOffset(0)] public KeyboardInput Keyboard;
        [FieldOffset(0)] public MouseInput Mouse;
    }
    [StructLayout(LayoutKind.Sequential)]
    private struct KeyboardInput
    {
        public ushort VirtualKey, ScanCode;
        public uint Flags, Time;
        public nuint ExtraInfo;
    }
    [StructLayout(LayoutKind.Sequential)]
    private struct MouseInput
    {
        public int X, Y;
        public uint MouseData, Flags, Time;
        public nuint ExtraInfo;
    }

    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint SendInput(uint inputCount, NativeInput[] inputs, int inputSize);
    [DllImport("user32.dll")]
    private static extern short GetAsyncKeyState(int virtualKey);

    private const uint Keyboard = 1, KeyUp = 0x0002, ScanCode = 0x0008;
    private const ushort FKey = 0x46, FScanCode = 0x21;

    private readonly System.Windows.Forms.Timer _timer = new() { Interval = 20 };
    private readonly VisualCalibrationProfiles<LootCalibration> _profiles;
    private readonly Func<bool> _blocked;
    private readonly LootMatchGate _gate = new();
    private readonly LootVerticalTracker _tracker = new();
    private readonly PhysicalFKeyState _physicalF = new();
    private readonly FastLootPlayback _playback;
    private readonly VisualLayoutSearch<LootCalibration> _layouts = new();
    private Bitmap? _buffer;
    private Rectangle _lastBounds;
    private nint _game;
    private long _epoch;
    private bool _enabled, _macroRunning, _matched, _disposed;
    private long _lastMatchAt, _retryInputAt;
    private int _fSent;
    public string Status { get; private set; } = "Off — calibrate the detector, then enable Auto Loot.";

    public AutoLootService(string settingsDirectory, Func<bool> blocked)
    {
        _profiles = new VisualCalibrationProfiles<LootCalibration>(settingsDirectory, "loot-preview-calibration",
            value => value.WithVerticalSearch());
        _blocked = blocked;
        _playback = new FastLootPlayback(CanPlayFastLoot, SendOwnedF);
        _playback.ErrorOccurred += message =>
        {
            _retryInputAt = Environment.TickCount64 + 1_000;
            Status = "Input failed — " + message;
        };
        _timer.Tick += (_, _) => Scan();
    }

    public void Synchronize(IReadOnlyDictionary<string, string> state)
    {
        if (!state.TryGetValue("autoLootEnabled", out var value)) return;
        var enabled = value is "1" or "true";
        long.TryParse(state.GetValueOrDefault("autoLootEpoch"), out var epoch);
        if (state.TryGetValue("macroRunning", out var running))
        {
            _macroRunning = running is "1" or "true";
            if (_macroRunning) Pause();
        }
        if (enabled == _enabled && epoch == _epoch) return;
        _enabled = enabled;
        _epoch = epoch;
        _fSent = 0;
        ResetCapture();
        if (!enabled)
        {
            _timer.Stop();
            _physicalF.Disable();
            Status = "Off — use the toggle or your Auto Loot hotkey to enable.";
            return;
        }
        if (!_physicalF.Enable(out var guardError))
        {
            _timer.Stop();
            Status = "Input paused — " + guardError;
            return;
        }
        _timer.Interval = 20;
        _timer.Start();
    }

    public bool HasCalibration => _profiles.All().Any(value => value.Saturation is not null);

    // Called before opening calibration/recording; invalidate immediately, even if
    // the engine's ordinary command queue has not processed the off command yet.
    public void Pause()
    {
        ResetCapture();
    }

    private void Scan()
    {
        if (!_enabled) return;
        if (_macroRunning || _blocked())
        {
            Pause();
            _timer.Interval = 250;
            Status = "Paused — close visual preview / recording and release the macro trigger.";
            return;
        }
        var game = LootPreviewCapture.FindForegroundGame();
        if (game == 0)
        {
            Pause();
            _timer.Interval = 250;
            Status = $"Armed — waiting for Genshin Impact in the foreground. F sent: {_fSent}.";
            return;
        }
        _timer.Interval = 20;
        try
        {
            var bounds = LootPreviewCapture.ClientBounds(game);
            if (_game != game || _lastBounds != bounds)
            {
                ResetCapture();
                _game = game;
                _lastBounds = bounds;
                _layouts.Reset(_profiles.Resolve(bounds.Size, LootCalibration.ProjectLayouts,
                    value => value.Saturation is not null));
            }
            if (_layouts.Current is not { } calibration)
            {
                Status = $"No usable Auto Loot reference for {bounds.Width} × {bounds.Height}. Open Visual calibration.";
                _timer.Interval = 250;
                return;
            }
            var roi = LootPreviewCapture.Region(calibration, bounds.Size);
            if (_buffer is null || _buffer.Size != roi.Size)
            {
                _buffer?.Dispose();
                _buffer = new Bitmap(roi.Width, roi.Height, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
                _gate.Reset(); _tracker.Reset();
            }
            LootPreviewCapture.Copy(new Rectangle(bounds.X + roi.X, bounds.Y + roi.Y, roi.Width, roi.Height), _buffer);
            var result = LootPreviewCapture.FindMatch(_buffer, calibration, tracker: _tracker);
            var match = _gate.Observe(result.Matched, result.OffsetY, result.ResourceIndex);
            if (LootPreviewCapture.GetForegroundWindow() != game || LootPreviewCapture.ClientBounds(game) != bounds)
            { Pause(); return; }
            ProcessInput(match);
            // A white interaction still locates the F column. Keep tracking it
            // without picking up or jumping to a different column.
            _layouts.Observe(result.PromptFound);
            Status = _playback.LastError is not null ? "Input failed — " + _playback.LastError
                : match ? $"Resource detected — FASTLOOT {(_playback.IsRunning ? "active" : "waiting")}. F sent: {_fSent}."
                : result.PromptFound ? $"Waiting — the selected icon is not sufficiently colored. F sent: {_fSent}."
                : $"Armed — waiting for a resource prompt. F sent: {_fSent}.";
        }
        catch (Exception e) when (e is InvalidOperationException or System.ComponentModel.Win32Exception
            or ExternalException or ArgumentException)
        {
            Pause();
            _timer.Interval = 250;
            Status = "Paused — " + e.Message;
        }
    }

    private void ProcessInput(bool matched)
    {
        _matched = matched;
        _lastMatchAt = Environment.TickCount64;
        if (!CanPlayFastLoot())
        {
            _playback.Cancel();
            return;
        }
        if (Environment.TickCount64 >= _retryInputAt) _playback.Start();
    }

    private bool CanPlayFastLoot() => !_disposed && _enabled && !_macroRunning && !_blocked()
        && _physicalF.IsAvailable && !_physicalF.IsDown && !ModifiersDown()
        && _matched && Environment.TickCount64 - _lastMatchAt <= 150
        && _game != 0 && LootPreviewCapture.GetForegroundWindow() == _game
        && LootPreviewCapture.ClientBounds(_game) == _lastBounds;

    private (bool Sent, string? Error) SendOwnedF(bool down)
    {
        // If a physical F press began during our hold, hand it back to the
        // user instead of injecting an up that cancels their manual press.
        if (!down && _physicalF.IsDown) return (true, null);
        var sent = SendFState(down, out var error);
        if (sent && down) _fSent++;
        return (sent, error);
    }

    internal static bool ModifiersOrManualFDown() =>
        KeyDown(FKey) || ModifiersDown();

    private static bool ModifiersDown() =>
        KeyDown(0x10) || KeyDown(0x11) || KeyDown(0x12) || KeyDown(0x5B) || KeyDown(0x5C);

    private static bool KeyDown(int virtualKey) => (GetAsyncKeyState(virtualKey) & 0x8000) != 0;

    internal static bool SendF(out string? error)
    {
        var inputs = new[]
        {
            new NativeInput { Type = Keyboard, Data = new InputData { Keyboard = new KeyboardInput
                { ScanCode = FScanCode, Flags = ScanCode } } },
            new NativeInput { Type = Keyboard, Data = new InputData { Keyboard = new KeyboardInput
                { ScanCode = FScanCode, Flags = ScanCode | KeyUp } } }
        };
        return Send(inputs, out error);
    }

    private static bool SendFState(bool down, out string? error)
    {
        var inputs = new[]
        {
            new NativeInput { Type = Keyboard, Data = new InputData { Keyboard = new KeyboardInput
                { ScanCode = FScanCode, Flags = ScanCode | (down ? 0 : KeyUp) } } }
        };
        return Send(inputs, out error);
    }

    private static bool Send(NativeInput[] inputs, out string? error)
    {
        var sent = SendInput((uint)inputs.Length, inputs, Marshal.SizeOf<NativeInput>());
        if (sent == (uint)inputs.Length)
        {
            error = null;
            return true;
        }
        error = $"SendInput accepted {sent}/{inputs.Length} events (Windows error {Marshal.GetLastWin32Error()})";
        return false;
    }

    private void ResetCapture()
    {
        _gate.Reset(); _tracker.Reset();
        _matched = false;
        _lastMatchAt = 0;
        _playback.Cancel();
        _game = 0;
        _buffer?.Dispose();
        _buffer = null;
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        _timer.Stop();
        Pause();
        _playback.Dispose();
        _physicalF.Dispose();
        _timer.Dispose();
    }
}
