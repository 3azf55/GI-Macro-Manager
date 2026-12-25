using System.Drawing.Imaging;

namespace UMM.UI;

// Calibration and visual testing never send input.
internal sealed class DialogueSetupForm : Form
{
    private readonly VisualCalibrationProfiles<DialogueCalibration> _profiles;
    private readonly LootImageCanvas _canvas = new() { Dock = DockStyle.Fill, SelectRegion = true };
    private enum Step { Capture, Select, Review, Ready }
    private Step _step;
    private readonly Label _title = new() { AutoSize = true, Font = new Font("Segoe UI", 15, FontStyle.Bold) };
    private readonly Label _hint = new() { AutoSize = true };
    private readonly Label _resolution = new() { AutoSize = true };
    private readonly Label _status = new() { AutoSize = true };
    private readonly FlowLayoutPanel _steps = new() { AutoSize = true, Dock = DockStyle.Fill, WrapContents = true };
    private readonly FlowLayoutPanel _actions = new() { AutoSize = true, Dock = DockStyle.Fill, WrapContents = true };
    private readonly Button _primary = new() { AutoSize = true };
    private readonly Button _back = new() { Text = "Back", AutoSize = true };
    private readonly Button _restart = new() { Text = "Recalibrate", AutoSize = true };
    private readonly Color _accent = Color.FromArgb(42, 133, 111);
    private readonly System.Windows.Forms.Timer _timer = new() { Interval = 100 };
    private readonly System.Windows.Forms.Timer _countdown = new() { Interval = 1000 };
    private readonly VisualLayoutSearch<DialogueCalibration> _layouts = new();
    private DialogueCalibration? _saved, _draft;
    private Bitmap? _screenshot;
    private Size _clientSize;
    private int _seconds;
    private bool _testing;
    private nint _testGame;
    private Rectangle _testBounds;

