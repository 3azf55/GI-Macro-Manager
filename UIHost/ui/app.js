const bridge = window.chrome?.webview;

const communityLinks = {
  github: "https://github.com/3azf55/GI-Macro-Manager",
  discord: "https://discord.gg/cm3jkdkWAp"
};

const releasesUrl = "https://github.com/3azf55/GI-Macro-Manager/releases";

const UPDATE_REMINDER_STORAGE_KEY = "umm-update-reminder";
const UPDATE_REMINDER_DELAY_MS = 6 * 60 * 60 * 1000;

let buildInfo = {
  version: "—",
  buildDate: "—"
};

let updateState = {
  status: "idle",
  message: "",
  currentVersion: "",
  latestVersion: "",
  releaseName: "",
  releaseNotes: "",
  releaseUrl: releasesUrl,
  canInstall: false,
  progress: null
};

let lastAnnouncedUpdate = "";
const promptedUpdateVersions = new Set();

const translations = {
  dashboardTitle: "Dashboard",
  soundFeedback: "SOUND FEEDBACK",
  quickControls: "Quick controls",
  charactersTitle: "Characters & Combos",
  charactersNav: "Characters",
  hotkeysTitle: "Hotkeys",
  hotkeyEditHint: "Click a shortcut to change it.",
  hotkeyInfo: "Gameplay keys and duplicate assignments are rejected.",
  hotkeyInfoEverywhere: "Hotkeys are active in every application. Gameplay keys and duplicate assignments are still rejected.",
  hotkeyScopeTitle: "Where hotkeys work",
  hotkeyScopeHelp: "In Game only mode, the game window must be in focus.",
  scopeEverywhere: "Everywhere",
  scopeGameOnly: "Game only",
  showTooltips: "Show tooltips",
  showTooltipsHelp: "Show shortcut notifications and hover hints.",
  resetDefaults: "Reset defaults",
  fpsTitle: "FPS",
  fpsLimiterTitle: "Frame-rate limiter",
  fpsRiskTooltip: "This feature modifies game memory and may carry compatibility or account risk.",
  fpsSafetyNotice: "FPS unlocker safety notice",
  enableFpsUnlocker: "Enable FPS unlocker",
  disableFpsUnlocker: "Disable FPS unlocker",
  target: "Target",
  targetFps: "Target FPS",
  fpsPresets: "FPS presets",
  fpsDisabled: "Disabled",
  fpsEnableHint: "Enable the limiter, then start the game.",
  showFps: "Show FPS",
  showFpsHelp: "Display the measured frame rate over the game window.",
  showFpsToggleHelp: "Enable Show FPS to display the measured frame rate.",
  currentMeasuredFps: "Current measured FPS",
  showMeasuredFps: "Show measured FPS over the game",
  hideMeasuredFps: "Hide measured FPS",
  fpsWaitingForGame: "Waiting for game",
  fpsUnavailable: "Unavailable for this game version",
  fpsUnlocker: "FPS unlocker",
  fpsComponentUnavailable: "The native FPS component is not available in this build.",
  presentMonUnavailable: "PresentMon is not available in this build.",
  startupTitle: "Startup",
  aboutTitle: "About",
  githubDescription: "Project source and releases",
  discordDescription: "Character macros and support",
  updatesTitle: "Updates",
  updatesIdle: "Check GitHub for new releases.",
  checkUpdates: "Check for updates",
  installUpdate: "Download & install",
  viewRelease: "View release",
  releaseNotes: "Release notes",
  versionLabel: "Version",
  builtLabel: "Built",
  captureHotkey: "CAPTURE HOTKEY",
  pressKey: "Press a key",
  hotkeyModalHelp: "Press a keyboard key or a mouse side button. Press Escape to cancel.",
  buildInformation: "Build information",
  openGithub: "Open GitHub project",
  openDiscord: "Open Discord community",
  enabled: "Enabled",
  muted: "Muted",
  selected: "SELECTED",
  noExecutable: "No executable selected",
  executableHelp: "Choose the game executable to launch.",
  webviewUnavailable: "WebView2 messaging is unavailable.",
  engineRejected: "The engine rejected the request.",
  releaseBeforeHotkeys: "Release the macro trigger before changing hotkeys.",
  changeHotkeyTitle: "Change {name} hotkey",
  changeHotkeyLabel: "{key}, change {name} hotkey",
  releaseBeforeReset: "Release the macro trigger before resetting hotkeys.",
  resetHotkeysTitle: "Reset hotkeys to their defaults",
  newKey: "New {name} key",
  unsupported: "Unsupported",
  addCommunityUrl: "Add the {name} URL in ui/app.js first.",
  copyright: "© {year} Macro Manager. All rights reserved.",

  applicationNavigation: "Application navigation",
  mainNavigation: "Main navigation",
  quickPreferences: "Quick preferences",
  windowControls: "Window controls",
  minimize: "Minimize",
  maximize: "Maximize",
  restore: "Restore",
  closeInterface: "Close interface",
  closeEditor: "Close editor",
  language: "Language",
  interfaceLanguage: "Interface language",
  languageButtonLabel: "Interface language: {language}",
  languageChanged: "Language changed to {language}.",
  languageDefault: "Default",
  languageButtonLabelDefault: "Interface language: {language} (Default)",
  languageFollowsDevice: "Interface language follows your device ({language}).",
  characterNameMavuika: "Mavuika",
  characterNameSkirk: "Skirk",
  characterNameAnastasya: "Anastasya",
  characterNameArlecchino: "Arlecchino",
  characterNameHuTao: "Hu Tao",
  characterNameNefer: "Nefer",
  characterNameClorinde: "Clorinde",
  characterNameXiao: "Xiao",
  characterNameKlee: "Klee",
  startGame: "Start game",
  currentSelection: "Current selection",
  triggerLabel: "Trigger",
  noCharacter: "No character",
  noMacroSelected: "No macro selected",
  hotkeyNameAutoLoot: "Auto Loot",
  hotkeyNameRecorder: "Recorder",
  hotkeyNameAutoDialogue: "Auto Dialogue",
  hotkeyNameCharacter: "Character",
  hotkeyNameCombo: "Combo",
  hotkeyNameInterface: "Interface",
  hotkeyNameTrigger: "Trigger",
  hotkeyDescriptionTrigger: "Run the selected action",
  hotkeyDescriptionRecorder: "Start or stop recording in the editor",
  hotkeyDescriptionAutoDialogue: "Toggle dialogue skipping",
  hotkeyDescriptionCharacter: "Cycle through characters",
  hotkeyDescriptionCombo: "Cycle through character combos",
  hotkeyDescriptionAutoLoot: "Toggle automatic pickup",
  hotkeyDescriptionInterface: "Show Macro Manager over the game",
  off: "Off",
  on: "On",
  paused: "Paused",
  waiting: "Waiting",
  checking: "Checking",
  detected: "Detected",
  active: "Active",
  inputError: "Input error",
  calibrationRequired: "Calibration required",
  calibrated: "Calibrated",
  calibrate: "Calibrate",
  enableDisableAutomation: "Enable or disable automation",
  saveCalibrationToUnlock: "Save a calibration to unlock",
  startSelectedGame: "Start the selected game",
  soundFeedbackEnabled: "Sound feedback enabled",
  soundFeedbackMuted: "Sound feedback muted",
  muteSoundFeedback: "Mute sound feedback",
  enableSoundFeedback: "Enable sound feedback",
  switchToLightMode: "Switch to light mode",
  switchToDarkMode: "Switch to dark mode",
  previousCharacters: "Previous characters",
  showPreviousCharacters: "Show previous characters",
  nextCharacters: "Next characters",
  showNextCharacters: "Show next characters",
  macroActions: "Macro actions",
  manageMacros: "Manage macros",
  createMacro: "Create macro",
  editSelectedMacro: "Edit selected macro",
  importAhkMacro: "Import AHK macro",
  exportSelectedMacro: "Export selected macro",
  deleteSelectedMacro: "Delete selected macro",
  transferMacros: "Transfer macros",
  destructiveMacroActions: "Destructive macro actions",
  reorderHelp: "Press and hold, then drag to reorder.",
  comboTrigger: "TRIGGER {key}",
  selectMacroFirst: "Select a macro first.",
  releaseBeforeImport: "Release the trigger before importing a macro.",
  importForCharacter: "Import an AHK macro for {character}",
  releaseBeforeCreate: "Release the trigger before creating a macro.",
  createForCharacter: "Create a macro for {character}",
  editMacroLabel: "Edit {name}",
  exportMacroLabel: "Export {name}",
  deleteMacroLabel: "Delete {name}",
  releaseBeforeDelete: "Release the trigger before deleting this macro.",
  browseExecutable: "Browse executable",
  clear: "Clear",
  launchGameWithScript: "Launch game with script",
  launchGameHelp: "Start the selected game automatically when Macro Manager starts.",
  launchGameAutomatically: "Launch game automatically",
  autoShutdown: "Auto-shutdown if the game is closed",
  autoShutdownHelp: "Close Macro Manager when the game exits. Your PC stays on.",
  closeOnGameExit: "Close Macro Manager when the game exits",
  additionalDlls: "Additional DLLs",
  loadAdditionalDlls: "Load additional DLLs",
  loadAdditionalDllsWithGame: "Load additional DLLs with the game",
  dllHelp: "DLLs load from top to bottom. Drag to reorder for the next launch.",
  dllUnavailable: "DLL settings are unavailable.",
  addDlls: "Add DLLs",
  noDlls: "No DLLs added.",
  dragToReorder: "Drag to change load order",
  removeItem: "Remove {name}",
  updateAvailable: "UPDATE AVAILABLE",
  newVersionReady: "A new version is ready",
  updatePromptHelp: "Update Macro Manager now to get the latest improvements and fixes. The application will restart automatically.",
  newReleaseAvailable: "A new release is available. Open the release page to download the latest version.",
  availableVersion: "Available version",
  remindLater: "Remind me later",
  updateNow: "Update now",
  openRelease: "Open release",
  versionReady: "{version} is ready",
  versionAvailable: "{version} is available.",
  updateInstalled: "Update installed successfully.",
  updateFailed: "The update operation failed.",
  upToDate: "Macro Manager is up to date.",
  noRelease: "No published release is available.",
  releaseBeforeUpdate: "Release the macro trigger before installing the update.",
  checkingEllipsis: "Checking…",
  releaseTriggerFirst: "Release trigger first",
  cancel: "Cancel",
  editMacro: "Edit macro",
  editMacroDetails: "Edit macro details",
  sequence: "Sequence",
  macroActionSequence: "Macro action sequence",
  selectSequenceStep: "Select a sequence step",
  macroDetails: "Macro details",
  character: "Character",
  macroName: "Macro name",
  description: "Description",
  optional: "(Optional)",
  tags: "Tags",
  tagsPlaceholder: "Any tag; separate with commas",
  testing: "Testing",
  testingTooltip: "Mark this macro as experimental",
  chooseCustomHotkey: "Choose custom hotkey",
  clearCustomHotkey: "Clear custom hotkey",
  inputRecorder: "Input recorder",
  ready: "Ready",
  startRecording: "Start recording",
  stopRecording: "Stop recording",
  keepOnlyLast: "Keep only the last",
  seconds: "seconds",
  recordingWindowSeconds: "Recording window in seconds",
  countSelectedKeys: "Count selected keys only",
  all: "All",
  none: "None",
  actionSequence: "ACTION SEQUENCE",
  timeline: "Timeline",
  configuredTimeTitle: "Configured time from the first event to the last event",
  totalDuration: "Total duration",
  eventCount: "{count} events",
  eventCountOne: "{count} event",
  relativeEventDurations: "Relative event durations",
  timing: "Timing",
  configuredDurations: "Configured durations · click to select",
  noEventsYet: "No events yet",
  noEventsHelp: "Add an input, delay, or loop to begin.",
  addEvent: "Add event",
  input: "Input",
  delay: "Delay",
  loop: "Loop",
  note: "Note",
  raw: "Advanced",
  keyLeftMouse: "Left mouse",
  keyRightMouse: "Right mouse",
  keyMiddleMouse: "Middle mouse",
  keyWheelUp: "Wheel up",
  keyWheelDown: "Wheel down",
  keyShift: "Shift",
  keySpace: "Space",
  clearAll: "Clear all",
  clearSelected: "Clear selected",
  testChangesTitle: "Use the unsaved changes when you press the configured Trigger",
  testChanges: "Test changes",
  stopTest: "Stop test",
  saveMacro: "Save macro",
  saveChanges: "Save changes",
  saving: "Saving…",
  cannotSave: "This macro cannot be saved.",
  unsavedChanges: "UNSAVED CHANGES",
  discardChangesTitle: "Discard your changes?",
  discardChangesHelp: "This macro has changes that have not been saved. Leaving now will permanently discard them.",
  keepEditing: "Keep editing",
  discardChanges: "Discard changes",
  clearAllEventsTitle: "Clear all events?",
  clearAllEventsHelp: "Remove all timeline events from this draft? You can undo this action.",
  clearSelectedEventsTitle: "Clear selected events?",
  clearAllEvents: "Clear all events",
  removeEventsHelp: "Remove {scope} {count} timeline events from this draft? You can undo this action.",
  removeEventsHelpOne: "Remove {scope} {count} timeline event from this draft? You can undo this action.",
  copiedEvents: "Copied {count} selected events.",
  copiedEventsOne: "Copied {count} selected event.",
  selectOneEventToInsert: "Select one event to insert after it.",
  loopsNested: "Loops can be nested up to four levels.",
  maxEvents: "A macro can contain up to 5,000 events.",
  addEventBeforeTesting: "Add at least one event before testing.",
  stopRecordingBeforeSaving: "Stop recording before saving the macro.",
  macroNameRequired: "Macro name is required.",
  invalidMacroName: "Names cannot contain tabs, line breaks, =, or |.",
  addEventBeforeSaving: "Add at least one event before saving.",
  enterNewMacroName: "Enter a new macro name.",
  recordingLimitWarning: "The recording reached its safety limit; the oldest captured inputs were removed.",
  recordingStatus: "Recording · {seconds}s · {count} captured",
  stoppedStatus: "Stopped · {count} captured",
  readyStatus: "Ready · {hotkey}",
  customHotkey: "Custom hotkey",
  macroTriggerGameplayKey: "This gameplay key cannot be used as a macro trigger.",
  macroTriggerHotkeyConflict: "This key is already assigned on the Hotkeys page.",
  macroTriggerMacroConflict: "This key is already linked to another macro.",
  newNote: "New note",
  untitledNote: "Untitled note",
  clickToEditNote: "Click to edit note",
  editNoteLabel: "Edit note: {text}",
  noteInputLabel: "Note text; Enter to save, Escape to cancel",
  dragEvent: "Drag event {number}",
  duplicateEvent: "Duplicate event or selected group",
  duplicateEventShortcut: "Duplicate event or selected group (Ctrl+D)",
  deleteEvent: "Delete event",
  pressCardLabel: "Press {key}, {duration} milliseconds",
  dragPress: "Drag press",
  dragPressHelp: "Drag this entire press to reorder",
  hideOriginalPress: "Hide original press events",
  showOriginalPress: "Show original press events",
  collapsePress: "Collapse press",
  expandPress: "Expand press",
  duplicatePress: "Duplicate entire press",
  deletePress: "Delete entire press",
  pressSummary: "Press {key} ({duration}ms)",
  pressSummaryLong: "Press {key}, {duration} milliseconds",
  normalAttack: "Normal",
  chargedAttack: "Charged",
  attackSummary: "{type} attack · {duration} ms",
  attackSummaryPending: "{type} attack · {duration} ms · no release event",
  repeatTimes: "Repeat {count} times",
  untilTriggerReleased: "Until trigger released",
  untilRelease: "Until release",
  advancedStepUnknown: "Advanced step: input sequence is unknown",
  dashInput: "Dash · {key}",
  inputKey: "Input · {key}",
  normalAttacks: "{count} normal attacks",
  addInputsToSeeSequence: "Add inputs to see the sequence.",
  knownTimeVariable: "Known time · ∞ loops / ? advanced timing",
  exactTimeTitle: "Exact configured time from the first event to the last: {duration} ms.",
  advancedHiddenTimingKnown: "Advanced preserved steps may contain hidden timing. Known minimum: {duration} ms.",
  advancedHiddenTimingVariable: "Advanced preserved steps may contain hidden timing, so the total duration is variable.",
  untilReleaseTitle: "This sequence contains a loop that continues until the trigger is released.",
  preservedAdvancedAction: "Preserved advanced action",
  holdDown: "Hold down",
  times: "Times",
  loopEmpty: "Add at least one event to this loop.",
  macroDetailsToggleShow: "Show macro details",
  macroDetailsToggleHide: "Hide macro details",
  importConflictEyebrow: "IMPORT CONFLICT",
  macroExists: "Macro already exists",
  macroExistsHelp: "A macro with the same name, description, and tags already exists.",
  existingMacro: "Existing macro",
  characterLabel: "Character:",
  newName: "New name",
  builtInProtected: "Built-in macros are protected. Enter a different name or cancel.",
  changeName: "Change name",
  replace: "Replace",
  importDroppedUnsupported: "Drop between 1 and 20 .ahk combo files. Other file types are not supported.",
  importDroppedNoWebView: "File dropping requires a newer WebView2 Runtime. Use the Import button for now.",
  importDroppedFailed: "The dropped files could not be sent. Try the Import button.",
  importFiles: "Importing {count} files for {character}…",
  importFilesOne: "Importing {count} file for {character}…",
  stopBeforeImport: "Stop the macro or recording before importing files.",
  closeEditorFirst: "Close the editor or finish the current import choice first.",
  selectCharacterFirst: "Select a character first.",
  releaseBeforeImportMacro: "Release the trigger before importing a macro.",
  releaseBeforeCreateMacro: "Release the trigger before creating a macro.",
  macroEditorInvalid: "The macro editor received an invalid document.",
  macroSaved: "Macro saved.",
  macroCreated: "Macro created.",
  macroSaveRefresh: "The file was saved. Restart Macro Manager to refresh the library.",
  macroSaveFailed: "The macro could not be saved.",
  macroCatalogFailed: "The macro catalog could not be read.",
  done: "Done",
  dropHint: "Drop .ahk files onto the combo panel in Characters.",
  deleteMacroEyebrow: "DELETE MACRO",
  deleteMacroTitle: "Delete macro?",
  deleteMacroHelp: "Remove {name} from {character}?",
  deleteMacroWarning: "Its macro folder and registry entry will be permanently deleted. If this is the final macro, the character card will remain available.",
  delete: "Delete",
  testingBadge: "Test",
  remove: "Remove",
  selectTimelineEvents: "; select timeline events",
  variable: "Variable",
  scrollAction: "Scroll",
  tapAction: "Tap",
  releaseAction: "Release",
  pressSummaryPlain: "Press {key}",
  timingIndefinite: "∞ until release",
  timingVariableKnown: "? variable; known {duration} ms",
  dragToReorderEvent: "Drag to reorder",
  expandLoop: "Expand loop",
  foldLoop: "Fold loop",
  delayHelp: "Wait before the next action",
  duration: "Duration",
  milliseconds: "milliseconds",
  loopHelp: "Repeat a group of events",
  mode: "Mode",
  repeatCount: "Repeat count",
  advancedStep: "Advanced step",
  advancedStepHelp: "Preserved from the original macro",
  advancedStepNote: "Its internal AHK stays unchanged and hidden.",
  inputHelp: "Keyboard or mouse action",
  control: "Control",
  action: "Action",
  hold: "Hold",
  msUnit: "ms",
  selectedEventsScope: "the selected",
  allEventsScope: "all",
  hostFpsEnable: "Enable the limiter, then start the game.",
  hostFpsNativeMissing: "The native FPS component is missing from this build.",
  hostFpsStartGame: "Start the game to apply the selected frame-rate target.",
  hostFpsLimited: "The game is limited to {target} FPS.",
  hostFpsProcessError: "The FPS service encountered a Windows process or IPC error.",
  hostFpsSharedMemory: "Shared memory for the FPS component could not be created.",
  hostFpsPattern: "The FPS pattern is incompatible with this game version.",
  hostFpsNoResponse: "The FPS component did not respond. Restart the game and try again.",
  hostFpsConnecting: "Connecting the FPS component to the game…",
  hostFpsWaitingWindow: "Waiting for the game window to become ready…",
  hostFpsBlocked: "Windows blocked the FPS component from connecting to the game.",
  hostMonitorEnable: "Enable Show FPS to display the measured frame rate.",
  hostPresentMonMissing: "PresentMon is missing from this build.",
  hostMonitorStartGame: "Start the game to measure displayed FPS.",
  hostMonitorMeasuring: "Measuring displayed FPS from the game.",
  hostMonitorWaiting: "Waiting for displayed frame data from the game…",
  hostMonitorCollectorFailed: "PresentMon could not start. Run Macro Manager as Administrator.",
  hostMonitorCollectorFailedReason: "PresentMon could not start: {reason}",
  hostUpdateBusy: "An update operation is already in progress.",
  hostUpdateChecking: "Checking GitHub for the latest release…",
  hostUpdateNoRelease: "No published GitHub release is available yet.",
  hostUpdateCurrent: "You are using the latest version ({version}).",
  hostUpdateAvailableReady: "{version} is available and ready to install.",
  hostUpdateAvailableNoAsset: "{version} is available, but the release has no runtime ZIP asset.",
  hostUpdateAvailableManual: "{version} is available. Install it from the Releases page because this is not a packaged runtime build.",
  hostUpdateEngineRequired: "The macro engine must be connected before installing an update.",
  hostUpdateReleaseTrigger: "Release the macro trigger before installing an update.",
  hostUpdateNoZip: "This release does not contain an installable runtime ZIP.",
  hostUpdatePackagedOnly: "Automatic installation is available only in a packaged runtime build. Open the release page to update this development copy.",
  hostUpdateDownloading: "Downloading {version}…",
  hostUpdateDownloadingProgress: "Downloading {version}… {progress}%",
  hostUpdateInstalling: "The update is ready. Macro Manager is closing to install it…",
  hostUpdateInstalledTo: "Updated successfully to {version}.",
  hostUpdatePreviousFailed: "The previous update failed: {reason}",
  hostUpdateGithubUnreachable: "GitHub could not be reached: {reason}",
  hostUpdateCheckFailed: "The update check failed: {reason}",
  hostUpdateInstallFailed: "The update could not be installed: {reason}",
  hostMacroSavedNamed: "Saved {name}.",
  hostMacroCreatedNamed: "Created {name}."
};

