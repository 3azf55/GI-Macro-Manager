namespace UMM.UI;

internal sealed record LootBox(double X, double Y, double Width, double Height)
{
    public bool IsValid => double.IsFinite(X) && double.IsFinite(Y) && double.IsFinite(Width) && double.IsFinite(Height) &&
        X >= 0 && Y >= 0 && Width > 0 && Height > 0 && X + Width <= 1.000001 && Y + Height <= 1.000001;
    public (int X, int Y, int W, int H) Pixels(int width, int height) =>
        ((int)Math.Round(X * width), (int)Math.Round(Y * height), Math.Max(1, (int)Math.Round(Width * width)), Math.Max(1, (int)Math.Round(Height * height)));
}

internal sealed record LootSaturationSettings(LootBox Prompt, LootBox Icon, int[] PromptMask, int MinColorPercent = 25)
{
    public bool IsValid => Prompt is not null && Icon is not null && Prompt.IsValid && Icon.IsValid &&
        Icon.X >= Prompt.X + Prompt.Width && PromptMask is { Length: 256 } &&
        PromptMask.All(x => x is -1 or 0 or 1) && PromptMask.Count(x => x == 1) >= 20 &&
        PromptMask.Count(x => x == -1) >= 6 && MinColorPercent is >= 5 and <= 90;
}

// Heuristic foreground extraction: brighter than the local background ring,
// followed by HSV saturation/chroma tests. This is not semantic segmentation.
internal static class LootSaturationRule
{
    private static (int R, int G, int B, int V, double S) Pixel(byte[] pixels, int stride, int x, int y)
    {
        var i = y * stride + x * 4;
        int r = pixels[i + 2], g = pixels[i + 1], b = pixels[i];
        var max = Math.Max(r, Math.Max(g, b)); var min = Math.Min(r, Math.Min(g, b));
        return (r, g, b, max, max == 0 ? 0 : (double)(max - min) / max);
    }

    private static bool ValidBuffer(byte[] pixels, int width, int height, int stride) =>
        width is >= 4 and <= 4096 && height is >= 4 and <= 16384 &&
        (long)width * height <= 16 * 1024 * 1024 && stride >= width * 4 && (long)stride * height <= pixels.Length;
    private static bool Inside((int X, int Y, int W, int H) b, int width, int height) =>
        b.X >= 0 && b.Y >= 0 && b.W >= 4 && b.H >= 4 && b.X + b.W <= width && b.Y + b.H <= height;

    public static int[] CapturePrompt(byte[] pixels, int width, int height, int stride, LootBox box)
    {
        if (!ValidBuffer(pixels, width, height, stride) || !box.IsValid) throw new ArgumentException("Invalid reference image.");
        var b = box.Pixels(width, height);
        if (!Inside(b, width, height)) throw new ArgumentException("Prompt box is outside the image.");
        var mask = new int[256];
        for (var y = 0; y < 16; y++) for (var x = 0; x < 16; x++)
        {
            var p = Pixel(pixels, stride, b.X + Math.Min(b.W - 1, (int)((x + .5) * b.W / 16)),
                b.Y + Math.Min(b.H - 1, (int)((y + .5) * b.H / 16)));
            mask[y * 16 + x] = p.V >= 190 && p.S <= .15 ? 1 : p.V <= 100 ? -1 : 0;
        }
        return mask;
    }

