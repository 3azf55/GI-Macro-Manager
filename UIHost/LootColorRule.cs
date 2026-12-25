using System.Drawing;

namespace UMM.UI;

// Pure visual rule. No input simulation, process-memory access or game hooks.
internal sealed record LootColorAnchor(double X, double Y, int R, int G, int B);
internal sealed record LootCalibration(int Width, int Height, double X, double Y,
    double RegionWidth, double RegionHeight, int Tolerance, List<LootColorAnchor> Anchors,
    List<List<LootColorAnchor>>? ResourceColors = null, LootSaturationSettings? Saturation = null) : IVisualCalibration
{
    public int ResourceCount => (Anchors?.Count >= 2 ? 1 : 0) + (ResourceColors?.Count ?? 0);
    public IReadOnlyList<LootColorAnchor> PointsFor(int resourceIndex) => resourceIndex == 0 ? Anchors : ResourceColors![resourceIndex - 1];
    private static bool ValidPoints(List<LootColorAnchor>? points, int minimum) =>
        points is not null && points.Count >= minimum && points.Count <= 8 &&
        points.All(a => a is not null && double.IsFinite(a.X) && double.IsFinite(a.Y) &&
            a.X is >= 0 and <= 1 && a.Y is >= 0 and <= 1 &&
            a.R is >= 0 and <= 255 && a.G is >= 0 and <= 255 && a.B is >= 0 and <= 255);
    public bool IsValid => Width is >= 320 and <= 16384 && Height is >= 200 and <= 16384 &&
        double.IsFinite(X) && double.IsFinite(Y) && double.IsFinite(RegionWidth) && double.IsFinite(RegionHeight) &&
        X >= 0 && Y >= 0 && RegionWidth > 0 && RegionHeight > 0 &&
        X + RegionWidth <= 1.000001 && Y + RegionHeight <= 1.000001 &&
        Tolerance is >= 0 and <= 80 && ValidPoints(Anchors, 0) &&
        (ResourceColors is null || ResourceColors.Count <= 11 && ResourceColors.All(p => ValidPoints(p, 2))) &&
        (Saturation is null || Saturation.IsValid);

    // Convert both old cropped calibrations and new full-image boxes into a
    // narrow full-height strip. Preserve the F/icon positions in client space.
    public LootCalibration WithVerticalSearch()
    {
        if (!IsValid || Saturation is null) return this;
        LootBox Absolute(LootBox b) => new(X + b.X * RegionWidth, Y + b.Y * RegionHeight,
            b.Width * RegionWidth, b.Height * RegionHeight);
        var prompt = Absolute(Saturation.Prompt);
        var icon = Absolute(Saturation.Icon);
        var left = Math.Max(0, (int)Math.Floor(Math.Min(prompt.X, icon.X) * Width + 1e-7) - 8);
        var right = Math.Min(Width, (int)Math.Ceiling(Math.Max(prompt.X + prompt.Width,
            icon.X + icon.Width) * Width - 1e-7) + 8);
        var x = (double)left / Width;
        var stripWidth = (double)(right - left) / Width;
        LootBox Relative(LootBox b) => new((b.X - x) / stripWidth, b.Y, b.Width / stripWidth, b.Height);
        return this with { X = x, Y = 0, RegionWidth = stripWidth, RegionHeight = 1,
            Anchors = new(), ResourceColors = null,
            Saturation = Saturation with { Prompt = Relative(prompt), Icon = Relative(icon) } };
    }

    public bool Supports(int width, int height) => IsValid && width > 0 && height > 0 &&
        Math.Abs((double)width / height / ((double)Width / Height) - 1) < .01;

    public static IEnumerable<LootCalibration> ProjectLayouts(LootCalibration source, Size target)
    {
        if (source.Saturation is not { } detector) yield break;
        LootBox InClient(LootBox box) => new(source.X + box.X * source.RegionWidth,
            source.Y + box.Y * source.RegionHeight, box.Width * source.RegionWidth, box.Height * source.RegionHeight);
        var prompt = InClient(detector.Prompt);
        var icon = InClient(detector.Icon);
        var client = new Rectangle(Point.Empty, target);
        foreach (var projection in HudProjection.Candidates(new Size(source.Width, source.Height), target,
            prompt, centerFirst: true))
        {
            var f = projection.Project(prompt);
            var resource = projection.Project(icon);
            if (f.Width < 4 || f.Height < 4 || resource.Width < 4 || resource.Height < 4 ||
                !client.Contains(f) || !client.Contains(resource) || resource.Left < f.Right)
                continue;
            var left = Math.Max(0, f.Left - 8);
            var right = Math.Min(target.Width, resource.Right + 8);
            var stripWidth = right - left;
            if (stripWidth > 4096 || (long)stripWidth * target.Height > 16 * 1024 * 1024) continue;
            var strip = new Size(stripWidth, target.Height);
            f.Offset(-left, 0);
            resource.Offset(-left, 0);
            var adapted = source with { Width = target.Width, Height = target.Height, X = (double)left / target.Width,
                Y = 0, RegionWidth = (double)stripWidth / target.Width, RegionHeight = 1,
                Saturation = detector with { Prompt = HudProjection.Normalize(f, strip),
                    Icon = HudProjection.Normalize(resource, strip) } };
            if (adapted.IsValid) yield return adapted;
        }
    }
}

