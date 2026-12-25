using UMM.UI;
using System.Drawing;
using System.Text.Json;
var passed = 0;
void Check(bool value, string label)
{
    if (!value) throw new Exception(label);
    passed++; Console.WriteLine("PASS: " + label);
}
var reference = Enumerable.Range(0, 1024).Select(i => i % 32 is >= 10 and <= 20 && i / 32 is >= 5 and <= 26 ? 200 : 50).ToArray();
Check(DialogueVisualRule.Matches(reference, reference), "Visible reference matches");
Check(DialogueVisualRule.Matches(reference, reference.Select(x => x + 20).ToArray()), "Uniform brightness change preserves the symbol");
Check(DialogueVisualRule.Matches(reference, reference.Select((x, i) => x + i % 7 - 3).ToArray()), "Small capture noise is tolerated");
Check(!DialogueVisualRule.Matches(reference, Enumerable.Repeat(50, 1024).ToArray()), "Disappearing indicator is rejected");
Check(!DialogueVisualRule.Matches(reference, reference.Select(x => 250 - x).ToArray()), "Opposite contrast is rejected");
var displaced = Enumerable.Range(0, 1024).Select(i => reference[i / 32 * 32 + (i % 32 + 15) % 32]).ToArray();
Check(!DialogueVisualRule.Matches(reference, displaced), "Different spatial pattern is rejected");
Check(!DialogueVisualRule.Matches(reference, new int[1023]), "Truncated samples are rejected");
var c = new DialogueCalibration(1920,1080,new LootBox(.7,.8,.03,.04),reference);
Check(c.IsValid && c.Supports(2560,1440), "Normalized calibration supports same aspect ratio");
Check(!c.Supports(1920,1200) && !c.Supports(0,0), "Direct scaling is limited to matching ratios");
Check(!(c with { Samples = null! }).IsValid, "Null template is rejected");
Check(!(c with { Region = null! }).IsValid, "Null region is rejected");
Check(!(c with { Region = new LootBox(.99,.8,.03,.04) }).IsValid, "Region beyond client is rejected");
Check(!(c with { Samples = Enumerable.Repeat(80,1024).ToArray() }).IsValid, "Plain reference is rejected");
Check(!(c with { Samples = reference.Select(x=>x+256).ToArray() }).IsValid, "Invalid grayscale values are rejected");
var loaded=JsonSerializer.Deserialize<DialogueCalibration>(JsonSerializer.Serialize(c));
Check(loaded?.IsValid == true && loaded.Samples.SequenceEqual(reference), "Saved reference round-trips");
var directory = Path.Combine(Path.GetTempPath(), "gimm-calibration-" + Guid.NewGuid().ToString("N"));
try
{
    var profiles = new VisualCalibrationProfiles<DialogueCalibration>(directory, "dialogue-calibration");
    IReadOnlyList<DialogueCalibration> Resolve(int width, int height) =>
        profiles.Resolve(new Size(width, height), DialogueCalibration.ProjectLayouts);
    Directory.CreateDirectory(directory);
    File.WriteAllText(Path.Combine(directory, "dialogue-calibration.json"), JsonSerializer.Serialize(c));
    Check(Resolve(2560, 1440).Single().Height == 1080,
        "Existing single calibration is available before profile migration");
    profiles.Save(c);
    profiles.Save(c with { Width = 1920, Height = 1200 });
    Check(Resolve(2560, 1440).Single().Height == 1080,
        "Auto select scales the matching 16:9 profile");
    Check(Resolve(1920, 1200).Single().Height == 1200,
        "Exact 16:10 profile wins");
    var path = Path.Combine(directory, "dialogue-calibration-profiles.json");
    var saved = File.ReadAllText(path);
    foreach (var size in new[] { new Size(1024, 768), new Size(3440, 1440), new Size(5120, 1440), new Size(1080, 1920) })
    {
        var candidates = Resolve(size.Width, size.Height);
        Check(candidates.Count is >= 1 and <= 7 && candidates.All(value =>
            value.Supports(size.Width, size.Height) && value.Samples.SequenceEqual(reference)),
            $"New ratio {size} projects bounded candidates from a saved reference");
    }
    Check(File.ReadAllText(path) == saved && Resolve(0,0).Count == 0,
        "Adaptation leaves saved profiles intact and rejects a zero client");
    var toolbar = c with { Region = new LootBox(1800d / 1920, 40d / 1080, 30d / 1920, 30d / 1080) };
    var wide = DialogueCalibration.ProjectLayouts(toolbar, new Size(3440, 1440)).ToArray();
    Check(wide[0].Region.Pixels(3440,1440) == (3280, 53, 40, 40),
        "Wide dialogue HUD keeps its top-right offset and symbol shape");
    var portrait = DialogueCalibration.ProjectLayouts(toolbar, new Size(1080, 1920)).ToArray();
    Check(portrait.Any(value => value.Region.Pixels(1080, 1920) == (1012, 679, 17, 17)),
        "A centered viewport can move the dialogue HUD down in a tall window");
    var search = new VisualLayoutSearch<DialogueCalibration>();
    search.Reset(wide);
    search.Observe(false);
    Check(search.Current == wide[1], "A miss moves the detector to another candidate");
    search.Observe(true);
    Check(search.Current == wide[1], "A match retains the area for the confirmation frame");
    search.Reset(Resolve(1024,768));
    Check(search.Current?.Width == 1024, "Resize discards the previous window's candidate");
    profiles.Save(c with { Samples = reference.Select(x => x + 1).ToArray() });
    Check(profiles.All().Count == 2 && Resolve(1920, 1080).Single().Samples[0] == reference[0] + 1,
        "Manual calibration replaces only its resolution");
}
finally { if (Directory.Exists(directory)) Directory.Delete(directory, true); }
Console.WriteLine($"{passed} dialogue visual-rule checks passed.");
