using System.Runtime.InteropServices;

namespace UMM.UI;

// Track only physical F transitions. GetAsyncKeyState also sees our injected
// 15ms hold, so using it alone would cancel each FASTLOOT press as manual input.
internal sealed class PhysicalFKeyState : IDisposable
{
    private delegate nint HookProc(int code, nint message, nint data);
    [StructLayout(LayoutKind.Sequential)]
    private struct KeyboardData { public uint Key, ScanCode, Flags, Time; public nuint ExtraInfo; }
    private readonly HookProc _callback;
    private nint _hook;
    public bool IsDown { get; private set; }
    public bool IsAvailable => _hook != 0;

    public PhysicalFKeyState() => _callback = OnKeyboard;

    public bool Enable(out string? error)
    {
        if (_hook != 0) { error = null; return true; }
        IsDown = (GetAsyncKeyState(0x46) & 0x8000) != 0;
        _hook = SetWindowsHookEx(13, _callback, GetModuleHandle(null), 0);
        error = _hook == 0 ? $"Physical F guard unavailable (Windows error {Marshal.GetLastWin32Error()})." : null;
        return _hook != 0;
    }

    private nint OnKeyboard(int code, nint message, nint data)
    {
        try
        {
            if (code >= 0)
            {
                var key = Marshal.PtrToStructure<KeyboardData>(data);
                Observe(key.Key, key.Flags, (int)message);
            }
        }
        catch (Exception) { /* Native callbacks must never leak exceptions. */ }
        // No input, UI work or blocking operations inside the hook callback.
        return CallNextHookEx(_hook, code, message, data);
    }

    internal void Observe(uint key, uint flags, int message)
    {
        if (key != 0x46 || (flags & 0x10) != 0) return;
        if (message is 0x0100 or 0x0104) IsDown = true;
        else if (message is 0x0101 or 0x0105) IsDown = false;
    }

    public void Disable()
    {
        if (_hook != 0) UnhookWindowsHookEx(_hook);
        _hook = 0;
        IsDown = false;
    }

    public void Dispose() => Disable();

    [DllImport("user32.dll", SetLastError = true)]
    private static extern nint SetWindowsHookEx(int id, HookProc callback, nint module, uint thread);
    [DllImport("user32.dll")]
    private static extern nint CallNextHookEx(nint hook, int code, nint message, nint data);
    [DllImport("user32.dll")]
    private static extern bool UnhookWindowsHookEx(nint hook);
    [DllImport("user32.dll")]
    private static extern short GetAsyncKeyState(int key);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    private static extern nint GetModuleHandle(string? module);
}
