using System.Drawing;

namespace UMM.UI;

// A fixed-position visual reference, separate from resource-color detection.
internal sealed record DialogueCalibration(int Width, int Height, LootBox Region, int[] Samples) : IVisualCalibration
{
    public bool IsValid => Width is >= 320 and <= 16384 && Height is >= 200 and <= 16384 &&
        Region is not null && Region.IsValid && Samples is { Length: 1024 } &&
        Samples.All(v => v is >= 0 and <= 255) && DialogueVisualRule.HasDetail(Samples);
    public bool Supports(int width, int height) => IsValid && width > 0 && height > 0 &&
        Math.Abs((double)width / height / ((double)Width / Height) - 1) < .01;

    public static IEnumerable<DialogueCalibration> ProjectLayouts(DialogueCalibration source, Size target)
    {
        var client = new Rectangle(Point.Empty, target);
        foreach (var projection in HudProjection.Candidates(new Size(source.Width, source.Height), target,
            source.Region, centerFirst: false))
        {
            var area = projection.Project(source.Region);
            if (area.Width is < 6 or > 1024 || area.Height is < 6 or > 1024 || !client.Contains(area))
                continue;
            yield return source with { Width = target.Width, Height = target.Height,
                Region = HudProjection.Normalize(area, target) };
        }
    }
}

internal static class DialogueVisualRule
{
    public static bool HasDetail(int[] samples)
    {
        if (samples.Length != 1024) return false;
        var mean = samples.Average();
        return samples.Average(v => (v - mean) * (v - mean)) >= 18 * 18;
    }

    public static bool Matches(int[] reference, int[] observed)
    {
        if (reference.Length != 1024 || observed.Length != 1024 ||
            !HasDetail(reference) || !HasDetail(observed)) return false;
        // Remove overall brightness shift, but preserve the indicator's spatial shape.
        var shift = observed.Average() - reference.Average();
        var total = 0d; var close = 0;
        for (var i = 0; i < reference.Length; i++)
        {
            var difference = Math.Abs(observed[i] - reference[i] - shift);
            total += difference;
            if (difference <= 35) close++;
        }
        return total / reference.Length <= 18 && close >= reference.Length * .88;
    }
}
