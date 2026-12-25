namespace UMM.UI;

internal static class WindowMessagePolicy
{
    public static bool IsContextMenuRequest(int message, nint parameter)
    {
        const int wmContextMenu = 0x007B, wmSysCommand = 0x0112;
        const int scMouseMenu = 0xF090, scKeyMenu = 0xF100;
        // Windows reserves the low four bits of a system command for flags.
        var command = (int)(parameter.ToInt64() & 0xFFF0);
        return message == wmContextMenu ||
            (message == wmSysCommand && command is scMouseMenu or scKeyMenu);
    }
}
