using System.Diagnostics;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text.Json;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace UMM.UI;

public sealed class MainForm : Form
{
    private const int WmNcLButtonDown = 0x00A1;
    private const int WmPromoteInterface = 0x8001;
    private const int WmAnimateInterfaceOpening = 0x8002;
    private const int HtCaption = 0x0002;

    private const int DefaultClientWidth = WindowPlacementPolicy.DefaultWidth;
    private const int DefaultClientHeight = WindowPlacementPolicy.DefaultHeight;

    private static readonly IReadOnlyDictionary<string, IReadOnlyDictionary<string, int>>
        WebEngineCommandSchema = new Dictionary<string, IReadOnlyDictionary<string, int>>(
            StringComparer.Ordinal)
        {
            ["requestState"] = CommandFields(),
            ["setCharacter"] = CommandFields(("value", 50)),
            ["setCombo"] = CommandFields(("value", 120)),
            ["setTooltipsEnabled"] = CommandFields(("value", 8)),
            ["setSoundsEnabled"] = CommandFields(("value", 8)),
            ["importMacro"] = CommandFields(
                ("character", 50)),
            ["resolveImportConflict"] = CommandFields(
                ("requestId", 64),
                ("decision", 16),
                ("comboName", 60)),
            ["editMacro"] = CommandFields(
                ("comboId", 120),
                ("comboName", 60),
                ("tooltip", 80),
                ("tag", 128)),
            ["deleteMacro"] = CommandFields(("comboId", 120)),
            ["exportMacro"] = CommandFields(("comboId", 120)),
            ["reorderMacros"] = CommandFields(("character", 50), ("comboIds", 16 * 1024)),
            ["setHotkey"] = CommandFields(("target", 32), ("value", 32)),
            ["setHotkeyScope"] = CommandFields(("value", 16)),
            ["resetHotkeys"] = CommandFields(),
            ["setAutoLootEnabled"] = CommandFields(("value", 8)),
            ["setAutoDialogueEnabled"] = CommandFields(("value", 8)),
            ["setAutoLaunchEnabled"] = CommandFields(("value", 8)),
            ["setAutoShutdownEnabled"] = CommandFields(("value", 8)),
            ["startGame"] = CommandFields(),
            ["clearAutoLaunch"] = CommandFields(),
            ["reloadEngine"] = CommandFields(),
            ["exitEngine"] = CommandFields()
        };

    private static readonly JsonSerializerOptions WebJsonOptions = new(JsonSerializerDefaults.Web)
    {
        PropertyNameCaseInsensitive = true,
        MaxDepth = 16
    };

    private readonly WebView2 _webView = new();
    private readonly string _rootDirectory;
    private readonly bool _enableDevTools;
    private readonly int _enginePid;
    private readonly string _bridgeDirectory;
    private readonly string _commandsDirectory;
    private readonly string _stateFile;
    private readonly string _errorFile;
    private readonly string _iconsDirectory;
    private readonly System.Windows.Forms.Timer _bridgeTimer = new();
    private readonly System.Windows.Forms.Timer _singleInstanceTimer = new();
    private readonly EventWaitHandle _activationEvent;
    private readonly System.Windows.Forms.Timer _windowPlacementTimer = new();
    private readonly string _windowPlacementPath;
    private readonly string _lastUpdateCheckPath;
    private readonly GitHubUpdateService _updateService = new();
    private readonly GameDllSettingsStore _gameDllSettings = new();
    private readonly FpsUnlockService _fpsUnlockService;
    private readonly FpsMonitorService _fpsMonitorService;
    private readonly MacroEditorService _macroEditorService;
    private (Rectangle Bounds, FormWindowState State, Rectangle MaximizedBounds, int Dpi)? _macroEditorWindowPlacement;
    private bool _macroEditorFullscreen;
    private FormWindowState _windowStateBeforeMinimize = FormWindowState.Normal;
    private readonly KeyboardRecordingService _keyboardRecordingService;
    private LootPreviewForm? _lootPreview;
    private readonly AutoLootService _autoLoot;
    private readonly AutoDialogueService _autoDialogue;
    private DialogueSetupForm? _dialogueSetup;
    private string _lastDialogueStatus = "";
    private long _nextReadinessCheck;
    private bool _lootRecorderBlocked;
    private bool _lootEditorOpen;
    private string _lastLootStatus = "";
    private readonly CancellationTokenSource _lifetimeCancellation = new();
    private UpdateCheckResult? _availableUpdate;
    private bool _webReady;
    private bool _engineConnected;
    private bool _windowPlacementReady;
    private bool _fittingWindowPlacement;
    private bool _macroRunning;
    private bool _updateOperationInProgress;
    private bool _closingForUpdate;
    private bool _allowProcessExit;
    private bool _interfacePromotionTopMost;
    private bool _transientTopMostRequested;
    private DateTime _lastStateWriteUtc = DateTime.MinValue;
    private DateTime _lastErrorWriteUtc = DateTime.MinValue;
    private string _lastFpsFingerprint = string.Empty;
    private string _taskbarIconFingerprint = "\0";
    private Icon? _taskbarIcon;

    public MainForm(
        int enginePid,
        string rootDirectory,
        bool enableDevTools,
        EventWaitHandle activationEvent)
    {
        _enginePid = enginePid;
        _rootDirectory = Path.GetFullPath(rootDirectory);
        _enableDevTools = enableDevTools;
        _activationEvent = activationEvent;

        var settingsDirectory = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "MacroManager");
        Directory.CreateDirectory(settingsDirectory);
        _windowPlacementPath = Path.Combine(settingsDirectory, "window-placement.json");
        _lastUpdateCheckPath = Path.Combine(settingsDirectory, "last-update-check.txt");
        _fpsUnlockService = new FpsUnlockService(
            settingsDirectory,
            Path.Combine(AppContext.BaseDirectory, "Native", "UnlockerStub.dll"));
        _fpsMonitorService = new FpsMonitorService(
            Path.Combine(AppContext.BaseDirectory, "Native", "PresentMon", "PresentMon-2.5.1-x64.exe"));
        var initialFpsSettings = _fpsUnlockService.GetSnapshot();
        if (!_fpsMonitorService.SetEnabled(initialFpsSettings.ShowFps) && initialFpsSettings.ShowFps)
        {
            _fpsUnlockService.SetShowFps(false);
        }
        _macroEditorService = new MacroEditorService(_rootDirectory);
        _keyboardRecordingService = new KeyboardRecordingService(settingsDirectory);
        _keyboardRecordingService.SnapshotChanged += OnMacroRecordingSnapshotChanged;

        _bridgeDirectory = Path.Combine(_rootDirectory, "bridge");
        _commandsDirectory = Path.Combine(_bridgeDirectory, "commands");
        _stateFile = Path.Combine(_bridgeDirectory, "state.txt");
        _errorFile = Path.Combine(_bridgeDirectory, "error.txt");
        _iconsDirectory = Path.Combine(_rootDirectory, "Assets", "icons");

        Directory.CreateDirectory(_commandsDirectory);
        _autoDialogue = new AutoDialogueService(settingsDirectory,
            () => !_engineConnected || _macroRunning || _lootEditorOpen || _lootRecorderBlocked ||
                _lootPreview is { IsDisposed: false, Visible: true } || _dialogueSetup is { IsDisposed: false, Visible: true });
        _autoLoot = new AutoLootService(settingsDirectory,
            () => !_engineConnected || _macroRunning || _lootEditorOpen || _lootRecorderBlocked || _autoDialogue.IsDetecting ||
                _lootPreview is { IsDisposed: false, Visible: true } || _dialogueSetup is { IsDisposed: false, Visible: true });

        Text = "Macro Manager";
        AutoScaleMode = AutoScaleMode.Dpi;
        FormBorderStyle = FormBorderStyle.None;
        MaximizeBox = true;
        MinimizeBox = true;
        SizeGripStyle = SizeGripStyle.Hide;
        ShowIcon = true;
        BackColor = Color.FromArgb(15, 17, 23);

        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(DefaultClientWidth, DefaultClientHeight);
        MinimumSize = new Size(WindowPlacementPolicy.MinimumWidth, WindowPlacementPolicy.MinimumHeight);
        UpdateTaskbarIcon(string.Empty);

        // The AutoHotkey engine owns the only notification-area icon. The UI
        // close action hides this form so background UI-owned services such as
        // Show FPS stay alive until the engine itself exits.
        _webView.Dock = DockStyle.Fill;
        _webView.DefaultBackgroundColor = Color.FromArgb(15, 17, 23);
        Controls.Add(_webView);

        _bridgeTimer.Interval = 200;
        _bridgeTimer.Tick += (_, _) =>
        {
            PollFileBridge();
            if (IsDisposed || Disposing)
            {
                return;
            }
            RefreshAutomationReadiness();
            PostFpsStateIfChanged();
            if (_lastDialogueStatus != _autoDialogue.Status)
            {
                _lastDialogueStatus = _autoDialogue.Status;
                PostObjectToWeb(new { type = "autoDialogueStatus", message = _lastDialogueStatus });
            }
            if (_lastLootStatus != _autoLoot.Status)
            {
                _lastLootStatus = _autoLoot.Status;
                PostObjectToWeb(new { type = "autoLootStatus", message = _lastLootStatus });
            }
        };

        _windowPlacementTimer.Interval = 450;
        _windowPlacementTimer.Tick += (_, _) =>
        {
            _windowPlacementTimer.Stop();
            SaveWindowPlacement();
        };

