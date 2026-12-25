using UMM.UI;

var root = Path.Combine(Path.GetTempPath(), "gimm-character-test-" + Guid.NewGuid().ToString("N"));
try
{
    Directory.CreateDirectory(Path.Combine(root, "Assets", "portraits"));
    Directory.CreateDirectory(Path.Combine(root, "Macros", "Runtime"));
    File.WriteAllText(Path.Combine(root, "Assets", "characters.txt"),
        "Clorinde|Clorinde.png|Clorinde.ico\nXiao|Xiao.png|Xiao.ico\nUnsafe|Xiao.png|../bad.ico\nMissing|Missing.png|Missing.ico\n");
    File.WriteAllBytes(Path.Combine(root, "Assets", "portraits", "Clorinde.png"), [1]);
    File.WriteAllBytes(Path.Combine(root, "Assets", "portraits", "Xiao.png"), [1]);
    File.WriteAllText(Path.Combine(root, "Macros", "registry.ini"), "[Meta]\nSchema=1\n");
    File.WriteAllText(Path.Combine(root, "Macros", "Runtime", "MacroRuntime.ahk"), "; fixture runtime\n");
    var service = new MacroEditorService(root);
    MacroEditorSaveRequest Request(string name) => new()
    {
        Character = name, Name = "No icon yet", Events =
        [new() { Id = "e", Type = "input", Key = "E", Action = "tap", DurationMs = 30 }]
    };
    foreach (var character in new[] { "Clorinde", "Xiao" })
    {
        var result = service.Create(Request(character));
        if (!result.Created || result.Character != character) throw new Exception("Could not create a macro without an icon.");
        var loaded = service.Load(result.ComboId);
        if (loaded.Character != character || !loaded.CanSave || !loaded.CanEditEvents)
            throw new Exception("Created macro could not be edited.");
    }
    foreach (var character in new[] { "Unsafe", "Missing" })
    {
        try { service.Create(Request(character)); }
        catch (MacroEditorException) { continue; }
        throw new Exception("Unsafe icon path or missing portrait was accepted.");
    }
    if (Directory.Exists(Path.Combine(root, "Assets", "icons")))
        throw new Exception("The service unexpectedly generated an icon.");
    Console.WriteLine("PASS: Clorinde/Xiao macro creation and editing without ICO files; unsafe paths and missing portraits still rejected.");
}
finally
{
    if (Directory.Exists(root)) Directory.Delete(root, recursive: true);
}