const jaTranslations = {
  dashboardTitle: "ダッシュボード",
  soundFeedback: "サウンドフィードバック",
  quickControls: "クイック操作",
  charactersTitle: "キャラクターとコンボ",
  charactersNav: "キャラクター",
  hotkeysTitle: "ホットキー",
  hotkeyEditHint: "ショートカットをクリックすると変更できます。",
  hotkeyInfo: "ゲーム操作キーおよび重複する割り当ては使用できません。",
  hotkeyInfoEverywhere: "ホットキーはすべてのアプリで有効です。ゲーム操作キーおよび重複する割り当ては引き続き使用できません。",
  hotkeyScopeTitle: "ホットキーの動作範囲",
  hotkeyScopeHelp: "「ゲーム内のみ」では、ゲームウィンドウがアクティブである必要があります。",
  scopeEverywhere: "常時",
  scopeGameOnly: "ゲーム内のみ",
  showTooltips: "ツールチップを表示",
  showTooltipsHelp: "ショートカット通知とホバーヒントを表示します。",
  resetDefaults: "既定値に戻す",
  fpsTitle: "FPS",
  fpsLimiterTitle: "フレームレート制限",
  fpsRiskTooltip: "この機能はゲームのメモリを変更するため、互換性やアカウントに関するリスクが伴う可能性があります。",
  fpsSafetyNotice: "FPS 上限解除の安全性に関する注意",
  enableFpsUnlocker: "FPS 上限解除を有効にする",
  disableFpsUnlocker: "FPS 上限解除を無効にする",
  target: "目標",
  targetFps: "目標 FPS",
  fpsPresets: "FPS プリセット",
  fpsDisabled: "無効",
  fpsEnableHint: "制限を有効にしてからゲームを起動してください。",
  showFps: "FPS を表示",
  showFpsHelp: "ゲームウィンドウ上に計測したフレームレートを表示します。",
  showFpsToggleHelp: "「FPS を表示」を有効にすると、計測したフレームレートを表示します。",
  currentMeasuredFps: "現在の計測 FPS",
  showMeasuredFps: "ゲーム上に計測した FPS を表示",
  hideMeasuredFps: "計測した FPS を隠す",
  fpsWaitingForGame: "ゲームの起動待ち",
  fpsUnavailable: "このゲームバージョンでは利用できません",
  fpsUnlocker: "FPS 上限解除",
  fpsComponentUnavailable: "このビルドではネイティブ FPS コンポーネントを利用できません。",
  presentMonUnavailable: "このビルドでは PresentMon を利用できません。",
  startupTitle: "スタートアップ",
  aboutTitle: "情報",
  githubDescription: "プロジェクトのソースとリリース",
  discordDescription: "キャラクター別マクロとサポート",
  updatesTitle: "アップデート",
  updatesIdle: "GitHub で新しいリリースを確認します。",
  checkUpdates: "アップデートを確認",
  installUpdate: "ダウンロードしてインストール",
  viewRelease: "リリースを表示",
  releaseNotes: "リリースノート",
  versionLabel: "バージョン",
  builtLabel: "ビルド",
  captureHotkey: "ホットキーを取得",
  pressKey: "キーを押してください",
  hotkeyModalHelp: "キーボードのキーまたはマウスのサイドボタンを押してください。Esc でキャンセルします。",
  buildInformation: "ビルド情報",
  openGithub: "GitHub プロジェクトを開く",
  openDiscord: "Discord コミュニティを開く",
  enabled: "有効",
  muted: "ミュート",
  selected: "選択中",
  noExecutable: "実行ファイル未選択",
  executableHelp: "起動するゲームの実行ファイルを選択してください。",
  webviewUnavailable: "WebView2 のメッセージングを利用できません。",
  engineRejected: "エンジンがリクエストを拒否しました。",
  releaseBeforeHotkeys: "ホットキーを変更する前に、マクロのトリガーを離してください。",
  changeHotkeyTitle: "{name}のホットキーを変更",
  changeHotkeyLabel: "{key}、{name}のホットキーを変更",
  releaseBeforeReset: "ホットキーをリセットする前に、マクロのトリガーを離してください。",
  resetHotkeysTitle: "ホットキーを既定値に戻す",
  newKey: "{name}の新しいキー",
  unsupported: "非対応",
  addCommunityUrl: "先に ui/app.js に {name} の URL を追加してください。",
  copyright: "© {year} Macro Manager. 無断転載を禁じます。",
  testingBadge: "テスト",
  remove: "削除",
  selectTimelineEvents: "、タイムラインのイベントを選択",
  variable: "変動",
  scrollAction: "スクロール",
  tapAction: "タップ",
  releaseAction: "離す",
  pressSummaryPlain: "{key} を押す",
  timingIndefinite: "∞ 離すまで",
  timingVariableKnown: "? 変動; 既知 {duration} ms",
  dragToReorderEvent: "ドラッグして並べ替え",
  expandLoop: "ループを展開",
  foldLoop: "ループを折りたたむ",
  delayHelp: "次の操作まで待機",
  duration: "時間",
  milliseconds: "ミリ秒",
  loopHelp: "イベントのグループを繰り返す",
  mode: "モード",
  repeatCount: "回数を指定",
  advancedStep: "詳細ステップ",
  advancedStepHelp: "元のマクロから保持",
  advancedStepNote: "内部の AHK は変更されず、非表示のままです。",
  inputHelp: "キーボードまたはマウスの操作",
  control: "キー",
  action: "操作",
  hold: "長押し時間",
  msUnit: "ms",
  selectedEventsScope: "選択した",
  allEventsScope: "全",
  hostFpsEnable: "制限を有効にしてからゲームを起動してください。",
  hostFpsNativeMissing: "このビルドにはネイティブ FPS コンポーネントが含まれていません。",
  hostFpsStartGame: "選択したフレームレートを適用するにはゲームを起動してください。",
  hostFpsLimited: "ゲームは {target} FPS に制限されています。",
  hostFpsProcessError: "FPS サービスで Windows プロセスまたは IPC エラーが発生しました。",
  hostFpsSharedMemory: "FPS コンポーネント用の共有メモリを作成できませんでした。",
  hostFpsPattern: "FPS パターンがこのゲームバージョンと互換性がありません。",
  hostFpsNoResponse: "FPS コンポーネントが応答しません。ゲームを再起動して、もう一度お試しください。",
  hostFpsConnecting: "FPS コンポーネントをゲームに接続しています…",
  hostFpsWaitingWindow: "ゲームウィンドウの準備ができるのを待機しています…",
  hostFpsBlocked: "Windows が FPS コンポーネントのゲームへの接続をブロックしました。",
  hostMonitorEnable: "計測したフレームレートを表示するには「FPS を表示」を有効にしてください。",
  hostPresentMonMissing: "このビルドには PresentMon が含まれていません。",
  hostMonitorStartGame: "表示中の FPS を計測するにはゲームを起動してください。",
  hostMonitorMeasuring: "ゲームの表示 FPS を計測しています。",
  hostMonitorWaiting: "ゲームから表示フレームデータが届くのを待機しています…",
  hostMonitorCollectorFailed: "PresentMon を起動できませんでした。Macro Manager を管理者として実行してください。",
  hostMonitorCollectorFailedReason: "PresentMon を起動できませんでした: {reason}",
  hostUpdateBusy: "アップデート操作は既に実行中です。",
  hostUpdateChecking: "GitHub で最新リリースを確認しています…",
  hostUpdateNoRelease: "公開されている GitHub リリースはまだありません。",
  hostUpdateCurrent: "最新バージョン（{version}）を使用しています。",
  hostUpdateAvailableReady: "{version} を利用でき、インストールの準備ができています。",
  hostUpdateAvailableNoAsset: "{version} が利用可能ですが、このリリースにはランタイム ZIP が含まれていません。",
  hostUpdateAvailableManual: "{version} が利用可能です。これはパッケージ版のランタイムビルドではないため、Releases ページからインストールしてください。",
  hostUpdateEngineRequired: "アップデートをインストールする前に、マクロエンジンを接続する必要があります。",
  hostUpdateReleaseTrigger: "アップデートをインストールする前に、マクロのトリガーを離してください。",
  hostUpdateNoZip: "このリリースにはインストール可能なランタイム ZIP が含まれていません。",
  hostUpdatePackagedOnly: "自動インストールはパッケージ版のランタイムビルドでのみ利用できます。この開発コピーを更新するにはリリースページを開いてください。",
  hostUpdateDownloading: "{version} をダウンロードしています…",
  hostUpdateDownloadingProgress: "{version} をダウンロードしています… {progress}%",
  hostUpdateInstalling: "アップデートの準備ができました。インストールのため Macro Manager を終了しています…",
  hostUpdateInstalledTo: "{version} に正常にアップデートしました。",
  hostUpdatePreviousFailed: "前回のアップデートに失敗しました: {reason}",
  hostUpdateGithubUnreachable: "GitHub に接続できませんでした: {reason}",
  hostUpdateCheckFailed: "アップデートの確認に失敗しました: {reason}",
  hostUpdateInstallFailed: "アップデートをインストールできませんでした: {reason}",
  hostMacroSavedNamed: "{name} を保存しました。",
  hostMacroCreatedNamed: "{name} を作成しました。",

  applicationNavigation: "アプリのナビゲーション",
  mainNavigation: "メインナビゲーション",
  quickPreferences: "クイック設定",
  windowControls: "ウィンドウ操作",
  minimize: "最小化",
  maximize: "最大化",
  restore: "元に戻す",
  closeInterface: "インターフェースを閉じる",
  closeEditor: "エディターを閉じる",
  language: "言語",
  interfaceLanguage: "表示言語",
  languageButtonLabel: "表示言語: {language}",
  languageChanged: "表示言語を{language}に変更しました。",
  languageDefault: "デフォルト",
  languageButtonLabelDefault: "表示言語: {language}（デフォルト）",
  languageFollowsDevice: "表示言語はデバイスの設定（{language}）に従います。",
  characterNameMavuika: "マーヴィカ",
  characterNameSkirk: "スカーク",
  characterNameAnastasya: "アナスターシャ",
  characterNameArlecchino: "アルレッキーノ",
  characterNameHuTao: "胡桃",
  characterNameNefer: "ネフェル",
  characterNameClorinde: "クロリンデ",
  characterNameXiao: "魈",
  characterNameKlee: "クレー",
  startGame: "ゲームを起動",
  currentSelection: "現在の選択",
  triggerLabel: "トリガー",
  noCharacter: "キャラクター未選択",
  noMacroSelected: "マクロ未選択",
  hotkeyNameAutoLoot: "自動回収",
  hotkeyNameRecorder: "レコーダー",
  hotkeyNameAutoDialogue: "自動会話",
  hotkeyNameCharacter: "キャラクター",
  hotkeyNameCombo: "コンボ",
  hotkeyNameInterface: "インターフェース",
  hotkeyNameTrigger: "トリガー",
  hotkeyDescriptionTrigger: "選択中のアクションを実行",
  hotkeyDescriptionRecorder: "エディターで録画を開始／停止",
  hotkeyDescriptionAutoDialogue: "会話スキップのオン／オフ",
  hotkeyDescriptionCharacter: "キャラクターを切り替え",
  hotkeyDescriptionCombo: "キャラクターのコンボを切り替え",
  hotkeyDescriptionAutoLoot: "自動アイテム回収のオン／オフ",
  hotkeyDescriptionInterface: "ゲーム上に Macro Manager を表示",
  off: "オフ",
  on: "オン",
  paused: "一時停止",
  waiting: "待機中",
  checking: "確認中",
  detected: "検出",
  active: "動作中",
  inputError: "入力エラー",
  calibrationRequired: "キャリブレーションが必要",
  calibrated: "キャリブレーション済み",
  calibrate: "キャリブレーション",
  enableDisableAutomation: "自動化のオン／オフ",
  saveCalibrationToUnlock: "キャリブレーションを保存すると利用できます",
  startSelectedGame: "選択したゲームを起動",
  soundFeedbackEnabled: "サウンドフィードバック有効",
  soundFeedbackMuted: "サウンドフィードバック ミュート",
  muteSoundFeedback: "サウンドフィードバックをミュート",
  enableSoundFeedback: "サウンドフィードバックを有効にする",
  switchToLightMode: "ライトモードに切り替え",
  switchToDarkMode: "ダークモードに切り替え",
  previousCharacters: "前のキャラクター",
  showPreviousCharacters: "前のキャラクターを表示",
  nextCharacters: "次のキャラクター",
  showNextCharacters: "次のキャラクターを表示",
  macroActions: "マクロ操作",
  manageMacros: "マクロの管理",
  createMacro: "マクロを作成",
  editSelectedMacro: "選択中のマクロを編集",
  importAhkMacro: "AHK マクロをインポート",
  exportSelectedMacro: "選択中のマクロをエクスポート",
  deleteSelectedMacro: "選択中のマクロを削除",
  transferMacros: "マクロの移行",
  destructiveMacroActions: "削除操作",
  reorderHelp: "長押ししてドラッグすると並べ替えられます。",
  comboTrigger: "トリガー {key}",
  selectMacroFirst: "先にマクロを選択してください。",
  releaseBeforeImport: "マクロをインポートする前に、トリガーを離してください。",
  importForCharacter: "{character}の AHK マクロをインポート",
  releaseBeforeCreate: "マクロを作成する前に、トリガーを離してください。",
  createForCharacter: "{character}のマクロを作成",
  editMacroLabel: "{name}を編集",
  exportMacroLabel: "{name}をエクスポート",
  deleteMacroLabel: "{name}を削除",
  releaseBeforeDelete: "このマクロを削除する前に、トリガーを離してください。",
  browseExecutable: "実行ファイルを選択",
  clear: "クリア",
  launchGameWithScript: "スクリプトと同時にゲームを起動",
  launchGameHelp: "Macro Manager の起動時に、選択したゲームを自動で起動します。",
  launchGameAutomatically: "ゲームを自動で起動",
  autoShutdown: "ゲーム終了時に自動終了",
  autoShutdownHelp: "ゲーム終了時に Macro Manager を閉じます。PC はシャットダウンしません。",
  closeOnGameExit: "ゲーム終了時に Macro Manager を閉じる",
  additionalDlls: "追加 DLL",
  loadAdditionalDlls: "追加 DLL を読み込む",
  loadAdditionalDllsWithGame: "ゲームと一緒に追加 DLL を読み込む",
  dllHelp: "DLL は上から順に読み込まれます。次回起動時に向けてドラッグで並べ替えられます。",
  dllUnavailable: "DLL 設定は利用できません。",
  addDlls: "DLL を追加",
  noDlls: "DLL が追加されていません。",
  dragToReorder: "ドラッグして読み込み順を変更",
  removeItem: "{name}を削除",
  updateAvailable: "アップデートあり",
  newVersionReady: "新しいバージョンが利用可能です",
  updatePromptHelp: "最新の改善と修正を適用するには、今すぐ Macro Manager をアップデートしてください。アプリは自動的に再起動します。",
  newReleaseAvailable: "新しいリリースがあります。リリースページを開いて最新バージョンをダウンロードしてください。",
  availableVersion: "利用可能なバージョン",
  remindLater: "後で通知",
  updateNow: "今すぐアップデート",
  openRelease: "リリースを開く",
  versionReady: "{version} の準備ができました",
  versionAvailable: "{version} が利用可能です。",
  updateInstalled: "アップデートをインストールしました。",
  updateFailed: "アップデートに失敗しました。",
  upToDate: "Macro Manager は最新です。",
  noRelease: "公開されているリリースがありません。",
  releaseBeforeUpdate: "アップデートをインストールする前に、マクロのトリガーを離してください。",
  checkingEllipsis: "確認中…",
  releaseTriggerFirst: "先にトリガーを離してください",
  cancel: "キャンセル",
  editMacro: "マクロを編集",
  editMacroDetails: "マクロ詳細を編集",
  sequence: "シーケンス",
  macroActionSequence: "マクロのアクションシーケンス",
  selectSequenceStep: "シーケンスのステップを選択",
  macroDetails: "マクロ詳細",
  character: "キャラクター",
  macroName: "マクロ名",
  description: "説明",
  optional: "（任意）",
  tags: "タグ",
  tagsPlaceholder: "カンマ区切り",
  testing: "テスト中",
  testingTooltip: "このマクロを試験的としてマーク",
  chooseCustomHotkey: "カスタムホットキーを選択",
  clearCustomHotkey: "カスタムホットキーをクリア",
  inputRecorder: "入力レコーダー",
  ready: "準備完了",
  startRecording: "録画を開始",
  stopRecording: "録画を停止",
  keepOnlyLast: "最後の",
  seconds: "秒のみ保持",
  recordingWindowSeconds: "録画範囲（秒）",
  countSelectedKeys: "選択したキーのみ記録",
  all: "すべて",
  none: "なし",
  actionSequence: "アクションシーケンス",
  timeline: "タイムライン",
  configuredTimeTitle: "最初のイベントから最後のイベントまでの設定時間",
  totalDuration: "合計時間",
  eventCount: "{count} 件のイベント",
  eventCountOne: "{count} 件のイベント",
  relativeEventDurations: "イベントごとの相対時間",
  timing: "タイミング",
  configuredDurations: "設定済みの時間 · クリックで選択",
  noEventsYet: "イベントはまだありません",
  noEventsHelp: "入力、待機、またはループを追加して開始します。",
  addEvent: "イベントを追加",
  input: "入力",
  delay: "待機",
  loop: "ループ",
  note: "メモ",
  raw: "詳細",
  keyLeftMouse: "左クリック",
  keyRightMouse: "右クリック",
  keyMiddleMouse: "中クリック",
  keyWheelUp: "ホイール上",
  keyWheelDown: "ホイール下",
  keyShift: "Shift",
  keySpace: "Space",
  clearAll: "すべてクリア",
  clearSelected: "選択をクリア",
  testChangesTitle: "設定したトリガーを押したときに未保存の変更を使用します",
  testChanges: "変更をテスト",
  stopTest: "テストを停止",
  saveMacro: "マクロを保存",
  saveChanges: "変更を保存",
  saving: "保存中…",
  cannotSave: "このマクロは保存できません。",
  unsavedChanges: "未保存の変更",
  discardChangesTitle: "変更を破棄しますか？",
  discardChangesHelp: "このマクロには保存されていない変更があります。今離れると完全に破棄されます。",
  keepEditing: "編集を続ける",
  discardChanges: "変更を破棄",
  clearAllEventsTitle: "すべてのイベントをクリアしますか？",
  clearAllEventsHelp: "この下書きからすべてのタイムラインイベントを削除しますか？この操作は元に戻せます。",
  clearSelectedEventsTitle: "選択したイベントをクリアしますか？",
  clearAllEvents: "すべてのイベントをクリア",
  removeEventsHelp: "この下書きから{scope}{count}件のタイムラインイベントを削除しますか？この操作は元に戻せます。",
  removeEventsHelpOne: "この下書きから{scope}{count}件のタイムラインイベントを削除しますか？この操作は元に戻せます。",
  copiedEvents: "選択した {count} 件のイベントをコピーしました。",
  copiedEventsOne: "選択した {count} 件のイベントをコピーしました。",
  selectOneEventToInsert: "挿入先として1つのイベントを選択してください。",
  loopsNested: "ループは最大4階層まで入れ子にできます。",
  maxEvents: "マクロには最大 5,000 件のイベントを含められます。",
  addEventBeforeTesting: "テストする前にイベントを1つ以上追加してください。",
  stopRecordingBeforeSaving: "マクロを保存する前に録画を停止してください。",
  macroNameRequired: "マクロ名は必須です。",
  invalidMacroName: "名前にタブ、改行、=、| は使用できません。",
  addEventBeforeSaving: "保存する前にイベントを1つ以上追加してください。",
  enterNewMacroName: "新しいマクロ名を入力してください。",
  recordingLimitWarning: "録画が安全上限に達したため、最も古い入力が削除されました。",
  recordingStatus: "録画中 · {seconds}秒 · {count} 件取得",
  stoppedStatus: "停止 · {count} 件取得",
  readyStatus: "準備完了 · {hotkey}",
  customHotkey: "カスタムホットキー",
  macroTriggerGameplayKey: "このゲーム操作キーはマクロのトリガーに使用できません。",
  macroTriggerHotkeyConflict: "このキーはホットキーページで既に割り当てられています。",
  macroTriggerMacroConflict: "このキーは既に別のマクロにリンクされています。",
  newNote: "新しいメモ",
  untitledNote: "無題のメモ",
  clickToEditNote: "クリックしてメモを編集",
  editNoteLabel: "メモを編集: {text}",
  noteInputLabel: "メモ本文（Enter で保存、Esc でキャンセル）",
  dragEvent: "イベント {number} をドラッグ",
  duplicateEvent: "イベントまたは選択グループを複製",
  duplicateEventShortcut: "イベントまたは選択グループを複製（Ctrl+D）",
  deleteEvent: "イベントを削除",
  pressCardLabel: "{key} を押す、{duration} ミリ秒",
  dragPress: "押下グループをドラッグ",
  dragPressHelp: "この押下グループ全体をドラッグして並べ替え",
  hideOriginalPress: "元の押下イベントを非表示",
  showOriginalPress: "元の押下イベントを表示",
  collapsePress: "押下グループを折りたたむ",
  expandPress: "押下グループを展開",
  duplicatePress: "押下グループ全体を複製",
  deletePress: "押下グループ全体を削除",
  pressSummary: "{key} を押す（{duration}ms）",
  pressSummaryLong: "{key} を押す、{duration} ミリ秒",
  normalAttack: "通常",
  chargedAttack: "重撃",
  attackSummary: "{type}攻撃 · {duration} ms",
  attackSummaryPending: "{type}攻撃 · {duration} ms · 離すイベントなし",
  repeatTimes: "{count}回繰り返す",
  untilTriggerReleased: "トリガーを離すまで",
  untilRelease: "離すまで",
  advancedStepUnknown: "詳細ステップ: 入力シーケンスは不明",
  dashInput: "ダッシュ · {key}",
  inputKey: "入力 · {key}",
  normalAttacks: "通常攻撃 {count} 回",
  addInputsToSeeSequence: "入力を追加するとシーケンスが表示されます。",
  knownTimeVariable: "既知の時間 · ∞ ループ / ? 詳細タイミング",
  exactTimeTitle: "最初のイベントから最後のイベントまでの正確な設定時間: {duration} ms。",
  advancedHiddenTimingKnown: "保持された詳細ステップには非表示のタイミングが含まれる場合があります。既知の最小値: {duration} ms。",
  advancedHiddenTimingVariable: "保持された詳細ステップには非表示のタイミングが含まれる場合があるため、合計時間は変動します。",
  untilReleaseTitle: "このシーケンスには、トリガーを離すまで続くループが含まれています。",
  preservedAdvancedAction: "保持された詳細アクション",
  holdDown: "長押し",
  times: "回数",
  loopEmpty: "このループに少なくとも1つのイベントを追加してください。",
  macroDetailsToggleShow: "マクロ詳細を表示",
  macroDetailsToggleHide: "マクロ詳細を非表示",
  importConflictEyebrow: "インポートの競合",
  macroExists: "マクロは既に存在します",
  macroExistsHelp: "同じ名前、説明、タグのマクロが既に存在します。",
  existingMacro: "既存のマクロ",
  characterLabel: "キャラクター:",
  newName: "新しい名前",
  builtInProtected: "組み込みマクロは保護されています。別の名前を入力するか、キャンセルしてください。",
  changeName: "名前を変更",
  replace: "置き換え",
  importDroppedUnsupported: "1～20 個の .ahk コンボファイルをドロップしてください。他のファイル形式は使用できません。",
  importDroppedNoWebView: "ファイルのドロップには新しい WebView2 ランタイムが必要です。今はインポートボタンを使用してください。",
  importDroppedFailed: "ドロップされたファイルを送信できませんでした。インポートボタンを使用してください。",
  importFiles: "{character}のファイルを {count} 件インポート中…",
  importFilesOne: "{character}のファイルを {count} 件インポート中…",
  stopBeforeImport: "ファイルをインポートする前に、マクロまたは録画を停止してください。",
  closeEditorFirst: "先にエディターを閉じるか、現在のインポート選択を完了してください。",
  selectCharacterFirst: "先にキャラクターを選択してください。",
  releaseBeforeImportMacro: "マクロをインポートする前に、トリガーを離してください。",
  releaseBeforeCreateMacro: "マクロを作成する前に、トリガーを離してください。",
  macroEditorInvalid: "マクロエディターが無効なドキュメントを受け取りました。",
  macroSaved: "マクロを保存しました。",
  macroCreated: "マクロを作成しました。",
  macroSaveRefresh: "ファイルを保存しました。ライブラリを更新するには Macro Manager を再起動してください。",
  macroSaveFailed: "マクロを保存できませんでした。",
  macroCatalogFailed: "マクロカタログを読み込めませんでした。",
  done: "完了",
  dropHint: "Characters のコンボパネルに .ahk ファイルをドロップしてください。",
  deleteMacroEyebrow: "マクロを削除",
  deleteMacroTitle: "マクロを削除しますか？",
  deleteMacroHelp: "{character} から {name} を削除しますか？",
  deleteMacroWarning: "マクロフォルダーとレジストリエントリは完全に削除されます。最後のマクロの場合、キャラクターカードは引き続き利用できます。",
  delete: "削除"
};

let currentLanguage = "en";
let languagePreference = "default";
const LANGUAGE_STORAGE_KEY = "umm-language";

function normalizeLanguage(value) {
  return value === "ja" ? "ja" : "en";
}

function normalizeLanguagePreference(value) {
  return value === "en" || value === "ja" ? value : "default";
}

function detectDeviceLanguage() {
  let locale = "";
  try {
    const detected = navigator.languages?.find(Boolean) || navigator.language || "en";
    locale = String(detected);
  } catch {
    locale = "en";
  }
  return /^ja(?:-|_|$)/i.test(locale) ? "ja" : "en";
}

function resolveLanguage(preference) {
  const normalized = normalizeLanguagePreference(preference);
  return normalized === "default" ? detectDeviceLanguage() : normalized;
}

function readStoredLanguage() {
  try {
    return normalizeLanguagePreference(localStorage.getItem(LANGUAGE_STORAGE_KEY));
  } catch {
    return "default";
  }
}

function t(key, variables = {}) {
  const dictionary = currentLanguage === "ja" ? jaTranslations : translations;
  let value = dictionary[key] ?? translations[key] ?? key;

  Object.entries(variables).forEach(([name, replacement]) => {
    value = value.replaceAll(`{${name}}`, replacement);
  });

  return value;
}

const characterNameKeys = {
  "Mavuika": "characterNameMavuika",
  "Skirk": "characterNameSkirk",
  "Anastasya": "characterNameAnastasya",
  "Arlecchino": "characterNameArlecchino",
  "Hu Tao": "characterNameHuTao",
  "Nefer": "characterNameNefer",
  "Clorinde": "characterNameClorinde",
  "Xiao": "characterNameXiao",
  "Klee": "characterNameKlee"
};

function characterDisplayName(name) {
  const key = characterNameKeys[name];
  return key ? t(key) : String(name ?? "");
}

const LANGUAGE_NAMES = { en: "English", ja: "日本語" };

function applyLanguage(language, { persist = false } = {}) {
  languagePreference = normalizeLanguagePreference(language);
  currentLanguage = resolveLanguage(languagePreference);
  document.documentElement.lang = currentLanguage;
  document.documentElement.dir = "ltr";
  if (persist) {
    try {
      if (languagePreference === "default") localStorage.removeItem(LANGUAGE_STORAGE_KEY);
      else localStorage.setItem(LANGUAGE_STORAGE_KEY, languagePreference);
    } catch {
      // Language persistence is a convenience; keep working without storage.
    }
  }
  applyStaticTranslations();
  updateLanguageMenu();
}

function updateLanguageMenu() {
  const button = $("#languageMenuButton");
  const languageName = LANGUAGE_NAMES[currentLanguage];
  if (button) {
    button.setAttribute("aria-label", languagePreference === "default"
      ? t("languageButtonLabelDefault", { language: languageName })
      : t("languageButtonLabel", { language: languageName }));
  }
  $$("#languageMenuPopover [data-language]").forEach(item => {
    item.setAttribute("aria-checked", String(item.dataset.language === languagePreference));
  });
}

// English status strings sent by the C# host. When the interface is in Japanese,
// map the known messages to their translated counterparts.
const hostMessageKeys = {
  "Enable the limiter, then start the game.": "hostFpsEnable",
  "The native FPS component is missing from this build.": "hostFpsNativeMissing",
  "Start the game to apply the selected frame-rate target.": "hostFpsStartGame",
  "The FPS service encountered a Windows process or IPC error.": "hostFpsProcessError",
  "Shared memory for the FPS component could not be created.": "hostFpsSharedMemory",
  "The FPS pattern is incompatible with this game version.": "hostFpsPattern",
  "The FPS component did not respond. Restart the game and try again.": "hostFpsNoResponse",
  "Connecting the FPS component to the game…": "hostFpsConnecting",
  "Waiting for the game window to become ready…": "hostFpsWaitingWindow",
  "Windows blocked the FPS component from connecting to the game.": "hostFpsBlocked",
  "Enable Show FPS to display the measured frame rate.": "hostMonitorEnable",
  "PresentMon is missing from this build.": "hostPresentMonMissing",
  "Start the game to measure displayed FPS.": "hostMonitorStartGame",
  "Measuring displayed FPS from the game.": "hostMonitorMeasuring",
  "Waiting for displayed frame data from the game…": "hostMonitorWaiting",
  "PresentMon could not start. Run Macro Manager as Administrator.": "hostMonitorCollectorFailed",
  "An update operation is already in progress.": "hostUpdateBusy",
  "Checking GitHub for the latest release…": "hostUpdateChecking",
  "No published GitHub release is available yet.": "hostUpdateNoRelease",
  "The macro engine must be connected before installing an update.": "hostUpdateEngineRequired",
  "Release the macro trigger before installing an update.": "hostUpdateReleaseTrigger",
  "This release does not contain an installable runtime ZIP.": "hostUpdateNoZip",
  "Automatic installation is available only in a packaged runtime build. Open the release page to update this development copy.": "hostUpdatePackagedOnly",
  "The update is ready. Macro Manager is closing to install it…": "hostUpdateInstalling"
};

function localizeHostMessage(message) {
  const text = String(message ?? "");
  if (currentLanguage !== "ja" || !text) return text;
  if (hostMessageKeys[text]) return t(hostMessageKeys[text]);

  let match = text.match(/^Saved (.+)\.$/);
  if (match) return t("hostMacroSavedNamed", { name: match[1] });
  match = text.match(/^Created (.+)\.$/);
  if (match) return t("hostMacroCreatedNamed", { name: match[1] });
  match = text.match(/^The game is limited to (\d+) FPS\.$/);
  if (match) return t("hostFpsLimited", { target: match[1] });
  match = text.match(/^You are using the latest version \((.+)\)\.$/);
  if (match) return t("hostUpdateCurrent", { version: match[1] });
  match = text.match(/^(\S+) is available and ready to install\.$/);
  if (match) return t("hostUpdateAvailableReady", { version: match[1] });
  match = text.match(/^(\S+) is available, but the release has no runtime ZIP asset\.$/);
  if (match) return t("hostUpdateAvailableNoAsset", { version: match[1] });
  match = text.match(/^(\S+) is available\. Install it from the Releases page because this is not a packaged runtime build\.$/);
  if (match) return t("hostUpdateAvailableManual", { version: match[1] });
  match = text.match(/^Downloading (\S+)… (\d+)%$/);
  if (match) return t("hostUpdateDownloadingProgress", { version: match[1], progress: match[2] });
  match = text.match(/^Downloading (\S+)…$/);
  if (match) return t("hostUpdateDownloading", { version: match[1] });
  match = text.match(/^Updated successfully to (.+)\.$/);
  if (match) return t("hostUpdateInstalledTo", { version: match[1] });
  match = text.match(/^PresentMon could not start: ([\s\S]+)$/);
  if (match) return t("hostMonitorCollectorFailedReason", { reason: match[1] });
  match = text.match(/^The previous update failed: ([\s\S]+)$/);
  if (match) return t("hostUpdatePreviousFailed", { reason: match[1] });
  match = text.match(/^GitHub could not be reached: ([\s\S]+)$/);
  if (match) return t("hostUpdateGithubUnreachable", { reason: match[1] });
  match = text.match(/^The update check failed: ([\s\S]+)$/);
  if (match) return t("hostUpdateCheckFailed", { reason: match[1] });
  match = text.match(/^The update could not be installed: ([\s\S]+)$/);
  if (match) return t("hostUpdateInstallFailed", { reason: match[1] });
  return text;
}

function applyStaticTranslations() {
  $$("[data-i18n]").forEach(element => {
    element.textContent = t(element.dataset.i18n);
  });

  $$("[data-i18n-aria]").forEach(element => {
    element.setAttribute("aria-label", t(element.dataset.i18nAria));
  });

  $$("[data-i18n-title]").forEach(element => {
    element.setAttribute("title", t(element.dataset.i18nTitle));
  });

  $$("[data-i18n-placeholder]").forEach(element => {
    element.setAttribute("placeholder", t(element.dataset.i18nPlaceholder));
  });

  $$("[data-i18n-alt]").forEach(element => {
    element.setAttribute("alt", t(element.dataset.i18nAlt));
  });
}

let characterCatalog = {};

