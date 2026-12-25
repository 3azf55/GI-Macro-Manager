namespace UMM.UI;

internal static class RecordingHotkeyPolicy
{
    // Retain the matching key-up for a toggle press already consumed by the
    // recorder, even when a modifier was pressed before its release.
    internal static bool ShouldCapture(string key, bool alreadyCaptured,
        bool ctrl, bool alt, bool shift, bool windows) =>
        alreadyCaptured || !(windows ||
            (ctrl && !IsModifier(key, "LControl", "RControl")) ||
            (alt && !IsModifier(key, "LAlt", "RAlt")) ||
            (shift && !IsModifier(key, "Shift", "LShift", "RShift")));

    private static bool IsModifier(string key, params string[] names) =>
        names.Any(name => key.Equals(name, StringComparison.OrdinalIgnoreCase));
}
