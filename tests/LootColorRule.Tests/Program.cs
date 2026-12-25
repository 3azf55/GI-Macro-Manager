using UMM.UI;
using System.Text.Json;

var passed = 0;
void Check(bool condition, string description)
{
    if (!condition) throw new Exception(description);
    passed++;
    Console.WriteLine("PASS: " + description);
}
var anchors = new List<LootColorAnchor> { new(.1, .2, 240, 240, 240), new(.7, .6, 150, 100, 40) };
Check(LootColorRule.Matches(anchors, new[] { (240, 240, 240), (150, 100, 40) }, 18), "Exact resource colors match");
Check(LootColorRule.Matches(anchors, new[] { (222, 240, 240), (150, 118, 40) }, 18), "Tolerance boundary is inclusive");
Check(!LootColorRule.Matches(anchors, new[] { (221, 240, 240), (150, 100, 40) }, 18), "One failing channel rejects all-anchor rule");
Check(!LootColorRule.Matches(anchors, new[] { (240, 240, 240), (255, 255, 255) }, 18), "Shared interaction prompt alone is not enough");
Check(!LootColorRule.Matches(anchors.Take(1).ToList(), new[] { (240, 240, 240) }, 18), "Single-point calibration cannot match");
Check(!LootColorRule.Matches(anchors, new[] { (240, 240, 240) }, 18), "Incomplete capture cannot match");
Check(!LootColorRule.Matches(anchors, new[] { (240, 240, 240), (150, 100, 40) }, 81), "Invalid tolerance cannot match");
var gate = new LootMatchGate();
Check(!gate.Observe(true) && gate.Observe(true), "Two consecutive matches required");
Check(!gate.Observe(false) && !gate.Observe(true), "A miss breaks consecutive confirmation immediately");
gate.Reset();
Check(!gate.Observe(true), "Focus loss / stop resets confirmation");
var calibration = new LootCalibration(1920, 1080, .55, .45, .1, .08, 18, anchors);
Check(calibration.IsValid && calibration.Supports(2560, 1440), "Same aspect ratio supports proportional scaling");
Check(!calibration.Supports(3440, 1440) && !calibration.Supports(0, 0), "Changed aspect ratio and empty client rejected");
Check(!(calibration with { X = double.NaN }).IsValid, "NaN calibration rejected");
Check(!(calibration with { X = .95 }).IsValid, "Out-of-bounds region rejected");
Check(!(calibration with { Anchors = new() { new(.1, .2, 256, 0, 0) } }).IsValid, "Invalid stored RGB rejected");
Check(!(calibration with { Anchors = null! }).IsValid, "Malformed null anchor list rejected");
var restored = JsonSerializer.Deserialize<LootCalibration>(JsonSerializer.Serialize(calibration));
Check(restored?.IsValid == true && restored.Anchors.SequenceEqual(anchors), "Calibration serialization preserves points");
// The rule cannot distinguish semantically different scenes with identical sampled colors.
// This is why the preview exports labeled negatives rather than claiming resource certainty.
var indistinguishableNegative = new[] { (240, 240, 240), (150, 100, 40) };
Check(LootColorRule.Matches(anchors, indistinguishableNegative, 18), "Identical-color negative exposes the intended color-only limitation");
const int width = 96, height = 160, stride = width * 4 + 8;
var movingAnchors = new List<LootColorAnchor> {
    new(20d / (width - 1), 20d / (height - 1), 240, 240, 240),
    new(70d / (width - 1), 24d / (height - 1), 150, 100, 40)
};
byte[] Scene(int promptY, int resourceY)
{
    var pixels = new byte[stride * height];
    for (var y = 0; y < height; y++) for (var x = 0; x < width; x++)
    { var index = y * stride + x * 4; pixels[index] = 60; pixels[index + 1] = 40; pixels[index + 2] = 20; pixels[index + 3] = 255; }
    void Patch(int cx, int cy, int r, int g, int b)
    {
        for (var y = Math.Max(0, cy - 1); y <= Math.Min(height - 1, cy + 1); y++)
        for (var x = cx - 1; x <= cx + 1; x++)
        { var index = y * stride + x * 4; pixels[index] = (byte)b; pixels[index + 1] = (byte)g; pixels[index + 2] = (byte)r; }
    }
    Patch(20, promptY, 240, 240, 240); Patch(70, resourceY, 150, 100, 40);
    return pixels;
}
LootColorRule.SearchResult Find(byte[] pixels) => LootColorRule.FindVertical(width, height, pixels, stride, movingAnchors, 0);
foreach (var shift in new[] { -10, 0, 35, 70, 100, 135 })
{
    var found = Find(Scene(20 + shift, 24 + shift));
    Check(found.Matched && found.OffsetY == shift, $"Row shift {shift:+0;-0;0} px is located with preserved spacing");
}
Check(!Find(Scene(120, 90)).Matched, "Colors from unrelated rows cannot form a match");
Check(!Find(Scene(20, 500)).Matched, "Prompt without matching resource is rejected throughout region");
Check(!LootColorRule.FindVertical(width, height, new byte[8], stride, movingAnchors, 18).Matched, "Truncated screenshot buffer is rejected");
gate.Reset();
Check(!gate.Observe(true, 0) && !gate.Observe(true, 70) && gate.Observe(true, 70), "Moving to a new row requires fresh confirmation");
Check(gate.Observe(true, 72), "Small 2-pixel detection jitter keeps confirmation");
Check(!gate.Observe(false) && !gate.Observe(true, 72), "Loss of visual target resets tracked confirmation");
var orangePoints = movingAnchors.Select(a => a with { }).ToList();
orangePoints[1] = orangePoints[1] with { R = 230, G = 110, B = 20 };
var multi = calibration with { Anchors = movingAnchors, Tolerance = 0, ResourceColors = new() { orangePoints } };
var blueFrame = Scene(90, 94);
var orangeFrame = Scene(55, 59);
for (var y = 58; y <= 60; y++) for (var x = 69; x <= 71; x++)
{ var index = y * stride + x * 4; orangeFrame[index] = 20; orangeFrame[index + 1] = 110; orangeFrame[index + 2] = 230; }
var blueFound = LootColorRule.FindResources(width, height, blueFrame, stride, multi);
var orangeFound = LootColorRule.FindResources(width, height, orangeFrame, stride, multi);
Check(blueFound.Matched && blueFound.ResourceIndex == 0 && blueFound.OffsetY == 70, "Original resource remains active after adding a color");
Check(orangeFound.Matched && orangeFound.ResourceIndex == 1 && orangeFound.OffsetY == 35, "Additional color matches with independent vertical tracking");
var wrongPrompt = multi with { ResourceColors = new() { orangePoints.Select((a, i) => i == 0 ? a with { R = 80, G = 20, B = 10 } : a).ToList() } };
Check(!LootColorRule.FindResources(width, height, orangeFrame, stride, wrongPrompt).Matched, "Prompt from one profile and resource from another are not combined");
Check(!LootColorRule.FindResources(width, height, orangeFrame, stride, multi with { ResourceColors = null }).Matched, "Removing added color stops matching that resource");
var multiRestored = JsonSerializer.Deserialize<LootCalibration>(JsonSerializer.Serialize(multi))!;
Check(multiRestored.IsValid && multiRestored.ResourceCount == 2 && multiRestored.PointsFor(1).SequenceEqual(orangePoints), "Multiple color profiles persist and restore");
Check(calibration.ResourceCount == 1 && calibration.IsValid, "Old single-resource calibration remains compatible");
Check(!(multi with { ResourceColors = new() { new() } }).IsValid, "Incomplete extra profile rejected");
Check(!(multi with { ResourceColors = new() { null! } }).IsValid, "Null extra profile rejected");
Check(!(multi with { ResourceColors = Enumerable.Range(0, 12).Select(_ => orangePoints).ToList() }).IsValid, "More than twelve total resources rejected");
gate.Reset();
Check(!gate.Observe(true, 35, 0) && !gate.Observe(true, 35, 1) && gate.Observe(true, 35, 1), "Switching matched resource restarts confirmation");
if (args.Length == 1)
{
    using var fixture = JsonDocument.Parse(File.ReadAllText(args[0]));
    var f = fixture.RootElement;
    var screenshotAnchors = JsonSerializer.Deserialize<List<LootColorAnchor>>(f.GetProperty("anchors").GetRawText())!;
    var found = LootColorRule.FindVertical(f.GetProperty("width").GetInt32(), f.GetProperty("height").GetInt32(),
        Convert.FromBase64String(f.GetProperty("bgra").GetString()!), f.GetProperty("stride").GetInt32(), screenshotAnchors, 18);
    Console.WriteLine($"Screenshot diagnostic (approximate coordinates): match={found.Matched}, Y={found.OffsetY}, difference={found.WorstDifference}");
}
Console.WriteLine($"{passed} visual-rule checks passed.");