let catalogJsonCache = "";
let macroEditorDocument = null;
let macroEditorSaving = false;
let macroEditorPending = false;
let macroEditorBaseline = "";
let macroEditorPendingExitAction = null;
let macroEditorTransition = null;
let macroEditorTransitionTimer = 0;
let macroEditorTransitionSerial = 0;
let macroEditorClosing = false;
let macroEventDragId = "";
let macroEventDragIds = [];
let macroEventClipboard = [];
let macroEventSelection = new Set();
let macroEventSelectionAnchor = "";
let macroPendingClearIds = null;
let collapsedMacroLoops = new Set();
let knownMacroLoops = new Set();
let expandedMacroPresses = new Set();
let macroEventNumbers = new Map();
let macroTimingEventIds = new Map();
let macroSequenceTokenMap = new Map();
const macroSequenceChargeThresholdMs = 300;
let macroPreviewRunning = false;
let macroEventUndoStack = [];
let macroEventRedoStack = [];
let macroEventHistoryKey = "";
let macroEventHistoryTime = 0;
let macroEventAnimationFrame = 0;
let macroDeleteTarget = null;
let importConflictRequest = null;
let importConflictBusy = false;
let macroRecordingState = {
  available: false,
  recording: false,
  sessionId: "",
  elapsedMs: 0,
  capacityTrimmed: false,
  settings: {
    lastWindowEnabled: true,
    windowSeconds: 30,
    toggleHotkey: "F7",
    allowedKeys: []
  },
  transitions: []
};
let macroRecordingBaseline = null;

const macroEditorKeys = [
  ["LButton", "keyLeftMouse"], ["RButton", "keyRightMouse"], ["MButton", "keyMiddleMouse"],
  ["WheelUp", "keyWheelUp"], ["WheelDown", "keyWheelDown"],
  ["Q", "Q"], ["E", "E"], ["R", "R"], ["F", "F"],
  ["W", "W"], ["A", "A"], ["S", "S"], ["D", "D"],
  ["Shift", "keyShift"], ["Space", "keySpace"],
  ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]
];

const hotkeyCatalog = [
  { target: "Trigger", titleKey: "hotkeyNameTrigger", descriptionKey: "hotkeyDescriptionTrigger", stateKey: "triggerKey" },
  { target: "Recorder", titleKey: "hotkeyNameRecorder", descriptionKey: "hotkeyDescriptionRecorder", stateKey: "recorderHotkey" },
  { target: "AutoDialogue", titleKey: "hotkeyNameAutoDialogue", descriptionKey: "hotkeyDescriptionAutoDialogue", stateKey: "autoDialogueKey" },
  { target: "CharacterToggle", titleKey: "hotkeyNameCharacter", descriptionKey: "hotkeyDescriptionCharacter", stateKey: "characterToggleKey" },
  { target: "ComboToggle", titleKey: "hotkeyNameCombo", descriptionKey: "hotkeyDescriptionCombo", stateKey: "comboToggleKey" },
  { target: "AutoLoot", titleKey: "hotkeyNameAutoLoot", descriptionKey: "hotkeyDescriptionAutoLoot", stateKey: "autoLootKey" },
  { target: "Interface", titleKey: "hotkeyNameInterface", descriptionKey: "hotkeyDescriptionInterface", stateKey: "interfaceKey" }
];

let state = {
  soundsEnabled: true,
  tooltipsEnabled: true,
  macroRunning: false,
  hotkeyScope: "GameOnly",
  appMode: "CharacterCombos",
  character: "",
  combo: "",
  comboDisplay: "—",
  catalogJson: "",
  triggerKey: "—",
  comboToggleKey: "—",
  characterToggleKey: "—",
  autoDialogueKey: "F8",
  interfaceKey: "F11",
  recorderHotkey: "F7",
  autoLootKey: "F6",
  autoLootEnabled: false,
  autoLootReady: false,
  autoDialogueReady: false,
  autoDialogueEnabled: false,
  autoLaunchPath: "",
  autoLaunchEnabled: false,
  autoShutdownEnabled: true,
  gameDllAvailable: false,
  gameDllEnabled: false,
  gameDllPaths: [],
  importConflictRequestId: "",
  importConflictName: "",
  importConflictCharacter: "",
  importConflictSuggestedName: "",
  importConflictReplaceAllowed: false,
  importConflictError: "",
  fpsEnabled: false,
  fpsTarget: 120,
  fpsStatus: "disabled",
  fpsMessage: "",
  fpsAvailable: false,
  fpsShowEnabled: false,
  fpsMonitorAvailable: false,
  fpsMonitorStatus: "disabled",
  fpsMonitorMessage: "",
  fpsCurrent: null,
  version: "—"
};

let captureTarget = null;
let fpsTargetCommitTimer = 0;
let fpsTargetEditing = false;

const COMBO_LONG_PRESS_MS = 450;
const COMBO_PRESS_MOVE_TOLERANCE = 8;
let comboPressState = null;
let comboSwitchAnimation = null;
let suppressComboClickUntil = 0;
let stateRequestPending = false;
let stateRequestTimer = 0;
let lastLegacyErrorMessage = "";
let lastLegacyErrorAt = 0;
let lastToastSignature = "";
let lastToastAt = 0;

const STATE_REQUEST_COOLDOWN_MS = 1200;
const DUPLICATE_TOAST_WINDOW_MS = 1200;
const MAX_VISIBLE_TOASTS = 3;

const $ = selector => document.querySelector(selector);
const $$ = selector => [...document.querySelectorAll(selector)];

function post(action, payload = {}) {
  if (!bridge) {
    showToast(t("webviewUnavailable"), true);
    return false;
  }
  bridge.postMessage({ action, ...payload });
  return true;
}

function requestState() {
  if (stateRequestPending) return;

  stateRequestPending = true;
  if (!post("requestState")) {
    stateRequestPending = false;
    return;
  }

  window.clearTimeout(stateRequestTimer);
  stateRequestTimer = window.setTimeout(() => {
    stateRequestPending = false;
    stateRequestTimer = 0;
  }, STATE_REQUEST_COOLDOWN_MS);
}

function completeStateRequest() {
  stateRequestPending = false;
  window.clearTimeout(stateRequestTimer);
  stateRequestTimer = 0;
}

function boolValue(value) {
  return value === true || value === 1 || value === "1" || String(value).toLowerCase() === "true";
}

function parseEngineUtc(value) {
  const match = /^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})$/.exec(String(value || ""));
  if (!match) return Number.NaN;

  return Date.UTC(
    Number(match[1]),
    Number(match[2]) - 1,
    Number(match[3]),
    Number(match[4]),
    Number(match[5]),
    Number(match[6])
  );
}

function isFreshNotice(message) {
  const createdAt = parseEngineUtc(message.createdUtc);
  if (!Number.isFinite(createdAt)) return false;

  const age = Date.now() - createdAt;
  return age >= -5000 && age <= 15000;
}

const LAST_NOTICE_ID_KEY = "umm.lastNoticeId";

function shouldShowNotice(message) {
  const noticeId = String(message.noticeId || "").trim();

  if (!noticeId) {
    // Old events from pre-v1.4.1 builds are shown only when genuinely fresh.
    return isFreshNotice(message);
  }

  try {
    const lastNoticeId = localStorage.getItem(LAST_NOTICE_ID_KEY);
    if (lastNoticeId === noticeId) return false;
    localStorage.setItem(LAST_NOTICE_ID_KEY, noticeId);
  } catch {
    // Continue with in-memory freshness behavior when storage is unavailable.
    return isFreshNotice(message);
  }

  return true;
}

const LAST_ERROR_ID_KEY = "umm.lastErrorId";

function shouldShowError(message) {
  const errorId = String(message.errorId || "").trim();

  if (errorId) {
    try {
      const lastErrorId = localStorage.getItem(LAST_ERROR_ID_KEY);
      if (lastErrorId === errorId) return false;
      localStorage.setItem(LAST_ERROR_ID_KEY, errorId);
      return true;
    } catch {
      return isFreshNotice(message);
    }
  }

  // Older engines do not attach an error ID. Suppress only an immediate
  // duplicate delivered through both WM_COPYDATA and bridge/error.txt.
  const errorMessage = String(message.message || t("engineRejected"));
  const now = Date.now();
  if (errorMessage === lastLegacyErrorMessage && now - lastLegacyErrorAt <= DUPLICATE_TOAST_WINDOW_MS) {
    return false;
  }

  lastLegacyErrorMessage = errorMessage;
  lastLegacyErrorAt = now;
  return true;
}

function applyMessage(message) {
  if (message.type === "interfaceOpened") {
    playInterfaceOpeningAnimation();
    return;
  }

  if (message.type === "windowCloseRequested") {
    requestApplicationClose();
    return;
  }

  if (message.type === "macroEditorDocument") {
    macroEditorPending = false;
    openMacroEditorDocument(message.document);
    renderCharacters();
    return;
  }

  if (message.type === "macroEditorSaved") {
    const refreshQueued = boolValue(message.refreshQueued);
    macroEditorSaving = false;
    if (macroEditorDocument) closeMacroEditor(true);
    showToast(localizeHostMessage(message.message) || (message.created ? t("macroCreated") : t("macroSaved")));
    if (!refreshQueued) {
      showToast(t("macroSaveRefresh"), true);
    }
    requestState();
    return;
  }

  if (message.type === "macroEditorError") {
    macroEditorPending = false;
    setMacroEditorSaving(false);
    showToast(localizeHostMessage(message.message) || t("macroSaveFailed"), true);
    renderCharacters();
    return;
  }

  if (message.type === "macroRecordingState") {
    applyMacroRecordingSnapshot(message.snapshot);
    return;
  }

  if (message.type === "macroPreviewState") {
    macroPreviewRunning = boolValue(message.running);
    renderMacroPreviewButton();
    if (message.message) showToast(localizeHostMessage(message.message), boolValue(message.error));
    return;
  }

  if (message.type === "windowState") {
    const maximized = boolValue(message.maximized);
    document.documentElement.classList.toggle("window-maximized", maximized);
    $$('[data-window-action="maximize"]').forEach(button => {
      button.title = maximized ? t("restore") : t("maximize");
      button.setAttribute("aria-label", button.title);
    });
    return;
  }

  if (message.type === "automationReadiness") {
    state.autoLootReady = !!message.loot; state.autoDialogueReady = !!message.dialogue;
    renderDashboard(); return;
  }
  if (message.type === "autoDialogueStatus") {
    renderAutomationStatus("autoDialogue", String(message.message || ""));
    return;
  }
  if (message.type === "autoLootStatus") {
    renderAutomationStatus("autoLoot", String(message.message || ""));
    return;
  }

  if (message.type === "state") {
    completeStateRequest();

    if (message.catalogJson && message.catalogJson !== catalogJsonCache) {
      try {
        const parsedCatalog = JSON.parse(message.catalogJson);
        if (parsedCatalog && typeof parsedCatalog === "object") {
          characterCatalog = parsedCatalog;
          catalogJsonCache = message.catalogJson;
          const characterGrid = $("#characterGrid");
          characterGrid.innerHTML = "";
          delete characterGrid.dataset.initialized;
          $("#comboList").dataset.stale = "1";
        }
      } catch {
        showToast(t("macroCatalogFailed"), true);
      }
    }

    state = {
      ...state,
      ...message,
      soundsEnabled: boolValue(message.soundsEnabled),
      tooltipsEnabled: message.tooltipsEnabled === undefined ? state.tooltipsEnabled : boolValue(message.tooltipsEnabled),
      macroRunning: boolValue(message.macroRunning),
      autoLootEnabled: boolValue(message.autoLootEnabled),
      autoDialogueEnabled: boolValue(message.autoDialogueEnabled),
      autoLaunchEnabled: boolValue(message.autoLaunchEnabled),
      autoShutdownEnabled: boolValue(message.autoShutdownEnabled)
    };
    syncImportConflictFromState(message);
    render();
    return;
  }

  if (message.type === "gameDllState") {
    state.gameDllAvailable = boolValue(message.available);
    state.gameDllEnabled = boolValue(message.enabled);
    state.gameDllPaths = Array.isArray(message.paths) ? message.paths.filter(path => typeof path === "string") : [];
    renderStartup();
    return;
  }

  if (message.type === "fpsState") {
    const parsedTarget = Number(message.fpsTarget);
    const parsedCurrent = Number(message.fpsCurrent);
    state = {
      ...state,
      fpsEnabled: boolValue(message.fpsEnabled),
      fpsTarget: Number.isFinite(parsedTarget) ? Math.min(420, Math.max(10, Math.round(parsedTarget))) : state.fpsTarget,
      fpsStatus: String(message.fpsStatus || "disabled"),
      fpsMessage: String(message.fpsMessage || ""),
      fpsAvailable: boolValue(message.fpsAvailable),
      fpsShowEnabled: boolValue(message.fpsShowEnabled),
      fpsMonitorAvailable: boolValue(message.fpsMonitorAvailable),
      fpsMonitorStatus: String(message.fpsMonitorStatus || "disabled"),
      fpsMonitorMessage: String(message.fpsMonitorMessage || ""),
      fpsCurrent: message.fpsCurrent !== "" && Number.isFinite(parsedCurrent)
        ? Math.max(0, Math.round(parsedCurrent))
        : null
    };
    renderFps();
    return;
  }

  if (message.type === "updateStatus") {
    updateState = {
      ...updateState,
      ...message,
      canInstall: boolValue(message.canInstall),
      progress: message.progress === "" || message.progress == null
        ? null
        : Number(message.progress)
    };

    renderUpdateStatus();

    const manual = boolValue(message.manual);
    if (message.status === "available" && message.latestVersion) {
      if (lastAnnouncedUpdate !== message.latestVersion) {
        lastAnnouncedUpdate = message.latestVersion;
        showToast(t("versionAvailable", { version: message.latestVersion }));
      }
      if (!manual) maybeShowUpdatePrompt(message);
    } else if (message.status === "installed") {
      clearUpdateReminder();
      showToast(localizeHostMessage(message.message) || t("updateInstalled"));
    } else if (message.status === "error" && manual) {
      showToast(localizeHostMessage(message.message) || t("updateFailed"), true);
    } else if (message.status === "current" && manual) {
      showToast(localizeHostMessage(message.message) || t("upToDate"));
    } else if (message.status === "noRelease" && manual) {
      showToast(localizeHostMessage(message.message) || t("noRelease"), true);
    }
    return;
  }

  if (message.type === "error") {
    if (shouldShowError(message)) {
      showToast(localizeHostMessage(message.message) || t("engineRejected"), true);
    }
    if (message.errorCode !== "INVALID_BRIDGE_PAYLOAD" &&
        message.errorCode !== "UNSUPPORTED_BRIDGE_ACTION") {
      requestState();
    }
    return;
  }

  if (message.type === "notice") {
    // Each success event has a stable ID. It is shown once, even if the host
    // rereads bridge/error.txt or the interface is reopened immediately.
    if (shouldShowNotice(message)) {
      showToast(localizeHostMessage(message.message) || t("done"));
    }
    requestState();
    return;
  }

}

function readUpdateReminder() {
  try {
    const value = JSON.parse(localStorage.getItem(UPDATE_REMINDER_STORAGE_KEY) || "null");
    if (!value || typeof value !== "object") return null;
    return {
      version: String(value.version || ""),
      remindAfter: Number(value.remindAfter || 0)
    };
  } catch {
    return null;
  }
}

function clearUpdateReminder() {
  try {
    localStorage.removeItem(UPDATE_REMINDER_STORAGE_KEY);
  } catch {
    // An unavailable storage area must not block update actions.
  }
}

function snoozeAvailableUpdate() {
  const version = String(updateState.latestVersion || "").trim();
  if (version) {
    try {
      localStorage.setItem(UPDATE_REMINDER_STORAGE_KEY, JSON.stringify({
        version,
        remindAfter: Date.now() + UPDATE_REMINDER_DELAY_MS
      }));
    } catch {
      // The prompt still closes when storage is unavailable.
    }
  }

  closeUpdatePrompt();
}

function renderUpdatePromptCopy(version = updateState.latestVersion) {
  const resolvedVersion = String(version || "").trim();
  $("#updatePromptVersion").textContent = resolvedVersion;
  $("#updatePromptTitle").textContent = t("versionReady", { version: resolvedVersion });
  $("#updatePromptDescription").textContent = updateState.canInstall
    ? t("updatePromptHelp")
    : t("newReleaseAvailable");
}

function maybeShowUpdatePrompt(message) {
  const version = String(message.latestVersion || "").trim();
  if (!version || promptedUpdateVersions.has(version)) return;

  const reminder = readUpdateReminder();
  if (reminder?.version === version && reminder.remindAfter > Date.now()) return;

  if (reminder && reminder.version !== version) clearUpdateReminder();
  promptedUpdateVersions.add(version);

  renderUpdatePromptCopy(version);

  renderUpdatePromptAction();
  $("#updatePromptModal").classList.remove("hidden");
  window.setTimeout(() => $("#updateNowButton").focus(), 0);
}

function renderUpdatePromptAction() {
  const updateButton = $("#updateNowButton");
  if (!updateButton) return;

  updateButton.textContent = updateState.canInstall ? t("updateNow") : t("openRelease");
  updateButton.disabled = updateState.canInstall && state.macroRunning;
  updateButton.title = updateButton.disabled
    ? t("releaseBeforeUpdate")
    : "";
}

function closeUpdatePrompt() {
  $("#updatePromptModal").classList.add("hidden");
}

function acceptAvailableUpdate() {
  if (updateState.canInstall) {
    if (state.macroRunning) {
      showToast(t("releaseBeforeUpdate"), true);
      return;
    }

    clearUpdateReminder();
    closeUpdatePrompt();
    post("installUpdate");
    return;
  }

  clearUpdateReminder();
  closeUpdatePrompt();
  post("openExternal", { url: updateState.releaseUrl || releasesUrl });
}

function render() {
  renderDashboard();
  renderCharacters();
  renderHotkeys();
  renderFps();
  renderStartup();
  renderAboutMeta();
  renderUpdateStatus();
}


function updateSegmentedIndicator(container) {
  if (!container) return;

  const activeButton = container.querySelector("button.active");
  const indicator = container.querySelector(".segmented-indicator");
  if (!activeButton || !indicator) return;

  indicator.style.width = `${activeButton.offsetWidth}px`;
  indicator.style.transform = `translateX(${activeButton.offsetLeft}px)`;
  container.classList.add("indicator-ready");
}

function updateAllSegmentedIndicators() {
  $$(".segmented").forEach(updateSegmentedIndicator);
}

function previewSegmentedSelection(button) {
  const container = button.closest(".segmented");
  if (!container) return;

  container.querySelectorAll("button").forEach(item => {
    item.classList.toggle("active", item === button);
  });

  updateSegmentedIndicator(container);
}

function renderAutomationStatus(prefix, message) {
  const element = $(`#${prefix}Status`);
  const label = /input failed/i.test(message) ? t("inputError")
    : /setup required/i.test(message) ? t("calibrationRequired")
    : /^off/i.test(message) ? t("off")
    : /paused/i.test(message) ? t("paused")
    : /waiting|no match/i.test(message) ? t("waiting")
    : /checking/i.test(message) ? t("checking")
    : /detected|match/i.test(message) ? t("detected") : t("active");
  const count = message.match(/F sent:\s*(\d+)/i);
  element.textContent = count ? `${label} · F: ${count[1]}` : label;
  element.title = message;
}

function renderDashboard() {
  applyTooltipPreference();
  const soundToggle = $("#soundToggle");
  const soundControl = $("#soundControl");
  const soundStateLabel = state.soundsEnabled ? t("soundFeedbackEnabled") : t("soundFeedbackMuted");
  soundToggle.checked = state.soundsEnabled;
  soundToggle.setAttribute("aria-label", soundStateLabel);
  soundControl.classList.toggle("is-enabled", state.soundsEnabled);
  soundControl.title = state.soundsEnabled ? t("muteSoundFeedback") : t("enableSoundFeedback");

  const startGameButton = $("#startGameButton");
  const hasExecutable = Boolean(state.autoLaunchPath);
  startGameButton.classList.toggle("hidden", !hasExecutable);
  startGameButton.disabled = !hasExecutable;
  startGameButton.title = hasExecutable ? t("startSelectedGame") : "";

  requestAnimationFrame(updateAllSegmentedIndicators);

  const activeCharacter = state.character ? characterDisplayName(state.character) : t("noCharacter");
  const activeCombo = state.comboDisplay || t("noMacroSelected");

  $("#heroTitle").textContent = activeCharacter;
  $("#heroSubtitle").textContent = activeCombo;
  $("#triggerChip").textContent = state.triggerKey;
  setImage($("#heroImage"), $("#heroFallback"), state.character ? portraitUrl(state.character) : "",
    initials(activeCharacter), characterCatalog[state.character]?.fallbackImage
      ? `https://assets.umm/portraits/${encodeURIComponent(characterCatalog[state.character].fallbackImage)}` : null);

  $("#quickAutoLoot").textContent = state.autoLootKey;
  $("#quickAutoDialogue").textContent = state.autoDialogueKey;
  $("#quickCharacter").textContent = state.characterToggleKey;
  $("#quickCombo").textContent = state.comboToggleKey;
  $("#quickRecorder").textContent = state.recorderHotkey;
  $("#quickInterface").textContent = state.interfaceKey;
  orderQuickHotkeys();
  for (const prefix of ["autoLoot", "autoDialogue"]) {
    const toggle = $(`#${prefix}Toggle`), ready = state[`${prefix}Ready`];
    toggle.checked = ready && state[`${prefix}Enabled`];
    toggle.disabled = !ready;
    toggle.closest("label").title = ready ? t("enableDisableAutomation") : t("saveCalibrationToUnlock");
    const calibration = $(`#${prefix}Calibration`);
    calibration.querySelector("span").textContent = ready ? t("calibrated") : t("calibrationRequired");
    calibration.classList.toggle("is-ready", ready);
    $(`#${prefix}Shortcut`).textContent = state[`${prefix}Key`];
  }
}

function ensureCharacterCards() {
  const grid = $("#characterGrid");
  if (grid.dataset.initialized === "1") return;

  Object.entries(characterCatalog).forEach(([name, meta]) => {
    const displayName = characterDisplayName(name);
    const button = document.createElement("button");
    button.className = "character-card";
    button.dataset.character = name;
    button.innerHTML = `
      <img alt="${escapeHtml(displayName)}" src="${portraitUrl(name)}" draggable="false" />
      <div class="character-card-copy">
        <strong class="preserve-ltr">
          <svg class="character-check" viewBox="0 0 24 24" aria-hidden="true"><path d="m5 12 4.7 4.7L19.5 7"/></svg>
          <span class="character-name">${escapeHtml(displayName)}</span>
        </strong>
      </div>`;

    const image = button.querySelector("img");
    image.addEventListener("dragstart", event => event.preventDefault());
    image.addEventListener("error", () => {
      if (meta.fallbackImage && !image.dataset.fallbackTried) {
        image.dataset.fallbackTried = "1";
        image.src = `https://assets.umm/portraits/${encodeURIComponent(meta.fallbackImage)}`;
      } else {
        image.style.display = "none";
        button.classList.add("image-missing");
      }
    });

    button.addEventListener("click", () => {
      if (state.macroRunning || state.character === name) return;
      post("setCharacter", { value: name });
    });

    grid.appendChild(button);
  });

  grid.dataset.initialized = "1";
  requestAnimationFrame(updateCharacterCarousel);
}

function updateCharacterCarousel() {
  const carousel = $("#characterCarousel");
  const viewport = $("#characterCarouselViewport");
  const previous = $("#previousCharactersButton");
  const next = $("#nextCharactersButton");
  if (!carousel || !viewport || !previous || !next) return;

  const maximumScroll = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
  const hasOverflow = maximumScroll > 2;
  const canScrollPrevious = hasOverflow && viewport.scrollLeft > 2;
  const canScrollNext = hasOverflow && viewport.scrollLeft < maximumScroll - 2;
  carousel.classList.toggle("has-overflow", hasOverflow);
  carousel.classList.toggle("can-scroll-previous", canScrollPrevious);
  carousel.classList.toggle("can-scroll-next", canScrollNext);
  previous.disabled = !canScrollPrevious;
  next.disabled = !canScrollNext;
  previous.setAttribute("aria-hidden", String(!canScrollPrevious));
  next.setAttribute("aria-hidden", String(!canScrollNext));
}

function ensureSelectedCharacterVisible() {
  const viewport = $("#characterCarouselViewport");
  const selectedCard = $("#characterGrid .character-card.active");
  if (!viewport || !selectedCard) return;

  const viewportRect = viewport.getBoundingClientRect();
  const cardRect = selectedCard.getBoundingClientRect();
  const startClearance = 4;
  const endClearance = 4;
  let targetScroll = viewport.scrollLeft;

  if (cardRect.right > viewportRect.right - endClearance) {
    targetScroll += cardRect.right - viewportRect.right + endClearance;
  } else if (cardRect.left < viewportRect.left + startClearance) {
    targetScroll -= viewportRect.left + startClearance - cardRect.left;
  }

  const maximumScroll = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
  targetScroll = Math.max(0, Math.min(maximumScroll, targetScroll));
  if (Math.abs(targetScroll - viewport.scrollLeft) > 1) {
    viewport.scrollTo({ left: targetScroll, behavior: "smooth" });
  }
}

function scrollCharacterCarousel(direction) {
  const viewport = $("#characterCarouselViewport");
  const firstCard = $("#characterGrid .character-card");
  if (!viewport || !firstCard) return;

  const cardWidth = firstCard.getBoundingClientRect().width + 12;
  const visibleCards = Math.max(1, Math.floor((viewport.clientWidth + 12) / cardWidth));
  viewport.scrollBy({ left: direction * cardWidth * visibleCards, behavior: "smooth" });
}

function comboPresentation(combo) {
  const testing = Boolean(combo.testing);
  const label = combo.label;

  const badges = [];
  if (typeof combo.tags === "string") {
    for (const tag of combo.tags.split(/[,;]/).map(value => value.trim()).filter(Boolean)) {
      if (tag.toUpperCase() !== "TESTING")
        badges.push({ text: tag, className: /^\d+ FPS$/i.test(tag) ? "fps-badge" : "tag-badge" });
    }
  } else if (combo.fps) badges.push({ text: combo.fps, className: "fps-badge" });
  if (testing) badges.push({ text: t("testingBadge"), className: "testing-badge" });
  if (combo.macroTrigger) badges.push({ text: t("comboTrigger", { key: combo.macroTrigger }), className: "trigger-badge" });

  return { label, badges };
}

function comboOrderForCurrentCharacter() {
  return $$("#comboList .combo-option").map(button => button.dataset.comboValue);
}

function captureComboLayout(list) {
  return new Map(
    Array.from(list.querySelectorAll(".combo-option")).map(button => [
      button.dataset.comboValue,
      button.getBoundingClientRect()
    ])
  );
}

