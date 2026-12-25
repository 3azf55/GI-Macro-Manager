using System.Drawing;

namespace UMM.UI;

// Bounds are physical pixels; Dpi makes the saved size unambiguous. Legacy
// files lacked Dpi, so migrate their position/state with a fresh logical size.
internal sealed class WindowPlacement
{
    public int X { get; init; }
    public int Y { get; init; }
    public int Width { get; init; }
    public int Height { get; init; }
    public int Dpi { get; init; }
    public string? ScreenName { get; init; }
    public bool Maximized { get; init; }
    public int WindowSizeRevision { get; init; }
}

internal static class WindowPlacementPolicy
{
    internal const int MinimumWidth = 800, MinimumHeight = 540;
    internal const int DefaultWidth = 960, DefaultHeight = 640;
    internal const int CurrentWindowSizeRevision = 3;
    private static readonly Size[] PreviousDefaults =
        [new(1120, 720), new(1280, 760), new(1160, 700), new(1000, 620)];
    internal static bool ValidDpi(int dpi) => dpi is >= 48 and <= 768;
    private static int Scale(int pixels, int dpi, int sourceDpi = 96) =>
        (int)Math.Clamp(Math.Round(pixels * (double)dpi / sourceDpi), 1, int.MaxValue);

    internal static Size MinimumSize(int dpi, Rectangle workingArea)
    {
        dpi = ValidDpi(dpi) ? dpi : 96;
        return new(Math.Min(Scale(MinimumWidth, dpi), workingArea.Width),
            Math.Min(Scale(MinimumHeight, dpi), workingArea.Height));
    }

    internal static (Rectangle Bounds, bool Maximized) Resolve(WindowPlacement? saved,
        int dpi, Rectangle workingArea, bool migratePreviousDefault = false)
    {
        if (workingArea.Width <= 0 || workingArea.Height <= 0)
            throw new ArgumentException("A visible monitor working area is required.", nameof(workingArea));
        dpi = ValidDpi(dpi) ? dpi : 96;
        var knownDpi = saved is not null && ValidDpi(saved.Dpi);
        var migrateSize = migratePreviousDefault && knownDpi &&
            saved!.WindowSizeRevision < CurrentWindowSizeRevision &&
            (saved.WindowSizeRevision == 2
                ? MatchesSize(saved, new Size(900, 600))
                : MatchesSize(saved, new Size(800, 540)) ||
                    saved.WindowSizeRevision == 0 && PreviousDefaults.Any(size => MatchesSize(saved, size)));
        var width = knownDpi && !migrateSize && saved!.Width > 0 ? Scale(saved.Width, dpi, saved.Dpi) : Scale(DefaultWidth, dpi);
        var height = knownDpi && !migrateSize && saved!.Height > 0 ? Scale(saved.Height, dpi, saved.Dpi) : Scale(DefaultHeight, dpi);
        var minimum = MinimumSize(dpi, workingArea);
        width = Math.Max(minimum.Width, width);
        height = Math.Max(minimum.Height, height);
        var maximize = saved?.Maximized == true || width > workingArea.Width || height > workingArea.Height;
        width = Math.Min(width, workingArea.Width);
        height = Math.Min(height, workingArea.Height);
        var x = saved is null ? workingArea.Left + (workingArea.Width - width) / 2 : saved.X;
        var y = saved is null ? workingArea.Top + (workingArea.Height - height) / 2 : saved.Y;
        x = Math.Clamp(x, workingArea.Left, workingArea.Right - width);
        y = Math.Clamp(y, workingArea.Top, workingArea.Bottom - height);
        return (new Rectangle(x, y, width, height), maximize);
    }

    private static bool MatchesSize(WindowPlacement saved, Size size) =>
        saved.Width == Scale(size.Width, saved.Dpi) && saved.Height == Scale(size.Height, saved.Dpi);
}
