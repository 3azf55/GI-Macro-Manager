using System.Drawing;
using System.Text.Json;
using UMM.UI;

var checks = 0;
void Check(bool condition, string message)
{
    if (!condition) throw new Exception(message);
    checks++;
    Console.WriteLine("PASS " + message);
}
var large = new Rectangle(0, 0, 3840, 2080);
foreach (var dpi in new[] { 96, 120, 144, 192 })
{
    var first = WindowPlacementPolicy.Resolve(null, dpi, large);
    Check(first.Bounds.Size == new Size(960 * dpi / 96, 640 * dpi / 96) && !first.Maximized,
        $"first launch preserves logical size at DPI {dpi}");
    var migrated = WindowPlacementPolicy.Resolve(JsonSerializer.Deserialize<WindowPlacement>(
        "{\"X\":50,\"Y\":80,\"Width\":920,\"Height\":600}"), dpi, large);
    Check(migrated.Bounds.Size == first.Bounds.Size && migrated.Bounds.Location == new Point(50, 80),
        $"legacy placement resets ambiguous size but preserves position at DPI {dpi}");
    var saved = new WindowPlacement { X = 100, Y = 150, Width = 1620, Height = 1020, Dpi = 144 };
    var restored = WindowPlacementPolicy.Resolve(saved, dpi, large, migratePreviousDefault: true);
    Check(restored.Bounds.Size == new Size(1080 * dpi / 96, 680 * dpi / 96) &&
        restored.Bounds.Location == new Point(100, 150),
        $"saved 150% window retains its chosen size after the default size change at DPI {dpi}");
    var previousDefault = new WindowPlacement { X = 100, Y = 150, Width = 1740, Height = 1050, Dpi = 144, Maximized = true };
    var updated = WindowPlacementPolicy.Resolve(previousDefault, dpi, large, migratePreviousDefault: true);
    Check(updated.Bounds.Size == first.Bounds.Size && updated.Bounds.Location == new Point(100, 150) && updated.Maximized,
        $"previous default size migrates while preserving position and maximize state at DPI {dpi}");
    var editorRestore = WindowPlacementPolicy.Resolve(previousDefault, dpi, large);
    Check(editorRestore.Bounds.Size == new Size(1160 * dpi / 96, 700 * dpi / 96),
        $"editor restoration keeps the exact pre-editor size at DPI {dpi}");
    var roundTrip = WindowPlacementPolicy.Resolve(JsonSerializer.Deserialize<WindowPlacement>(JsonSerializer.Serialize(
        new WindowPlacement { X = restored.Bounds.X, Y = restored.Bounds.Y, Width = restored.Bounds.Width,
            Height = restored.Bounds.Height, Dpi = dpi, ScreenName = "DISPLAY2" })), 144, large);
    Check(roundTrip.Bounds.Size == new Size(1620, 1020), $"repeated restore/save does not accumulate scaling at DPI {dpi}");
}
var small = new Rectangle(0, 0, 1366, 728);
var limited = WindowPlacementPolicy.Resolve(null, 192, small);
Check(limited.Maximized && limited.Bounds == small, "small high-DPI screen uses its working area without extending past the taskbar");
Check(WindowPlacementPolicy.MinimumSize(192, small) == small.Size, "minimum size never forces a window larger than a small monitor");
var negative = new Rectangle(-1920, -100, 1920, 1040);
var screenshotPlacement = JsonSerializer.Deserialize<WindowPlacement>(
    """{"X":256,"Y":133,"Width":1400,"Height":900,"Dpi":120,"CompactDefaultApplied":true}""");
var compact = WindowPlacementPolicy.Resolve(screenshotPlacement, 120, new Rectangle(0, 0, 1920, 1160),
    migratePreviousDefault: true);
Check(compact.Bounds == new Rectangle(256, 133, 1200, 800),
    "The previously saved 1400 × 900 physical window at 125% opens at 1200 × 800 in the same position");
var previousCompact = WindowPlacementPolicy.Resolve(
    new WindowPlacement { Width = 1000, Height = 675, Dpi = 120, WindowSizeRevision = 1 },
    120, large, migratePreviousDefault: true);
Check(previousCompact.Bounds.Size == new Size(1200, 800), "The compact preset migrates to the new size");
var previousIntermediate = WindowPlacementPolicy.Resolve(
    new WindowPlacement { Width = 1125, Height = 750, Dpi = 120, WindowSizeRevision = 2 },
    120, large, migratePreviousDefault: true);
Check(previousIntermediate.Bounds.Size == new Size(1200, 800), "The intermediate preset expands at the saved DPI");
var deliberatelyResized = WindowPlacementPolicy.Resolve(
    new WindowPlacement { Width = 1160, Height = 700, Dpi = 96, WindowSizeRevision = WindowPlacementPolicy.CurrentWindowSizeRevision },
    96, large, migratePreviousDefault: true);
Check(deliberatelyResized.Bounds.Size == new Size(1160, 700), "later manual resizing to the previous default is respected");
var moved = WindowPlacementPolicy.Resolve(new WindowPlacement { X = 6000, Y = 9000, Width = 1120, Height = 720, Dpi = 96 }, 96, negative);
Check(negative.Contains(moved.Bounds), "disconnected monitor coordinates are clamped into a negative-origin monitor");
var narrow = WindowPlacementPolicy.Resolve(new WindowPlacement { Width = 400, Height = 200, Dpi = 96 }, 144, large);
Check(narrow.Bounds.Size == new Size(1200, 810), "saved undersized window receives a DPI-aware readable minimum");
var maximized = WindowPlacementPolicy.Resolve(new WindowPlacement { Width = 1120, Height = 720, Dpi = 96, Maximized = true }, 96, large);
Check(maximized.Maximized && maximized.Bounds.Size == new Size(1120, 720), "explicit maximize preserves usable normal restore bounds");
var corrupt = WindowPlacementPolicy.Resolve(new WindowPlacement { X = int.MaxValue, Y = int.MinValue,
    Width = int.MaxValue, Height = int.MaxValue, Dpi = 48 }, 192, small);
Check(corrupt.Maximized && small.Contains(corrupt.Bounds), "extreme saved values cannot overflow or escape the monitor");
var badDpi = WindowPlacementPolicy.Resolve(new WindowPlacement { Width = 1, Height = 1, Dpi = -1 }, 0, large);
Check(badDpi.Bounds.Size == new Size(960, 640), "invalid saved/current DPI recovers with default logical dimensions");
var portrait = new Rectangle(1920, 0, 900, 1560);
Check(portrait.Contains(WindowPlacementPolicy.Resolve(null, 120, portrait).Bounds), "portrait monitor retains reachable bounds");
Console.WriteLine($"PASS: {checks} window placement checks. Native DPI events and WebView rendering require Windows.");