function clampComboMotion(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function updateComboDragMotion(press, event) {
  if (!press?.active) return;

  const deltaX = event.clientX - press.startX;
  const deltaY = event.clientY - press.startY;
  const shiftX = clampComboMotion(deltaX * 0.035, -5, 5);
  const shiftY = clampComboMotion(deltaY * 0.025, -3, 3);

  press.button.style.setProperty("--combo-drag-x", `${shiftX}px`);
  press.button.style.setProperty("--combo-drag-y", `${shiftY}px`);
}

function resetComboDragMotion(button) {
  button.style.removeProperty("--combo-drag-x");
  button.style.removeProperty("--combo-drag-y");
}

function animateComboLift(button) {
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  button._comboLiftAnimation?.cancel();
  button._comboLiftAnimation = button.animate(
    [
      { transform: "translate3d(0, 1px, 0) scale(.985)" },
      { transform: "translate3d(0, -8px, 0) scale(1.035)", offset: .62 },
      { transform: "translate3d(0, -6px, 0) scale(1.025)" }
    ],
    {
      duration: 220,
      easing: "cubic-bezier(.18, .9, .28, 1.2)"
    }
  );
}

function animateComboLayout(list, beforeLayout, draggedButton = null) {
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  list.querySelectorAll(".combo-option").forEach(button => {
    if (button === draggedButton) return;

    const before = beforeLayout.get(button.dataset.comboValue);
    if (!before) return;

    const after = button.getBoundingClientRect();
    const deltaX = before.left - after.left;
    const deltaY = before.top - after.top;

    if (Math.abs(deltaX) < 0.5 && Math.abs(deltaY) < 0.5) return;

    button._comboReflowAnimation?.cancel();
    button._comboReflowAnimation = button.animate(
      [
        { transform: `translate3d(${deltaX}px, ${deltaY}px, 0)` },
        { transform: "translate3d(0, 0, 0)" }
      ],
      {
        duration: 190,
        easing: "cubic-bezier(.2, .78, .24, 1)"
      }
    );
  });
}

function animateComboDrop(button) {
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  button.animate(
    [
      { transform: "translateY(-6px) scale(1.025)" },
      { transform: "translateY(2px) scale(.992)", offset: .52 },
      { transform: "translateY(-1px) scale(1.004)", offset: .78 },
      { transform: "translateY(0) scale(1)" }
    ],
    {
      duration: 310,
      easing: "cubic-bezier(.2, .82, .28, 1)"
    }
  );
}

function cancelPendingComboPress() {
  if (!comboPressState || comboPressState.active) return;

  clearTimeout(comboPressState.timer);
  comboPressState.button.classList.remove("is-hold-pending");
  comboPressState = null;
}

function activateComboReorder() {
  const press = comboPressState;
  if (!press || press.active || state.macroRunning) return;

  const availableCombos = characterCatalog[press.character]?.combos || [];
  if (availableCombos.length < 2) {
    cancelPendingComboPress();
    return;
  }

  press.active = true;
  press.button.classList.remove("is-hold-pending");
  resetComboDragMotion(press.button);
  press.button.classList.add("is-dragging");
  animateComboLift(press.button);
  press.button.setAttribute("aria-grabbed", "true");
  press.list.classList.add("is-reordering");
  suppressComboClickUntil = Date.now() + 1000;

  try {
    press.button.setPointerCapture(press.pointerId);
  } catch {
    // Pointer capture is optional; window-level handlers remain active.
  }

  if (navigator.vibrate) {
    navigator.vibrate(22);
  }
}

function beginComboLongPress(event, button) {
  if (state.macroRunning || event.button !== 0 || comboPressState) return;

  const availableCombos = characterCatalog[state.character]?.combos || [];
  if (availableCombos.length < 2) return;

  comboPressState = {
    pointerId: event.pointerId,
    startX: event.clientX,
    startY: event.clientY,
    button,
    list: $("#comboList"),
    character: state.character,
    originalOrder: comboOrderForCurrentCharacter(),
    active: false,
    timer: null
  };

  button.classList.add("is-hold-pending");
  comboPressState.timer = setTimeout(
    activateComboReorder,
    COMBO_LONG_PRESS_MS
  );
}

function moveComboDuringReorder(event) {
  const press = comboPressState;
  if (!press || event.pointerId !== press.pointerId) return;

  const distance = Math.hypot(
    event.clientX - press.startX,
    event.clientY - press.startY
  );

  if (!press.active) {
    if (distance > COMBO_PRESS_MOVE_TOLERANCE) {
      cancelPendingComboPress();
    }
    return;
  }

  event.preventDefault();
  updateComboDragMotion(press, event);

  const target = document
    .elementFromPoint(event.clientX, event.clientY)
    ?.closest(".combo-option");

  if (!target || target === press.button || target.parentElement !== press.list) {
    return;
  }

  const targetRect = target.getBoundingClientRect();
  const verticalDistance = Math.abs(event.clientY - (targetRect.top + targetRect.height / 2));
  const placeAfter = verticalDistance < targetRect.height * 0.34
    ? event.clientX > targetRect.left + targetRect.width / 2
    : event.clientY > targetRect.top + targetRect.height / 2;

  const beforeOrder = comboOrderForCurrentCharacter();
  const beforeLayout = captureComboLayout(press.list);

  press.list.insertBefore(
    press.button,
    placeAfter ? target.nextSibling : target
  );

  const afterOrder = comboOrderForCurrentCharacter();
  if (afterOrder.join("|") !== beforeOrder.join("|")) {
    animateComboLayout(press.list, beforeLayout, press.button);
  }
}

function finishComboReorder(event, cancelled = false) {
  const press = comboPressState;
  if (!press || event.pointerId !== press.pointerId) return;

  clearTimeout(press.timer);
  press.button.classList.remove("is-hold-pending");

  if (!press.active) {
    comboPressState = null;
    return;
  }

  event.preventDefault();
  press.button.classList.remove("is-dragging");
  resetComboDragMotion(press.button);
  press.button.removeAttribute("aria-grabbed");
  press.list.classList.remove("is-reordering");
  animateComboDrop(press.button);

  try {
    press.button.releasePointerCapture(press.pointerId);
  } catch {
    // Ignore when capture was unavailable or already released.
  }

  if (cancelled) {
    const beforeLayout = captureComboLayout(press.list);
    const buttonById = new Map(
      $$("#comboList .combo-option").map(button => [
        button.dataset.comboValue,
        button
      ])
    );

    press.originalOrder.forEach(comboId => {
      const button = buttonById.get(comboId);
      if (button) press.list.appendChild(button);
    });

    animateComboLayout(press.list, beforeLayout, press.button);
  } else {
    const newOrder = comboOrderForCurrentCharacter();
    if (newOrder.join("|") !== press.originalOrder.join("|")) {
      // Force the authoritative engine response to rebuild the list. This
      // restores the original order when persistence fails and confirms the
      // new order only after the engine has saved it.
      catalogJsonCache = "";
      post("reorderMacros", {
        character: press.character,
        comboIds: newOrder.join("|")
      });
    }
  }

  suppressComboClickUntil = Date.now() + 650;
  comboPressState = null;
}

function ensureComboButtons() {
  const comboList = $("#comboList");
  const character = state.character;
  const combos = characterCatalog[character]?.combos || [];
  const previous = comboList.dataset.character;

  if (previous === character && !comboList.dataset.stale) {
    return;
  }

  // Sample the visible height before cancelling a rapid switch. Animate the
  // list, leaving individual buttons free for hover and drag animations.
  const animateSwitch = previous && character && previous !== character &&
    comboList.closest(".page.active") && comboList.animate &&
    !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const fromHeight = animateSwitch ? comboList.getBoundingClientRect().height : 0;
  comboSwitchAnimation?.cancel();
  comboSwitchAnimation = null;
  delete comboList.dataset.stale;
  comboList.innerHTML = "";
  comboList.dataset.character = character;

  combos.forEach(combo => {
    const presentation = comboPresentation(combo);
    const button = document.createElement("button");
    button.className = "combo-option";
    button.type = "button";
    button.dataset.comboValue = combo.value;
    button.setAttribute("aria-grabbed", "false");

    const reorderHelp = t("reorderHelp");
    if (combo.tooltip) {
      button.setAttribute(
        "aria-label",
        `${presentation.label}: ${combo.tooltip}. ${reorderHelp}`
      );
    } else {
      button.setAttribute(
        "aria-label",
        `${presentation.label}. ${reorderHelp}`
      );
    }

    const badges = presentation.badges
      .map(badge => `<span class="${badge.className}">${escapeHtml(badge.text)}</span>`)
      .join("");

    const description = combo.tooltip
      ? `<small>${escapeHtml(combo.tooltip)}</small>`
      : "";
    button.innerHTML = `
      <span class="combo-copy">
        <strong class="preserve-ltr">${escapeHtml(presentation.label)}</strong>
        ${description}
      </span>
      ${badges ? `<span class="combo-badges">${badges}</span>` : ""}`;

    button.addEventListener("pointerdown", event => {
      beginComboLongPress(event, button);
    });

    button.addEventListener("click", event => {
      if (
        Date.now() < suppressComboClickUntil ||
        comboPressState?.active
      ) {
        event.preventDefault();
        return;
      }

      if (state.macroRunning || state.combo === combo.value) return;
      post("setCombo", { value: combo.value });
    });

    button.addEventListener("contextmenu", event => {
      if (comboPressState?.active) {
        event.preventDefault();
      }
    });

    comboList.appendChild(button);
  });

  if (animateSwitch) {
    const toHeight = comboList.getBoundingClientRect().height;
    const frames = [
      { opacity: 0, transform: "translateY(7px)" },
      { opacity: 1, transform: "translateY(0)" }
    ];
    if (fromHeight !== toHeight) {
      frames[0].height = `${fromHeight}px`;
      frames[1].height = `${toHeight}px`;
      frames[0].overflow = frames[1].overflow = "clip";
      frames[0].alignContent = frames[1].alignContent = "start";
    }
    comboSwitchAnimation = comboList.animate(frames, {
      duration: 210,
      easing: "cubic-bezier(.22, .75, .25, 1)"
    });
  }
}

function getSelectedCombo() {
  const combos = characterCatalog[state.character]?.combos || [];
  return combos.find(combo => combo.value === state.combo) || null;
}

function renderCharacters() {
  ensureCharacterCards();
  ensureComboButtons();

  $$(".character-card").forEach(button => {
    const selected = button.dataset.character === state.character;
    const displayName = characterDisplayName(button.dataset.character);
    const nameLabel = button.querySelector(".character-name");
    if (nameLabel) nameLabel.textContent = displayName;
    const portrait = button.querySelector("img");
    if (portrait) portrait.alt = displayName;
    button.classList.toggle("active", selected);
    button.setAttribute("aria-pressed", String(selected));
    button.disabled = state.macroRunning;
  });

  requestAnimationFrame(() => {
    ensureSelectedCharacterVisible();
    updateCharacterCarousel();
  });

  const displayCharacter = state.character ? characterDisplayName(state.character) : t("noCharacter");
  $("#comboPanelTitle").textContent = displayCharacter;
  $("#comboPanelCurrent").textContent = state.comboDisplay || t("noMacroSelected");

  const addMacroButton = $("#addMacroButton");
  addMacroButton.disabled = state.macroRunning || !state.character || macroEditorPending;
  addMacroButton.title = state.macroRunning
    ? t("releaseBeforeImport")
    : t("importForCharacter", { character: displayCharacter });

  const createMacroButton = $("#createMacroButton");
  createMacroButton.disabled = state.macroRunning || !state.character || macroEditorPending;
  createMacroButton.title = state.macroRunning
    ? t("releaseBeforeCreate")
    : t("createForCharacter", { character: displayCharacter });

  const selectedCombo = getSelectedCombo();
  const hasSelectedCombo = Boolean(selectedCombo);
  const canManageSelected = hasSelectedCombo && !state.macroRunning;
  const canDelete = canManageSelected && !selectedCombo.builtIn;

  const editMacroButton = $("#editMacroButton");
  editMacroButton.disabled = !canManageSelected || macroEditorPending;
  editMacroButton.title = hasSelectedCombo
    ? t("editMacroLabel", { name: selectedCombo.label })
    : t("selectMacroFirst");
  editMacroButton.setAttribute(
    "aria-label",
    hasSelectedCombo ? t("editMacroLabel", { name: selectedCombo.label }) : t("editSelectedMacro")
  );

  const exportMacroButton = $("#exportMacroButton");
  exportMacroButton.disabled = !canManageSelected;
  exportMacroButton.title = hasSelectedCombo
    ? t("exportMacroLabel", { name: selectedCombo.label })
    : t("selectMacroFirst");
  exportMacroButton.setAttribute(
    "aria-label",
    hasSelectedCombo ? t("exportMacroLabel", { name: selectedCombo.label }) : t("exportSelectedMacro")
  );

  const deleteMacroButton = $("#deleteMacroButton");
  deleteMacroButton.classList.toggle("hidden", !hasSelectedCombo || selectedCombo.builtIn);
  deleteMacroButton.disabled = !canDelete;
  deleteMacroButton.title = canDelete
    ? t("deleteMacroLabel", { name: selectedCombo.label })
    : t("releaseBeforeDelete");
  deleteMacroButton.setAttribute(
    "aria-label",
    canDelete
      ? t("deleteMacroLabel", { name: selectedCombo.label })
      : t("deleteSelectedMacro")
  );

  $$(".combo-option").forEach(button => {
    const selected = button.dataset.comboValue === state.combo;
    button.classList.toggle("active", selected);
    button.disabled = state.macroRunning;
  });
}

function orderedHotkeys() {
  const rank = item => {
    const match = String(state[item.stateKey] || "").match(/^F(\d{1,2})$/i);
    return match ? Number(match[1]) : 100;
  };
  return [...hotkeyCatalog].sort((a, b) => rank(a) - rank(b));
}

function orderQuickHotkeys() {
  const ids = { AutoLoot: "quickAutoLoot", Recorder: "quickRecorder", AutoDialogue: "quickAutoDialogue",
    CharacterToggle: "quickCharacter", ComboToggle: "quickCombo", Interface: "quickInterface" };
  const grid = $(".quick-hotkeys");
  orderedHotkeys().filter(item => ids[item.target]).forEach((item, index) => {
    const row = document.getElementById(ids[item.target]).parentElement;
    if (grid.children[index] !== row) grid.insertBefore(row, grid.children[index] || null);
  });
}

function ensureHotkeyCards() {
  const grid = $("#hotkeyGrid");
  if (grid.dataset.initialized === "1") return;

  hotkeyCatalog.forEach(item => {
    const card = document.createElement("article");
    card.className = "hotkey-card";
    card.dataset.hotkeyTarget = item.target;
    card.innerHTML = `
      <div class="hotkey-copy">
        <h3 class="hotkey-title">${escapeHtml(t(item.titleKey))}</h3>
        <p class="hotkey-description">${escapeHtml(t(item.descriptionKey))}</p>
      </div>
      <div class="hotkey-action">
        <button type="button" class="secondary-button">
          <kbd class="hotkey-value">—</kbd>
          <span class="hotkey-edit-icon" aria-hidden="true">✎</span>
        </button>
      </div>`;

    card.querySelector("button").addEventListener("click", () => beginHotkeyCapture(item));
    grid.appendChild(card);
  });

  grid.dataset.initialized = "1";
}

function renderHotkeys() {
  const grid = $("#hotkeyGrid");
  ensureHotkeyCards();

  if (state.macroRunning && captureTarget) {
    endHotkeyCapture();
  }

  orderedHotkeys().forEach((item, index) => {
    const card = grid.querySelector(`[data-hotkey-target="${item.target}"]`);
    if (grid.children[index] !== card) grid.insertBefore(card, grid.children[index] || null);
    const value = card.querySelector(".hotkey-value");
    const changeButton = card.querySelector("button");
    const hotkeyName = t(item.titleKey);
    card.querySelector(".hotkey-title").textContent = hotkeyName;
    card.querySelector(".hotkey-description").textContent = t(item.descriptionKey);
    card.classList.toggle("is-disabled", state.macroRunning);
    value.textContent = state[item.stateKey] || "—";
    changeButton.setAttribute("aria-label", t("changeHotkeyLabel", { key: value.textContent, name: hotkeyName }));
    changeButton.disabled = state.macroRunning;
    changeButton.title = state.macroRunning
      ? t("releaseBeforeHotkeys")
      : t("changeHotkeyTitle", { name: hotkeyName });
  });

  const resetButton = $("#resetHotkeysButton");
  resetButton.disabled = state.macroRunning;
  resetButton.title = state.macroRunning
    ? t("releaseBeforeReset")
    : t("resetHotkeysTitle");

  $$('[data-hotkey-scope]').forEach(button => {
    const selected = button.dataset.hotkeyScope === state.hotkeyScope;
    button.classList.toggle("active", selected);
    button.setAttribute("aria-pressed", String(selected));
    button.disabled = state.macroRunning;
  });

  const scopeSegmented = $("#hotkeyScopeSegmented");
  scopeSegmented.classList.toggle("is-disabled", state.macroRunning);
  $("#hotkeyInfo").textContent = state.hotkeyScope === "Everywhere"
    ? t("hotkeyInfoEverywhere")
    : t("hotkeyInfo");
  requestAnimationFrame(() => updateSegmentedIndicator(scopeSegmented));
}

function clampFpsTarget(value) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? Math.min(420, Math.max(10, Math.round(parsed))) : 120;
}

function queueFpsTarget(value, immediate = false) {
  const target = clampFpsTarget(value);
  state.fpsTarget = target;
  $("#fpsTargetSlider").value = String(target);
  $("#fpsTargetInput").value = String(target);
  renderFpsPresetSelection();

  window.clearTimeout(fpsTargetCommitTimer);
  if (immediate) {
    post("setFpsTarget", { value: target });
    return;
  }

  fpsTargetCommitTimer = window.setTimeout(() => {
    fpsTargetCommitTimer = 0;
    post("setFpsTarget", { value: target });
  }, 90);
}

function renderFpsPresetSelection() {
  const slider = $("#fpsTargetSlider");
  const fill = (slider.valueAsNumber - Number(slider.min)) / (Number(slider.max) - Number(slider.min));
  slider.style.setProperty("--fps-fill", `${fill * 100}%`);
  $$('[data-fps-preset]').forEach(button => {
    const selected = Number(button.dataset.fpsPreset) === state.fpsTarget;
    button.classList.toggle("active", selected);
    button.setAttribute("aria-pressed", String(selected));
  });
}

function renderFps() {
  const toggle = $("#fpsUnlockToggle");
  if (!toggle) return;

  toggle.checked = state.fpsEnabled;
  toggle.disabled = !state.fpsAvailable;
  toggle.closest(".fps-enable-switch").title = state.fpsAvailable
    ? t(state.fpsEnabled ? "disableFpsUnlocker" : "enableFpsUnlocker")
    : t("fpsComponentUnavailable");

  if (!fpsTargetEditing) {
    $("#fpsTargetInput").value = String(state.fpsTarget);
    $("#fpsTargetSlider").value = String(state.fpsTarget);
  }

  const controlsDisabled = !state.fpsAvailable;
  $("#fpsTargetInput").disabled = controlsDisabled;
  $("#fpsTargetSlider").disabled = controlsDisabled;
  $$('[data-fps-preset]').forEach(button => { button.disabled = controlsDisabled; });
  renderFpsPresetSelection();

  const labels = {
    disabled: t("fpsDisabled"),
    unavailable: t("unsupported"),
    waiting: t("fpsWaitingForGame"),
    connecting: t("checkingEllipsis"),
    active: t("active"),
    error: t("fpsUnavailable")
  };
  const status = String(state.fpsStatus || "disabled").toLowerCase();
  $("#fpsStatus").dataset.status = status;
  $("#fpsStatusLabel").textContent = labels[status] || t("fpsUnlocker");
  $("#fpsStatusMessage").textContent = localizeHostMessage(state.fpsMessage) || t("fpsEnableHint");

  const monitorToggle = $("#fpsShowToggle");
  const monitorStatus = String(state.fpsMonitorStatus || "disabled").toLowerCase();
  monitorToggle.checked = state.fpsShowEnabled;
  monitorToggle.disabled = !state.fpsMonitorAvailable;
  monitorToggle.closest(".fps-monitor-switch").title = state.fpsMonitorAvailable
    ? (state.fpsShowEnabled ? t("hideMeasuredFps") : t("showMeasuredFps"))
    : t("presentMonUnavailable");
  $("#fpsMonitorRow").dataset.status = monitorStatus;
  $("#fpsMonitorMessage").textContent = localizeHostMessage(state.fpsMonitorMessage) || t("showFpsToggleHelp");
  $("#fpsCurrentValue").classList.toggle("has-value", Number.isFinite(state.fpsCurrent));
  $("#fpsCurrentValue strong").textContent = Number.isFinite(state.fpsCurrent)
    ? String(state.fpsCurrent)
    : "—";
}

let gameDllDragPath = "";

function reorderGameDllPaths(paths, source, target, after) {
  if (source === target || !paths.includes(source) || !paths.includes(target)) return paths.slice();
  const ordered = paths.filter(path => path !== source);
  ordered.splice(ordered.indexOf(target) + (after ? 1 : 0), 0, source);
  return ordered;
}

function renderStartup() {
  const path = state.autoLaunchPath || "";
  const hasExecutable = Boolean(path);

  $("#executableName").textContent = hasExecutable
    ? path.split(/[\\/]/).pop()
    : t("noExecutable");
  $("#executablePath").textContent = path || t("executableHelp");

  $("#autoShutdownToggle").checked = state.autoShutdownEnabled;
  const autoLaunchToggle = $("#autoLaunchToggle");
  autoLaunchToggle.checked = state.autoLaunchEnabled;
  autoLaunchToggle.disabled = !hasExecutable;
  autoLaunchToggle.closest(".startup-behavior-row")
    .classList.toggle("is-disabled", !hasExecutable);

  $("#clearExecutableButton").disabled = !hasExecutable;

  const dllReady = state.gameDllAvailable;
  const dllToggle = $("#gameDllsEnabledToggle");
  dllToggle.checked = dllReady && state.gameDllEnabled;
  dllToggle.disabled = !dllReady || state.gameDllPaths.length === 0;
  $("#addGameDllsButton").disabled = !dllReady;
  $("#gameDllsHelp").textContent = !dllReady ? t("dllUnavailable") : t("dllHelp");
  const list = $("#gameDllList");
  if (gameDllDragPath) return; // Engine state refreshes must not interrupt a drag.
  list.replaceChildren();
  if (dllReady && state.gameDllPaths.length) {
    state.gameDllPaths.forEach((dllPath, index) => {
      const row = document.createElement("div");
      row.className = "startup-dll-item";
      row.draggable = true;
      row.title = t("dragToReorder");
      const grip = document.createElement("span");
      grip.className = "dll-drag-handle";
      grip.textContent = `${index + 1} ⋮⋮`;
      grip.setAttribute("aria-hidden", "true");
      row.addEventListener("dragstart", event => {
        gameDllDragPath = dllPath;
        event.dataTransfer.effectAllowed = "move";
        event.dataTransfer.setData("text/plain", dllPath);
        row.classList.add("is-dragging");
      });
      row.addEventListener("dragover", event => {
        if (!gameDllDragPath || gameDllDragPath === dllPath) return;
        event.preventDefault(); event.dataTransfer.dropEffect = "move";
        const after = event.clientY > row.getBoundingClientRect().top + row.offsetHeight / 2;
        row.dataset.dropSide = after ? "after" : "before";
      });
      row.addEventListener("dragleave", event => { if (!row.contains(event.relatedTarget)) delete row.dataset.dropSide; });
      row.addEventListener("drop", event => {
        if (!gameDllDragPath) return;
        event.preventDefault();
        const after = event.clientY > row.getBoundingClientRect().top + row.offsetHeight / 2;
        const ordered = reorderGameDllPaths(state.gameDllPaths, gameDllDragPath, dllPath, after);
        gameDllDragPath = "";
        if (ordered.some((path, i) => path !== state.gameDllPaths[i])) {
          state.gameDllPaths = ordered;
          post("reorderGameDlls", { paths: ordered });
        }
        renderStartup();
      });
      row.addEventListener("dragend", () => { gameDllDragPath = ""; renderStartup(); });
      const copy = document.createElement("div");
      const name = document.createElement("strong");
      name.textContent = dllPath.split(/[\\/]/).pop();
      const detail = document.createElement("small");
      detail.textContent = dllPath;
      copy.append(name, detail);
      const remove = document.createElement("button");
      remove.type = "button";
      remove.className = "secondary-button";
      remove.textContent = t("remove");
      remove.setAttribute("aria-label", t("removeItem", { name: name.textContent }));
      remove.addEventListener("click", () => post("removeGameDll", { path: dllPath }));
      row.append(grip, copy, remove);
      list.append(row);
    });
  } else if (dllReady) {
    const empty = document.createElement("p");
    empty.textContent = t("noDlls");
    list.append(empty);
  }
}


function formatBuildDate(value) {
  if (!value || value === "—") return "—";

  const parsed = new Date(`${value}T00:00:00`);
  if (Number.isNaN(parsed.getTime())) return value;

  return new Intl.DateTimeFormat(currentLanguage === "ja" ? "ja-JP" : "en", {
    year: "numeric",
    month: "short",
    day: "numeric"
  }).format(parsed);
}

function renderUpdateStatus() {
  const statusText = $("#updateStatusText");
  const checkButton = $("#checkUpdateButton");
  const installButton = $("#installUpdateButton");
  const viewButton = $("#viewReleaseButton");
  const progressTrack = $("#updateProgress");
  const progressBar = $("#updateProgressBar");
  const releaseNotes = $("#updateReleaseNotes");
  const releaseNotesSummary = $("#updateReleaseNotesSummary");
  const releaseNotesText = $("#updateReleaseNotesText");

  if (!statusText || !checkButton || !installButton || !viewButton) return;

  const busy = ["checking", "downloading", "installing", "busy"].includes(updateState.status);
  statusText.textContent = localizeHostMessage(updateState.message) || t("updatesIdle");
  checkButton.disabled = busy;
  checkButton.textContent = updateState.status === "checking"
    ? t("checkingEllipsis")
    : t("checkUpdates");

  const canInstall = updateState.status === "available" && updateState.canInstall;
  installButton.classList.toggle("hidden", !canInstall);
  installButton.disabled = busy || state.macroRunning;
  installButton.textContent = state.macroRunning
    ? t("releaseTriggerFirst")
    : t("installUpdate");

  const releaseUrl = updateState.releaseUrl || releasesUrl;
  viewButton.classList.toggle(
    "hidden",
    !releaseUrl || updateState.status === "idle" || updateState.status === "checking"
  );
  viewButton.disabled = busy && updateState.status !== "downloading";

  const notes = String(updateState.releaseNotes || "").trim();
  const releaseName = String(updateState.releaseName || "").trim();
  const showNotes = Boolean(notes) && ["available", "current", "downloading", "installing"].includes(updateState.status);
  if (releaseNotes && releaseNotesText) {
    releaseNotes.classList.toggle("hidden", !showNotes);
    releaseNotes.setAttribute("aria-hidden", showNotes ? "false" : "true");
    if (releaseNotesSummary) {
      releaseNotesSummary.textContent = releaseName
        ? `${t("releaseNotes")} — ${releaseName}`
        : t("releaseNotes");
    }
    releaseNotesText.textContent = showNotes
      ? (notes.length > 1200 ? `${notes.slice(0, 1200).trimEnd()}…` : notes)
      : "";
    if (!showNotes) releaseNotes.open = false;
  }

  const hasProgress = Number.isFinite(updateState.progress) &&
    ["downloading", "installing"].includes(updateState.status);
  progressTrack.classList.toggle("hidden", !hasProgress);
  progressTrack.setAttribute("aria-hidden", hasProgress ? "false" : "true");
  progressBar.style.width = hasProgress
    ? `${Math.max(0, Math.min(100, updateState.progress))}%`
    : "0%";
  renderUpdatePromptAction();
}

function renderAboutMeta() {
  const version = buildInfo.version !== "—" ? buildInfo.version : (state.version || "—");
  $("#aboutVersion").textContent = version;
  $("#aboutBuildDate").textContent = formatBuildDate(buildInfo.buildDate);
  $("#aboutCopyright").textContent = t("copyright", { year: new Date().getFullYear() });
}

async function loadBuildInfo() {
  try {
    const response = await fetch(`build-info.json?t=${Date.now()}`, { cache: "no-store" });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);

    const data = await response.json();
    buildInfo = {
      version: data.version || "—",
      buildDate: data.buildDate || "—"
    };
  } catch {
    buildInfo = {
      version: state.version || "—",
      buildDate: "—"
    };
  }

  renderAboutMeta();
}


function normalizeTheme(value) {
  return value === "light" ? "light" : "dark";
}

function applyTheme(theme) {
  const selectedTheme = normalizeTheme(theme);
  document.documentElement.dataset.theme = selectedTheme;
  post("setMacroRecordingTheme", { theme: selectedTheme });

  const isDark = selectedTheme === "dark";
  const toggle = $("#themeToggle");

  if (toggle) {
    const actionLabel = isDark ? t("switchToLightMode") : t("switchToDarkMode");
    toggle.classList.toggle("is-active", isDark);
    toggle.setAttribute("aria-label", actionLabel);
    toggle.title = actionLabel;
  }

}

function getThemeTransitionOrigin() {
  const button = $("#themeToggle");
  const bounds = button.getBoundingClientRect();
  const x = bounds.left + bounds.width / 2;
  const y = bounds.top + bounds.height / 2;
  const radius = Math.hypot(
    Math.max(x, window.innerWidth - x),
    Math.max(y, window.innerHeight - y)
  ) + 24;

  return { x, y, radius };
}

