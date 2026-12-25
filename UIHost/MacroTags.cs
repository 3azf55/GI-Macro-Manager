using System.Text.RegularExpressions;

namespace UMM.UI;

internal static class MacroTags
{
    internal const int MaximumLength = 128;

    public static string Normalize(string? value)
    {
        value = (value ?? string.Empty).Trim();
        if (value.Length > MaximumLength || Regex.IsMatch(value, @"[\p{Cc}=|]"))
            throw new ArgumentException("Tags can contain up to 128 characters and cannot contain control characters, =, or |.");
        var tags = new List<string>();
        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var testing = false;
        foreach (var part in value.Split([',', ';']))
        {
            var tag = Regex.Replace(part.Trim(), @"\s+", " ");
            if (tag.Length == 0) continue;
            if (tag.Equals("TESTING", StringComparison.OrdinalIgnoreCase)) { testing = true; continue; }
            if (Regex.IsMatch(tag, @"^\d+ FPS$", RegexOptions.IgnoreCase)) tag = tag[..^3] + "FPS";
            if (seen.Add(tag)) tags.Add(tag);
        }
        if (testing) tags.Add("TESTING");
        var result = string.Join(", ", tags);
        if (result.Length > MaximumLength)
            throw new ArgumentException("Tags can contain up to 128 characters in total.");
        return result;
    }

    public static bool HasTesting(string value) => Normalize(value).Split(", ").Contains("TESTING");

    public static string Editable(string value) =>
        string.Join(", ", Normalize(value).Split(", ").Where(tag => tag != "TESTING"));

    public static string Build(string value, bool testing)
    {
        value = Normalize(value);
        return Normalize(value + (testing && !HasTesting(value) ? ", TESTING" : string.Empty));
    }
}