    public DialogueSetupForm(string directory, bool lightTheme, string rootDirectory)
    {
        _profiles = new VisualCalibrationProfiles<DialogueCalibration>(directory, "dialogue-calibration");
        _saved = _profiles.Latest();
        var game = LootPreviewCapture.FindRunningGame();
        if (game != 0)
        {
            try { _saved = _profiles.SelectSaved(LootPreviewCapture.ClientBounds(game).Size) ?? _saved; }
            catch (InvalidOperationException) { /* Keep the saved reference if the game is unavailable. */ }
        }
        Text = "Auto Dialogue · Setup"; Font = new Font("Segoe UI", 10);
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(950, 720); MinimumSize = new Size(720, 570);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = lightTheme ? Color.FromArgb(245, 246, 250) : Color.FromArgb(23, 27, 36);
        ForeColor = lightTheme ? Color.FromArgb(25, 30, 40) : Color.FromArgb(232, 236, 245);
        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(18), ColumnCount = 1, RowCount = 7 };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        for (var i = 0; i < 7; i++) layout.RowStyles.Add(new RowStyle(i == 4 ? SizeType.Percent : SizeType.AutoSize, i == 4 ? 100 : 0));
        layout.Controls.Add(_steps, 0, 0); layout.Controls.Add(_title, 0, 1);
        layout.Controls.Add(new CalibrationGuide(rootDirectory, "auto-dialogue.png", _hint,
            lightTheme ? Color.FromArgb(226, 233, 244) : Color.FromArgb(35, 43, 59), ForeColor), 0, 2);
        layout.Controls.Add(_resolution, 0, 3);
        layout.Controls.Add(_canvas, 0, 4); layout.Controls.Add(_status, 0, 5);
        layout.Controls.Add(_actions, 0, 6); Controls.Add(layout);
        foreach (var button in new[] { _back, _primary, _restart })
        {
            button.FlatStyle = FlatStyle.Flat; button.Padding = new Padding(10, 5, 10, 5);
            button.BackColor = BackColor; button.ForeColor = ForeColor; _actions.Controls.Add(button);
        }
        _primary.BackColor = _accent; _primary.ForeColor = Color.White;
        _primary.Click += (_, _) => Guard(() =>
        {
            if (_step == Step.Capture) BeginCapture();
            else if (_step == Step.Review) Save();
            else if (_step == Step.Ready) { if (_testing) StopTest(); else StartTest(); }
        });
        _back.Click += (_, _) => Guard(() => { _draft = null; SetStep(_step == Step.Review ? Step.Select : Step.Capture); });
        _restart.Click += (_, _) => Guard(BeginCapture);
        _countdown.Tick += (_, _) => CaptureTick();
        _canvas.RegionSelected += box => Guard(() => Select(box));
        _timer.Tick += (_, _) => TestTick();
        void SizeLabels()
        {
            foreach (var label in new[] { _hint, _resolution, _status })
                label.MaximumSize = new Size(Math.Max(200, ClientSize.Width - (label == _hint ? 225 : 48)), 0);
        }
        Resize += (_, _) => SizeLabels(); SizeLabels();
        SetStep(_saved is null ? Step.Capture : Step.Ready);
        FormClosing += (_, e) =>
        {
            if (e.CloseReason == CloseReason.UserClosing && _draft is not null &&
                MessageBox.Show(this, "Discard the unsaved selection? Your saved calibration will be kept.",
                    "Auto Dialogue", MessageBoxButtons.OKCancel) != DialogResult.OK) e.Cancel = true;
        };
    }

    private void SetStep(Step step)
    {
        _step = step;
        var names = new[] { "1  Capture", "2  Indicator", "3  Save & test" };
        foreach (Control control in _steps.Controls.Cast<Control>().ToArray()) control.Dispose();
        for (var i = 0; i < names.Length; i++)
            _steps.Controls.Add(new Label { Text = names[i], AutoSize = true, Padding = new Padding(8),
                Margin = new Padding(0, 0, 6, 12), BackColor = i == Math.Min((int)step, 2) ? _accent : BackColor,
                ForeColor = i == Math.Min((int)step, 2) ? Color.White : ForeColor });
        _title.Text = step switch { Step.Capture => "1. Show a dialogue in the game", Step.Select => "2. Outline the dialogue indicator",
            Step.Review => "3. Save and test", _ => "Your detector is ready to test" };
        _hint.Text = step switch {
            Step.Capture => "Start a conversation in the game until the dialogue text advance indicator appears. Switch to this app, click Capture, then return to that conversation within 3 seconds. The example shows the indicator to select.",
            Step.Select => "Drag around the dialogue text advance indicator with a small margin. The area under the pointer is magnified 5×. Leave out changing text and scenery.",
            Step.Review => "Check the selected box. Back lets you correct it. Save & test sends no keys.",
            _ => "Saved profiles are selected automatically for the game window size. Test with the indicator visible and absent; use Recalibrate to correct this layout." };
        var c = _draft ?? _saved;
        _resolution.Text = c is null ? "Resolution is read from your game automatically." :
            $"{(_draft is null ? "Reference" : "Captured")}: {c.Width} × {c.Height}  |  The detector adjusts to the game window.";
        _back.Visible = step is Step.Select or Step.Review;
        _restart.Visible = step == Step.Ready;
        _primary.Visible = step != Step.Select;
        _primary.Text = step == Step.Capture ? "Capture (3s)" : step == Step.Review ? "Save & test" : _testing ? "Stop test" : "Test in game";
        _canvas.SelectRegion = step == Step.Select;
        if (step is Step.Capture or Step.Select) _canvas.Selection = Rectangle.Empty;
        _canvas.EmptyText = "Show the dialogue indicator in the game, then capture.";
        _canvas.Invalidate();
        _status.Text = "Auto Dialogue is paused while this window is open.";
    }

    private void BeginCapture()
    {
        StopTest(); _seconds = 3; _actions.Enabled = _canvas.Enabled = false;
        _status.Text = "Capture in 3 seconds — switch to the game."; _countdown.Start();
    }

    private void Guard(Action action)
    {
        if (_seconds > 0) return;
        try { action(); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or ArgumentException or InvalidOperationException or
            System.Runtime.InteropServices.ExternalException or System.ComponentModel.Win32Exception)
        { StopTest(); _status.Text = e.Message; }
    }

    private void CaptureTick()
    {
        if (--_seconds > 0) { _status.Text = $"Capture in {_seconds} seconds — keep the game visible."; return; }
        _countdown.Stop(); _actions.Enabled = _canvas.Enabled = true;
        Guard(() =>
        {
            var game = LootPreviewCapture.FindForegroundGame();
            if (game == 0) throw new InvalidOperationException("Game not visible. Capture again and switch to the game.");
            var bounds = LootPreviewCapture.ClientBounds(game);
            using var image = LootPreviewCapture.Capture(bounds);
            if (LootPreviewCapture.GetForegroundWindow() != game || LootPreviewCapture.ClientBounds(game) != bounds)
                throw new InvalidOperationException("Window changed during capture. Try again.");
            _screenshot?.Dispose(); _screenshot = (Bitmap)image.Clone(); _clientSize = image.Size;
            _draft = null; _canvas.Selection = Rectangle.Empty;
            _canvas.SetImage((Bitmap)image.Clone()); _canvas.SelectRegion = true;
            SetStep(Step.Select);
        });
        Show(); Activate();
    }

    private void Select(Rectangle box)
    {
        if (_testing || _step != Step.Select || _screenshot is null) return;
        _draft = null;
        if (box.Width is < 6 or > 256 || box.Height is < 6 or > 256)
            throw new InvalidOperationException("Select a small symbol (6–256 pixels per side), not the dialogue panel.");
        using var crop = _screenshot.Clone(box, PixelFormat.Format32bppArgb);
        var region = new LootBox((double)box.X / _clientSize.Width, (double)box.Y / _clientSize.Height,
            (double)box.Width / _clientSize.Width, (double)box.Height / _clientSize.Height);
        var draft = new DialogueCalibration(_clientSize.Width, _clientSize.Height, region, AutoDialogueService.Sample(crop));
        if (!draft.IsValid) throw new InvalidOperationException("The selection is too plain. Include the symbol and a small contrasting margin.");
        _draft = draft; SetStep(Step.Review);
    }

    private void Save()
    {
        if (_draft is null) return;
        _profiles.Save(_draft);
        _saved = _draft; _draft = null;
        SetStep(Step.Ready); StartTest();
    }

    private void StartTest()
    {
        if (_saved is null) { _hint.Text = "Capture and save an indicator first."; return; }
        _testGame = 0;
        _testing = true; _canvas.SelectRegion = false; _primary.Text = "Stop test"; _timer.Start();
        _status.Text = "Switch to the game to test. No keys are sent.";
    }
    private void StopTest() { _testing = false; _timer.Stop(); _primary.Text = _step == Step.Capture ? "Capture (3s)" : _step == Step.Review ? "Save & test" : "Test in game"; _canvas.SelectRegion = _step == Step.Select; }
    private void TestTick()
    {
        if (!_testing || _saved is null) return;
        var game = LootPreviewCapture.FindForegroundGame();
        if (game == 0)
        {
            _testGame = 0;
            return; // Keep last observed result readable after switching back.
        }
        Guard(() =>
        {
            var bounds = LootPreviewCapture.ClientBounds(game);
            if (game != _testGame || bounds != _testBounds)
            {
                _testGame = game; _testBounds = bounds;
                _layouts.Reset(_profiles.Resolve(bounds.Size, DialogueCalibration.ProjectLayouts));
            }
            var selected = _layouts.Current;
            if (selected is null)
            {
                _status.Text = $"No usable reference for {bounds.Width} × {bounds.Height}. Use Recalibrate to create one.";
                return;
            }
            var matched = AutoDialogueService.Detect(selected, bounds);
            if (LootPreviewCapture.GetForegroundWindow() != game || LootPreviewCapture.ClientBounds(game) != bounds) return;
            _layouts.Observe(matched);
            var area = selected.Region.Pixels(bounds.Width, bounds.Height);
            _status.Text = $"Last game test: {(matched ? "MATCH" : "NO MATCH")} · {bounds.Width} × {bounds.Height} · X: {area.X}, Y: {area.Y}. No keys sent.\nTest with the indicator absent too, then close setup and enable Auto Dialogue.";
        });
    }
    protected override void Dispose(bool disposing)
    {
        if (disposing) { _timer.Dispose(); _countdown.Dispose(); _screenshot?.Dispose(); }
        base.Dispose(disposing);
    }
}