function showThemeFallbackRipple(origin) {
  const ripple = document.createElement("span");
  ripple.className = "theme-transition-ripple";
  ripple.style.setProperty("--theme-transition-x", `${origin.x}px`);
  ripple.style.setProperty("--theme-transition-y", `${origin.y}px`);
  ripple.style.setProperty("--theme-ripple-scale", String(Math.max(1, origin.radius)));
  ripple.addEventListener("animationend", () => ripple.remove(), { once: true });
  document.body.appendChild(ripple);
  window.setTimeout(() => ripple.remove(), 700);
}

let themeTransitionTimer = 0;
let themeClipAnimation = null;

function toggleTheme() {
  const root = document.documentElement;
  if (root.classList.contains("theme-transitioning")) return;

  const current = normalizeTheme(document.documentElement.dataset.theme);
  const nextTheme = current === "dark" ? "light" : "dark";
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const origin = getThemeTransitionOrigin();
  const commitTheme = () => applyTheme(nextTheme);

  if (reducedMotion) {
    commitTheme();
    return;
  }

  root.classList.add("theme-transitioning");
  const finishTransition = () => {
    window.clearTimeout(themeTransitionTimer);
    themeTransitionTimer = 0;
    if (themeClipAnimation) {
      themeClipAnimation.cancel();
      themeClipAnimation = null;
    }
    root.classList.remove("theme-transitioning", "theme-transition-fallback");
  };

  if (typeof document.startViewTransition === "function") {
    const transition = document.startViewTransition(commitTheme);
    // A WebView2 snapshot must never hold the interface after the animation.
    themeTransitionTimer = window.setTimeout(() => {
      try { transition.skipTransition(); } catch { /* Already finished. */ }
      finishTransition();
    }, 800);
    transition.ready.then(() => {
      if (!root.classList.contains("theme-transitioning")) return;
      try {
        themeClipAnimation = root.animate(
          {
            clipPath: [
              `circle(0 at ${origin.x}px ${origin.y}px)`,
              `circle(${origin.radius}px at ${origin.x}px ${origin.y}px)`
            ]
          },
          {
            duration: 460,
            easing: "linear",
            fill: "none",
            pseudoElement: "::view-transition-new(root)"
          }
        );
      } catch {
        try { transition.skipTransition(); } catch { /* Already finished. */ }
        finishTransition();
      }
    }, finishTransition);
    transition.finished.then(finishTransition, finishTransition);
    return;
  }

  root.classList.add("theme-transition-fallback");
  showThemeFallbackRipple(origin);
  requestAnimationFrame(() => {
    commitTheme();
    themeTransitionTimer = window.setTimeout(finishTransition, 480);
  });
}

function openCommunityLink(name) {
  const url = communityLinks[name];
  if (!url) {
    showToast(t("addCommunityUrl", { name }), true);
    return;
  }

  post("openExternal", { url });
}

function setImage(image, fallback, primaryUrl, fallbackText, secondUrl = null) {
  image.draggable = false;
  fallback.textContent = fallbackText;

  if (!primaryUrl) {
    image.removeAttribute("src");
    image.style.display = "none";
    fallback.style.display = "grid";
    return;
  }

  fallback.style.display = "none";
  image.style.display = "block";
  image.dataset.secondTried = "";
  image.onerror = () => {
    if (secondUrl && !image.dataset.secondTried) {
      image.dataset.secondTried = "1";
      image.src = secondUrl;
      return;
    }
    image.style.display = "none";
    fallback.style.display = "grid";
  };
  image.src = primaryUrl;
}

function portraitUrl(name) {
  const file = characterCatalog[name]?.image || `${name}.png`;
  return `https://assets.umm/portraits/${encodeURIComponent(file)}`;
}

function initials(value) {
  const text = String(value || "").trim();
  if (!text) return "MM";
  return text.split(/\s+/).map(part => part[0] || "").join("").slice(0, 3).toUpperCase();
}

function beginHotkeyCapture(item) {
  if (state.macroRunning) return;

  captureTarget = item;
  $("#hotkeyModalTitle").textContent = t("newKey", { name: item.titleKey ? t(item.titleKey) : item.title });
  $("#capturedKey").textContent = "…";
  $("#hotkeyModal").classList.remove("hidden");
  post("setTransientTopMost", { active: true });
}

function endHotkeyCapture() {
  captureTarget = null;
  $("#hotkeyModal").classList.add("hidden");
  post("setTransientTopMost", { active: false });
}

function renderMacroTrigger() {
  const value = macroEditorDocument?.macroTrigger || "";
  $("#macroTriggerValue").textContent = value || t("chooseCustomHotkey");
  $("#macroTriggerClearButton").disabled = !value;
}

function beginMacroTriggerCapture() {
  if (!macroEditorDocument?.canSave || macroRecordingState.recording) return;
  beginHotkeyCapture({ target: "MacroTrigger", title: t("customHotkey") });
}

function macroTriggerValidationMessage(key) {
  const normalized = String(key || "").toLowerCase();
  const reserved = new Set([
    "lbutton", "rbutton", "q", "w", "e", "a", "s", "d", "f",
    "shift", "lshift", "rshift", "wheelup", "wheeldown", "wheelleft", "wheelright"
  ]);
  if (reserved.has(normalized)) return t("macroTriggerGameplayKey");

  const appHotkeys = [
    state.triggerKey, state.comboToggleKey, state.characterToggleKey,
    state.autoDialogueKey, state.interfaceKey, state.recorderHotkey, state.autoLootKey
  ].map(value => String(value || "").toLowerCase());
  if (appHotkeys.includes(normalized)) return t("macroTriggerHotkeyConflict");

  const duplicate = Object.values(characterCatalog).some(character =>
    (character?.combos || []).some(combo =>
      combo.value !== macroEditorDocument?.comboId &&
      String(combo.macroTrigger || "").toLowerCase() === normalized));
  return duplicate ? t("macroTriggerMacroConflict") : "";
}

function commitCapturedHotkey(mappedKey) {
  if (!captureTarget) return;
  $("#capturedKey").textContent = mappedKey;
  if (captureTarget.target === "MacroTrigger") {
    const error = macroTriggerValidationMessage(mappedKey);
    if (error) {
      showToast(error, true);
      return;
    }
    macroEditorDocument.macroTrigger = mappedKey;
    renderMacroTrigger();
  } else {
    post("setHotkey", { target: captureTarget.target, value: mappedKey });
  }
  endHotkeyCapture();
}

function mapKeyboardEvent(event) {
  if (/^F\d{1,2}$/.test(event.key)) return event.key;
  if (/^[a-zA-Z0-9]$/.test(event.key)) return event.key.toUpperCase();

  const map = {
    " ": "Space", "Tab": "Tab", "CapsLock": "CapsLock", "Backspace": "Backspace", "Enter": "Enter",
    "Insert": "Insert", "Delete": "Delete", "Home": "Home", "End": "End", "PageUp": "PgUp", "PageDown": "PgDn",
    "ArrowUp": "Up", "ArrowDown": "Down", "ArrowLeft": "Left", "ArrowRight": "Right",
    "Shift": event.location === 2 ? "RShift" : "LShift",
    "Control": event.location === 2 ? "RControl" : "LControl",
    "Alt": event.location === 2 ? "RAlt" : "LAlt",
    "ContextMenu": "AppsKey"
  };

  if (map[event.key]) return map[event.key];
  if (/^Numpad\d$/.test(event.code)) return event.code;
  const numpadMap = {
    NumpadDecimal: "NumpadDot", NumpadAdd: "NumpadAdd", NumpadSubtract: "NumpadSub",
    NumpadMultiply: "NumpadMult", NumpadDivide: "NumpadDiv", NumpadEnter: "NumpadEnter"
  };
  return numpadMap[event.code] || null;
}

function importDroppedMacroFiles(files) {
  if (state.macroRunning || macroRecordingState.recording) {
    showToast(t("stopBeforeImport"), true);
    return false;
  }
  if (macroEditorDocument || importConflictRequest) {
    showToast(t("closeEditorFirst"), true);
    return false;
  }
  if (!state.character || !characterCatalog[state.character]) {
    showToast(t("selectCharacterFirst"), true);
    return false;
  }
  if (!files.length || files.length > 20 || files.some(file => !/\.ahk$/i.test(file.name))) {
    showToast(t("importDroppedUnsupported"), true);
    return false;
  }
  const webview = window.chrome?.webview;
  if (typeof webview?.postMessageWithAdditionalObjects !== "function") {
    showToast(t("importDroppedNoWebView"), true);
    return false;
  }
  try {
    webview.postMessageWithAdditionalObjects({ action: "importDroppedMacros", character: state.character }, files);
    showToast(t(files.length === 1 ? "importFilesOne" : "importFiles", {
      count: files.length,
      character: characterDisplayName(state.character)
    }));
    return true;
  } catch {
    showToast(t("importDroppedFailed"), true);
    return false;
  }
}

function openMacroImport() {
  if (state.macroRunning) {
    showToast(t("releaseBeforeImportMacro"), true);
    return;
  }

  if (!state.character || !characterCatalog[state.character]) {
    showToast(t("selectCharacterFirst"), true);
    return;
  }

  post("importMacro", { character: state.character });
}

function openMacroCreate() {
  if (macroEditorPending || macroEditorClosing || macroEditorDocument) return;
  if (state.macroRunning) {
    showToast(t("releaseBeforeCreateMacro"), true);
    return;
  }
  if (!state.character || !characterCatalog[state.character]) {
    showToast(t("selectCharacterFirst"), true);
    return;
  }

  macroEditorPending = true;
  renderCharacters();
  if (!post("createMacroDefinition", { character: state.character })) {
    macroEditorPending = false;
    renderCharacters();
  }
}

function openMacroEdit(combo) {
  if (!combo || state.macroRunning || macroEditorPending || macroEditorClosing || macroEditorDocument) return;

  macroEditorPending = true;
  renderCharacters();
  if (!post("loadMacroDefinition", { comboId: combo.value })) {
    macroEditorPending = false;
    renderCharacters();
  }
}

function macroInteger(value, fallback = 0, maximum = Number.MAX_SAFE_INTEGER) {
  const parsed = Number(value);
  if (!Number.isFinite(parsed)) return fallback;
  return Math.min(maximum, Math.max(0, Math.round(parsed)));
}

function normalizeMacroEditorEvent(item) {
  const type = String(item?.type || "").toLowerCase();
  return {
    id: String(item?.id || newMacroEventId()),
    type,
    key: String(item?.key || ""),
    action: String(item?.action || ""),
    durationMs: macroInteger(item?.durationMs, 0, 600000),
    count: macroInteger(item?.count, 0, 1000),
    text: String(item?.text || ""),
    rawId: String(item?.rawId || ""),
    summary: String(item?.summary || ""),
    timingUnknown: item?.timingUnknown !== false,
    children: Array.isArray(item?.children)
      ? item.children.map(normalizeMacroEditorEvent)
      : []
  };
}

function openMacroEditorDocument(document) {
  if (!document || typeof document !== "object") {
    showToast(t("macroEditorInvalid"), true);
    return;
  }
  cancelMacroEditorTransition();

  macroEditorDocument = {
    sessionId: String(document.sessionId || ""),
    mode: document.mode === "create" ? "create" : "edit",
    comboId: String(document.comboId || ""),
    character: String(document.character || ""),
    name: String(document.name || ""),
    description: String(document.description || ""),
    fpsTag: String(document.fpsTag || ""),
    testing: Boolean(document.testing),
    macroTrigger: String(document.macroTrigger || ""),
    canSave: Boolean(document.canSave),
    canEditEvents: Boolean(document.canEditEvents),
    events: Array.isArray(document.events)
      ? document.events.map(normalizeMacroEditorEvent)
      : [],
    warnings: Array.isArray(document.warnings)
      ? document.warnings.map(String)
      : []
  };
  macroEventSelection = new Set();
  macroEventSelectionAnchor = "";
  collapsedMacroLoops = new Set();
  knownMacroLoops = new Set();
  expandedMacroPresses = new Set();
  macroEventClipboard = [];
  macroPreviewRunning = false;
  resetMacroEventHistory();

  const creating = macroEditorDocument.mode === "create";
  const metadataOnly = !creating && !macroEditorDocument.canEditEvents;
  const shell = $("#macroEditorForm");
  shell.classList.remove("details-collapsed", "is-recording");
  updateMacroDetailsToggle(false);
  shell.classList.toggle("is-metadata-only", metadataOnly);
  $("#macroEditorTitle").textContent = creating
    ? t("createMacro")
    : metadataOnly ? t("editMacroDetails") : t("editMacro");
  $("#macroEditorCharacter").textContent = macroEditorDocument.character ? characterDisplayName(macroEditorDocument.character) : "—";
  $("#macroEditorName").value = macroEditorDocument.name;
  $("#macroEditorDescription").value = macroEditorDocument.description;
  $("#macroEditorFpsTag").value = macroEditorDocument.fpsTag;
  $("#macroEditorTestingTag").checked = macroEditorDocument.testing;
  renderMacroTrigger();

  const warning = $("#macroEditorWarning");
  warning.textContent = macroEditorDocument.warnings.join(" ");
  warning.classList.toggle("hidden", macroEditorDocument.warnings.length === 0);

  $("#saveMacroEditorButton").disabled = !macroEditorDocument.canSave;
  $("#saveMacroEditorButton").textContent = creating ? t("createMacro") : t("saveChanges");
  const status = $("#macroEditorStatus");
  status.textContent = macroEditorDocument.canSave ? "" : t("cannotSave");
  status.classList.toggle("hidden", macroEditorDocument.canSave);

  renderMacroEditorEvents();
  $("#macroRecorderPanel").open = false;
  hideMacroTimelineDialogs();
  renderMacroRecorder();
  macroEditorBaseline = macroEditorSnapshot();
  hideMacroUnsavedWarning();
  $("#macroEditorModal").classList.remove("hidden");
  playMacroEditorTransition('opening');
  post("getMacroRecordingState");
  setMacroEditorSaving(false);
  window.setTimeout(() => {
    if (!macroEditorDocument || macroEditorClosing) return;
    $("#macroEditorName").focus();
    if (!creating) $("#macroEditorName").select();
  }, 0);
}

function cancelMacroEditorTransition() {
  macroEditorTransitionSerial++;
  window.clearTimeout(macroEditorTransitionTimer);
  macroEditorTransitionTimer = 0;
  macroEditorTransition?.cancel();
  macroEditorTransition = null;
  macroEditorClosing = false;
  const shell = $('#macroEditorForm');
  shell.classList.remove('is-opening', 'is-closing');
  shell.inert = false;
}

function playMacroEditorTransition(phase, finished = () => {}) {
  cancelMacroEditorTransition();
  const shell = $('#macroEditorForm');
  const serial = macroEditorTransitionSerial;
  macroEditorClosing = phase === 'closing';
  shell.inert = macroEditorClosing;
  shell.classList.add(`is-${phase}`);
  const complete = () => {
    if (serial !== macroEditorTransitionSerial) return;
    cancelMacroEditorTransition();
    finished();
  };
  if (window.matchMedia('(prefers-reduced-motion: reduce)').matches || !shell.animate) {
    complete();
    return;
  }
  const duration = phase === 'opening' ? 180 : 130;
  const frames = phase === 'opening'
    ? [{ opacity: 0 }, { opacity: 1 }]
    : [{ opacity: 1 }, { opacity: 0 }];
  macroEditorTransition = shell.animate(frames, { duration, easing: 'cubic-bezier(.2,.8,.2,1)', fill: 'both' });
  // Keep close completion reliable even if WebView2 skips an animation frame.
  macroEditorTransitionTimer = window.setTimeout(complete, duration + 100);
  macroEditorTransition.finished.then(complete, () => {});
}

function closeMacroEditor(force = false) {
  if (!force) return requestMacroEditorExit();
  if (macroEditorSaving) return false;
  if (macroEditorClosing) return true;
  if (captureTarget) endHotkeyCapture();
  window.cancelAnimationFrame(macroEventAnimationFrame);
  macroEventAnimationFrame = 0;
  macroEditorDocument = null;
  macroEventDragId = "";
  macroEventDragIds = [];
  macroEventSelection = new Set();
  macroEventSelectionAnchor = "";
  collapsedMacroLoops = new Set();
  knownMacroLoops = new Set();
  expandedMacroPresses = new Set();
  macroEventClipboard = [];
  macroPreviewRunning = false;
  macroEditorBaseline = "";
  resetMacroEventHistory();
  macroRecordingBaseline = null;
  hideMacroUnsavedWarning();
  hideMacroTimelineDialogs();
  // The native close handler stops the preview once, after the transition.
  // Sending it here as well duplicated engine cleanup during the animation.
  setMacroEditorSaving(false);
  playMacroEditorTransition('closing', () => {
    $('#macroEditorModal').classList.add('hidden');
    $('#macroEditorForm').classList.remove('is-metadata-only');
    post("closeMacroEditorSession");
  });
  return true;
}

function macroEditorSnapshot() {
  if (!macroEditorDocument) return "";
  const request = macroEditorRequest();
  return JSON.stringify({
    name: request.name,
    description: request.description,
    fpsTag: request.fpsTag,
    testing: request.testing,
    macroTrigger: request.macroTrigger,
    events: request.events
  });
}

function macroEditorHasUnsavedChanges() {
  return Boolean(
    macroEditorDocument?.canSave &&
    macroEditorBaseline &&
    macroEditorSnapshot() !== macroEditorBaseline
  );
}

function showMacroUnsavedWarning(afterDiscard = null) {
  const modal = $("#macroUnsavedModal");
  if (!modal.classList.contains("hidden")) {
    $("#keepEditingMacroButton").focus();
    return;
  }

  macroEditorPendingExitAction = afterDiscard;
  modal.classList.remove("hidden");
  window.setTimeout(() => $("#keepEditingMacroButton").focus(), 0);
}

function hideMacroUnsavedWarning() {
  $("#macroUnsavedModal").classList.add("hidden");
  macroEditorPendingExitAction = null;
}

function keepEditingMacro() {
  hideMacroUnsavedWarning();
  window.setTimeout(() => $("#closeMacroEditorButton").focus(), 0);
}

function discardMacroEditorChanges() {
  const afterDiscard = macroEditorPendingExitAction;
  macroEditorPendingExitAction = null;
  $("#macroUnsavedModal").classList.add("hidden");
  if (!closeMacroEditor(true)) return;
  if (typeof afterDiscard === "function") afterDiscard();
}

function requestMacroEditorExit(afterDiscard = null) {
  finishMacroNoteEdit($('#macroEditorEvents [data-note-field]'));
  if (macroEditorSaving) return false;
  hideMacroTimelineDialogs();
  if (!macroEditorDocument) {
    if (typeof afterDiscard === "function") afterDiscard();
    return true;
  }

  if (macroEditorHasUnsavedChanges()) {
    showMacroUnsavedWarning(afterDiscard);
    return false;
  }

  if (!closeMacroEditor(true)) return false;
  if (typeof afterDiscard === "function") afterDiscard();
  return true;
}

function requestApplicationClose() {
  requestMacroEditorExit(() => post("windowCloseConfirmed"));
}

function setMacroEditorSaving(saving) {
  macroEditorSaving = Boolean(saving);
  const shell = $("#macroEditorForm");
  const saveButton = $("#saveMacroEditorButton");
  shell?.classList.toggle("is-saving", macroEditorSaving);
  if (saveButton) {
    saveButton.disabled = macroEditorSaving || !macroEditorDocument?.canSave;
    if (macroEditorSaving) saveButton.textContent = t("saving");
    else if (macroEditorDocument) {
      saveButton.textContent = macroEditorDocument.mode === "create"
        ? t("createMacro")
        : t("saveChanges");
    }
  }
  syncMacroClearButton();
  renderMacroPreviewButton();
}

function cloneMacroEvents(events) {
  return (events || []).map(item => ({
    ...item,
    children: cloneMacroEvents(item.children || [])
  }));
}

function macroEventHistorySnapshot() {
  return JSON.stringify(cleanMacroEditorEvents(macroEditorDocument?.events || []));
}

function resetMacroEventHistory() {
  macroEventUndoStack = [];
  macroEventRedoStack = [];
  macroEventHistoryKey = "";
  macroEventHistoryTime = 0;
}

function recordMacroEventHistory(key = "change") {
  if (!macroEditorDocument?.canEditEvents) return;
  invalidateMacroPreview();
  const snapshot = macroEventHistorySnapshot();
  const now = performance.now();
  const coalesce = key.startsWith("field:") &&
    key === macroEventHistoryKey && now - macroEventHistoryTime < 700;
  if (!coalesce && macroEventUndoStack.at(-1) !== snapshot) {
    macroEventUndoStack.push(snapshot);
    if (macroEventUndoStack.length > 80) macroEventUndoStack.shift();
  }
  macroEventRedoStack = [];
  macroEventHistoryKey = key;
  macroEventHistoryTime = now;
}

function restoreMacroEventHistory(snapshot) {
  try {
    const parsed = JSON.parse(snapshot);
    if (!Array.isArray(parsed)) return false;
    macroEditorDocument.events = parsed.map(normalizeMacroEditorEvent);
    macroEventSelection = new Set();
    macroEventSelectionAnchor = "";
    invalidateMacroPreview();
    renderMacroEditorEvents();
    return true;
  } catch {
    return false;
  }
}

function undoMacroEditorEvents() {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || macroEditorClosing || !macroEventUndoStack.length) return;
  const current = macroEventHistorySnapshot();
  const previous = macroEventUndoStack.pop();
  if (!restoreMacroEventHistory(previous)) return;
  macroEventRedoStack.push(current);
  macroEventHistoryKey = "";
  macroEventHistoryTime = 0;
}

function redoMacroEditorEvents() {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || macroEditorClosing || !macroEventRedoStack.length) return;
  const current = macroEventHistorySnapshot();
  const next = macroEventRedoStack.pop();
  if (!restoreMacroEventHistory(next)) return;
  macroEventUndoStack.push(current);
  macroEventHistoryKey = "";
  macroEventHistoryTime = 0;
}

function recordedTransitionsToMacroEvents(transitions) {
  const events = [];
  let previousOffset = 0;

  (transitions || []).forEach((transition, index) => {
    const offset = macroInteger(transition?.offsetMs, previousOffset, Number.MAX_SAFE_INTEGER);
    let delay = Math.max(0, offset - previousOffset);
    let delayPart = 0;
    while (delay > 0) {
      const durationMs = Math.min(600000, delay);
      events.push({
        id: `recorded_delay_${index}_${delayPart}_${newMacroEventId()}`,
        type: "delay",
        durationMs,
        children: []
      });
      delay -= durationMs;
      delayPart++;
    }

    const key = String(transition?.key || "");
    const action = ["down", "up", "tap"].includes(transition?.action)
      ? transition.action
      : "tap";
    events.push({
      id: `recorded_input_${index}_${newMacroEventId()}`,
      type: "input",
      key,
      action,
      durationMs: 0,
      children: []
    });
    previousOffset = offset;
  });

  return events;
}

function applyMacroRecordingSnapshot(snapshot) {
  if (!snapshot || typeof snapshot !== "object") return;

  const wasRecording = macroRecordingState.recording;
  const nextSettings = snapshot.settings && typeof snapshot.settings === "object"
    ? snapshot.settings
    : macroRecordingState.settings;
  macroRecordingState = {
    available: Boolean(snapshot.available),
    recording: Boolean(snapshot.recording),
    sessionId: String(snapshot.sessionId || ""),
    elapsedMs: macroInteger(snapshot.elapsedMs, 0, Number.MAX_SAFE_INTEGER),
    capacityTrimmed: Boolean(snapshot.capacityTrimmed),
    settings: {
      lastWindowEnabled: nextSettings.lastWindowEnabled !== false,
      windowSeconds: Math.max(1, macroInteger(nextSettings.windowSeconds, 30, 600)),
      toggleHotkey: String(nextSettings.toggleHotkey || state.recorderHotkey || "F7"),
      allowedKeys: Array.isArray(nextSettings.allowedKeys)
        ? nextSettings.allowedKeys.map(String)
        : []
    },
    transitions: Array.isArray(snapshot.transitions) ? snapshot.transitions : []
  };

  if (macroEditorDocument?.canEditEvents) {
    if (macroRecordingState.recording && !wasRecording) {
      recordMacroEventHistory("recording");
      macroRecordingBaseline = cloneMacroEvents(macroEditorDocument.events);
    }

    if (macroRecordingBaseline && (macroRecordingState.recording || wasRecording)) {
      macroEditorDocument.events = [
        ...cloneMacroEvents(macroRecordingBaseline),
        ...recordedTransitionsToMacroEvents(macroRecordingState.transitions)
      ];
      renderMacroEditorEvents();
    }

    if (!macroRecordingState.recording && wasRecording) {
      macroRecordingBaseline = null;
    }
  }

  renderMacroRecorder();
}

function renderMacroRecorderKeys() {
  const container = $("#macroRecorderKeys");
  if (!container) return;
  if (container.dataset.initialized === "1") {
    macroEditorKeys.forEach(([, label], index) => {
      const span = container.querySelectorAll(".macro-recorder-key-chip span")[index];
      if (span) span.textContent = t(label);
    });
    return;
  }
  container.dataset.initialized = "1";
  container.innerHTML = macroEditorKeys.map(([value, label]) => `
    <label class="macro-recorder-key-chip">
      <input type="checkbox" value="${escapeHtml(value)}" />
      <span>${escapeHtml(t(label))}</span>
    </label>`).join("");
}

function renderMacroRecorder() {
  const panel = $("#macroRecorderPanel");
  if (!panel) return;
  renderMacroRecorderKeys();

  const settings = macroRecordingState.settings;
  panel.classList.toggle("is-recording", macroRecordingState.recording);
  if (macroRecordingState.recording) panel.open = true;
  $("#macroEditorForm")?.classList.toggle("is-recording", macroRecordingState.recording);
  const toggle = $("#macroRecorderToggleButton");
  toggle.textContent = macroRecordingState.recording ? t("stopRecording") : t("startRecording");
  toggle.disabled = !macroEditorDocument?.canEditEvents || !macroRecordingState.available;

  const seconds = Math.max(0, Math.round(macroRecordingState.elapsedMs / 1000));
  const count = macroRecordingState.transitions.length;
  $("#macroRecorderStatus").textContent = macroRecordingState.recording
    ? t("recordingStatus", { seconds, count })
    : count ? t("stoppedStatus", { count }) : t("readyStatus", { hotkey: settings.toggleHotkey });
  $("#macroRecorderLastWindow").checked = settings.lastWindowEnabled;
  $("#macroRecorderLastWindow").disabled = macroRecordingState.recording;
  $("#macroRecorderWindowSeconds").value = settings.windowSeconds;
  $("#macroRecorderWindowSeconds").disabled = !settings.lastWindowEnabled || macroRecordingState.recording;
  const allowed = new Set(settings.allowedKeys);
  $$("#macroRecorderKeys input[type='checkbox']").forEach(input => {
    input.checked = allowed.has(input.value);
    input.disabled = macroRecordingState.recording;
  });
  $$(".macro-recorder-key-actions button").forEach(button => {
    button.disabled = macroRecordingState.recording;
  });

  const warning = $("#macroEditorWarning");
  if (macroRecordingState.capacityTrimmed && warning) {
    const recorderWarning = t("recordingLimitWarning");
    if (!warning.textContent.includes(recorderWarning)) {
      warning.textContent = `${warning.textContent} ${recorderWarning}`.trim();
    }
    warning.classList.remove("hidden");
  }
  syncMacroClearButton();
  renderMacroPreviewButton();
}

function collectMacroRecordingSettings() {
  return {
    lastWindowEnabled: $("#macroRecorderLastWindow").checked,
    windowSeconds: Math.max(1, macroInteger($("#macroRecorderWindowSeconds").value, 30, 600)),
    toggleHotkey: macroRecordingState.settings.toggleHotkey,
    allowedKeys: $$("#macroRecorderKeys input:checked").map(input => input.value)
  };
}

