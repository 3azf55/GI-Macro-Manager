using UMM.UI;
var directory = Path.Combine(Path.GetTempPath(), "umm-order-" + Guid.NewGuid().ToString("N"));
Directory.CreateDirectory(directory);
try
{
    var paths = new[] { "a.dll", "b.dll", "c.dll" }.Select(x => Path.Combine(directory, x)).ToArray();
    foreach (var path in paths) File.WriteAllText(path, "fixture");
    var store = new GameDllSettingsStore(directory);
    store.Add(paths); store.SetEnabled(true);
    var wanted = new[] { paths[2], paths[0], paths[1] };
    store.Reorder(wanted);
    var loaded = new GameDllSettingsStore(directory).Get();
    if (!loaded.Enabled || !loaded.Paths.SequenceEqual(wanted)) throw new Exception("Order or enabled state was not preserved.");
    foreach (var invalid in new[] { new[] { paths[0] }, new[] { paths[0], paths[0], paths[2] }, new[] { paths[0], paths[1], Path.Combine(directory,"unknown.dll") } })
    {
        var rejected = false;
        try { store.Reorder(invalid); } catch (InvalidOperationException) { rejected = true; }
        if (!rejected || !store.Get().Paths.SequenceEqual(wanted)) throw new Exception("Invalid reorder modified the saved list.");
    }
    Console.WriteLine("PASS: persisted order, enabled state, missing/duplicate/new entries rejected atomically.");
}
finally { Directory.Delete(directory, true); }