        Move += (_, _) => ScheduleWindowPlacementSave();
        SizeChanged += (_, _) =>
        {
            if (WindowState != FormWindowState.Minimized) _windowStateBeforeMinimize = WindowState;
            ScheduleWindowPlacementSave();
            PostWindowState();
        };
        // Let WinForms finish its per-monitor scaling before clamping bounds.
        DpiChanged += (_, _) => QueueWindowFit();

        _singleInstanceTimer.Interval = 160;
        _singleInstanceTimer.Tick += (_, _) =>
        {
            if (_activationEvent.WaitOne(0))
            {
                ActivateExistingInstance();
            }
        };

        Shown += async (_, _) =>
        {
            // Handle/DeviceDpi are now valid; avoid scaling restored pixels a
            // second time during WinForms' initial automatic scaling.
            RestoreWindowPlacement();
            _windowPlacementReady = true;
            SaveWindowPlacement();
            _singleInstanceTimer.Start();
            await InitializeWebViewAsync();
        };
        FormClosing += OnFormClosing;
        Deactivate += (_, _) => ReleaseInterfacePromotion();

        Log($"UI started. Editor transition fix=34; Engine PID argument={_enginePid}; UI HWND={Handle}.");
    }

    protected override void WndProc(ref Message message)
    {
        // This borderless window has its own chrome. Do not enter the native
        // menu loop on a caption click/Alt+Space or a stray context-menu request.
        if (WindowMessagePolicy.IsContextMenuRequest(message.Msg, message.WParam))
        {
            message.Result = 0;
            return;
        }
        if (message.Msg == WmPromoteInterface)
        {
            BeginInvoke((Action)ActivateExistingInstance);
            message.Result = (nint)1;
            return;
        }

        if (message.Msg == WmAnimateInterfaceOpening)
        {
            BeginInvoke((Action)NotifyInterfaceOpened);
            message.Result = (nint)1;
            return;
        }

        if (message.Msg == CopyDataMessageReader.WmCopyData)
        {
            var payload = CopyDataMessageReader.Read(message.LParam);
            if (!string.IsNullOrWhiteSpace(payload))
            {
                BeginInvoke(new Action(() => HandleEnginePayload(payload)));
            }

            message.Result = (nint)1;
            return;
        }

        base.WndProc(ref message);
        if (message.Msg == 0x007E) QueueWindowFit(); // WM_DISPLAYCHANGE
    }

    private async Task InitializeWebViewAsync()
    {
        try
        {
            var userDataDirectory = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "UltimateMacroManager",
                "WebView2");

            var environment = await CoreWebView2Environment.CreateAsync(userDataFolder: userDataDirectory);
            await _webView.EnsureCoreWebView2Async(environment);

            var core = _webView.CoreWebView2;
            core.Settings.IsWebMessageEnabled = true;
            core.Settings.AreDefaultContextMenusEnabled = false;
            core.Settings.AreDevToolsEnabled = _enableDevTools;
            core.Settings.IsStatusBarEnabled = false;
            core.Settings.IsZoomControlEnabled = false;
            core.Settings.IsPinchZoomEnabled = false;
            _webView.ZoomFactorChanged += (_, _) => ResetWebZoom();
            ResetWebZoom();

            var uiDirectory = Path.Combine(AppContext.BaseDirectory, "ui");
            if (!Directory.Exists(uiDirectory))
            {
                throw new DirectoryNotFoundException($"UI folder was not found: {uiDirectory}");
            }

            core.SetVirtualHostNameToFolderMapping(
                "app.umm",
                uiDirectory,
                CoreWebView2HostResourceAccessKind.DenyCors);

            var assetsDirectory = Path.Combine(_rootDirectory, "Assets");
            Directory.CreateDirectory(assetsDirectory);
            core.SetVirtualHostNameToFolderMapping(
                "assets.umm",
                assetsDirectory,
                CoreWebView2HostResourceAccessKind.Allow);

            core.WebMessageReceived += OnWebMessageReceived;
            core.NavigationCompleted += (_, args) =>
            {
                if (!args.IsSuccess)
                {
                    MessageBox.Show(
                        $"The interface could not be loaded: {args.WebErrorStatus}",
                        "Macro Manager",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Error);
                    return;
                }

                _webReady = true;
                ResetWebZoom();
                Log($"UI scale fix=1; DPI={DeviceDpi}; zoom={_webView.ZoomFactor}; client={ClientSize}.");
                BeginFileBridge();
                PostWindowState();
                PostFpsStateIfChanged(force: true);
                PostGameDllState();
                PostPreviousUpdateResult();
                if (ShouldRunAutomaticUpdateCheck())
                {
                    _ = CheckForUpdatesAsync(manual: false);
                }
            };

            // The UI is served from a local virtual host, but WebView2 may
            // retain an older index document between application builds.
            // A per-process query keeps every launch tied to the files beside
            // the executable that was actually started.
            var uiLaunchToken = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
            core.Navigate($"https://app.umm/index.html?launch={uiLaunchToken}");
        }
        catch (WebView2RuntimeNotFoundException)
        {
            MessageBox.Show(
                "Microsoft Edge WebView2 Runtime is not installed. Install the Evergreen WebView2 Runtime, then start the program again.",
                "WebView2 Runtime required",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            _allowProcessExit = true;
            Close();
        }
        catch (Exception exception)
        {
            MessageBox.Show(
                exception.Message,
                "Unable to start the interface",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            _allowProcessExit = true;
            Close();
        }
    }

    private void OnWebMessageReceived(object? sender, CoreWebView2WebMessageReceivedEventArgs args)
    {
        if (!args.Source.StartsWith("https://app.umm/", StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        try
        {
            var rawMessage = args.WebMessageAsJson;
            if (string.IsNullOrEmpty(rawMessage) ||
                rawMessage.Length > LineProtocol.MaximumPayloadLength)
            {
                return;
            }

            using var document = JsonDocument.Parse(rawMessage);
            var root = document.RootElement;
            if (root.ValueKind != JsonValueKind.Object ||
                !root.TryGetProperty("action", out var actionElement) ||
                actionElement.ValueKind != JsonValueKind.String)
            {
                return;
            }

            var action = actionElement.GetString() ?? string.Empty;
            if (!LineProtocol.TryNormalizeCommandValue(action, 64, out var normalizedAction) ||
                !normalizedAction.Equals(action, StringComparison.Ordinal))
            {
                return;
            }

            action = normalizedAction;
            switch (action)
            {
                case "importDroppedMacros":
                    HandleDroppedMacroFiles(root, args);
                    return;
                case "setAutoDialogueEnabled":
                    if (!_autoDialogue.HasCalibration) { RefreshAutomationReadiness(); return; }
                    if (root.TryGetProperty("value", out var dialogueValue) &&
                        dialogueValue.ValueKind == JsonValueKind.String && dialogueValue.GetString() == "0")
                        _autoDialogue.Pause();
                    break;
                case "openDialogueSetup":
                    _autoDialogue.Pause(); _autoLoot.Pause();
                    SendEngineCommand("setAutoDialogueEnabled", new Dictionary<string, string?> { ["value"] = "0" });
                    if (_dialogueSetup is null || _dialogueSetup.IsDisposed)
                        _dialogueSetup = new DialogueSetupForm(Path.GetDirectoryName(_windowPlacementPath)!,
                            root.TryGetProperty("theme", out var dialogueTheme) && dialogueTheme.ValueKind == JsonValueKind.String && dialogueTheme.GetString() == "light",
                            _rootDirectory);
                    _dialogueSetup.Show();
                    if (_dialogueSetup.WindowState == FormWindowState.Minimized) _dialogueSetup.WindowState = FormWindowState.Normal;
                    _dialogueSetup.Activate();
                    return;
                case "setAutoLootEnabled":
                    if (!_autoLoot.HasCalibration) { RefreshAutomationReadiness(); return; }
                    if (root.TryGetProperty("value", out var lootValue) &&
                        lootValue.ValueKind == JsonValueKind.String && lootValue.GetString() == "0")
                        _autoLoot.Pause();
                    break;
                case "openLootPreview":
                    _autoDialogue.Pause();
                    _autoLoot.Pause();
                    SendEngineCommand("setAutoLootEnabled", new Dictionary<string, string?> { ["value"] = "0" });
                    if (_lootPreview is null || _lootPreview.IsDisposed)
                    {
                        var lightTheme = root.TryGetProperty("theme", out var lootTheme) &&
                            lootTheme.ValueKind == JsonValueKind.String && lootTheme.GetString() == "light";
                        _lootPreview = new LootPreviewForm(Path.GetDirectoryName(_windowPlacementPath)!, lightTheme, _rootDirectory);
                    }
                    _lootPreview.Show();
                    if (_lootPreview.WindowState == FormWindowState.Minimized)
                        _lootPreview.WindowState = FormWindowState.Normal;
                    _lootPreview.Activate();
                    return;
                case "windowClose":
                    HideInterfaceWindow();
                    return;
                case "windowCloseConfirmed":
                    HideInterfaceWindow();
                    return;
                case "windowToggleMaximize":
                    QueueWindowAction(ToggleWindowMaximize);
                    return;
                case "windowMinimize":
                    QueueWindowAction(() => WindowState = FormWindowState.Minimized);
                    return;
                case "windowDrag":
                    QueueWindowAction(BeginWindowDrag);
                    return;
                case "setTransientTopMost":
                    HandleSetTransientTopMost(root);
                    return;
                case "browseGameDlls":
                case "reorderGameDlls":
                case "removeGameDll":
                case "setGameDllsEnabled":
                    HandleGameDllCommand(root, action);
                    return;
                case "browseAutoLaunch":
                    BrowseForExecutable();
                    return;
                case "openExternal":
                    OpenExternal(root);
                    return;
                case "checkForUpdates":
                    _ = CheckForUpdatesAsync(manual: true);
                    return;
                case "installUpdate":
                    _ = InstallAvailableUpdateAsync();
                    return;
                case "setFpsUnlockEnabled":
                    HandleSetFpsUnlockEnabled(root);
                    return;
                case "setFpsTarget":
                    HandleSetFpsTarget(root);
                    return;
                case "setFpsOverlayEnabled":
                    HandleSetFpsOverlayEnabled(root);
                    return;
                case "loadMacroDefinition":
                    var loadRequest = root.Clone();
                    QueueWindowAction(() => HandleLoadMacroDefinition(loadRequest));
                    return;
                case "createMacroDefinition":
                    var createRequest = root.Clone();
                    QueueWindowAction(() => HandleCreateMacroDefinition(createRequest));
                    return;
                case "saveMacroDefinition":
                    HandleSaveMacroDefinition(root);
                    return;
                case "testMacroDefinition":
                    HandleTestMacroDefinition(root);
                    return;
                case "stopMacroPreview":
                    SendEngineCommand("stopMacroPreview", reportFailure: false);
                    return;
                case "getMacroRecordingState":
                    PostMacroRecordingSnapshot(_keyboardRecordingService.GetSnapshot());
                    return;
                case "setMacroRecordingTheme":
                    HandleSetMacroRecordingTheme(root);
                    return;
                case "setMacroRecordingSettings":
                    HandleSetMacroRecordingSettings(root);
                    return;
                case "startMacroRecording":
                    HandleStartMacroRecording();
                    return;
                case "stopMacroRecording":
                    _keyboardRecordingService.Stop();
                    return;
                case "toggleMacroRecording":
                    HandleToggleMacroRecording();
                    return;
                case "closeMacroEditorSession":
                    QueueWindowAction(CloseMacroEditorSession);
                    return;
            }

            if (!TryBuildWebEngineCommand(root, action, out var values))
            {
                PostToWeb(new Dictionary<string, string>
                {
                    ["type"] = "error",
                    ["message"] = "The interface command was rejected by the input policy."
                });
                return;
            }

            SendEngineCommand(action, values);
        }
        catch (JsonException)
        {
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "The interface sent an invalid command."
            });
        }
    }

    private void HandleDroppedMacroFiles(JsonElement root, CoreWebView2WebMessageReceivedEventArgs args)
    {
        try
        {
            if (_macroRunning) throw new InvalidOperationException("Release the trigger before importing a macro.");
            if (!TryReadWebString(root, "character", 50, out var character) || string.IsNullOrWhiteSpace(character))
                throw new InvalidOperationException("Select a character first.");
            var objects = args.AdditionalObjects;
            if (objects.Count is < 1 or > 20)
                throw new InvalidOperationException("Drop between 1 and 20 .ahk files at a time.");
            var paths = new List<string>();
            var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (var item in objects)
            {
                if (item is not CoreWebView2File file)
                    throw new InvalidOperationException("Only local .ahk files can be imported.");
                var path = Path.GetFullPath(file.Path);
                if (!Path.GetExtension(path).Equals(".ahk", StringComparison.OrdinalIgnoreCase) || !File.Exists(path) ||
                    !LineProtocol.TryNormalizeCommandValue(path, 2048, out var normalized) || normalized != path)
                    throw new InvalidOperationException("Drop valid local .ahk files. Folders and other file types are not supported.");
                if (seen.Add(path)) paths.Add(path);
            }
            var command = new Dictionary<string, string?> { ["character"] = character,
                ["fileCount"] = paths.Count.ToString(System.Globalization.CultureInfo.InvariantCulture) };
            for (var index = 0; index < paths.Count; index++) command["sourcePath" + (index + 1)] = paths[index];
            SendEngineCommand("importMacroFiles", command);
        }
        catch (Exception exception) when (exception is ArgumentException or IOException or UnauthorizedAccessException or
            InvalidOperationException or System.Runtime.InteropServices.COMException)
        {
            PostToWeb(new Dictionary<string, string> { ["type"] = "error", ["message"] = exception.Message });
        }
    }

    private void HandleSetTransientTopMost(JsonElement root)
    {
        if (!root.TryGetProperty("active", out var activeElement) ||
            (activeElement.ValueKind != JsonValueKind.True && activeElement.ValueKind != JsonValueKind.False))
        {
            return;
        }

        _transientTopMostRequested = activeElement.GetBoolean();
        TopMost = _transientTopMostRequested || _interfacePromotionTopMost;
        if (_transientTopMostRequested && WindowState != FormWindowState.Minimized)
        {
            Show();
            BringToFront();
            Activate();
        }
    }

    private void HandleSetMacroRecordingTheme(JsonElement root)
    {
        if (!root.TryGetProperty("theme", out var themeElement) || themeElement.ValueKind != JsonValueKind.String)
        {
            return;
        }

        var theme = themeElement.GetString();
        if (theme is not ("dark" or "light"))
        {
            return;
        }

        _keyboardRecordingService.SetTheme(theme);
        _fpsMonitorService.SetTheme(theme);
    }

    private void HandleLoadMacroDefinition(JsonElement root)
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before editing a macro.");
            return;
        }

        if (!TryReadWebString(root, "comboId", 120, out var comboId))
        {
            PostMacroEditorError("Select a valid macro first.");
            return;
        }

        try
        {
            var document = _macroEditorService.Load(comboId);
            PresentMacroEditorDocument(document);
        }
        catch (Exception exception) when (IsMacroEditorFailure(exception))
        {
            Log($"Could not load macro {comboId} in the visual editor: {exception.Message}");
            PostMacroEditorError(exception.Message);
        }
    }

    private void HandleCreateMacroDefinition(JsonElement root)
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before creating a macro.");
            return;
        }

        if (!TryReadWebString(root, "character", 50, out var character))
        {
            PostMacroEditorError("Select a valid character first.");
            return;
        }

        try
        {
            var document = _macroEditorService.CreateDraft(character);
            PresentMacroEditorDocument(document);
        }
        catch (Exception exception) when (IsMacroEditorFailure(exception))
        {
            Log($"Could not create a visual macro draft: {exception.Message}");
            PostMacroEditorError(exception.Message);
        }
    }

    private void HandleSaveMacroDefinition(JsonElement root)
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before saving a macro.");
            return;
        }

        try
        {
            SendEngineCommand("stopMacroPreview", reportFailure: false);
            var request = JsonSerializer.Deserialize<MacroEditorSaveRequest>(
                root.GetRawText(),
                WebJsonOptions) ?? throw new MacroEditorException(
                    "The macro editor sent an empty save request.");
            var creating = string.IsNullOrWhiteSpace(request.SessionId);
            var result = creating
                ? _macroEditorService.Create(request)
                : _macroEditorService.Save(request);
            var refreshQueued = SendEngineCommand(
                "refreshMacroCatalog",
                new Dictionary<string, string?>
                {
                    ["preferredComboId"] = result.ComboId
                },
                reportFailure: false);

            PostObjectToWeb(new
            {
                type = "macroEditorSaved",
                result.ComboId,
                result.Character,
                result.Name,
                result.Created,
                result.Message,
                refreshQueued
            });
            CloseMacroRecordingSession();
        }
        catch (Exception exception) when (IsMacroEditorFailure(exception))
        {
            Log($"Could not save the visual macro: {exception.Message}");
            PostMacroEditorError(exception.Message);
        }
    }

    private static bool TryReadWebString(
        JsonElement root,
        string propertyName,
        int maximumLength,
        out string value)
    {
        value = string.Empty;
        if (!root.TryGetProperty(propertyName, out var element) ||
            element.ValueKind != JsonValueKind.String)
        {
            return false;
        }

        var raw = element.GetString() ?? string.Empty;
        if (!LineProtocol.TryNormalizeCommandValue(raw, maximumLength, out value) ||
            !value.Equals(raw, StringComparison.Ordinal))
        {
            value = string.Empty;
            return false;
        }

        return true;
    }

    private void RefreshAutomationReadiness()
    {
        if (Environment.TickCount64 < _nextReadinessCheck) return;
        _nextReadinessCheck = Environment.TickCount64 + 1000;
        var loot = _autoLoot.HasCalibration;
        var dialogue = _autoDialogue.HasCalibration;
        if (!loot) _autoLoot.Synchronize(new Dictionary<string, string> { ["autoLootEnabled"] = "0" });
        if (!dialogue) _autoDialogue.Synchronize(new Dictionary<string, string> { ["autoDialogueEnabled"] = "0" });
        PostObjectToWeb(new { type = "automationReadiness", loot, dialogue });
        if (_engineConnected)
            SendEngineCommand("setAutomationReady", new Dictionary<string, string?>
                { ["loot"] = loot ? "1" : "0", ["dialogue"] = dialogue ? "1" : "0" });
    }

    private void PresentMacroEditorDocument(MacroEditorDocument document)
    {
        var timer = Stopwatch.StartNew();
        // Finish hook registration and native layout before posting the
        // document: the WebView must not start its animation while this UI
        // thread is still occupied with recorder/window setup.
        OpenMacroRecordingSession(document.CanEditEvents);
        var recorderMs = timer.ElapsedMilliseconds;
        EnterMacroEditorFullscreen();
        var windowMs = timer.ElapsedMilliseconds - recorderMs;
        PostObjectToWeb(new { type = "macroEditorDocument", document });
        Log($"Macro editor open: recorder={recorderMs}ms; window={windowMs}ms; total={timer.ElapsedMilliseconds}ms.");
    }

    private void CloseMacroEditorSession()
    {
        var timer = Stopwatch.StartNew();
        var hadSession = _lootEditorOpen || _macroEditorWindowPlacement is not null;
        // Disable input capture before resizing, then send one cleanup request.
        CloseMacroRecordingSession();
        var recorderMs = timer.ElapsedMilliseconds;
        ExitMacroEditorFullscreen();
        var windowMs = timer.ElapsedMilliseconds - recorderMs;
        SendEngineCommand("stopMacroPreview", reportFailure: false);
        if (hadSession)
            Log($"Macro editor close: recorder={recorderMs}ms; window={windowMs}ms; total={timer.ElapsedMilliseconds}ms.");
    }

    private void OpenMacroRecordingSession(bool canEditEvents)
    {
        _lootEditorOpen = true;
        _autoDialogue.Pause(); _autoLoot.Pause();
        try
        {
            _keyboardRecordingService.SetAvailable(canEditEvents);
        }
        catch (InvalidOperationException exception)
        {
            Log($"Could not open the macro input recorder: {exception.Message}");
            PostMacroEditorError(exception.Message);
        }
    }

    private void CloseMacroRecordingSession()
    {
        _lootEditorOpen = false;
        _keyboardRecordingService.SetAvailable(false);
    }

    private void HandleStartMacroRecording()
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before recording input.");
            return;
        }

        _keyboardRecordingService.Start();
    }

    private void HandleToggleMacroRecording()
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before recording input.");
            return;
        }

        _keyboardRecordingService.Toggle();
    }

    private void HandleSetMacroRecordingSettings(JsonElement root)
    {
        try
        {
            var settings = JsonSerializer.Deserialize<MacroRecordingSettings>(
                root.GetRawText(),
                WebJsonOptions) ?? throw new JsonException("The recording settings are empty.");
            _keyboardRecordingService.UpdateSettings(settings);
        }
        catch (Exception exception) when (exception is JsonException or ArgumentException)
        {
            PostMacroEditorError("The recording settings are invalid.");
        }
    }

    private void OnMacroRecordingSnapshotChanged(object? sender, MacroRecordingSnapshot snapshot)
    {
        if (IsDisposed || Disposing)
        {
            return;
        }

        if (InvokeRequired)
        {
            BeginInvoke(new Action(() => PostMacroRecordingSnapshot(snapshot)));
            return;
        }

        PostMacroRecordingSnapshot(snapshot);
    }

    private void PostMacroRecordingSnapshot(MacroRecordingSnapshot snapshot)
    {
        _lootRecorderBlocked = snapshot.Available;
        if (_lootRecorderBlocked) { _autoDialogue.Pause(); _autoLoot.Pause(); }
        PostObjectToWeb(new
        {
            type = "macroRecordingState",
            snapshot
        });
    }

    private void SynchronizeMacroRecorderHotkey(IReadOnlyDictionary<string, string> state)
    {
        if (state.TryGetValue("recorderHotkey", out var hotkey))
        {
            _keyboardRecordingService.SetToggleHotkey(hotkey);
        }
    }

    private void HandleTestMacroDefinition(JsonElement root)
    {
        if (_macroRunning)
        {
            PostMacroEditorError("Release the macro trigger before testing changes.");
            return;
        }

        try
        {
            var request = JsonSerializer.Deserialize<MacroEditorSaveRequest>(
                root.GetRawText(),
                WebJsonOptions) ?? throw new MacroEditorException(
                    "The macro editor sent an empty test request.");
            var previewId = _macroEditorService.CreatePreview(request);
            if (!SendEngineCommand(
                    "startMacroPreview",
                    new Dictionary<string, string?> { ["previewId"] = previewId },
                    reportFailure: false))
            {
                var previewPath = Path.Combine(
                    _rootDirectory,
                    "bridge",
                    "macro-previews",
                    previewId + ".ahk");
                try
                {
                    File.Delete(previewPath);
                }
                catch (IOException)
                {
                    // The temporary file will be removed by the next cleanup pass.
                }
                catch (UnauthorizedAccessException)
                {
                    // The temporary file will be removed by the next cleanup pass.
                }
                PostMacroEditorError("The macro engine is not available for testing.");
            }
        }
        catch (Exception exception) when (IsMacroEditorFailure(exception))
        {
            Log($"Could not test the visual macro: {exception.Message}");
            PostMacroEditorError(exception.Message);
        }
    }

    private void QueueWindowAction(Action action)
    {
        if (IsDisposed || Disposing || !IsHandleCreated) return;
        // Native move/resize and recorder hooks must run after WebView2's event
        // callback returns; a nested message loop in that callback can stall it.
        BeginInvoke((Action)(() =>
        {
            if (!IsDisposed && !Disposing) action();
        }));
    }

    private void EnterMacroEditorFullscreen()
    {
        if (_macroEditorWindowPlacement is not null) return;
        _macroEditorWindowPlacement = (WindowState == FormWindowState.Normal ? Bounds : RestoreBounds,
            WindowState == FormWindowState.Minimized ? FormWindowState.Normal : WindowState, MaximizedBounds, DeviceDpi);
        _windowPlacementTimer.Stop();
        _macroEditorFullscreen = true;
        var screenBounds = Screen.FromControl(this).Bounds;
        SuspendLayout();
        try
        {
            WindowState = FormWindowState.Normal;
            // A borderless window can fill a monitor with a single bounds
            // update, without the restore/maximize system animation cycle.
            Bounds = screenBounds;
        }
        finally { ResumeLayout(performLayout: true); }
        PostWindowState();
    }

    private void ExitMacroEditorFullscreen()
    {
        if (_macroEditorWindowPlacement is not { } placement) return;
        SuspendLayout();
        try
        {
            WindowState = FormWindowState.Normal;
            ApplyWindowPlacement(new WindowPlacement
            {
                X = placement.Bounds.X, Y = placement.Bounds.Y,
                Width = placement.Bounds.Width, Height = placement.Bounds.Height,
                Dpi = placement.Dpi, Maximized = placement.State == FormWindowState.Maximized
            });
        }
        finally
        {
            ResumeLayout(performLayout: true);
            _macroEditorWindowPlacement = null;
            _macroEditorFullscreen = false;
        }
        PostWindowState();
    }

    private void ToggleWindowMaximize()
    {
        if (_macroEditorWindowPlacement is { } placement)
        {
            _macroEditorFullscreen = !_macroEditorFullscreen;
            if (_macroEditorFullscreen)
            {
                WindowState = FormWindowState.Normal;
                Bounds = Screen.FromControl(this).Bounds;
            }
            else
            {
                ApplyWindowPlacement(new WindowPlacement
                {
                    X = placement.Bounds.X, Y = placement.Bounds.Y,
                    Width = placement.Bounds.Width, Height = placement.Bounds.Height,
                    Dpi = placement.Dpi, Maximized = false
                });
            }
            PostWindowState();
            return;
        }
        if (WindowState != FormWindowState.Maximized)
        {
            MaximizedBounds = Screen.FromControl(this).WorkingArea;
        }
        WindowState = WindowState == FormWindowState.Maximized
            ? FormWindowState.Normal
            : FormWindowState.Maximized;
        PostWindowState();
    }

    private void PostWindowState()
    {
        PostObjectToWeb(new
        {
            type = "windowState",
            maximized = _macroEditorFullscreen ||
                (WindowState == FormWindowState.Minimized ? _windowStateBeforeMinimize : WindowState) == FormWindowState.Maximized
        });
    }

    private static bool IsMacroEditorFailure(Exception exception) =>
        exception is MacroEditorException or IOException or UnauthorizedAccessException or
        InvalidDataException or JsonException or ArgumentException or NotSupportedException;

    private void PostMacroEditorError(string message)
    {
        PostObjectToWeb(new
        {
            type = "macroEditorError",
            message
        });
    }

    private void HandleEnginePayload(string payload)
    {
        var message = LineProtocol.Parse(payload);
        if (!message.TryGetValue("type", out var type))
        {
            return;
        }

        if (type.Equals("engineClosing", StringComparison.OrdinalIgnoreCase))
        {
            _engineConnected = false;
            _allowProcessExit = true;
            Close();
            return;
        }

        _engineConnected = true;
        Log($"Received optional WM_COPYDATA engine message type={type}.");
        if (message.TryGetValue("macroRunning", out var running))
            _macroRunning = running is "1" or "true";
        if (message.TryGetValue("tooltipsEnabled", out var tooltipSetting))
            _keyboardRecordingService.SetTooltipsEnabled(tooltipSetting is "1" or "true");
        _autoDialogue.Synchronize(message);
        _autoLoot.Synchronize(message);
        SynchronizeMacroRecorderHotkey(message);
        UpdateTaskbarIconFromState(message);
        PostToWeb(message);
    }

    private static IReadOnlyDictionary<string, int> CommandFields(
        params (string Name, int MaximumLength)[] fields) =>
        fields.ToDictionary(
            field => field.Name,
            field => field.MaximumLength,
            StringComparer.Ordinal);

    private static bool TryBuildWebEngineCommand(
        JsonElement root,
        string action,
        out Dictionary<string, string?> values)
    {
        values = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase);
        if (!WebEngineCommandSchema.TryGetValue(action, out var allowedFields))
        {
            return false;
        }

        foreach (var property in root.EnumerateObject())
        {
            if (property.NameEquals("action"))
            {
                continue;
            }

            if (!allowedFields.TryGetValue(property.Name, out var maximumLength) ||
                property.Value.ValueKind is JsonValueKind.Object or JsonValueKind.Array or JsonValueKind.Undefined)
            {
                return false;
            }

            var rawValue = property.Value.ValueKind switch
            {
                JsonValueKind.True => "1",
                JsonValueKind.False => "0",
                JsonValueKind.Null => string.Empty,
                JsonValueKind.String => property.Value.GetString() ?? string.Empty,
                _ => property.Value.GetRawText()
            };

            if (!LineProtocol.TryNormalizeCommandValue(rawValue, maximumLength, out var normalizedValue))
            {
                return false;
            }

            if (!values.TryAdd(property.Name, normalizedValue))
            {
                return false;
            }
        }

        return true;
    }

    private void PostToWeb(IReadOnlyDictionary<string, string> message)
    {
        if (!_webReady || _webView.CoreWebView2 is null)
        {
            return;
        }

        var json = JsonSerializer.Serialize(message);
        _webView.CoreWebView2.PostWebMessageAsJson(json);
    }

    private void PostObjectToWeb(object message)
    {
        if (!_webReady || _webView.CoreWebView2 is null)
        {
            return;
        }

        var json = JsonSerializer.Serialize(message, WebJsonOptions);
        _webView.CoreWebView2.PostWebMessageAsJson(json);
    }

    private void BeginFileBridge()
    {
        _engineConnected = false;
        _lastStateWriteUtc = DateTime.MinValue;

        // Do not replay the last success/error event merely because the
        // WebView host was reopened. New writes after this point are still
        // detected normally by ReadErrorIfChanged().
        _lastErrorWriteUtc = File.Exists(_errorFile)
            ? File.GetLastWriteTimeUtc(_errorFile)
            : DateTime.MinValue;

        SendEngineCommand("uiReady", reportFailure: false);

        PollFileBridge();
        if (!IsDisposed && !Disposing)
        {
            _bridgeTimer.Start();
        }
    }

    private void PollFileBridge()
    {
        if (!_webReady)
        {
            return;
        }

        var processAlive = IsEngineProcessAlive();

        ReadStateIfChanged();
        ReadErrorIfChanged();

        if (!processAlive)
        {
            if (_engineConnected)
            {
                _engineConnected = false;
            }

            // The window may have been hidden by the close button. If the
            // engine exits before its final message reaches us, the hidden UI
            // must still release WebView2 and the files in dist.
            if (_enginePid > 0)
            {
                _allowProcessExit = true;
                Close();
            }

            return;
        }
    }

    private void ReadStateIfChanged()
    {
        try
        {
            if (!File.Exists(_stateFile))
            {
                return;
            }

            var writeUtc = File.GetLastWriteTimeUtc(_stateFile);
            if (writeUtc <= _lastStateWriteUtc)
            {
                return;
            }

            var payload = ReadSharedTextFile(_stateFile);
            if (string.IsNullOrWhiteSpace(payload))
            {
                return;
            }

            var state = LineProtocol.Parse(payload);
            if (!state.TryGetValue("type", out var type) ||
                !type.Equals("state", StringComparison.OrdinalIgnoreCase))
            {
                return;
            }

            if (state.TryGetValue("enginePid", out var statePidText) &&
                int.TryParse(statePidText, out var statePid) &&
                _enginePid > 0 &&
                statePid != _enginePid)
            {
                return;
            }

            _lastStateWriteUtc = writeUtc;
            _engineConnected = true;
            _macroRunning = state.TryGetValue("macroRunning", out var macroRunningText) &&
                (macroRunningText.Equals("1", StringComparison.OrdinalIgnoreCase) ||
                 macroRunningText.Equals("true", StringComparison.OrdinalIgnoreCase));
            if (state.TryGetValue("tooltipsEnabled", out var tooltipSetting))
                _keyboardRecordingService.SetTooltipsEnabled(tooltipSetting is "1" or "true");
            _autoDialogue.Synchronize(state);
            _autoLoot.Synchronize(state);
            SynchronizeMacroRecorderHotkey(state);
            UpdateTaskbarIconFromState(state);
            PostToWeb(state);
        }
        catch (IOException)
        {
            // The engine may be replacing the state file atomically.
        }
        catch (UnauthorizedAccessException)
        {
            Log("The UI cannot read the engine state file.");
        }
    }

    private void ReadErrorIfChanged()
    {
        try
        {
            if (!File.Exists(_errorFile))
            {
                return;
            }

            var writeUtc = File.GetLastWriteTimeUtc(_errorFile);
            if (writeUtc <= _lastErrorWriteUtc)
            {
                return;
            }

            var payload = ReadSharedTextFile(_errorFile);
            if (string.IsNullOrWhiteSpace(payload))
            {
                return;
            }

            _lastErrorWriteUtc = writeUtc;
            var message = LineProtocol.Parse(payload);
            PostToWeb(message);
        }
        catch (IOException)
        {
            // Retry on the next timer tick.
        }
    }

    private static string ReadSharedTextFile(string path)
    {
        using var stream = new FileStream(
            path,
            FileMode.Open,
            FileAccess.Read,
            FileShare.ReadWrite | FileShare.Delete);

        if (stream.Length <= 0 || stream.Length > LineProtocol.MaximumPayloadLength)
        {
            return string.Empty;
        }

        using var reader = new StreamReader(stream, new System.Text.UTF8Encoding(false), true);
        return reader.ReadToEnd();
    }

    private bool IsEngineProcessAlive()
    {
        if (_enginePid <= 0)
        {
            return false;
        }

        try
        {
            using var process = Process.GetProcessById(_enginePid);
            return !process.HasExited;
        }
        catch (ArgumentException)
        {
            return false;
        }
        catch (InvalidOperationException)
        {
            return false;
        }
    }

    private bool SendEngineCommand(
        string action,
        IReadOnlyDictionary<string, string?>? extraValues = null,
        bool reportFailure = true)
    {
        var values = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
        {
            ["action"] = action,
            ["uiPid"] = Environment.ProcessId.ToString(),
            ["hwnd"] = Handle.ToInt64().ToString()
        };

        if (extraValues is not null)
        {
            foreach (var pair in extraValues)
            {
                if (!pair.Key.Equals("action", StringComparison.OrdinalIgnoreCase))
                {
                    values[pair.Key] = pair.Value;
                }
            }
        }

        try
        {
            Directory.CreateDirectory(_commandsDirectory);

            var id = $"{DateTime.UtcNow:yyyyMMddHHmmssfffffff}-{Guid.NewGuid():N}";
            var tempPath = Path.Combine(_commandsDirectory, id + ".tmp");
            var commandPath = Path.Combine(_commandsDirectory, id + ".cmd");
            var payload = LineProtocol.Serialize(values);

            File.WriteAllText(tempPath, payload, new System.Text.UTF8Encoding(false));
            File.Move(tempPath, commandPath);

            Log($"Queued file command action={action}; file={Path.GetFileName(commandPath)}.");
            return true;
        }
        catch (Exception exception) when (
            exception is IOException ||
            exception is UnauthorizedAccessException ||
            exception is InvalidDataException)
        {
            Log($"Failed to queue command action={action}: {exception.Message}");

            if (reportFailure)
            {
                PostToWeb(new Dictionary<string, string>
                {
                    ["type"] = "error",
                    ["message"] = "The command could not be delivered to the macro engine."
                });
            }

            return false;
        }
    }

    private void Log(string message)
    {
        try
        {
            var logPath = Path.Combine(_rootDirectory, "UMM.UI.connection.log");
            File.AppendAllText(
                logPath,
                $"{DateTime.Now:yyyy-MM-dd HH:mm:ss.fff} | {message}{Environment.NewLine}");
        }
        catch
        {
            // Diagnostics must never prevent the UI from starting.
        }
    }

    private void ScheduleWindowPlacementSave()
    {
        if (!_windowPlacementReady || _fittingWindowPlacement || _macroEditorWindowPlacement is not null || WindowState != FormWindowState.Normal)
        {
            return;
        }

        _windowPlacementTimer.Stop();
        _windowPlacementTimer.Start();
    }

    private void ResetWebZoom()
    {
        if (!IsDisposed && !Disposing && _webView.CoreWebView2 is not null &&
            Math.Abs(_webView.ZoomFactor - 1.0) > .0001)
            _webView.ZoomFactor = 1.0;
    }

    private bool _windowFitQueued;
    private void QueueWindowFit()
    {
        if (!_windowPlacementReady || _fittingWindowPlacement || _windowFitQueued ||
            IsDisposed || Disposing || !IsHandleCreated) return;
        _windowFitQueued = true;
        BeginInvoke((Action)(() =>
        {
            _windowFitQueued = false;
            if (IsDisposed || Disposing) return;
            var screen = Screen.FromControl(this);
            if (WindowState == FormWindowState.Minimized) return;
            if (_macroEditorFullscreen)
            {
                MinimumSize = WindowPlacementPolicy.MinimumSize(DeviceDpi, screen.WorkingArea);
                Bounds = screen.Bounds;
                return;
            }
            if (WindowState == FormWindowState.Maximized)
            {
                MinimumSize = WindowPlacementPolicy.MinimumSize(DeviceDpi, screen.WorkingArea);
                MaximizedBounds = screen.WorkingArea;
            }
            else
            {
                ApplyWindowPlacement(new WindowPlacement
                {
                    X = Left, Y = Top, Width = Width, Height = Height,
                    Dpi = DeviceDpi, ScreenName = screen.DeviceName
                });
            }
            SaveWindowPlacement();
            ResetWebZoom();
        }));
    }

    private void RestoreWindowPlacement()
    {
        WindowPlacement? saved = null;
        try
        {
            if (File.Exists(_windowPlacementPath))
                saved = JsonSerializer.Deserialize<WindowPlacement>(File.ReadAllText(_windowPlacementPath));
        }
        catch (Exception exception) when (exception is IOException ||
            exception is UnauthorizedAccessException || exception is JsonException)
        {
            Log($"Could not restore window placement: {exception.Message}");
        }
        ApplyWindowPlacement(saved, migratePreviousDefault: true);
    }

    private void ApplyWindowPlacement(WindowPlacement? saved, bool migratePreviousDefault = false)
    {
        var target = Screen.FromControl(this);
        if (saved is not null)
        {
            var named = Screen.AllScreens.FirstOrDefault(screen =>
                screen.DeviceName.Equals(saved.ScreenName, StringComparison.OrdinalIgnoreCase));
            // Use 64-bit edges so corrupted/extreme saved coordinates cannot
            // overflow Rectangle.Right and select an unrelated monitor.
            long Overlap(Screen screen)
            {
                var area = screen.WorkingArea;
                return Math.Max(0L, Math.Min((long)saved.X + Math.Max(saved.Width, 1), area.Right) - Math.Max((long)saved.X, area.Left)) *
                    Math.Max(0L, Math.Min((long)saved.Y + Math.Max(saved.Height, 1), area.Bottom) - Math.Max((long)saved.Y, area.Top));
            }
            var intersecting = Screen.AllScreens.OrderByDescending(Overlap).FirstOrDefault();
            target = named ?? (intersecting is not null && Overlap(intersecting) > 0
                ? intersecting : Screen.PrimaryScreen ?? target);
        }
        _fittingWindowPlacement = true;
        try
        {
            StartPosition = FormStartPosition.Manual;
            if (Screen.FromControl(this).DeviceName != target.DeviceName)
            {
                // Moving the real window gives DeviceDpi for the target monitor
                // without querying DPI from a context with different awareness.
                MinimumSize = Size.Empty;
                Location = target.WorkingArea.Location;
            }
            var resolved = WindowPlacementPolicy.Resolve(saved, DeviceDpi, target.WorkingArea, migratePreviousDefault);
            MinimumSize = WindowPlacementPolicy.MinimumSize(DeviceDpi, target.WorkingArea);
            Bounds = resolved.Bounds;
            MaximizedBounds = target.WorkingArea;
            if (resolved.Maximized) WindowState = FormWindowState.Maximized;
        }
        finally { _fittingWindowPlacement = false; }
    }

    private void SaveWindowPlacement()
    {
        if (!_windowPlacementReady)
        {
            return;
        }

        try
        {
            var savedBounds = _macroEditorWindowPlacement?.Bounds ?? (WindowState == FormWindowState.Normal ? Bounds : RestoreBounds);
            var placement = new WindowPlacement
            {
                X = savedBounds.Left,
                Y = savedBounds.Top,
                Width = savedBounds.Width,
                Height = savedBounds.Height,
                Dpi = _macroEditorWindowPlacement?.Dpi ?? DeviceDpi,
                ScreenName = Screen.FromRectangle(savedBounds).DeviceName,
                WindowSizeRevision = WindowPlacementPolicy.CurrentWindowSizeRevision,
                Maximized = (_macroEditorWindowPlacement?.State ??
                    (WindowState == FormWindowState.Minimized ? _windowStateBeforeMinimize : WindowState)) == FormWindowState.Maximized
            };

            var json = JsonSerializer.Serialize(
                placement,
                new JsonSerializerOptions { WriteIndented = true });

            var temporaryPath = _windowPlacementPath + ".tmp";
            File.WriteAllText(temporaryPath, json);
            File.Move(temporaryPath, _windowPlacementPath, overwrite: true);
        }
        catch (Exception exception) when (
            exception is IOException ||
            exception is UnauthorizedAccessException)
        {
            Log($"Could not save window placement: {exception.Message}");
        }
    }

    private void ActivateExistingInstance()
    {
        if (IsDisposed || Disposing)
        {
            return;
        }

        if (WindowState == FormWindowState.Minimized)
        {
            WindowState = _windowStateBeforeMinimize;
            if (_macroEditorFullscreen) Bounds = Screen.FromControl(this).Bounds;
        }

        Show();
        ShowInTaskbar = true;
        _interfacePromotionTopMost = true;
        TopMost = true;
        BringToFront();
        Activate();
        _ = SetForegroundWindow(Handle);
        Focus();
        NotifyInterfaceOpened();
    }

    private void NotifyInterfaceOpened()
    {
        if (_webReady && !IsDisposed && !Disposing)
        {
            PostObjectToWeb(new { type = "interfaceOpened" });
        }
    }

    private void HideInterfaceWindow()
    {
        if (IsDisposed || Disposing)
        {
            return;
        }

        _windowPlacementTimer.Stop();
        SaveWindowPlacement();
        _interfacePromotionTopMost = false;
        _transientTopMostRequested = false;
        TopMost = false;
        Hide();
    }

    private void ReleaseInterfacePromotion()
    {
        if (!_interfacePromotionTopMost)
        {
            return;
        }

        _interfacePromotionTopMost = false;
        if (!_transientTopMostRequested)
        {
            TopMost = false;
        }
    }

    private void OnFormClosing(object? sender, FormClosingEventArgs eventArgs)
    {
        if (eventArgs.CloseReason == CloseReason.UserClosing &&
            !_closingForUpdate &&
            !_allowProcessExit &&
            IsEngineProcessAlive())
        {
            eventArgs.Cancel = true;
            if (_webReady && Visible)
            {
                PostToWeb(new Dictionary<string, string>
                {
                    ["type"] = "windowCloseRequested"
                });
            }
            else
            {
                HideInterfaceWindow();
            }
            return;
        }

        _windowPlacementTimer.Stop();
        SaveWindowPlacement();
        _singleInstanceTimer.Stop();
        _bridgeTimer.Stop();
        _lifetimeCancellation.Cancel();

        if (!_closingForUpdate)
        {
            SendEngineCommand("uiClosed", reportFailure: false);
        }

        _updateService.Dispose();
        _autoDialogue.Dispose();
        _dialogueSetup?.Dispose();
        _autoLoot.Dispose();
        _lootPreview?.Dispose();
        _fpsMonitorService.Dispose();
        _fpsUnlockService.Dispose();
        _keyboardRecordingService.SnapshotChanged -= OnMacroRecordingSnapshotChanged;
        _keyboardRecordingService.Dispose();

        var taskbarIcon = _taskbarIcon;
        _taskbarIcon = null;
        Icon = null;
        taskbarIcon?.Dispose();
    }

    private void UpdateTaskbarIconFromState(IReadOnlyDictionary<string, string> state)
    {
        if (state.TryGetValue("character", out var character))
        {
            UpdateTaskbarIcon(character);
        }
    }

    private void UpdateTaskbarIcon(string character)
    {
        var iconPath = ResolveTaskbarIconPath(character);
        var fingerprint = $"{character}\n{iconPath}";
        if (fingerprint.Equals(_taskbarIconFingerprint, StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        try
        {
            Icon? nextIcon = null;
            if (!string.IsNullOrEmpty(iconPath))
            {
                using var sourceIcon = new Icon(iconPath);
                nextIcon = (Icon)sourceIcon.Clone();
            }
            else
            {
                nextIcon = System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }

            if (nextIcon is null)
            {
                return;
            }

            var previousIcon = _taskbarIcon;
            _taskbarIcon = nextIcon;
            Icon = nextIcon;
            ShowIcon = true;
            _taskbarIconFingerprint = fingerprint;
            previousIcon?.Dispose();

            Log(string.IsNullOrWhiteSpace(character)
                ? "Taskbar icon initialized."
                : $"Taskbar icon updated for character={character}.");
        }
        catch (Exception exception) when (
            exception is IOException or UnauthorizedAccessException or ArgumentException)
        {
            Log($"Could not update the taskbar icon: {exception.Message}");
        }
    }

    private string? ResolveTaskbarIconPath(string character)
    {
        try
        {
            if (!Directory.Exists(_iconsDirectory))
            {
                return null;
            }

            var availableIcons = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (var path in Directory.EnumerateFiles(_iconsDirectory, "*.ico", SearchOption.TopDirectoryOnly))
            {
                availableIcons.TryAdd(Path.GetFileNameWithoutExtension(path), path);
            }

            foreach (var candidate in GetCharacterIconNames(character))
            {
                if (availableIcons.TryGetValue(candidate, out var matchingPath))
                {
                    return matchingPath;
                }
            }

            foreach (var fallback in new[] { "default", "Skip" })
            {
                if (availableIcons.TryGetValue(fallback, out var fallbackPath))
                {
                    return fallbackPath;
                }
            }
        }
        catch (Exception exception) when (
            exception is IOException or UnauthorizedAccessException)
        {
            Log($"Could not inspect the taskbar icon folder: {exception.Message}");
        }

        return null;
    }

    private static IEnumerable<string> GetCharacterIconNames(string character)
    {
        character = character.Trim();
        if (character.Length == 0)
        {
            yield break;
        }

        yield return character;

        var compactName = character.Replace(" ", string.Empty, StringComparison.Ordinal);
        if (!compactName.Equals(character, StringComparison.Ordinal))
        {
            yield return compactName;
        }

        var slugName = ToAssetSlug(character);
        if (!slugName.Equals(character, StringComparison.Ordinal) &&
            !slugName.Equals(compactName, StringComparison.Ordinal))
        {
            yield return slugName;
        }
    }

    private static string ToAssetSlug(string value)
    {
        var slug = new System.Text.StringBuilder(value.Length);
        var replacingCharacters = false;

        foreach (var character in value)
        {
            var isAllowed = character is >= 'A' and <= 'Z' or >= 'a' and <= 'z' or >= '0' and <= '9' or '_' or '-';
            if (isAllowed)
            {
                slug.Append(character);
                replacingCharacters = false;
            }
            else if (!replacingCharacters)
            {
                slug.Append('_');
                replacingCharacters = true;
            }
        }

        var result = slug.ToString().Trim('_');
        return result.Length == 0 ? "macro" : result;
    }

    private async Task CheckForUpdatesAsync(bool manual)
    {
        if (_updateOperationInProgress)
        {
            if (manual)
            {
                PostUpdateStatus(
                    "busy",
                    "An update operation is already in progress.",
                    manual: true);
            }

            return;
        }

        _updateOperationInProgress = true;
        PostUpdateStatus(
            "checking",
            "Checking GitHub for the latest release…",
            manual);

        try
        {
            var currentVersion = GitHubUpdateService.NormalizeVersion(
                typeof(MainForm).Assembly.GetName().Version ?? new Version(0, 0, 0, 0));

            var result = await _updateService.CheckAsync(
                currentVersion,
                _lifetimeCancellation.Token);

            _availableUpdate = result.Status == UpdateAvailability.Available
                ? result
                : null;

            RecordAutomaticUpdateCheck();

            switch (result.Status)
            {
                case UpdateAvailability.NoRelease:
                    PostUpdateStatus(
                        "noRelease",
                        "No published GitHub release is available yet.",
                        manual,
                        result);
                    break;

                case UpdateAvailability.Current:
                    PostUpdateStatus(
                        "current",
                        $"You are using the latest version ({FormatVersion(result.CurrentVersion)}).",
                        manual,
                        result);
                    break;

                case UpdateAvailability.Available:
                    var canInstall = result.Asset is not null && CanSelfUpdate();
                    var message = result.Asset is null
                        ? $"{result.TagName} is available, but the release has no runtime ZIP asset."
                        : canInstall
                            ? $"{result.TagName} is available and ready to install."
                            : $"{result.TagName} is available. Install it from the Releases page because this is not a packaged runtime build.";

                    PostUpdateStatus(
                        "available",
                        message,
                        manual,
                        result,
                        canInstall);
                    break;
            }
        }
        catch (OperationCanceledException) when (_lifetimeCancellation.IsCancellationRequested)
        {
            // The application is closing.
        }
        catch (HttpRequestException exception)
        {
            PostUpdateStatus(
                "error",
                $"GitHub could not be reached: {exception.Message}",
                manual);
        }
        catch (Exception exception)
        {
            PostUpdateStatus(
                "error",
                $"The update check failed: {exception.Message}",
                manual);
        }
        finally
        {
            _updateOperationInProgress = false;
        }
    }

    private async Task InstallAvailableUpdateAsync()
    {
        if (_availableUpdate is null)
        {
            await CheckForUpdatesAsync(manual: true);
            if (_availableUpdate is null)
            {
                return;
            }
        }

        if (_updateOperationInProgress)
        {
            PostUpdateStatus(
                "busy",
                "An update operation is already in progress.",
                manual: true,
                _availableUpdate);
            return;
        }

        if (!_engineConnected)
        {
            PostUpdateStatus(
                "error",
                "The macro engine must be connected before installing an update.",
                manual: true,
                _availableUpdate);
            return;
        }

        if (_macroRunning)
        {
            PostUpdateStatus(
                "error",
                "Release the macro trigger before installing an update.",
                manual: true,
                _availableUpdate);
            return;
        }

        if (_availableUpdate.Asset is null)
        {
            PostUpdateStatus(
                "error",
                "This release does not contain an installable runtime ZIP.",
                manual: true,
                _availableUpdate);
            return;
        }

        if (!CanSelfUpdate())
        {
            PostUpdateStatus(
                "error",
                "Automatic installation is available only in a packaged runtime build. Open the release page to update this development copy.",
                manual: true,
                _availableUpdate);
            return;
        }

        var confirmation = MessageBox.Show(
            this,
            $"Install {_availableUpdate.TagName}?\n\n" +
            "Macro Manager will close, replace its application files, preserve settings and custom macros, then restart.",
            "Install update",
            MessageBoxButtons.YesNo,
            MessageBoxIcon.Information,
            MessageBoxDefaultButton.Button2);

        if (confirmation != DialogResult.Yes)
        {
            return;
        }

        _updateOperationInProgress = true;
        var progress = new Progress<int>(percentage =>
        {
            PostUpdateStatus(
                "downloading",
                $"Downloading {_availableUpdate.TagName}… {percentage}%",
                manual: true,
                _availableUpdate,
                canInstall: true,
                progress: percentage);
        });

        try
        {
            PostUpdateStatus(
                "downloading",
                $"Downloading {_availableUpdate.TagName}…",
                manual: true,
                _availableUpdate,
                canInstall: true,
                progress: 0);

            var prepared = await _updateService.DownloadAndPrepareAsync(
                _availableUpdate,
                _rootDirectory,
                progress,
                _lifetimeCancellation.Token);

            PostUpdateStatus(
                "installing",
                "The update is ready. Macro Manager is closing to install it…",
                manual: true,
                _availableUpdate,
                canInstall: false,
                progress: 100);

            _ = GitHubUpdateService.StartInstaller(
                prepared,
                _rootDirectory,
                _enginePid,
                Environment.ProcessId);

            _closingForUpdate = true;
            SendEngineCommand("exitEngine", reportFailure: false);
            Close();
        }
        catch (OperationCanceledException) when (_lifetimeCancellation.IsCancellationRequested)
        {
            // The application is closing.
        }
        catch (Exception exception)
        {
            PostUpdateStatus(
                "error",
                $"The update could not be installed: {exception.Message}",
                manual: true,
                _availableUpdate);
        }
        finally
        {
            _updateOperationInProgress = false;
        }
    }

    private void PostPreviousUpdateResult()
    {
        var result = GitHubUpdateService.ReadAndDeletePreviousResult();
        if (result is null)
        {
            return;
        }

        var status = result.Status.Equals("success", StringComparison.OrdinalIgnoreCase)
            ? "installed"
            : "error";
        var message = result.Status.Equals("success", StringComparison.OrdinalIgnoreCase)
            ? $"Updated successfully to {result.Version}."
            : $"The previous update failed: {result.Message}";

        PostUpdateStatus(
            status,
            message,
            manual: true,
            releaseUrl: GitHubUpdateService.ReleasesUrl);
    }

    private void PostUpdateStatus(
        string status,
        string message,
        bool manual,
        UpdateCheckResult? release = null,
        bool canInstall = false,
        int progress = -1,
        string? releaseUrl = null)
    {
        var currentVersion = GitHubUpdateService.NormalizeVersion(
            typeof(MainForm).Assembly.GetName().Version ?? new Version(0, 0, 0, 0));

        PostToWeb(new Dictionary<string, string>
        {
            ["type"] = "updateStatus",
            ["status"] = status,
            ["message"] = message,
            ["manual"] = manual ? "1" : "0",
            ["currentVersion"] = FormatVersion(currentVersion),
            ["latestVersion"] = release?.TagName ?? string.Empty,
            ["releaseName"] = release?.ReleaseName ?? string.Empty,
            ["releaseNotes"] = release?.ReleaseNotes ?? string.Empty,
            ["releaseUrl"] = releaseUrl ?? release?.ReleaseUrl ?? GitHubUpdateService.ReleasesUrl,
            ["assetName"] = release?.Asset?.Name ?? string.Empty,
            ["canInstall"] = canInstall ? "1" : "0",
            ["progress"] = progress >= 0 ? progress.ToString() : string.Empty
        });
    }

    private bool ShouldRunAutomaticUpdateCheck()
    {
        try
        {
            if (!File.Exists(_lastUpdateCheckPath))
            {
                return true;
            }

            var lastCheckUtc = File.GetLastWriteTimeUtc(_lastUpdateCheckPath);
            return DateTime.UtcNow - lastCheckUtc >= TimeSpan.FromHours(6);
        }
        catch
        {
            return true;
        }
    }

    private void RecordAutomaticUpdateCheck()
    {
        try
        {
            File.WriteAllText(
                _lastUpdateCheckPath,
                DateTime.UtcNow.ToString("O"),
                new System.Text.UTF8Encoding(false));
        }
        catch
        {
            // Failure to store the throttle timestamp must not block updates.
        }
    }

    private bool CanSelfUpdate()
    {
        var applicationDirectory = Path.GetFullPath(AppContext.BaseDirectory)
            .TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
        var rootDirectory = Path.GetFullPath(_rootDirectory)
            .TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);

        // A source-tree launch uses dist\UMM.UI.exe with --root pointing at the
        // project. Updating that mixed layout as if it were a runtime package
        // can replace source files and restart against the wrong macro root.
        if (!applicationDirectory.Equals(rootDirectory, StringComparison.OrdinalIgnoreCase))
        {
            return false;
        }

        return File.Exists(Path.Combine(rootDirectory, "UMM.UI.exe")) &&
               File.Exists(Path.Combine(rootDirectory, "GI Macro Manager.ahk")) &&
               Directory.Exists(Path.Combine(rootDirectory, "ui"));
    }

    private static string FormatVersion(Version version) =>
        $"v{version.Major}.{version.Minor}.{Math.Max(0, version.Build)}";

    private void PostGameDllState()
    {
        try
        {
            var profile = _gameDllSettings.Get();
            PostObjectToWeb(new {
                type = "gameDllState",
                available = true,
                enabled = profile.Enabled,
                paths = profile.Paths
            });
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException or JsonException or ArgumentException or InvalidDataException)
        {
            PostObjectToWeb(new { type = "gameDllState", available = false, enabled = false, paths = Array.Empty<string>() });
            PostObjectToWeb(new { type = "error", message = exception.Message });
        }
    }

    private void HandleGameDllCommand(JsonElement root, string action)
    {
        try
        {
            if (action == "browseGameDlls")
            {
                using var dialog = new OpenFileDialog {
                    Title = "Add game DLLs", Filter = "DLL files (*.dll)|*.dll",
                    CheckFileExists = true, Multiselect = true, RestoreDirectory = true
                };
                if (dialog.ShowDialog(this) == DialogResult.OK)
                    _gameDllSettings.Add(dialog.FileNames);
            }
            else if (action == "reorderGameDlls")
            {
                if (!root.TryGetProperty("paths", out var paths) || paths.ValueKind != JsonValueKind.Array ||
                    paths.EnumerateArray().Any(item => item.ValueKind != JsonValueKind.String))
                    throw new InvalidOperationException("The DLL order was rejected.");
                _gameDllSettings.Reorder(paths.EnumerateArray().Select(item => item.GetString()!).ToArray());
            }
            else if (action == "removeGameDll")
            {
                if (!root.TryGetProperty("path", out var path) || path.ValueKind != JsonValueKind.String)
                    throw new InvalidOperationException("Select a DLL to remove.");
                _gameDllSettings.Remove(path.GetString() ?? string.Empty);
            }
            else
            {
                if (!TryReadBooleanValue(root, out var enabled))
                    throw new InvalidOperationException("The DLL setting was rejected.");
                _gameDllSettings.SetEnabled(enabled);
            }
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException or JsonException or InvalidOperationException or ArgumentException or InvalidDataException)
        {
            PostObjectToWeb(new { type = "error", message = exception.Message });
        }
        PostGameDllState();
    }

    private void BrowseForExecutable()
    {
        using var dialog = new OpenFileDialog
        {
            Title = "Select the game executable",
            Filter = "Executable files (*.exe)|*.exe",
            CheckFileExists = true,
            Multiselect = false,
            RestoreDirectory = true
        };

        if (dialog.ShowDialog(this) == DialogResult.OK)
        {
            SendEngineCommand("setAutoLaunchPath", new Dictionary<string, string?>
            {
                ["value"] = dialog.FileName
            });
        }
    }

    private void HandleSetFpsUnlockEnabled(JsonElement root)
    {
        if (!TryReadBooleanValue(root, out var enabled))
        {
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "The FPS unlocker setting was rejected."
            });
            return;
        }

        if (!_fpsUnlockService.SetEnabled(enabled) && enabled)
        {
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "The native FPS component is missing. Build or install the complete Windows release."
            });
        }

        PostFpsStateIfChanged(force: true);
    }

    private void HandleSetFpsTarget(JsonElement root)
    {
        if (!HasOnlyActionAndValue(root) ||
            !root.TryGetProperty("value", out var valueElement) ||
            valueElement.ValueKind != JsonValueKind.Number ||
            !valueElement.TryGetInt32(out var target) ||
            target is < 10 or > 420)
        {
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "Target FPS must be a whole number from 10 to 420."
            });
            return;
        }

        _fpsUnlockService.SetTarget(target);
        PostFpsStateIfChanged(force: true);
    }

    private void HandleSetFpsOverlayEnabled(JsonElement root)
    {
        if (!TryReadBooleanValue(root, out var enabled))
        {
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "The Show FPS setting was rejected."
            });
            return;
        }

        if (!_fpsMonitorService.SetEnabled(enabled) && enabled)
        {
            _fpsUnlockService.SetShowFps(false);
            PostToWeb(new Dictionary<string, string>
            {
                ["type"] = "error",
                ["message"] = "PresentMon is missing. Build or install the complete Windows release."
            });
        }
        else
        {
            _fpsUnlockService.SetShowFps(enabled);
        }

        PostFpsStateIfChanged(force: true);
    }

    private static bool TryReadBooleanValue(JsonElement root, out bool value)
    {
        value = false;
        if (!HasOnlyActionAndValue(root) ||
            !root.TryGetProperty("value", out var valueElement))
        {
            return false;
        }

        if (valueElement.ValueKind == JsonValueKind.True)
        {
            value = true;
            return true;
        }

        if (valueElement.ValueKind == JsonValueKind.False)
        {
            return true;
        }

        return false;
    }

    private static bool HasOnlyActionAndValue(JsonElement root)
    {
        var actionCount = 0;
        var valueCount = 0;
        foreach (var property in root.EnumerateObject())
        {
            if (property.NameEquals("action") && ++actionCount == 1)
            {
                continue;
            }

            if (property.NameEquals("value") && ++valueCount == 1)
            {
                continue;
            }

            return false;
        }

        return actionCount == 1 && valueCount == 1;
    }

    private void PostFpsStateIfChanged(bool force = false)
    {
        var snapshot = _fpsUnlockService.GetSnapshot();
        var monitorSnapshot = _fpsMonitorService.GetSnapshot();
        var fingerprint = string.Join(
            "\u001f",
            snapshot.Enabled,
            snapshot.Target,
            snapshot.Status,
            snapshot.Message,
            snapshot.Available,
            monitorSnapshot.Enabled,
            monitorSnapshot.Available,
            monitorSnapshot.Status,
            monitorSnapshot.Message,
            monitorSnapshot.CurrentFps);

        if (!force && fingerprint.Equals(_lastFpsFingerprint, StringComparison.Ordinal))
        {
            return;
        }

        _lastFpsFingerprint = fingerprint;
        PostToWeb(new Dictionary<string, string>
        {
            ["type"] = "fpsState",
            ["fpsEnabled"] = snapshot.Enabled ? "1" : "0",
            ["fpsTarget"] = snapshot.Target.ToString(),
            ["fpsStatus"] = snapshot.Status,
            ["fpsMessage"] = snapshot.Message,
            ["fpsAvailable"] = snapshot.Available ? "1" : "0",
            ["fpsShowEnabled"] = monitorSnapshot.Enabled ? "1" : "0",
            ["fpsMonitorAvailable"] = monitorSnapshot.Available ? "1" : "0",
            ["fpsMonitorStatus"] = monitorSnapshot.Status,
            ["fpsMonitorMessage"] = monitorSnapshot.Message,
            ["fpsCurrent"] = monitorSnapshot.CurrentFps?.ToString() ?? string.Empty
        });
    }

    private static void OpenExternal(JsonElement root)
    {
        if (!root.TryGetProperty("url", out var urlElement) ||
            urlElement.ValueKind != JsonValueKind.String)
        {
            return;
        }

        var url = urlElement.GetString();
        if (string.IsNullOrWhiteSpace(url) ||
            !LineProtocol.TryNormalizeCommandValue(url, 2048, out var normalizedUrl) ||
            !normalizedUrl.Equals(url, StringComparison.Ordinal) ||
            !Uri.TryCreate(normalizedUrl, UriKind.Absolute, out var uri) ||
            !uri.Scheme.Equals(Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase) ||
            !string.IsNullOrEmpty(uri.UserInfo))
        {
            return;
        }

        try
        {
            Process.Start(new ProcessStartInfo(uri.AbsoluteUri) { UseShellExecute = true });
        }
        catch (Exception exception) when (
            exception is Win32Exception or InvalidOperationException)
        {
            // A missing/default browser must not terminate the UI host.
        }
    }


    private void BeginWindowDrag()
    {
        if (_macroEditorWindowPlacement is not null || (Control.MouseButtons & MouseButtons.Left) == 0) return;
        var dragStart = Cursor.Position;
        ReleaseCapture();
        _ = SendMessage(Handle, WmNcLButtonDown, (nint)HtCaption, 0);

        // Borderless WinForms windows do not snap consistently on every
        // Windows build. Complete the expected title-bar gesture explicitly
        // when the pointer is released at the top of a monitor.
        var dragEnd = Cursor.Position;
        var targetScreen = Screen.FromPoint(dragEnd);
        var movedUpward = dragEnd.Y <= dragStart.Y - 4;
        var dragDistance = Math.Abs(dragEnd.X - dragStart.X) + Math.Abs(dragEnd.Y - dragStart.Y);
        var reachedTopEdge = dragEnd.Y <= targetScreen.Bounds.Top + 8;
        if (WindowState != FormWindowState.Maximized &&
            movedUpward &&
            dragDistance >= SystemInformation.DragSize.Height &&
            reachedTopEdge)
        {
            MaximizedBounds = targetScreen.WorkingArea;
            WindowState = FormWindowState.Maximized;
            PostWindowState();
        }
    }

    [DllImport("user32.dll")]
    private static extern bool ReleaseCapture();

    [DllImport("user32.dll")]
    private static extern nint SendMessage(nint windowHandle, int message, nint wParam, nint lParam);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SetForegroundWindow(nint windowHandle);

}