function queueMacroRecordingSettings() {
  sendMacroRecordingSettingsNow();
}

function sendMacroRecordingSettingsNow() {
  return post("setMacroRecordingSettings", collectMacroRecordingSettings());
}

function newMacroEventId() {
  const suffix = globalThis.crypto?.randomUUID?.().replaceAll("-", "").slice(0, 12)
    || `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;
  return `event_${suffix}`;
}

function createMacroEvent(type) {
  if (type === "delay") {
    return { id: newMacroEventId(), type, durationMs: 100, children: [] };
  }
  if (type === "loop") {
    return { id: newMacroEventId(), type, count: 2, children: [] };
  }
  if (type === "note") {
    return { id: newMacroEventId(), type, text: t("newNote"), children: [] };
  }
  return {
    id: newMacroEventId(),
    type: "input",
    key: "LButton",
    action: "tap",
    durationMs: 30,
    children: []
  };
}

function findMacroEvent(eventId, events = macroEditorDocument?.events || [], depth = 0, parentLoop = null) {
  for (let index = 0; index < events.length; index++) {
    const item = events[index];
    if (item.id === eventId) return { item, list: events, index, depth, parentLoop };
    if (item.type === "loop") {
      const nested = findMacroEvent(eventId, item.children, depth + 1, item);
      if (nested) return nested;
    }
  }
  return null;
}

function flattenMacroEvents(events = macroEditorDocument?.events || [], result = []) {
  for (const item of events) {
    result.push(item);
    if (item.type === "loop") flattenMacroEvents(item.children || [], result);
  }
  return result;
}

function pruneMacroEventSelection() {
  const validIds = new Set(flattenMacroEvents().map(item => item.id));
  macroEventSelection = new Set([...macroEventSelection].filter(id => validIds.has(id)));
  if (!validIds.has(macroEventSelectionAnchor)) macroEventSelectionAnchor = "";
  collapsedMacroLoops = new Set([...collapsedMacroLoops].filter(id => validIds.has(id)));
}

function syncMacroEventSelectionClasses() {
  $$("#macroEditorEvents .macro-event-card[data-event-id]").forEach(card => {
    const selected = macroEventSelection.has(card.dataset.eventId);
    card.classList.toggle("is-selected", selected);
    card.setAttribute("aria-selected", String(selected));
  });
  $$("#macroEditorEvents .macro-press-card").forEach(group => {
    const selected = Array.from(group.querySelectorAll('[data-event-id]')).some(card => macroEventSelection.has(card.dataset.eventId));
    group.classList.toggle('is-selected', selected);
    group.querySelector('.macro-press-header').setAttribute('aria-selected', String(selected));
  });
  syncMacroSequenceSelection();
  syncMacroTimingSelection();
  syncMacroClearButton();
}

function syncMacroClearButton() {
  const button = $('#macroClearAllButton');
  button.textContent = macroEventSelection.size > 1 ? t('clearSelected') : t('clearAll');
  button.disabled = !macroEditorDocument?.canEditEvents || !countMacroEvents() ||
    macroRecordingState.recording || macroEditorSaving || macroEditorClosing;
}

function syncMacroTimingSelection() {
  for (const segment of $$('#macroTimingBar [data-timing-event]')) {
    const ids = macroTimingEventIds.get(segment.dataset.timingEvent) || [];
    const selected = ids.some(id => macroEventSelection.has(id));
    segment.classList.toggle('is-selected', selected);
    segment.setAttribute('aria-pressed', String(selected));
  }
}

function macroSequenceKey(key) {
  return String(key || "").trim().toLowerCase();
}

function buildMacroSequence(events, ancestorIds = []) {
  const steps = [];
  const held = new Map();
  let elapsed = 0;
  const advance = duration => { elapsed = Math.min(Number.MAX_SAFE_INTEGER, elapsed + duration); };
  const markAttack = (step, duration, pending = false) => {
    if (step.key !== "lbutton") return;
    step.symbol = duration >= macroSequenceChargeThresholdMs ? "C" : "N";
    step.title = t(pending ? "attackSummaryPending" : "attackSummary", {
      type: t(step.symbol === "C" ? "chargedAttack" : "normalAttack"),
      duration
    });
  };

  for (const item of events || []) {
    const duration = Math.max(0, Number(item.durationMs) || 0);
    if (item.type === "delay") { advance(duration); continue; }
    if (item.type === "note") continue;
    if (item.type === "loop") {
      const nested = buildMacroSequence(item.children, [...ancestorIds, item.id]);
      const count = Math.max(0, Math.round(Number(item.count) || 0));
      steps.push({ kind: "loop", symbol: count ? `×${count}` : "×∞", title: count ? t("repeatTimes", { count }) : t("untilTriggerReleased"),
        eventIds: [item.id], ancestorIds, children: nested.steps });
      advance(nested.durationMs * (count || 1));
      continue;
    }
    if (item.type === "raw") {
      steps.push({ kind: "action", symbol: "?", title: item.summary || t("advancedStepUnknown"),
        eventIds: [item.id], ancestorIds, key: "" });
      continue;
    }
    if (item.type !== "input") continue;
    const key = macroSequenceKey(item.key);
    const action = item.action || "tap";
    if (action === "up") {
      const previous = held.get(key);
      if (previous) {
        previous.step.eventIds.push(item.id);
        markAttack(previous.step, elapsed - previous.started);
        held.delete(key);
      }
      continue;
    }
    if (action === "down" && held.has(key)) {
      held.get(key).step.eventIds.push(item.id);
      continue;
    }
    const dash = key === "rbutton" || /^(?:l|r)?shift$/.test(key);
    const symbol = key === "lbutton" ? "N" : dash ? "D" :
      String(item.key || "?").length === 1 ? String(item.key).toUpperCase() : String(item.key || "?");
    const step = { kind: "action", symbol, key, title: t(dash ? "dashInput" : "inputKey", { key: item.key }),
      eventIds: [item.id], ancestorIds };
    steps.push(step);
    if (action === "down") held.set(key, { step, started: elapsed });
    else {
      markAttack(step, duration);
      if (key !== "wheelup" && key !== "wheeldown") advance(duration);
    }
  }
  for (const previous of held.values()) markAttack(previous.step, elapsed - previous.started, true);

  const grouped = [];
  for (const step of steps) {
    const previous = grouped[grouped.length - 1];
    if (step.kind === "action" && step.key === "lbutton" && step.symbol === "N" &&
        previous?.kind === "action" && previous.key === "lbutton" && previous.symbol === "N") {
      previous.count = (previous.count || 1) + 1;
      previous.eventIds.push(...step.eventIds);
      previous.title = t("normalAttacks", { count: previous.count });
    } else grouped.push(step);
  }
  return { steps: grouped, durationMs: elapsed };
}

function renderMacroSequence() {
  const strip = $("#macroSequenceTokens");
  if (!strip) return;
  macroSequenceTokenMap = new Map();
  const steps = buildMacroSequence(macroEditorDocument?.events || []).steps;
  const button = step => {
    const id = `sequence_${macroSequenceTokenMap.size}`;
    macroSequenceTokenMap.set(id, step);
    const label = step.count > 1 ? `${step.count}${step.symbol}` : step.symbol;
    return `<button type="button" class="macro-summary-step macro-symbol-${["N", "C", "D"].includes(step.symbol) ? step.symbol.toLowerCase() : "other"}" data-sequence-step="${id}" title="${escapeHtml(step.title)}" aria-label="${escapeHtml(step.title)}${escapeHtml(t("selectTimelineEvents"))}">${escapeHtml(label)}</button>`;
  };
  const render = list => list.map(step => step.kind === "loop"
    ? `<span class="macro-summary-loop"><span class="macro-summary-bracket" aria-hidden="true">[</span>${render(step.children)}<span class="macro-summary-bracket" aria-hidden="true">]</span>${button(step)}</span>`
    : button(step)).join('<span class="macro-summary-arrow" aria-hidden="true">→</span>');
  strip.innerHTML = steps.length ? render(steps) : `<span class="macro-summary-empty">${escapeHtml(t("addInputsToSeeSequence"))}</span>`;
  syncMacroSequenceSelection();
}

function syncMacroSequenceSelection() {
  $$("[data-sequence-step]").forEach(button => {
    const step = macroSequenceTokenMap.get(button.dataset.sequenceStep);
    const selected = Boolean(step?.eventIds.some(id => macroEventSelection.has(id)));
    button.classList.toggle("is-selected", selected);
    button.setAttribute("aria-pressed", String(selected));
  });
}

function navigateMacroSequenceStep(tokenId) {
  const step = macroSequenceTokenMap.get(tokenId);
  if (!step || !macroEditorDocument?.canEditEvents) return;
  let unfolded = false;
  step.ancestorIds.forEach(id => { if (collapsedMacroLoops.delete(id)) unfolded = true; });
  const wanted = new Set(step.eventIds);
  $("#macroEditorEvents").querySelectorAll('[data-press-start]').forEach(group => {
    const location = findMacroEvent(group.dataset.pressStart);
    const press = location && macroPressGroupAt(location.list, location.index);
    if (press?.items.some(item => wanted.has(item.id)) && !expandedMacroPresses.has(group.dataset.pressStart)) {
      expandedMacroPresses.add(group.dataset.pressStart);
      unfolded = true;
    }
  });
  if (unfolded) renderMacroEditorEvents();
  const ids = step.eventIds.filter(id => findMacroEvent(id));
  if (!ids.length) return;
  macroEventSelection = new Set(ids);
  macroEventSelectionAnchor = ids[0];
  syncMacroEventSelectionClasses();
  const card = $("#macroEditorEvents").querySelector(`[data-event-id="${CSS.escape(ids[0])}"]`);
  if (!card) return;
  card.scrollIntoView({ block: "center", behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth" });
  card.focus({ preventScroll: true });
}

function selectMacroEvent(eventId, { additive = false, range = false } = {}) {
  if (!findMacroEvent(eventId)) return;
  const flattened = flattenMacroEvents();
  if (range && macroEventSelectionAnchor) {
    const anchorIndex = flattened.findIndex(item => item.id === macroEventSelectionAnchor);
    const targetIndex = flattened.findIndex(item => item.id === eventId);
    if (anchorIndex >= 0 && targetIndex >= 0) {
      if (!additive) macroEventSelection.clear();
      const start = Math.min(anchorIndex, targetIndex);
      const end = Math.max(anchorIndex, targetIndex);
      flattened.slice(start, end + 1).forEach(item => macroEventSelection.add(item.id));
    }
  } else if (additive) {
    if (macroEventSelection.has(eventId)) macroEventSelection.delete(eventId);
    else macroEventSelection.add(eventId);
    macroEventSelectionAnchor = eventId;
  } else {
    macroEventSelection = new Set([eventId]);
    macroEventSelectionAnchor = eventId;
  }
  syncMacroEventSelectionClasses();
}

function countMacroEvents(events = macroEditorDocument?.events || []) {
  return events.reduce(
    (total, item) => total + 1 + (item.type === "loop" ? countMacroEvents(item.children) : 0),
    0
  );
}

function calculateMacroDuration(events = macroEditorDocument?.events || []) {
  let milliseconds = 0n;
  let indefinite = false;
  let unknown = false;

  for (const item of events) {
    if (item.type === "delay" || (item.type === "input" && item.action === "tap" &&
        item.key !== "WheelUp" && item.key !== "WheelDown")) {
      const maximum = item.type === "input" ? 10000 : 600000;
      milliseconds += BigInt(macroInteger(item.durationMs, 0, maximum));
      continue;
    }

    if (item.type === "loop") {
      const nested = calculateMacroDuration(item.children || []);
      unknown ||= nested.unknown;
      if (Number(item.count) === 0 || nested.indefinite) {
        indefinite = true;
      } else {
        const count = BigInt(Math.max(1, macroInteger(item.count, 1, 1000)));
        milliseconds += nested.milliseconds * count;
      }
      continue;
    }

    if (item.type === "raw" && item.timingUnknown !== false) unknown = true;
  }

  return { milliseconds, indefinite, unknown };
}

function formatMacroDuration(milliseconds) {
  if (milliseconds < 1000n) return `${milliseconds} ms`;

  const totalSeconds = milliseconds / 1000n;
  const remainingMilliseconds = milliseconds % 1000n;
  const decimal = remainingMilliseconds === 0n
    ? ""
    : `.${remainingMilliseconds.toString().padStart(3, "0").replace(/0+$/, "")}`;
  if (totalSeconds < 60n) return `${totalSeconds}${decimal} s`;

  const seconds = totalSeconds % 60n;
  const totalMinutes = totalSeconds / 60n;
  const secondsText = `${seconds.toString().padStart(2, "0")}${decimal}s`;
  if (totalMinutes < 60n) return `${totalMinutes}m ${secondsText}`;

  const minutes = totalMinutes % 60n;
  const totalHours = totalMinutes / 60n;
  if (totalHours < 24n) {
    return `${totalHours}h ${minutes.toString().padStart(2, "0")}m ${secondsText}`;
  }

  const days = totalHours / 24n;
  const hours = totalHours % 24n;
  return `${days}d ${hours.toString().padStart(2, "0")}h ${minutes.toString().padStart(2, "0")}m`;
}

function renderMacroEditorDuration() {
  const durationElement = $("#macroEditorDuration");
  const valueElement = $("#macroEditorTotalDuration");
  if (!durationElement || !valueElement) return;

  const duration = calculateMacroDuration();
  durationElement.classList.toggle("is-indefinite", duration.indefinite);
  durationElement.classList.toggle("is-estimate", !duration.indefinite && duration.unknown);

  if (duration.indefinite) {
    valueElement.textContent = t("untilRelease");
    durationElement.title = t("untilReleaseTitle");
  } else if (duration.unknown) {
    const knownDuration = formatMacroDuration(duration.milliseconds);
    valueElement.textContent = duration.milliseconds > 0n ? `≥ ${knownDuration}` : t("variable");
    durationElement.title = duration.milliseconds > 0n
      ? t("advancedHiddenTimingKnown", { duration: duration.milliseconds })
      : t("advancedHiddenTimingVariable");
  } else {
    valueElement.textContent = formatMacroDuration(duration.milliseconds);
    durationElement.title = t("exactTimeTitle", { duration: duration.milliseconds });
  }
}

function macroKeyOptions(selected) {
  return macroEditorKeys.map(([value, label]) =>
    `<option value="${escapeHtml(value)}"${value === selected ? " selected" : ""}>${escapeHtml(t(label))}</option>`
  ).join("");
}

function macroActionOptions(selected, wheelOnly = false) {
  const actions = wheelOnly
    ? [["tap", t("scrollAction")]]
    : [["tap", t("tapAction")], ["down", t("holdDown")], ["up", t("releaseAction")]];
  return actions.map(([value, label]) =>
    `<option value="${value}"${value === selected ? " selected" : ""}>${escapeHtml(label)}</option>`
  ).join("");
}

function isCompactMacroEvent(item) {
  return item?.type === "input" || item?.type === "delay" || item?.type === "note";
}

// A presentation group only: its source events remain separate for execution/save/history.
function macroPressGroupAt(events, index) {
  const down = events[index];
  if (down?.type !== 'input' || down.action !== 'down') return null;
  let end = index + 1, durationMs = 0;
  while (events[end]?.type === 'delay') {
    durationMs += Math.max(0, Number(events[end].durationMs) || 0);
    end++;
  }
  const up = events[end];
  if (end === index + 1 || up?.type !== 'input' || up.action !== 'up' || up.key !== down.key) return null;
  return { items: events.slice(index, end + 1), start: index, end, durationMs, key: down.key };
}

function macroEventCards(events, depth, parentLoopId = '') {
  let html = '';
  for (let index = 0; index < events.length; index++) {
    const item = events[index], group = macroPressGroupAt(events, index);
    if (!group) { html += macroEventCard(item, events, index, depth); continue; }
    const expanded = expandedMacroPresses.has(item.id);
    const detailsId = 'press_' + item.id;
    html += `<section class="macro-press-card${expanded ? ' is-expanded' : ''}" data-press-start="${escapeHtml(item.id)}">
      <div class="macro-press-header" tabindex="0" role="group" aria-label="${escapeHtml(t("pressSummaryLong", { key: group.key, duration: group.durationMs }))}">
        <span class="macro-drag-handle" draggable="true" title="${escapeHtml(t("dragPressHelp"))}" aria-label="${escapeHtml(t("dragPress"))}">⋮⋮</span>
        <span class="macro-event-number">#${macroEventNumbers.get(item.id)}–${macroEventNumbers.get(group.items.at(-1).id)}</span>
        <strong class="macro-press-label">${escapeHtml(t("pressSummary", { key: group.key, duration: group.durationMs }))}</strong>
        <button type="button" class="macro-event-action fold" data-press-command="expand" aria-expanded="${expanded}" aria-controls="${escapeHtml(detailsId)}" title="${escapeHtml(expanded ? t("hideOriginalPress") : t("showOriginalPress"))}" aria-label="${escapeHtml(expanded ? t("collapsePress") : t("expandPress"))}">${expanded ? '▾' : '▸'}</button>
        <div class="macro-event-actions">
          <button type="button" class="macro-event-action duplicate" data-press-command="duplicate" title="${escapeHtml(t("duplicatePress"))}">⧉</button>
          <button type="button" class="macro-event-action delete" data-press-command="delete" title="${escapeHtml(t("deletePress"))}">×</button>
        </div>
      </div>
      <div class="macro-press-details" id="${escapeHtml(detailsId)}">${group.items.map((event, offset) => macroEventCard(event, events, index + offset, depth)).join('')}</div>
    </section>`;
    index = group.end;
  }
  return html;
}

function selectMacroPress(startId, additive = false) {
  const location = findMacroEvent(startId);
  const group = location && macroPressGroupAt(location.list, location.index);
  if (!group) return null;
  if (!additive) macroEventSelection.clear();
  const remove = additive && group.items.every(item => macroEventSelection.has(item.id));
  group.items.forEach(item => remove ? macroEventSelection.delete(item.id) : macroEventSelection.add(item.id));
  macroEventSelectionAnchor = startId;
  syncMacroEventSelectionClasses();
  return { location, group };
}

function handleMacroPressCommand(startId, command) {
  if (command === 'expand') {
    if (expandedMacroPresses.has(startId)) expandedMacroPresses.delete(startId);
    else expandedMacroPresses.add(startId);
    renderMacroEditorEvents();
    $("#macroEditorEvents").querySelector(`[data-press-start="${CSS.escape(startId)}"] [data-press-command="expand"]`)?.focus();
    return;
  }
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving) return;
  const press = selectMacroPress(startId);
  if (!press) return;
  const { location, group } = press;
  if (command === 'duplicate') { duplicateMacroEditorEvent(startId); return; }
  if (command === 'delete') {
    recordMacroEventHistory('delete-press');
    location.list.splice(location.index, group.items.length);
    renderMacroEditorEvents();
    return;
  }
  if (command !== 'up' && command !== 'down') return;
  const neighborIndex = command === 'up' ? group.start - 1 : group.end + 1;
  if (neighborIndex < 0 || neighborIndex >= location.list.length) return;
  let targetIndex = neighborIndex;
  for (let index = 0; index <= neighborIndex; index++) {
    const neighbor = macroPressGroupAt(location.list, index);
    if (neighbor && neighbor.end >= neighborIndex) {
      targetIndex = command === 'up' ? index : neighbor.end;
      break;
    }
    if (neighbor) index = neighbor.end;
  }
  const target = findMacroEvent(location.list[targetIndex].id);
  const previousLayout = captureMacroEventLayout();
  applyMacroEventDrop({ sources: group.items.map(item => findMacroEvent(item.id)), destination: { list: location.list }, target, placeAfter: command === 'down' });
  renderMacroEditorEvents({ previousLayout });
}

function updateMacroPressLabels() {
  for (const card of $$('#macroEditorEvents [data-press-start]')) {
    const location = findMacroEvent(card.dataset.pressStart);
    const group = location && macroPressGroupAt(location.list, location.index);
    if (!group) { renderMacroEditorEvents(); return; }
    card.querySelector('.macro-press-label').textContent = t("pressSummary", { key: group.key, duration: group.durationMs });
    card.querySelector('.macro-press-header').setAttribute('aria-label', t("pressSummaryLong", { key: group.key, duration: group.durationMs }));
  }
}

function renderMacroTimingBar() {
  const segments = [];
  const visit = events => {
    for (let index = 0; index < events.length; index++) {
      const item = events[index], press = macroPressGroupAt(events, index);
      const duration = press ? BigInt(Math.round(press.durationMs)) : calculateMacroDuration([item]);
      segments.push({ item, milliseconds: typeof duration === 'bigint' ? duration : duration.milliseconds,
        indefinite: Boolean(duration.indefinite), unknown: Boolean(duration.unknown), press });
      if (press) index = press.end;
    }
  };
  visit(macroEditorDocument?.events || []);
  const total = segments.reduce((sum, segment) => sum + segment.milliseconds, 0n);
  const anyVariable = segments.some(segment => segment.indefinite || segment.unknown);
  // Finite configured durations share the available width proportionally; instant events are thin markers.
  $('#macroTimeScaleLabel').textContent = anyVariable ? t("knownTimeVariable") : t("configuredDurations");
  macroTimingEventIds = new Map(segments.map(({ item, press }) => [item.id,
    press ? press.items.map(event => event.id) : macroEventTreeIds(item)]));
  $('#macroTimingBar').innerHTML = segments.map(({ item, milliseconds, indefinite, unknown, press }) => {
    const label = press ? t("pressSummaryPlain", { key: press.key }) : item.type === 'input' ? item.key : t(item.type);
    const detail = indefinite ? t("timingIndefinite") : unknown ? t("timingVariableKnown", { duration: milliseconds }) : `${milliseconds} ms`;
    const title = `#${macroEventNumbers.get(item.id)} · ${label} · ${detail}`;
    const weight = total > 0n ? Number(milliseconds) / Number(total) : 0;
    return `<button type="button" class="macro-timing-segment${milliseconds === 0n ? ' is-instant' : ''}" data-timing-event="${escapeHtml(item.id)}" data-event-type="${item.type}" style="flex-grow:${weight}" title="${escapeHtml(title)}" aria-label="${escapeHtml(title)}"></button>`;
  }).join('');
  syncMacroTimingSelection();
}

function navigateMacroTimingEvent(id) {
  const location = findMacroEvent(id);
  if (!location) return;
  for (let parent = location.parentLoop; parent; parent = findMacroEvent(parent.id)?.parentLoop) collapsedMacroLoops.delete(parent.id);
  const group = macroPressGroupAt(location.list, location.index);
  if (group) expandedMacroPresses.add(id);
  renderMacroEditorEvents();
  selectMacroEvent(id);
  const card = $('#macroEditorEvents').querySelector(`[data-event-id="${CSS.escape(id)}"]`);
  card?.scrollIntoView({ block: 'center', behavior: 'smooth' });
  card?.focus({ preventScroll: true });
}

function macroEventCard(item, list, index, depth) {
  const eventNumber = macroEventNumbers.get(item.id);
  const dragHandle = `<span class="macro-drag-handle" draggable="true" title="${escapeHtml(t("dragToReorderEvent"))}" aria-label="${escapeHtml(t("dragEvent", { number: eventNumber }))}">⋮⋮</span><span class="macro-event-number">#${eventNumber}</span>`;
  const selected = macroEventSelection.has(item.id);
  const folded = item.type === "loop" && collapsedMacroLoops.has(item.id);
  const foldLabel = folded ? t("expandLoop") : t("foldLoop");
  const foldControl = item.type === "loop"
    ? `<button class="macro-event-action fold" type="button" data-event-command="fold" title="${escapeHtml(foldLabel)}" aria-label="${escapeHtml(foldLabel)}" aria-expanded="${!folded}"><span class="macro-fold-chevron" aria-hidden="true"></span></button>`
    : "";
  const controls = `
    <div class="macro-event-actions">
      <button class="macro-event-action duplicate" type="button" data-event-command="duplicate" title="${escapeHtml(t("duplicateEventShortcut"))}" aria-label="${escapeHtml(t("duplicateEvent"))}">⧉</button>
      <button class="macro-event-action delete" type="button" data-event-command="delete" title="${escapeHtml(t("deleteEvent"))}">×</button>
    </div>`;

  if (item.type === "delay") {
    return `<article class="macro-event-card${selected ? " is-selected" : ""}" data-event-id="${escapeHtml(item.id)}" data-event-type="delay" aria-selected="${selected}">
      ${dragHandle}
      <div class="macro-event-main">
        <div class="macro-event-title"><strong>${escapeHtml(t("delay"))}</strong><small>${escapeHtml(t("delayHelp"))}</small></div>
        <div class="macro-event-fields">
          <label>${escapeHtml(t("duration"))} <input type="number" min="1" max="600000" step="1" value="${Math.max(1, Math.round(item.durationMs || 1))}" data-event-field="durationMs" /></label>
          <span class="macro-event-unit">${escapeHtml(t("milliseconds"))}</span>
        </div>
      </div>${controls}</article>`;
  }

  if (item.type === "loop") {
    const untilReleased = Number(item.count) === 0;
    const nestedCards = macroEventCards(item.children, depth + 1, item.id);
    const loopButtons = depth < 3
      ? `<button type="button" data-loop-add="input">${escapeHtml(t("input"))}</button>
         <button type="button" data-loop-add="delay">${escapeHtml(t("delay"))}</button>
         <button type="button" data-loop-add="loop">${escapeHtml(t("loop"))}</button>
         <button type="button" data-loop-add="note">${escapeHtml(t("note"))}</button>`
      : `<button type="button" data-loop-add="input">${escapeHtml(t("input"))}</button>
         <button type="button" data-loop-add="delay">${escapeHtml(t("delay"))}</button>
         <button type="button" data-loop-add="note">${escapeHtml(t("note"))}</button>`;
    return `<article class="macro-event-card${selected ? " is-selected" : ""}${folded ? " is-folded" : ""}" data-event-id="${escapeHtml(item.id)}" data-event-type="loop" aria-selected="${selected}">
      ${dragHandle}
      <div class="macro-event-main">
        <div class="macro-event-title">${foldControl}<strong>${escapeHtml(t("loop"))}</strong><small>${escapeHtml(t("loopHelp"))}</small></div>
        <div class="macro-event-fields">
          <label>${escapeHtml(t("mode"))} <select data-event-field="loopMode">
            <option value="finite"${untilReleased ? "" : " selected"}>${escapeHtml(t("repeatCount"))}</option>
            <option value="infinite"${untilReleased ? " selected" : ""}>${escapeHtml(t("untilTriggerReleased"))}</option>
          </select></label>
          ${untilReleased ? "" : `<label>${escapeHtml(t("times"))} <input type="number" min="1" max="1000" step="1" value="${Math.max(1, Math.round(item.count || 2))}" data-event-field="count" /></label>`}
        </div>
      </div>${controls}
      <div class="macro-loop-body" data-event-container="${escapeHtml(item.id)}">
        <div class="macro-loop-events">${nestedCards}</div>
        ${item.children.length ? "" : `<div class="macro-loop-empty">${escapeHtml(t("loopEmpty"))}</div>`}
        <div class="macro-loop-add" data-loop-parent="${escapeHtml(item.id)}">${loopButtons}</div>
      </div>
    </article>`;
  }

  if (item.type === "note") {
    return `<article class="macro-event-card${selected ? " is-selected" : ""}" data-event-id="${escapeHtml(item.id)}" data-event-type="note" aria-selected="${selected}">
      ${dragHandle}
      <div class="macro-event-main">
        ${macroNoteLabel(item.text)}
      </div>${controls}</article>`;
  }

  if (item.type === "raw") {
    return `<article class="macro-event-card${selected ? " is-selected" : ""}" data-event-id="${escapeHtml(item.id)}" data-event-type="raw" aria-selected="${selected}">
      ${dragHandle}
      <div class="macro-event-main">
        <div class="macro-event-title"><strong>${escapeHtml(t("advancedStep"))}</strong><small>${escapeHtml(t("advancedStepHelp"))}</small></div>
        <span class="macro-raw-summary">${escapeHtml(item.summary || t("preservedAdvancedAction"))}</span>
        <span class="macro-raw-lock">${escapeHtml(t("advancedStepNote"))}</span>
      </div>${controls}</article>`;
  }

  const wheelOnly = item.key === "WheelUp" || item.key === "WheelDown";

  const showDuration = item.action === "tap" && !wheelOnly;
  return `<article class="macro-event-card${selected ? " is-selected" : ""}" data-event-id="${escapeHtml(item.id)}" data-event-type="input" aria-selected="${selected}">
    ${dragHandle}
    <div class="macro-event-main">
      <div class="macro-event-title"><strong>${escapeHtml(t("input"))}</strong><small>${escapeHtml(t("inputHelp"))}</small></div>
      <div class="macro-event-fields">
        <label>${escapeHtml(t("control"))} <select data-event-field="key">${macroKeyOptions(item.key || "LButton")}</select></label>
        <label>${escapeHtml(t("action"))} <select data-event-field="action">${macroActionOptions(item.action || "tap", wheelOnly)}</select></label>
        ${showDuration ? `<label>${escapeHtml(t("hold"))} <input type="number" min="0" max="10000" step="1" value="${macroInteger(item.durationMs, 0, 10000)}" data-event-field="durationMs" /></label><span class="macro-event-unit">${escapeHtml(t("msUnit"))}</span>` : ""}
      </div>
    </div>${controls}</article>`;
}