internal static class LootColorRule
{
    public sealed record SearchResult(bool Matched, int OffsetY, int WorstDifference, int ResourceIndex = 0,
        bool PromptFound = false, double ColoredFraction = 0, double ColoredArea = 0, double BackgroundValue = 0)
    {
        public static readonly SearchResult NoMatch = new(false, 0, 256);
    }

    public static SearchResult FindResources(int width, int height, byte[] bgra, int stride,
        LootCalibration calibration, int preferredOffset = 0, int preferredResource = 0)
    {
        if (!calibration.IsValid || calibration.Anchors.Count < 2) return SearchResult.NoMatch;
        var best = SearchResult.NoMatch;
        for (var index = 0; index < calibration.ResourceCount; index++)
        {
            var found = FindVertical(width, height, bgra, stride, calibration.PointsFor(index),
                calibration.Tolerance, index == preferredResource ? preferredOffset : 0);
            if (found.Matched && (!best.Matched || found.WorstDifference < best.WorstDifference ||
                (found.WorstDifference == best.WorstDifference && index == preferredResource)))
                best = found with { ResourceIndex = index };
        }
        return best;
    }

    // Move the entire constellation together, never match each point at an
    // unrelated row. Search only Y: the interaction column stays at the same X.
    // BGRA pixels are copied from a screenshot, not from the game process.
    public static SearchResult FindVertical(int width, int height, byte[] bgra, int stride,
        IReadOnlyList<LootColorAnchor> anchors, int tolerance, int preferredOffset = 0)
    {
        if (width is < 4 or > 640 || height is < 4 or > 320 || stride < width * 4 ||
            (long)stride * height > bgra.Length || anchors.Count is < 2 or > 8 || tolerance is < 0 or > 80)
            return SearchResult.NoMatch;
        var xs = new int[anchors.Count]; var ys = new int[anchors.Count];
        for (var i = 0; i < anchors.Count; i++)
        {
            var a = anchors[i];
            if (!double.IsFinite(a.X) || !double.IsFinite(a.Y) || a.X is < 0 or > 1 || a.Y is < 0 or > 1)
                return SearchResult.NoMatch;
            xs[i] = (int)Math.Round(a.X * (width - 1));
            ys[i] = (int)Math.Round(a.Y * (height - 1));
        }
        var best = SearchResult.NoMatch;
        var bestTotal = int.MaxValue;
        for (var dy = -ys.Min(); dy < height - ys.Max(); dy++)
        {
            var worst = 0; var total = 0;
            for (var i = 0; i < anchors.Count; i++)
            {
                var x = xs[i]; var y = ys[i] + dy;
                var r = 0; var g = 0; var b = 0; var n = 0;
                for (var yy = Math.Max(0, y - 1); yy <= Math.Min(height - 1, y + 1); yy++)
                for (var xx = Math.Max(0, x - 1); xx <= Math.Min(width - 1, x + 1); xx++)
                {
                    var offset = yy * stride + xx * 4;
                    b += bgra[offset]; g += bgra[offset + 1]; r += bgra[offset + 2]; n++;
                }
                var difference = Difference(anchors[i], (r / n, g / n, b / n));
                worst = Math.Max(worst, difference); total += difference;
                if (worst > tolerance) break;
            }
            if (worst > tolerance) continue;
            if (!best.Matched || worst < best.WorstDifference ||
                (worst == best.WorstDifference && (total < bestTotal ||
                (total == bestTotal && Math.Abs(dy - preferredOffset) < Math.Abs(best.OffsetY - preferredOffset)))))
            { best = new SearchResult(true, dy, worst); bestTotal = total; }
        }
        return best;
    }

    // All anchors must pass; a shared white pixel alone is deliberately insufficient.
    public static bool Matches(IReadOnlyList<LootColorAnchor> anchors,
        IReadOnlyList<(int R, int G, int B)> observed, int tolerance) =>
        anchors.Count is >= 2 and <= 8 && observed.Count == anchors.Count &&
        tolerance is >= 0 and <= 80 &&
        anchors.Select((a, i) => Difference(a, observed[i]) <= tolerance).All(value => value);

    public static int Difference(LootColorAnchor a, (int R, int G, int B) b) =>
        Math.Max(Math.Abs(a.R - b.R), Math.Max(Math.Abs(a.G - b.G), Math.Abs(a.B - b.B)));
}

internal sealed class LootMatchGate
{
    private int _consecutive;
    private int _offset;
    private int _resource;
    public int PreferredOffset => _consecutive > 0 ? _offset : 0;
    public int PreferredResource => _consecutive > 0 ? _resource : 0;
    public bool Observe(bool match, int offsetY = 0, int resourceIndex = 0)
    {
        if (!match) { Reset(); return false; }
        _consecutive = _consecutive > 0 && _resource == resourceIndex && Math.Abs(offsetY - _offset) <= 4 ? Math.Min(2, _consecutive + 1) : 1;
        _offset = offsetY;
        _resource = resourceIndex;
        return _consecutive == 2;
    }
    public void Reset() { _consecutive = 0; _offset = 0; _resource = 0; }
}