    public static LootColorRule.SearchResult Find(byte[] pixels, int width, int height, int stride,
        LootSaturationSettings settings, int preferredOffset = 0, int? searchRadius = null)
    {
        var none = LootColorRule.SearchResult.NoMatch;
        if (!ValidBuffer(pixels, width, height, stride) || !settings.IsValid) return none;
        var prompt = settings.Prompt.Pixels(width, height); var icon = settings.Icon.Pixels(width, height);
        if (!Inside(prompt, width, height) || !Inside(icon, width, height)) return none;
        var tested = settings.PromptMask.Count(x => x != 0);
        var bestErrors = int.MaxValue; var bestOffset = 0; var found = false;
        var minimum = -Math.Min(prompt.Y, icon.Y);
        var maximum = height - Math.Max(prompt.Y + prompt.H, icon.Y + icon.H);
        if (searchRadius is int radius)
        {
            minimum = Math.Max(minimum, preferredOffset - Math.Max(0, radius));
            maximum = Math.Min(maximum, preferredOffset + Math.Max(0, radius));
        }
        for (var dy = minimum; dy <= maximum; dy++)
        {
            var errors = 0;
            for (var y = 0; y < 16; y++)
            {
                for (var x = 0; x < 16; x++)
                {
                    var expected = settings.PromptMask[y * 16 + x];
                    if (expected == 0) continue;
                    var p = Pixel(pixels, stride, prompt.X + Math.Min(prompt.W - 1, (int)((x + .5) * prompt.W / 16)),
                        prompt.Y + dy + Math.Min(prompt.H - 1, (int)((y + .5) * prompt.H / 16)));
                    if (expected == 1 ? !(p.V >= 180 && p.S <= .22) : p.V > 145) errors++;
                }
                if (errors > tested * .15) break;
            }
            // Locate F without consulting icon color. Do not move to a worse F
            // location merely because its adjacent background happens to be colored.
            if (errors <= tested * .15 && (errors < bestErrors || errors == bestErrors &&
                Math.Abs(dy - preferredOffset) < Math.Abs(bestOffset - preferredOffset)))
            { bestErrors = errors; bestOffset = dy; found = true; }
        }
        if (!found) return none;
        var left = icon.X; var top = icon.Y + bestOffset;
        var rs = new List<int>(); var gs = new List<int>(); var bs = new List<int>();
        // A ring outside the icon estimates its local backdrop; it must stay
        // inside the selected search region. Frames/text should be excluded at calibration.
        var pad = Math.Clamp(Math.Min(icon.W, icon.H) / 8, 2, 6);
        for (var y = Math.Max(0, top - pad); y < Math.Min(height, top + icon.H + pad); y++)
        for (var x = Math.Max(0, left - pad); x < Math.Min(width, left + icon.W + pad); x++)
        {
            if (x >= left && x < left + icon.W && y >= top && y < top + icon.H) continue;
            var p = Pixel(pixels, stride, x, y); rs.Add(p.R); gs.Add(p.G); bs.Add(p.B);
        }
        if (rs.Count < 12) return none;
        rs.Sort(); gs.Sort(); bs.Sort();
        var br = rs[rs.Count / 2]; var bg = gs[gs.Count / 2]; var bb = bs[bs.Count / 2];
        var backgroundValue = Math.Max(br, Math.Max(bg, bb));
        var foreground = 0; var colored = 0;
        for (var y = top; y < top + icon.H; y++) for (var x = left; x < left + icon.W; x++)
        {
            var p = Pixel(pixels, stride, x, y);
            var distance = Math.Max(Math.Abs(p.R - br), Math.Max(Math.Abs(p.G - bg), Math.Abs(p.B - bb)));
            if (p.V < backgroundValue + 28 || distance < 40) continue;
            foreground++;
            var chroma = p.V - Math.Min(p.R, Math.Min(p.G, p.B));
            if (p.S >= .28 && chroma >= 35) colored++;
        }
        var fraction = foreground == 0 ? 0 : (double)colored / foreground;
        var area = (double)colored / (icon.W * icon.H);
        var match = foreground >= 12 && fraction >= settings.MinColorPercent / 100d && area >= .08;
        return new LootColorRule.SearchResult(match, bestOffset, bestErrors, PromptFound: true,
            ColoredFraction: fraction, ColoredArea: area, BackgroundValue: backgroundValue);
    }
}

// Track the prompt independently of icon color. A white command must not make
// us jump to another row just because that row contains a colored resource.
internal sealed class LootVerticalTracker
{
    private int? _offset;
    private int _localFrames;
    private int _width, _height;
    private LootSaturationSettings? _settings;
    public bool LastSearchWasFull { get; private set; }

    public LootColorRule.SearchResult Find(byte[] pixels, int width, int height, int stride,
        LootSaturationSettings settings)
    {
        if (_width != width || _height != height || !ReferenceEquals(_settings, settings)) Reset();
        _width = width; _height = height; _settings = settings;
        var preferred = _offset ?? 0;
        var found = LootColorRule.SearchResult.NoMatch;
        LastSearchWasFull = false;
        if (_offset.HasValue && _localFrames < 30)
        {
            var radius = Math.Max(6, settings.Prompt.Pixels(width, height).H / 2);
            found = LootSaturationRule.Find(pixels, width, height, stride, settings, preferred, radius);
            _localFrames++;
        }
        // A lost local match triggers the full scan in this same frame.
        // Periodic full scans also prevent a stale local candidate from sticking.
        if (!found.PromptFound)
        {
            LastSearchWasFull = true;
            found = LootSaturationRule.Find(pixels, width, height, stride, settings, preferred);
            _localFrames = 0;
        }
        _offset = found.PromptFound ? found.OffsetY : null;
        return found;
    }

    public void Reset()
    {
        _offset = null; _localFrames = 0; _width = 0; _height = 0;
        _settings = null; LastSearchWasFull = false;
    }
}