function macroNoteLabel(text) {
  const noteText = text || t('untitledNote');
  return `<button type="button" class="macro-note-label" data-note-edit title="${escapeHtml(t("clickToEditNote"))}" aria-label="${escapeHtml(t("editNoteLabel", { text: noteText }))}">${escapeHtml(noteText)}</button>`;
}

function beginMacroNoteEdit(card) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving) return;
  const item = findMacroEvent(card.dataset.eventId)?.item;
  if (item?.type !== 'note') return;
  $('#macroEditorEvents [data-note-field]')?.blur();
  selectMacroEvent(item.id);
  card.querySelector('.macro-event-main').innerHTML = `<input type="text" class="macro-note-input" data-note-field maxlength="120" value="${escapeHtml(item.text)}" aria-label="${escapeHtml(t("noteInputLabel"))}" />`;
  const field = card.querySelector('[data-note-field]');
  field.focus();
  field.select();
}

function finishMacroNoteEdit(field, commit = true, returnFocus = false) {
  if (!field?.isConnected) return;
  const card = field.closest('[data-event-id]');
  const item = findMacroEvent(card?.dataset.eventId)?.item;
  if (item?.type !== 'note') return;
  const canEdit = macroEditorDocument.canEditEvents && !macroRecordingState.recording && !macroEditorSaving;
  const text = commit && canEdit ? field.value.slice(0, 120) : item.text;
  // Remove the field before updating to make focusout and any rerender harmless.
  card.querySelector('.macro-event-main').innerHTML = macroNoteLabel(text);
  if (text !== item.text) updateMacroEditorEvent(item.id, 'text', text);
  if (returnFocus) card.querySelector('[data-note-edit]')?.focus();
}

function captureMacroEventLayout() {
  return new Map(
    $$("#macroEditorEvents .macro-event-card[data-event-id]").map(card => [
      card.dataset.eventId,
      card.getBoundingClientRect()
    ])
  );
}

function macroEventTreeIds(item) {
  return [
    item.id,
    ...(item.type === "loop"
      ? (item.children || []).flatMap(macroEventTreeIds)
      : [])
  ];
}

function animateMacroEventLayout(previousLayout, enteringIds = []) {
  window.cancelAnimationFrame(macroEventAnimationFrame);
  macroEventAnimationFrame = 0;
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  const entering = new Set(enteringIds);
  macroEventAnimationFrame = window.requestAnimationFrame(() => {
    macroEventAnimationFrame = 0;
    const cards = $$("#macroEditorEvents .macro-event-card[data-event-id]");
    const totalDeltas = new Map();

    cards.forEach(card => {
      const eventId = card.dataset.eventId;
      const before = previousLayout?.get(eventId);
      if (!before) return;
      const after = card.getBoundingClientRect();
      totalDeltas.set(eventId, {
        x: before.left - after.left,
        y: before.top - after.top
      });
    });

    cards.forEach(card => {
      const eventId = card.dataset.eventId;
      const parentCard = card.parentElement?.closest(".macro-event-card[data-event-id]");
      const parentId = parentCard?.dataset.eventId;
      if (entering.has(eventId)) {
        if (parentId && entering.has(parentId)) return;
        card.animate(
          [
            { opacity: 0, transform: "translate3d(0, 9px, 0) scale(.985)" },
            { opacity: 1, transform: "translate3d(0, 0, 0) scale(1)" }
          ],
          { duration: 220, easing: "cubic-bezier(.2, .78, .24, 1)" }
        );
        return;
      }

      const total = totalDeltas.get(eventId);
      if (!total) return;
      const parentTotal = totalDeltas.get(parentId) || { x: 0, y: 0 };
      const deltaX = total.x - parentTotal.x;
      const deltaY = total.y - parentTotal.y;
      if (Math.abs(deltaX) < .5 && Math.abs(deltaY) < .5) return;

      card.animate(
        [
          { transform: `translate3d(${deltaX}px, ${deltaY}px, 0)`, opacity: .92 },
          { transform: "translate3d(0, 0, 0)", opacity: 1 }
        ],
        { duration: 240, easing: "cubic-bezier(.2, .78, .24, 1)" }
      );
    });
  });
}

function renderMacroEditorEvents({ previousLayout = null, enteringIds = [] } = {}) {
  if (!macroEditorDocument) return;

  pruneMacroEventSelection();
  // Fold each loop when first seen in this session, including new/copied loops.
  // Later renders preserve the user's choice and sequence navigation can unfold it.
  for (const item of flattenMacroEvents()) {
    if (item.type === 'loop' && !knownMacroLoops.has(item.id)) {
      knownMacroLoops.add(item.id);
      collapsedMacroLoops.add(item.id);
    }
  }
  macroEventNumbers = new Map(flattenMacroEvents().map((item, index) => [item.id, index + 1]));

  const list = $("#macroEditorEvents");
  list.innerHTML = macroEditorDocument.canEditEvents && macroEditorDocument.events.length > 0
    ? macroEventCards(macroEditorDocument.events, 0)
    : "";
  list.querySelectorAll(".macro-event-card[data-event-id]").forEach(card => { card.tabIndex = 0; });

  const eventCount = countMacroEvents();
  $("#macroEditorEventCount").textContent = eventCount === 1 ? t("eventCountOne", { count: eventCount }) : t("eventCount", { count: eventCount });
  $("#macroEditorEmpty").classList.toggle("hidden", macroEditorDocument.events.length > 0);
  renderMacroEditorDuration();
  renderMacroPreviewButton();
  renderMacroSequence();
  renderMacroTimingBar();
  syncMacroEventSelectionClasses();
  if (previousLayout || enteringIds.length) {
    animateMacroEventLayout(previousLayout, enteringIds);
  }
}

function addMacroEditorEvent(type, parentLoopId = "", insertion = null) {
  if (!macroEditorDocument?.canSave || !macroEditorDocument.canEditEvents || macroRecordingState.recording || macroEditorSaving) return;
  let list = macroEditorDocument.events, index = list.length, depth = 0;
  if (insertion) {
    if (insertion.beforeId) {
      const target = findMacroEvent(insertion.beforeId);
      if (!target) return;
      list = target.list; index = target.index; depth = target.depth;
    } else if (insertion.parentLoopId) {
      const parent = findMacroEvent(insertion.parentLoopId);
      if (!parent || parent.item.type !== 'loop') return;
      list = parent.item.children; index = list.length; depth = parent.depth + 1;
    }
  } else if (parentLoopId) {
    const parent = findMacroEvent(parentLoopId);
    if (!parent || parent.item.type !== "loop") return;
    list = parent.item.children; index = list.length; depth = parent.depth + 1;
    if (macroEventSelection.size === 1) {
      const selected = findMacroEvent([...macroEventSelection][0]);
      if (selected?.list === list) index = selected.index + 1;
    }
  } else if (macroEventSelection.size) {
    if (macroEventSelection.size !== 1) { showToast(t("selectOneEventToInsert"), true); return; }
    const target = findMacroEvent([...macroEventSelection][0]);
    if (!target) return;
    list = target.list; index = target.index + 1; depth = target.depth;
  }
  if (type === "loop" && depth >= 4) { showToast(t("loopsNested"), true); return; }
  const previousLayout = captureMacroEventLayout();
  const event = createMacroEvent(type);
  if (countMacroEvents() + countMacroEvents([event]) > 5000) { showToast(t("maxEvents"), true); return; }
  recordMacroEventHistory("add");
  list.splice(index, 0, event);
  macroEventSelection = new Set([event.id]);
  macroEventSelectionAnchor = event.id;
  renderMacroEditorEvents({ previousLayout, enteringIds: macroEventTreeIds(event) });
}

function moveMacroEditorEvent(eventId, direction) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording) return;
  const location = findMacroEvent(eventId);
  if (!location) return;
  const nextIndex = location.index + direction;
  if (nextIndex < 0 || nextIndex >= location.list.length) return;
  const previousLayout = captureMacroEventLayout();
  recordMacroEventHistory("move");
  [location.list[location.index], location.list[nextIndex]] =
    [location.list[nextIndex], location.list[location.index]];
  renderMacroEditorEvents({ previousLayout });
}

function deleteMacroEditorEvent(eventId) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording) return;
  const location = findMacroEvent(eventId);
  if (!location) return;
  recordMacroEventHistory("delete");
  location.list.splice(location.index, 1);
  renderMacroEditorEvents();
}

function clearAllMacroEditorEvents() {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || countMacroEvents() === 0) return;
  recordMacroEventHistory("clear");
  macroEditorDocument.events = [];
  macroRecordingBaseline = null;
  renderMacroEditorEvents();
}

function hideMacroTimelineDialogs() {
  $('#macroClearModal').classList.add('hidden');
  macroPendingClearIds = null;
}

function updateMacroClearModalCopy() {
  const roots = macroEventSelection.size > 1 ? selectedMacroEventRoots() : [];
  const selected = roots.length > 0;
  const count = selected ? flattenMacroEvents(roots).length : countMacroEvents();
  $('#macroClearTitle').textContent = selected ? t('clearSelectedEventsTitle') : t('clearAllEventsTitle');
  $('#confirmMacroClearButton').textContent = selected ? t('clearSelected') : t('clearAllEvents');
  $('#macroClearDescription').textContent = t(count === 1 ? 'removeEventsHelpOne' : 'removeEventsHelp', {
    scope: selected ? t('selectedEventsScope') : t('allEventsScope'),
    count
  });
}

function requestClearAllMacroEditorEvents() {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || !countMacroEvents()) return;
  const roots = macroEventSelection.size > 1 ? selectedMacroEventRoots() : [];
  macroPendingClearIds = roots.map(item => item.id);
  updateMacroClearModalCopy();
  $('#macroClearModal').classList.remove('hidden');
  $('#cancelMacroClearButton').focus();
}

function confirmMacroEventClear() {
  const ids = macroPendingClearIds;
  hideMacroTimelineDialogs();
  if (ids === null || !macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || macroEditorClosing) return;
  if (!ids.length) {
    clearAllMacroEditorEvents();
  } else {
    const selected = new Set(ids);
    recordMacroEventHistory('clear-selected');
    const removeSelected = events => events.filter(item => !selected.has(item.id)).map(item => {
      if (item.type === 'loop') item.children = removeSelected(item.children || []);
      return item;
    });
    macroEditorDocument.events = removeSelected(macroEditorDocument.events);
    renderMacroEditorEvents();
  }
  $('[data-macro-add="input"]').focus();
}

function duplicateMacroEventTree(item) {
  return {
    ...item,
    id: newMacroEventId(),
    children: (item.children || []).map(duplicateMacroEventTree)
  };
}

function copyMacroEditorEvents() {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving) return;
  const roots = selectedMacroEventRoots();
  if (!roots.length) return;
  macroEventClipboard = cloneMacroEvents(roots);
  showToast(t(roots.length === 1 ? "copiedEventsOne" : "copiedEvents", { count: roots.length }));
}

function insertMacroEventCopies(sources, targetId) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving || !sources.length) return;
  const target = findMacroEvent(targetId);
  const depth = target?.depth || 0;
  if (sources.some(item => depth + macroEventLoopLevels(item) > 4)) {
    showToast(t("loopsNested"), true);
    return;
  }
  if (flattenMacroEvents().length + flattenMacroEvents(sources).length > 5000) {
    showToast(t("maxEvents"), true);
    return;
  }
  const previousLayout = captureMacroEventLayout();
  const copies = sources.map(duplicateMacroEventTree);
  recordMacroEventHistory("duplicate");
  const list = target?.list || macroEditorDocument.events;
  list.splice(target ? target.index + 1 : list.length, 0, ...copies);
  macroEventSelection = new Set(copies.map(item => item.id));
  macroEventSelectionAnchor = copies[0].id;
  renderMacroEditorEvents({ previousLayout, enteringIds: copies.flatMap(macroEventTreeIds) });
}

function pasteMacroEditorEvents() {
  const roots = selectedMacroEventRoots();
  insertMacroEventCopies(macroEventClipboard, roots.at(-1)?.id);
}

function duplicateMacroEditorEvent(eventId) {
  const location = findMacroEvent(eventId);
  if (!location) return;
  const roots = macroEventSelection.has(eventId) ? selectedMacroEventRoots() : [location.item];
  insertMacroEventCopies(roots, roots.at(-1)?.id);
}

function macroEventContainsId(item, eventId) {
  if (item.id === eventId) return true;
  return item.type === "loop" && (item.children || []).some(child => macroEventContainsId(child, eventId));
}

function selectedMacroEventRoots() {
  const selected = macroEventSelection.size
    ? new Set(macroEventSelection)
    : new Set(macroEventDragId ? [macroEventDragId] : []);
  const roots = [];
  const visit = (events, ancestorSelected = false) => {
    for (const item of events) {
      const itemSelected = selected.has(item.id);
      if (itemSelected && !ancestorSelected) roots.push(item);
      if (item.type === "loop") visit(item.children || [], ancestorSelected || itemSelected);
    }
  };
  visit(macroEditorDocument?.events || []);
  return roots;
}

function macroEventLoopLevels(item) {
  if (item.type !== "loop") return 0;
  return 1 + (item.children || []).reduce(
    (maximum, child) => Math.max(maximum, macroEventLoopLevels(child)),
    0
  );
}

function macroEventContainerLocation(container) {
  if (!container || container.dataset.eventContainer === "root") {
    return { list: macroEditorDocument?.events || [], parentLoop: null, depth: 0 };
  }

  const parent = findMacroEvent(container.dataset.eventContainer);
  if (!parent || parent.item.type !== "loop") return null;
  return { list: parent.item.children, parentLoop: parent.item, depth: parent.depth + 1 };
}

function clearMacroEventDropState() {
  $$(".drag-before, .drag-after, .macro-event-card.drag-over").forEach(card => {
    card.classList.remove("drag-before", "drag-after", "drag-over");
  });
  $$("[data-event-container].drag-target-container").forEach(container => {
    container.classList.remove("drag-target-container");
  });
}

function resolveMacroEventDrop(event) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording || macroEditorSaving) return null;
  const sources = selectedMacroEventRoots()
    .map(item => findMacroEvent(item.id))
    .filter(Boolean);
  const container = event.target.closest("[data-event-container]") || $("#macroEditorEvents");
  const destination = macroEventContainerLocation(container);
  if (!sources.length || !destination) return null;

  if (destination.parentLoop && sources.some(source =>
      macroEventContainsId(source.item, destination.parentLoop.id))) {
    return null;
  }
  if (sources.some(source => destination.depth + macroEventLoopLevels(source.item) > 4)) {
    return null;
  }

  const pressCard = event.target.closest('.macro-press-header')?.closest('[data-press-start]');
  let targetCard = pressCard || event.target.closest("[data-event-id]");
  const afterPress = pressCard && event.clientY > pressCard.querySelector('.macro-press-header').getBoundingClientRect().top + pressCard.querySelector('.macro-press-header').getBoundingClientRect().height / 2;
  const pressLocation = pressCard && findMacroEvent(pressCard.dataset.pressStart);
  const pressGroup = pressLocation && macroPressGroupAt(pressLocation.list, pressLocation.index);
  let target = pressGroup ? findMacroEvent((afterPress ? pressGroup.items.at(-1) : pressGroup.items[0]).id) : targetCard ? findMacroEvent(targetCard.dataset.eventId) : null;
  if (target && sources.some(source =>
      source.item === target.item || macroEventContainsId(source.item, target.item.id))) {
    return null;
  }
  if (!target || target.list !== destination.list) {
    target = null;
    targetCard = null;
  }

  const placeAfter = pressGroup ? Boolean(afterPress) : targetCard
    ? event.clientY > targetCard.getBoundingClientRect().top + targetCard.getBoundingClientRect().height / 2
    : true;
  const insertionIndex = target ? target.index + (placeAfter ? 1 : 0) : destination.list.length;
  return { sources, destination, container, target, targetCard, placeAfter, insertionIndex };
}

function applyMacroEventDrop(drop) {
  recordMacroEventHistory("drag");
  const movingItems = drop.sources.map(source => source.item);
  const removals = new Map();
  drop.sources.forEach(source => {
    if (!removals.has(source.list)) removals.set(source.list, []);
    removals.get(source.list).push(source.index);
  });
  removals.forEach((indices, list) => {
    indices.sort((left, right) => right - left).forEach(index => list.splice(index, 1));
  });

  let insertionIndex;
  if (drop.target && drop.destination.list.includes(drop.target.item)) {
    insertionIndex = drop.destination.list.indexOf(drop.target.item) + (drop.placeAfter ? 1 : 0);
  } else {
    insertionIndex = drop.destination.list.length;
  }
  drop.destination.list.splice(insertionIndex, 0, ...movingItems);
}

function updateMacroEditorEvent(eventId, field, value) {
  if (!macroEditorDocument?.canEditEvents || macroRecordingState.recording) return;
  const location = findMacroEvent(eventId);
  if (!location) return;
  const item = location.item;
  recordMacroEventHistory(`field:${eventId}:${field}`);

  if (field === "loopMode") {
    item.count = value === "infinite" ? 0 : Math.max(1, Number(item.count) || 2);
    renderMacroEditorEvents();
    return;
  }
  if (field === "durationMs") {
    item.durationMs = macroInteger(value, 0, item.type === "input" ? 10000 : 600000);
  } else if (field === "count") {
    item.count = Math.max(1, macroInteger(value, 1, 1000));
  } else item[field] = value;

  if (field === "key" && (value === "WheelUp" || value === "WheelDown")) {
    item.action = "tap";
    renderMacroEditorEvents();
  } else if (field === "action") {
    if (value === "tap" && !item.durationMs) item.durationMs = 30;
    renderMacroEditorEvents();
  } else {
    renderMacroEditorDuration();
    renderMacroSequence();
    updateMacroPressLabels();
    renderMacroTimingBar();
  }
}

function cleanMacroEditorEvents(events) {
  return events.map(item => ({
    id: item.id,
    type: item.type,
    key: item.key || "",
    action: item.action || "",
    durationMs: macroInteger(item.durationMs, 0, item.type === "input" ? 10000 : 600000),
    count: macroInteger(item.count, 0, 1000),
    text: item.text || "",
    rawId: item.rawId || "",
    summary: item.summary || "",
    timingUnknown: item.timingUnknown !== false,
    children: item.type === "loop" ? cleanMacroEditorEvents(item.children || []) : []
  }));
}

function macroEditorRequest() {
  return {
    sessionId: macroEditorDocument?.sessionId || "",
    comboId: macroEditorDocument?.comboId || "",
    character: macroEditorDocument?.character || "",
    name: $("#macroEditorName").value.trim(),
    description: $("#macroEditorDescription").value.trim(),
    fpsTag: $("#macroEditorFpsTag").value,
    testing: $("#macroEditorTestingTag").checked,
    macroTrigger: macroEditorDocument?.macroTrigger || "",
    events: macroEditorDocument?.canEditEvents
      ? cleanMacroEditorEvents(macroEditorDocument.events)
      : []
  };
}

function renderMacroPreviewButton() {
  const button = $("#previewMacroEditorButton");
  if (!button) return;
  button.textContent = macroPreviewRunning ? t("stopTest") : t("testChanges");
  button.classList.toggle("is-running", macroPreviewRunning);
  button.disabled = macroEditorSaving || macroRecordingState.recording ||
    !macroEditorDocument?.canEditEvents || countMacroEvents() === 0;
}

function invalidateMacroPreview() {
  if (!macroPreviewRunning) return;
  macroPreviewRunning = false;
  post("stopMacroPreview");
  renderMacroPreviewButton();
}

function toggleMacroPreview() {
  if (!macroEditorDocument?.canEditEvents || macroEditorSaving || macroRecordingState.recording) return;
  finishMacroNoteEdit($('#macroEditorEvents [data-note-field]'));
  if (macroPreviewRunning) {
    post("stopMacroPreview");
    return;
  }
  if (macroEditorDocument.events.length === 0) {
    showToast(t("addEventBeforeTesting"), true);
    return;
  }
  post("testMacroDefinition", macroEditorRequest());
}

function submitMacroEditor(event) {
  event.preventDefault();
  if (!macroEditorDocument?.canSave || macroEditorSaving) return;
  if (macroRecordingState.recording) {
    showToast(t("stopRecordingBeforeSaving"), true);
    return;
  }
  finishMacroNoteEdit($('#macroEditorEvents [data-note-field]'));

  const name = $("#macroEditorName").value.trim();
  const description = $("#macroEditorDescription").value.trim();
  if (!name) {
    showToast(t("macroNameRequired"), true);
    $("#macroEditorName").focus();
    return;
  }
  if (/[\r\n\t=|]/.test(name) || /[\r\n\t=|]/.test(description)) {
    showToast(t("invalidMacroName"), true);
    return;
  }
  if (macroEditorDocument.canEditEvents && macroEditorDocument.events.length === 0) {
    showToast(t("addEventBeforeSaving"), true);
    return;
  }

  setMacroEditorSaving(true);
  if (macroPreviewRunning) post("stopMacroPreview");
  const sent = post("saveMacroDefinition", macroEditorRequest());
  if (!sent) setMacroEditorSaving(false);
}

function renderMacroDeleteCopy() {
  if (!macroDeleteTarget) return;
  const macroDeleteMessage = $("#macroDeleteMessage");
  if (macroDeleteMessage) {
    macroDeleteMessage.innerHTML = t("deleteMacroHelp", {
      name: `<strong class="preserve-ltr" id="macroDeleteName"></strong>`,
      character: `<strong class="preserve-ltr" id="macroDeleteCharacter"></strong>`
    });
    $("#macroDeleteName").textContent = macroDeleteTarget.name;
    $("#macroDeleteCharacter").textContent = characterDisplayName(macroDeleteTarget.character);
  }
}

function openMacroDelete(combo) {
  if (!combo || combo.builtIn) return;

  macroDeleteTarget = {
    comboId: combo.value,
    name: combo.label,
    character: state.character
  };

  renderMacroDeleteCopy();
  $("#macroDeleteModal").classList.remove("hidden");
  setTimeout(() => $("#confirmMacroDeleteButton").focus(), 0);
}

function setImportConflictBusy(busy) {
  importConflictBusy = busy;
  $("#importConflictNameInput").disabled = busy;
  $("#cancelImportConflictButton").disabled = busy;
  $("#renameImportConflictButton").disabled = busy;
  $("#replaceImportConflictButton").disabled = busy || !importConflictRequest?.replaceAllowed;
  $("#importConflictModal").classList.toggle("is-busy", busy);
}

function closeImportConflict() {
  $("#importConflictModal").classList.add("hidden");
  importConflictRequest = null;
  setImportConflictBusy(false);
}

function syncImportConflictFromState(message) {
  const requestId = String(message.importConflictRequestId || "").trim();
  if (!requestId) {
    closeImportConflict();
    return;
  }

  const sameRequest = importConflictRequest?.requestId === requestId;
  const replaceAllowed = boolValue(message.importConflictReplaceAllowed);
  importConflictRequest = {
    requestId,
    name: String(message.importConflictName || "Macro"),
    character: String(message.importConflictCharacter || "Character"),
    suggestedName: String(message.importConflictSuggestedName || ""),
    replaceAllowed
  };

  $("#importConflictMacroName").textContent = importConflictRequest.name;
  $("#importConflictCharacter").textContent = characterDisplayName(importConflictRequest.character);
  if (!sameRequest) {
    $("#importConflictNameInput").value = importConflictRequest.suggestedName;
  }

  const error = String(message.importConflictError || "").trim();
  const errorElement = $("#importConflictError");
  errorElement.textContent = error;
  errorElement.classList.toggle("hidden", !error);
  $("#importConflictProtected").classList.toggle("hidden", replaceAllowed);
  $("#replaceImportConflictButton").classList.toggle("hidden", !replaceAllowed);

  $("#importConflictModal").classList.remove("hidden");
  setImportConflictBusy(false);
  if (!sameRequest) {
    window.setTimeout(() => $("#importConflictNameInput").focus(), 0);
  }
}

function resolveImportConflict(decision) {
  if (!importConflictRequest || importConflictBusy) return;

  const comboName = $("#importConflictNameInput").value.trim();
  if (decision === "rename" && !comboName) {
    const errorElement = $("#importConflictError");
    errorElement.textContent = t("enterNewMacroName");
    errorElement.classList.remove("hidden");
    $("#importConflictNameInput").focus();
    return;
  }

  setImportConflictBusy(true);
  if (!post("resolveImportConflict", {
    requestId: importConflictRequest.requestId,
    decision,
    comboName: decision === "rename" ? comboName : ""
  })) {
    setImportConflictBusy(false);
  }
}

function closeMacroDelete() {
  $("#macroDeleteModal").classList.add("hidden");
  macroDeleteTarget = null;
}

function confirmMacroDelete() {
  if (!macroDeleteTarget) return;

  const target = macroDeleteTarget;
  closeMacroDelete();
  post("deleteMacro", { comboId: target.comboId });
}

function showToast(message, error = false) {
  const signature = `${error ? "error" : "notice"}:${message}`;
  const now = Date.now();
  if (signature === lastToastSignature && now - lastToastAt <= DUPLICATE_TOAST_WINDOW_MS) {
    return;
  }

  lastToastSignature = signature;
  lastToastAt = now;

  const container = $("#toastContainer");
  while (container.children.length >= MAX_VISIBLE_TOASTS) {
    container.firstElementChild?.remove();
  }

  const toast = document.createElement("div");
  toast.className = `toast${error ? " error" : ""}`;
  toast.textContent = message;
  container.appendChild(toast);
  setTimeout(() => toast.remove(), 3600);
}

