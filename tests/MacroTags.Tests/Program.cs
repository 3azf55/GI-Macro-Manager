using UMM.UI;

var checks = 0;
void Equal(string expected, string actual)
{
    if (expected != actual) throw new Exception($"Expected '{expected}', got '{actual}'.");
    checks++;
}
void Invalid(string input)
{
    try { _ = MacroTags.Normalize(input); }
    catch (ArgumentException) { checks++; return; }
    throw new Exception("Invalid tags were accepted.");
}
Equal("", MacroTags.Normalize(null));
Equal("Fast, عربية, No animation", MacroTags.Normalize(" Fast ; عربية, No   animation "));
Equal("Fast, 165 FPS, TESTING", MacroTags.Normalize("Fast, fast, 165 fps, testing, TESTING"));
Equal("Fast, عربية", MacroTags.Editable("Fast, TESTING, عربية"));
Equal("Fast, عربية, TESTING", MacroTags.Build("Fast, عربية", true));
Equal("Fast, TESTING", MacroTags.Build("Fast, testing", true));
if (MacroTags.HasTesting("NotTesting")) throw new Exception("A custom tag was treated as TESTING.");
checks++;
if (!MacroTags.HasTesting("Fast; testing")) throw new Exception("TESTING was lost.");
checks++;
Equal("Fast, عربية, TESTING", MacroTags.Build(MacroTags.Editable("Fast, عربية, TESTING"), true));
Equal(new string('x',128), MacroTags.Normalize(new string('x',128)));
Invalid(new string('x',129));
Invalid("one\ntwo"); Invalid("one\ttwo"); Invalid("one=two"); Invalid("one|two");
try { _ = MacroTags.Build(new string('x',128), true); }
catch (ArgumentException) { checks++; }
if (checks != 16) throw new Exception($"Expected 16 checks; got {checks}.");
Console.WriteLine($"PASS: {checks} custom tag normalization, validation and round-trip checks.");
