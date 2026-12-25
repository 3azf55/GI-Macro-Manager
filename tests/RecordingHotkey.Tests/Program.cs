using UMM.UI;

static void Expect(bool value, string reason)
{
    if (!value) throw new InvalidOperationException(reason);
}

foreach (var key in new[] { "C", "V", "Z", "Y", "D", "F7" })
{
    Expect(RecordingHotkeyPolicy.ShouldCapture(key, false, false, false, false, false), $"Standalone {key} must toggle.");
    Expect(!RecordingHotkeyPolicy.ShouldCapture(key, false, true, false, false, false), $"Ctrl+{key} must pass through.");
    Expect(!RecordingHotkeyPolicy.ShouldCapture(key, false, true, false, true, false), $"Ctrl+Shift+{key} must pass through.");
    Expect(!RecordingHotkeyPolicy.ShouldCapture(key, false, false, true, false, false), $"Alt+{key} must pass through.");
    Expect(!RecordingHotkeyPolicy.ShouldCapture(key, false, false, false, false, true), $"Win+{key} must pass through.");
    Expect(RecordingHotkeyPolicy.ShouldCapture(key, true, true, true, true, true), "An owned key-up must remain captured.");
}
foreach (var key in new[] { "LControl", "RControl" })
{
    Expect(RecordingHotkeyPolicy.ShouldCapture(key, false, true, false, false, false), "The configured modifier itself must still work.");
    Expect(!RecordingHotkeyPolicy.ShouldCapture(key, false, true, true, false, false), "A chord using the toggle modifier must pass through.");
}
Expect(RecordingHotkeyPolicy.ShouldCapture("LAlt", false, false, true, false, false), "Standalone Alt toggle must remain available.");
Expect(RecordingHotkeyPolicy.ShouldCapture("Shift", false, false, false, true, false), "Standalone Shift toggle must remain available.");
Console.WriteLine("PASS: recording keys preserve modified shortcuts and matching releases.");