function escapeHtml(value) {
  return String(value).replace(/[&<>'"]/g, char => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "'": "&#39;", '"': "&quot;" }[char]));
}

function navigateToPage(pageName) {
  const nextPage = $(`.page[data-page-panel="${pageName}"]`);
  const currentPage = $(".page.active");
  if (!nextPage) return;

  const nextNavItem = $(`.nav-item[data-page="${pageName}"]`);
  if (nextPage === currentPage) {
    restartNavEnclosureAnimation(nextNavItem);
    return;
  }

  if (macroEditorDocument) {
    requestMacroEditorExit(() => navigateToPage(pageName));
    return;
  }

  $$(".nav-item").forEach(item => {
    const selected = item.dataset.page === pageName;
    item.classList.toggle("active", selected);
    item.setAttribute("aria-current", selected ? "page" : "false");
  });
  restartNavEnclosureAnimation(nextNavItem);

  currentPage?.classList.remove("active", "is-entering");
  nextPage.classList.remove("is-entering");
  nextPage.classList.add("active");
  if (pageName === "characters") {
    requestAnimationFrame(() => {
      ensureSelectedCharacterVisible();
      updateCharacterCarousel();
    });
  }

  if (!window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    void nextPage.offsetWidth;
    nextPage.classList.add("is-entering");
    window.setTimeout(() => nextPage.classList.remove("is-entering"), 560);
  }

  requestAnimationFrame(updateAllSegmentedIndicators);
}

function restartNavEnclosureAnimation(navItem) {
  if (!navItem) return;
  navItem.classList.remove("nav-animate");
  void navItem.offsetWidth;
  navItem.classList.add("nav-animate");
}

$$('.nav-item').forEach(button => button.addEventListener('click', () => navigateToPage(button.dataset.page)));

$$('[data-window-action]').forEach(button => button.addEventListener('click', () => {
  if (button.dataset.windowAction === 'close') requestApplicationClose();
  else if (button.dataset.windowAction === 'minimize') post('windowMinimize');
  else if (button.dataset.windowAction === 'maximize') post('windowToggleMaximize');
}));

function setLanguageMenuOpen(open) {
  const button = $('#languageMenuButton');
  const popover = $('#languageMenuPopover');
  button.setAttribute('aria-expanded', String(open));
  popover.classList.toggle('hidden', !open);
}

function refreshDynamicLanguage() {
  if (macroDeleteTarget && !$("#macroDeleteModal").classList.contains("hidden")) {
    renderMacroDeleteCopy();
  }
  if (importConflictRequest && !$("#importConflictModal").classList.contains("hidden")) {
    $("#importConflictCharacter").textContent = characterDisplayName(importConflictRequest.character);
  }
  if (!$("#updatePromptModal").classList.contains("hidden")) {
    renderUpdatePromptCopy();
    renderUpdatePromptAction();
  }
  if (!$("#macroClearModal").classList.contains("hidden")) {
    updateMacroClearModalCopy();
  }
  if (captureTarget && !$("#hotkeyModal").classList.contains("hidden")) {
    $("#hotkeyModalTitle").textContent = t("newKey", {
      name: captureTarget.titleKey ? t(captureTarget.titleKey) : captureTarget.title
    });
  }
  if (macroEditorDocument && !$("#macroEditorModal").classList.contains("hidden")) {
    const documentModel = macroEditorDocument;
    const creating = documentModel.mode === "create";
    const metadataOnly = !creating && !documentModel.canEditEvents;
    $("#macroEditorTitle").textContent = creating
      ? t("createMacro")
      : metadataOnly ? t("editMacroDetails") : t("editMacro");
    $("#macroEditorCharacter").textContent = documentModel.character ? characterDisplayName(documentModel.character) : "—";
    $("#macroEditorStatus").textContent = documentModel.canSave ? "" : t("cannotSave");
    renderMacroTrigger();
    setMacroEditorSaving(macroEditorSaving);
    renderMacroEditorEvents();
    renderMacroRecorder();
    updateMacroDetailsToggle($("#macroEditorForm").classList.contains("details-collapsed"));
  }
}

$('#languageMenuButton').addEventListener('click', () => {
  setLanguageMenuOpen($('#languageMenuButton').getAttribute('aria-expanded') !== 'true');
});
$$('#languageMenuPopover [data-language]').forEach(item => {
  item.addEventListener('click', () => {
    setLanguageMenuOpen(false);
    const preference = normalizeLanguagePreference(item.dataset.language);
    if (preference === languagePreference) return;
    applyLanguage(preference, { persist: true });
    render();
    refreshDynamicLanguage();
    showToast(preference === 'default'
      ? t('languageFollowsDevice', { language: LANGUAGE_NAMES[currentLanguage] })
      : t('languageChanged', { language: LANGUAGE_NAMES[currentLanguage] }));
  });
});
document.addEventListener('pointerdown', event => {
  if (!event.target.closest('.title-language-menu')) setLanguageMenuOpen(false);
});

$('#titlebar').addEventListener('mousedown', event => {
  if (event.button !== 0 || !(event.buttons & 1) || event.target.closest('button') || macroEditorClosing || macroEditorDocument) return;
  post(event.detail >= 2 ? 'windowToggleMaximize' : 'windowDrag');
});
document.addEventListener('contextmenu', event => event.preventDefault());

$('#openLootPreviewButton').addEventListener('click', () => post('openLootPreview', { theme: document.documentElement.dataset.theme }));
$('#startGameButton').addEventListener('click', () => {
  post('startGame');
});
$('#soundToggle').addEventListener('change', event => post('setSoundsEnabled', { value: event.target.checked }));
$('#browseExecutableButton').addEventListener('click', () => post('browseAutoLaunch'));
$('#clearExecutableButton').addEventListener('click', () => post('clearAutoLaunch'));
$('#addGameDllsButton').addEventListener('click', () => post('browseGameDlls'));
$('#gameDllsEnabledToggle').addEventListener('change', event => {
  post('setGameDllsEnabled', { value: event.target.checked });
});
$('#autoShutdownToggle').addEventListener('change', event => {
  post('setAutoShutdownEnabled', { value: event.target.checked });
});
$('#autoLaunchToggle').addEventListener('change', event => {
  post('setAutoLaunchEnabled', { value: event.target.checked });
});
$('#resetHotkeysButton').addEventListener('click', () => {
  if (!state.macroRunning) post('resetHotkeys');
});
$$('[data-hotkey-scope]').forEach(button => button.addEventListener('click', () => {
  if (state.macroRunning) return;
  previewSegmentedSelection(button);
  post('setHotkeyScope', { value: button.dataset.hotkeyScope });
}));
$('#fpsUnlockToggle').addEventListener('change', event => {
  post('setFpsUnlockEnabled', { value: event.target.checked });
});
$('#fpsShowToggle').addEventListener('change', event => {
  post('setFpsOverlayEnabled', { value: event.target.checked });
});
$('#fpsTargetSlider').addEventListener('pointerdown', () => { fpsTargetEditing = true; });
$('#fpsTargetSlider').addEventListener('input', event => queueFpsTarget(event.target.value));
$('#fpsTargetSlider').addEventListener('change', event => {
  fpsTargetEditing = false;
  queueFpsTarget(event.target.value, true);
});
$('#fpsTargetSlider').addEventListener('pointercancel', () => {
  fpsTargetEditing = false;
  renderFps();
});
$('#fpsTargetInput').addEventListener('focus', () => { fpsTargetEditing = true; });
$('#fpsTargetInput').addEventListener('input', event => {
  const parsed = Number(event.target.value);
  if (Number.isFinite(parsed) && parsed >= 10 && parsed <= 420) queueFpsTarget(parsed);
});
$('#fpsTargetInput').addEventListener('change', event => {
  fpsTargetEditing = false;
  queueFpsTarget(event.target.value, true);
});
$('#fpsTargetInput').addEventListener('blur', event => {
  if (!fpsTargetEditing) return;
  fpsTargetEditing = false;
  queueFpsTarget(event.target.value, true);
});
$$('[data-fps-preset]').forEach(button => button.addEventListener('click', () => {
  queueFpsTarget(button.dataset.fpsPreset, true);
}));
$('#themeToggle').addEventListener('click', toggleTheme);
$$('[data-community-link]').forEach(button => button.addEventListener('click', () => openCommunityLink(button.dataset.communityLink)));
$('#checkUpdateButton').addEventListener('click', () => post('checkForUpdates'));
$('#installUpdateButton').addEventListener('click', () => {
  if (!state.macroRunning) post('installUpdate');
});
$('#viewReleaseButton').addEventListener('click', () => {
  post('openExternal', { url: updateState.releaseUrl || releasesUrl });
});
$('#remindUpdateLaterButton').addEventListener('click', snoozeAvailableUpdate);
$('#updateNowButton').addEventListener('click', acceptAvailableUpdate);
$('#cancelHotkeyButton').addEventListener('click', endHotkeyCapture);
$('#hotkeyModal').addEventListener('pointerdown', event => {
  if (!captureTarget || (event.button !== 3 && event.button !== 4)) return;

  event.preventDefault();
  event.stopPropagation();
  const mappedKey = event.button === 3 ? 'XButton1' : 'XButton2';
  commitCapturedHotkey(mappedKey);
});
const comboDropZone = $('#comboDropZone');
let comboFileDragDepth = 0;
const isExternalFileDrag = event => Array.from(event.dataTransfer?.types || []).includes('Files');
const clearComboFileDrag = () => {
  comboFileDragDepth = 0;
  comboDropZone.classList.remove('is-file-dragover');
};
comboDropZone.addEventListener('dragenter', event => {
  if (!isExternalFileDrag(event)) return;
  event.preventDefault();
  comboFileDragDepth++;
  comboDropZone.classList.add('is-file-dragover');
});
comboDropZone.addEventListener('dragover', event => {
  if (!isExternalFileDrag(event)) return;
  event.preventDefault();
  event.dataTransfer.dropEffect = 'copy';
});
comboDropZone.addEventListener('dragleave', event => {
  if (!isExternalFileDrag(event)) return;
  comboFileDragDepth = Math.max(0, comboFileDragDepth - 1);
  if (!comboFileDragDepth) clearComboFileDrag();
});
comboDropZone.addEventListener('drop', event => {
  if (!isExternalFileDrag(event)) return;
  event.preventDefault();
  event.stopPropagation();
  clearComboFileDrag();
  importDroppedMacroFiles(Array.from(event.dataTransfer.files));
});
// Prevent Explorer files from navigating WebView2 away from the application.
window.addEventListener('dragover', event => {
  if (isExternalFileDrag(event)) event.preventDefault();
});
window.addEventListener('drop', event => {
  if (!isExternalFileDrag(event)) return;
  event.preventDefault();
  clearComboFileDrag();
  showToast(t('dropHint'), true);
});
window.addEventListener('blur', clearComboFileDrag);
$('#addMacroButton').addEventListener('click', openMacroImport);
$('#createMacroButton').addEventListener('click', openMacroCreate);
$('#editMacroButton').addEventListener('click', () => {
  const selectedCombo = getSelectedCombo();
  if (selectedCombo && !state.macroRunning) {
    openMacroEdit(selectedCombo);
  }
});
$('#exportMacroButton').addEventListener('click', () => {
  const selectedCombo = getSelectedCombo();
  if (selectedCombo && !state.macroRunning) {
    post("exportMacro", { comboId: selectedCombo.value });
  }
});

$('#deleteMacroButton').addEventListener('click', () => {
  const selectedCombo = getSelectedCombo();
  if (selectedCombo && !selectedCombo.builtIn && !state.macroRunning) {
    openMacroDelete(selectedCombo);
  }
});
$('#cancelMacroEditorButton').addEventListener('click', () => requestMacroEditorExit());
$('#closeMacroEditorButton').addEventListener('click', () => requestMacroEditorExit());
$('#macroEditorForm').addEventListener('submit', submitMacroEditor);
$('#previewMacroEditorButton').addEventListener('click', toggleMacroPreview);
$('#macroEditorModal').addEventListener('mousedown', event => {
  if (event.target === $('#macroEditorModal')) requestMacroEditorExit();
});
$('#keepEditingMacroButton').addEventListener('click', keepEditingMacro);
$('#discardMacroChangesButton').addEventListener('click', discardMacroEditorChanges);
$$('[data-macro-add]').forEach(button => button.addEventListener('click', () => {
  addMacroEditorEvent(button.dataset.macroAdd);
}));

const macroEditorEventsElement = $('#macroEditorEvents');
macroEditorEventsElement.addEventListener('focusin', event => {
  if (!event.target.matches('input, select')) return;
  const card = event.target.closest('[data-event-id]');
  if (card && !macroEventSelection.has(card.dataset.eventId)) selectMacroEvent(card.dataset.eventId);
});
$('#macroSequenceTokens').addEventListener('click', event => {
  const button = event.target.closest('[data-sequence-step]');
  if (button) navigateMacroSequenceStep(button.dataset.sequenceStep);
});
macroEditorEventsElement.addEventListener('click', event => {
  const note = event.target.closest('[data-note-edit]');
  if (note) { beginMacroNoteEdit(note.closest('[data-event-id]')); return; }
  const pressHeader = event.target.closest('.macro-press-header');
  if (pressHeader) {
    const startId = pressHeader.closest('[data-press-start]').dataset.pressStart;
    const command = event.target.closest('[data-press-command]');
    if (command) handleMacroPressCommand(startId, command.dataset.pressCommand);
    else { selectMacroPress(startId, event.ctrlKey || event.metaKey); pressHeader.focus({ preventScroll: true }); }
    return;
  }
  const commandButton = event.target.closest('[data-event-command]');
  if (commandButton) {
    const card = commandButton.closest('[data-event-id]');
    if (!card) return;
    const command = commandButton.dataset.eventCommand;
    if (command === 'up') moveMacroEditorEvent(card.dataset.eventId, -1);
    else if (command === 'down') moveMacroEditorEvent(card.dataset.eventId, 1);
    else if (command === 'duplicate') duplicateMacroEditorEvent(card.dataset.eventId);
    else if (command === 'delete') deleteMacroEditorEvent(card.dataset.eventId);
    else if (command === 'fold') {
      if (collapsedMacroLoops.has(card.dataset.eventId)) collapsedMacroLoops.delete(card.dataset.eventId);
      else collapsedMacroLoops.add(card.dataset.eventId);
      renderMacroEditorEvents();
      macroEditorEventsElement.querySelector(`[data-event-id="${CSS.escape(card.dataset.eventId)}"] [data-event-command="fold"]`)?.focus();
    }
    return;
  }

  const addButton = event.target.closest('[data-loop-add]');
  if (addButton) {
    const parent = addButton.closest('[data-loop-parent]');
    if (parent) addMacroEditorEvent(addButton.dataset.loopAdd, parent.dataset.loopParent);
    return;
  }

  const card = event.target.closest('[data-event-id]');
  if (!card || event.target.closest('input, select, button')) return;
  selectMacroEvent(card.dataset.eventId, {
    additive: event.ctrlKey || event.metaKey,
    range: event.shiftKey
  });
  card.focus({ preventScroll: true });
});

function handleMacroEditorFieldChange(event) {
  const field = event.target.closest('[data-event-field]');
  if (!field) return;
  const card = field.closest('[data-event-id]');
  if (!card) return;
  updateMacroEditorEvent(card.dataset.eventId, field.dataset.eventField, field.value);
}

macroEditorEventsElement.addEventListener('change', handleMacroEditorFieldChange);
macroEditorEventsElement.addEventListener('input', event => {
  if (['text', 'durationMs', 'count'].includes(event.target.dataset.eventField)) {
    handleMacroEditorFieldChange(event);
  }
});

macroEditorEventsElement.addEventListener('keydown', event => {
  if (event.target.matches('[data-note-field]') && ['Enter', 'Escape'].includes(event.key)) {
    event.preventDefault();
    event.stopPropagation();
    finishMacroNoteEdit(event.target, event.key === 'Enter', true);
    return;
  }
  if (event.target.matches('.macro-press-header') && ['Enter', ' '].includes(event.key)) {
    event.preventDefault();
    handleMacroPressCommand(event.target.closest('[data-press-start]').dataset.pressStart, 'expand');
  }
});
macroEditorEventsElement.addEventListener('focusout', event => {
  if (event.target.matches('[data-note-field]')) finishMacroNoteEdit(event.target);
});

macroEditorEventsElement.addEventListener('dragstart', event => {
  if (macroRecordingState.recording || macroEditorSaving || !event.target.closest('.macro-drag-handle')) {
    event.preventDefault();
    return;
  }
  const header = event.target.closest('.macro-press-header');
  const card = event.target.closest('[data-event-id]');
  if (header) {
    macroEventDragId = header.closest('[data-press-start]').dataset.pressStart;
    const location = findMacroEvent(macroEventDragId), group = location && macroPressGroupAt(location.list, location.index);
    if (!group) { event.preventDefault(); return; }
    if (!group.items.every(item => macroEventSelection.has(item.id))) selectMacroPress(macroEventDragId);
  } else {
    if (!card) { event.preventDefault(); return; }
    macroEventDragId = card.dataset.eventId;
    if (!macroEventSelection.has(macroEventDragId)) selectMacroEvent(macroEventDragId);
  }
  macroEventDragIds = selectedMacroEventRoots().map(item => item.id);
  macroEventDragIds.forEach(id => {
    macroEditorEventsElement.querySelector(`[data-event-id="${CSS.escape(id)}"]`)?.classList.add('is-dragging');
  });
  event.dataTransfer.effectAllowed = 'move';
  event.dataTransfer.setData('text/plain', macroEventDragIds.join(','));
});

macroEditorEventsElement.addEventListener('dragover', event => {
  clearMacroEventDropState();
  const drop = resolveMacroEventDrop(event);
  if (!drop) return;
  event.preventDefault();
  event.dataTransfer.dropEffect = 'move';
  drop.container.classList.add('drag-target-container');
  if (drop.targetCard) {
    drop.targetCard.classList.add(drop.placeAfter ? 'drag-after' : 'drag-before');
  }
});

macroEditorEventsElement.addEventListener('drop', event => {
  const drop = resolveMacroEventDrop(event);
  if (!drop) return;
  event.preventDefault();

  const previousLayout = captureMacroEventLayout();
  applyMacroEventDrop(drop);
  macroEventDragId = '';
  macroEventDragIds = [];
  clearMacroEventDropState();
  renderMacroEditorEvents({ previousLayout });
});

macroEditorEventsElement.addEventListener('dragend', () => {
  macroEventDragId = '';
  macroEventDragIds = [];
  clearMacroEventDropState();
  $$('.macro-event-card.is-dragging').forEach(card => {
    card.classList.remove('is-dragging');
  });
});

function updateMacroDetailsToggle(collapsed) {
  const button = $('#toggleMacroDetailsButton');
  const details = $('#macroEditorDetails');
  if (collapsed && details.contains(document.activeElement)) button.focus();
  details.inert = collapsed;
  details.setAttribute('aria-hidden', String(collapsed));
  button.setAttribute('aria-expanded', String(!collapsed));
  button.title = collapsed ? t("macroDetailsToggleShow") : t("macroDetailsToggleHide");
  button.setAttribute('aria-label', button.title);
}

$('#toggleMacroDetailsButton').addEventListener('click', () => {
  const shell = $('#macroEditorForm');
  const collapsed = shell.classList.toggle('details-collapsed');
  updateMacroDetailsToggle(collapsed);
});

$('#macroTriggerCaptureButton').addEventListener('click', beginMacroTriggerCapture);
$('#macroTriggerClearButton').addEventListener('click', () => {
  if (!macroEditorDocument || macroRecordingState.recording) return;
  macroEditorDocument.macroTrigger = '';
  renderMacroTrigger();
});
$('#macroClearAllButton').addEventListener('click', requestClearAllMacroEditorEvents);
$('#cancelMacroClearButton').addEventListener('click', () => { hideMacroTimelineDialogs(); $('#macroClearAllButton').focus(); });
$('#confirmMacroClearButton').addEventListener('click', confirmMacroEventClear);
$('#macroTimingBar').addEventListener('click', event => {
  const button = event.target.closest('[data-timing-event]');
  if (button) navigateMacroTimingEvent(button.dataset.timingEvent);
});

$('#macroRecorderToggleButton').addEventListener('click', () => {
  if (macroRecordingState.recording) {
    post('stopMacroRecording');
    return;
  }

  // Deliver the latest All/None and individual key choices before Start.
  // WebView messages preserve order, so recording cannot begin with stale filters.
  sendMacroRecordingSettingsNow();
  post('startMacroRecording');
});
$('#macroRecorderLastWindow').addEventListener('change', event => {
  $('#macroRecorderWindowSeconds').disabled = !event.target.checked;
  queueMacroRecordingSettings();
});
$('#macroRecorderWindowSeconds').addEventListener('change', queueMacroRecordingSettings);
$('#macroRecorderKeys').addEventListener('change', queueMacroRecordingSettings);
$('#macroRecorderSelectAll').addEventListener('click', () => {
  $$('#macroRecorderKeys input').forEach(input => { input.checked = true; });
  queueMacroRecordingSettings();
});

$('#macroRecorderSelectNone').addEventListener('click', () => {
  $$('#macroRecorderKeys input').forEach(input => { input.checked = false; });
  queueMacroRecordingSettings();
});

$('#cancelMacroDeleteButton').addEventListener('click', closeMacroDelete);
$('#confirmMacroDeleteButton').addEventListener('click', confirmMacroDelete);
$('#macroDeleteModal').addEventListener('mousedown', event => {
  if (event.target === $('#macroDeleteModal')) closeMacroDelete();
});

$('#cancelImportConflictButton').addEventListener('click', () => resolveImportConflict('cancel'));
$('#renameImportConflictButton').addEventListener('click', () => resolveImportConflict('rename'));
$('#replaceImportConflictButton').addEventListener('click', () => resolveImportConflict('replace'));
$('#importConflictNameInput').addEventListener('keydown', event => {
  if (event.key !== 'Enter') return;
  event.preventDefault();
  resolveImportConflict('rename');
});

$('#previousCharactersButton').addEventListener('click', () => scrollCharacterCarousel(-1));
$('#nextCharactersButton').addEventListener('click', () => scrollCharacterCarousel(1));
$('#characterCarouselViewport').addEventListener('scroll', updateCharacterCarousel, { passive: true });

window.addEventListener('resize', () => requestAnimationFrame(() => {
  updateAllSegmentedIndicators();
  ensureSelectedCharacterVisible();
  updateCharacterCarousel();
}));
window.addEventListener('pointermove', moveComboDuringReorder, { passive: false });
window.addEventListener('pointerup', event => finishComboReorder(event, false));
window.addEventListener('pointercancel', event => finishComboReorder(event, true));
window.addEventListener('blur', () => {
  if (!comboPressState) return;

  const syntheticEvent = {
    pointerId: comboPressState.pointerId,
    preventDefault() {}
  };
  finishComboReorder(syntheticEvent, true);
});

window.addEventListener('keydown', event => {
  const timelineDialog = !$('#macroClearModal').classList.contains('hidden') ? $('#macroClearModal') : null;
  if (timelineDialog) {
    if (event.key === 'Tab') {
      const controls = Array.from(timelineDialog.querySelectorAll('button:not(:disabled)'));
      const first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      else if (!event.shiftKey && (document.activeElement === last || !timelineDialog.contains(document.activeElement))) { event.preventDefault(); first?.focus(); }
    }
    if (event.key === 'Escape') { event.preventDefault(); hideMacroTimelineDialogs(); $('#closeMacroEditorButton').focus(); }
    return;
  }
  if (event.key === 'Escape'  && !$('#macroUnsavedModal').classList.contains('hidden')) {
    event.preventDefault();
    keepEditingMacro();
    return;
  }

  if (event.key === 'Escape' && !$('#importConflictModal').classList.contains('hidden')) {
    event.preventDefault();
    resolveImportConflict('cancel');
    return;
  }

  if (event.key === 'Escape' && $('#languageMenuButton').getAttribute('aria-expanded') === 'true') {
    setLanguageMenuOpen(false);
    $('#languageMenuButton').focus();
    return;
  }

  if (event.key === 'Escape' && comboPressState?.active) {
    const syntheticEvent = {
      pointerId: comboPressState.pointerId,
      preventDefault() {}
    };
    finishComboReorder(syntheticEvent, true);
    return;
  }

  if (captureTarget) {
    event.preventDefault();
    event.stopPropagation();

    if (event.key === 'Escape') {
      endHotkeyCapture();
      return;
    }

    const mappedKey = mapKeyboardEvent(event);
    if (!mappedKey) {
      $('#capturedKey').textContent = t("unsupported");
      return;
    }

    commitCapturedHotkey(mappedKey);
    return;
  }

  const macroEditorOpen = !$('#macroEditorModal').classList.contains('hidden');
  const historyShortcut = (event.ctrlKey || event.metaKey) && !event.altKey;
  // Physical keys keep editor shortcuts working with Arabic and other layouts.
  const historyKey = /^Key[CDVZY]$/.test(event.code || '')
    ? event.code.slice(3).toLowerCase() : event.key.toLowerCase();
  const textEditing = event.target instanceof HTMLElement &&
    (event.target.isContentEditable || event.target.matches('input[type="text"], textarea'));
  const clipboardTextEditing = textEditing;
  if (macroEditorOpen && historyShortcut && !clipboardTextEditing &&
      ['c', 'v', 'd'].includes(historyKey)) {
    event.preventDefault();
    if (historyKey === 'c') copyMacroEditorEvents();
    else if (historyKey === 'v') pasteMacroEditorEvents();
    else {
      const roots = selectedMacroEventRoots();
      insertMacroEventCopies(roots, roots.at(-1)?.id);
    }
    return;
  }
  if (macroEditorOpen && historyShortcut && !textEditing &&
      (historyKey === 'z' || historyKey === 'y')) {
    event.preventDefault();
    if (historyKey === 'y' || (historyKey === 'z' && event.shiftKey)) redoMacroEditorEvents();
    else undoMacroEditorEvents();
    return;
  }

  if (event.key === 'Escape' && !$('#macroEditorModal').classList.contains('hidden')) {
    requestMacroEditorExit();
    return;
  }

  if (event.key === 'Escape' && !$('#macroDeleteModal').classList.contains('hidden')) {
    closeMacroDelete();
    return;
  }

  if (event.key === 'Escape' && !$('#updatePromptModal').classList.contains('hidden')) {
    snoozeAvailableUpdate();
    return;
  }

});

localStorage.removeItem("umm-theme");
const systemThemePreference = window.matchMedia("(prefers-color-scheme: light)");
applyTheme(systemThemePreference.matches ? "light" : "dark");
systemThemePreference.addEventListener("change", event => {
  applyTheme(event.matches ? "light" : "dark");
});

applyLanguage(readStoredLanguage());
loadBuildInfo();

bridge?.addEventListener('message', event => applyMessage(event.data));
post('closeMacroEditorSession');
requestState();
render();

function runStartupAnimation() {
  const body = document.body;
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (reducedMotion) {
    body.classList.remove("app-starting");
    return;
  }

  requestAnimationFrame(() => {
    body.classList.remove("app-starting");
    body.classList.add("app-ready");
    playInterfaceOpeningAnimation();
    window.setTimeout(() => body.classList.remove("app-ready"), 850);
  });
}

let interfaceOpeningTimer = 0;

function playInterfaceOpeningAnimation() {
  const body = document.body;
  window.clearTimeout(interfaceOpeningTimer);
  body.classList.remove("interface-opening");
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  void body.offsetWidth;
  body.classList.add("interface-opening");
  interfaceOpeningTimer = window.setTimeout(() => {
    body.classList.remove("interface-opening");
    interfaceOpeningTimer = 0;
  }, 720);
}

runStartupAnimation();

$("#autoLootToggle").addEventListener("change", event => {
  if (!state.autoLootReady) { event.target.checked = false; return; }
  post("setAutoLootEnabled", { value: event.target.checked ? "1" : "0" });
});

$("#autoDialogueToggle").addEventListener("change", event => {
  if (!state.autoDialogueReady) { event.target.checked = false; return; }
  post("setAutoDialogueEnabled", { value: event.target.checked ? "1" : "0" });
});
$("#openDialogueSetupButton").addEventListener("click", () => post("openDialogueSetup", { theme: document.documentElement.dataset.theme }));

function suppressHoverTitles() {
  if (state.tooltipsEnabled) return;
  document.querySelectorAll("[title]").forEach(element => {
    element.setAttribute("data-suppressed-title", element.getAttribute("title"));
    element.removeAttribute("title");
  });
}
function applyTooltipPreference() {
  document.documentElement.dataset.tooltips = state.tooltipsEnabled ? "on" : "off";
  $("#tooltipsToggle").checked = state.tooltipsEnabled;
  if (state.tooltipsEnabled) {
    document.querySelectorAll("[data-suppressed-title]").forEach(element => {
      if (!element.hasAttribute("title")) element.setAttribute("title", element.getAttribute("data-suppressed-title"));
      element.removeAttribute("data-suppressed-title");
    });
  } else suppressHoverTitles();
}
const tooltipTitleObserver = new MutationObserver(suppressHoverTitles);
tooltipTitleObserver.observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["title"] });
$("#tooltipsToggle").addEventListener("change", event => {
  state.tooltipsEnabled = event.target.checked;
  applyTooltipPreference();
  post("setTooltipsEnabled", { value: state.tooltipsEnabled });
});
