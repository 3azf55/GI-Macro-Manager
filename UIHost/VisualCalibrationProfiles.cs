using System.Drawing;
using System.Text.Json;

namespace UMM.UI;

internal interface IVisualCalibration
{
    int Width { get; }
    int Height { get; }
    bool IsValid { get; }
    bool Supports(int width, int height);
}

// A profile belongs to the visual layout of a game window. Adapted layouts
// are used in memory and are never written back as calibrations.
internal sealed class VisualCalibrationProfiles<T> where T : class, IVisualCalibration
{
    private readonly string _profilesPath;
    private readonly string _legacyPath;
    private readonly Func<T, T> _normalize;
    private const int MaximumProfiles = 16;
    private const long MaximumFileBytes = 1024 * 1024;

    public VisualCalibrationProfiles(string directory, string filename, Func<T, T>? normalize = null)
    {
        _profilesPath = Path.Combine(directory, filename + "-profiles.json");
        _legacyPath = Path.Combine(directory, filename + ".json");
        _normalize = normalize ?? (value => value);
    }

    private static T? Parse(string path)
    {
        try
        {
            if (!File.Exists(path) || new FileInfo(path).Length > MaximumFileBytes) return null;
            return JsonSerializer.Deserialize<T>(File.ReadAllText(path));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or JsonException or ArgumentException)
        { return null; }
    }

    public IReadOnlyList<T> All()
    {
        var profiles = new List<T>();
        try
        {
            if (File.Exists(_profilesPath) && new FileInfo(_profilesPath).Length <= MaximumFileBytes)
                profiles = JsonSerializer.Deserialize<List<T>>(File.ReadAllText(_profilesPath)) ?? new();
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or JsonException or ArgumentException)
        { profiles.Clear(); }

        var result = profiles.Where(value => value?.IsValid == true).Take(MaximumProfiles)
            .Select(_normalize).ToList();
        var legacy = Parse(_legacyPath);
        if (legacy?.IsValid == true && !result.Any(value => value.Width == legacy.Width && value.Height == legacy.Height))
            result.Add(_normalize(legacy));
        return result;
    }

    public T? Latest() => All().FirstOrDefault();
    public bool HasAny() => Latest() is not null;

    public T? SelectSaved(Size size, Func<T, bool>? usable = null) =>
        Select(All().Where(value => usable?.Invoke(value) ?? true), size);

    private static T? Select(IEnumerable<T> profiles, Size size) => profiles
        .Where(value => value.Supports(size.Width, size.Height))
        .OrderBy(value => value.Width == size.Width && value.Height == size.Height ? 0 : 1)
        .ThenBy(value => ResolutionDistance(value, size))
        .FirstOrDefault();

    public IReadOnlyList<T> Resolve(Size size, Func<T, Size, IEnumerable<T>> project,
        Func<T, bool>? usable = null)
    {
        if (size.Width is < 320 or > 16384 || size.Height is < 200 or > 16384) return [];
        var profiles = All().Where(value => usable?.Invoke(value) ?? true).ToList();
        if (Select(profiles, size) is T direct) return [direct];
        var nearest = profiles
            .OrderBy(value => Math.Abs(Math.Log((double)value.Width * size.Height / (value.Height * (double)size.Width))))
            .ThenBy(value => ResolutionDistance(value, size))
            .FirstOrDefault();
        return nearest is null ? [] : project(nearest, size).Distinct().ToArray();
    }

    private static double ResolutionDistance(T value, Size size) =>
        Math.Abs(Math.Log((double)value.Width / size.Width)) +
        Math.Abs(Math.Log((double)value.Height / size.Height));

    public void Save(T calibration)
    {
        if (!calibration.IsValid) throw new ArgumentException("Invalid visual calibration.", nameof(calibration));
        var profiles = All().Where(value => value.Width != calibration.Width || value.Height != calibration.Height)
            .Prepend(calibration).Take(MaximumProfiles).ToList();
        Directory.CreateDirectory(Path.GetDirectoryName(_profilesPath)!);
        WriteAtomic(_profilesPath, JsonSerializer.Serialize(profiles));
        // Keep the old path readable by versions published before profiles.
        WriteAtomic(_legacyPath, JsonSerializer.Serialize(calibration));
    }

    private static void WriteAtomic(string path, string json)
    {
        var temporary = path + ".tmp";
        try
        {
            File.WriteAllText(temporary, json);
            File.Move(temporary, path, true);
        }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }
}

// Try one small capture per tick. Evidence retains the current candidate;
// a miss advances the search after the consumer has invalidated confirmation.
internal sealed class VisualLayoutSearch<T> where T : class
{
    private IReadOnlyList<T> _layouts = [];
    private int _index;

    public T? Current => _layouts.Count == 0 ? null : _layouts[_index];

    public void Reset(IReadOnlyList<T> layouts)
    {
        _layouts = layouts;
        _index = 0;
    }

    public void Observe(bool found)
    {
        if (!found && _layouts.Count > 1) _index = (_index + 1) % _layouts.Count;
    }
}

internal readonly record struct HudProjection(Size Source, Size Target, double Scale, double SourceX,
    double TargetX, double SourceY, double TargetY)
{
    // HUDs can anchor to the client edge, the center, or a relative position.
    // Scale both axes together so the reference symbol keeps its shape.
    public static IEnumerable<HudProjection> Candidates(Size source, Size target, LootBox anchor, bool centerFirst)
    {
        var widthScale = (double)target.Width / source.Width;
        var heightScale = (double)target.Height / source.Height;
        var x = anchor.X + anchor.Width / 2;
        var edgeX = x < .5 ? 0 : 1;
        var edgeY = anchor.Y + anchor.Height / 2 < .5 ? 0 : 1;
        var fitScale = Math.Min(widthScale, heightScale);
        foreach (var scale in new[] { heightScale, fitScale }.Distinct())
        foreach (var pivot in (centerFirst ? new[] { .5, x, edgeX } : new[] { edgeX, x, .5 }).Distinct())
            yield return new HudProjection(source, target, scale,
                pivot * source.Width, pivot * target.Width, edgeY * source.Height, edgeY * target.Height);
        // A centered viewport can leave unused space above and below the HUD.
        if (fitScale < heightScale)
            yield return new HudProjection(source, target, fitScale,
                source.Width / 2d, target.Width / 2d, source.Height / 2d, target.Height / 2d);
    }

    public Rectangle Project(LootBox box)
    {
        var x = TargetX + (box.X * Source.Width - SourceX) * Scale;
        var y = TargetY + (box.Y * Source.Height - SourceY) * Scale;
        return Rectangle.FromLTRB((int)Math.Round(x), (int)Math.Round(y),
            (int)Math.Round(x + box.Width * Source.Width * Scale),
            (int)Math.Round(y + box.Height * Source.Height * Scale));
    }

    public static LootBox Normalize(Rectangle box, Size size) =>
        new((double)box.X / size.Width, (double)box.Y / size.Height,
            (double)box.Width / size.Width, (double)box.Height / size.Height);
}
