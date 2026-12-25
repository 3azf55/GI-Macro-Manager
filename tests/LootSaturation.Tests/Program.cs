using UMM.UI;
using System.Text.Json;
using System.Drawing;
var checks = 0;
void Check(bool pass, string name) { if (!pass) throw new Exception(name); checks++; Console.WriteLine("PASS " + name); }
const int w = 120, h = 165, stride = 480;
var fbox = new LootBox(12d/w, 76d/h, 22d/w, 20d/h);
var ibox = new LootBox(80d/w, 72d/h, 28d/w, 28d/h);
byte[] Scene(int r, int g, int b, int dy = 0, bool prompt = true, bool icon = true)
{
    var bytes = new byte[stride*h];
    void Set(int x, int y, int rr, int gg, int bb) { if (y<0 || y>=h) return; var i=y*stride+x*4; bytes[i]=(byte)bb;bytes[i+1]=(byte)gg;bytes[i+2]=(byte)rr;bytes[i+3]=255; }
    for(var y=0;y<h;y++) for(var x=0;x<w;x++) Set(x,y,20,40,80);
    if(prompt)
    for(var y=76;y<96;y++) for(var x=12;x<34;x++)
    { var dark = (x>=18 && x<=20 && y>=80 && y<=92) || (x>=18 && x<=28 && (y>=80 && y<=82 || y>=85 && y<=87)); Set(x,y+dy,dark?35:245,dark?35:245,dark?35:245); }
    if(icon) for(var y=78;y<94;y++) for(var x=87;x<101;x++) Set(x,y+dy,r,g,b);
    return bytes;
}
var reference=Scene(75,150,235);
var mask=LootSaturationRule.CapturePrompt(reference,w,h,stride,fbox);
var settings=new LootSaturationSettings(fbox,ibox,mask);
Check(settings.IsValid,"Prompt mask includes light and dark geometry");
foreach(var rgb in new[]{(75,150,235),(225,120,35),(50,220,90),(220,70,175)})
foreach(var dy in new[]{0,-36,-72,40})
{
    var result=LootSaturationRule.Find(Scene(rgb.Item1,rgb.Item2,rgb.Item3,dy),w,h,stride,settings);
    Check(result.Matched && result.OffsetY==dy,$"Unregistered RGB {rgb} at Y={dy}");
}
foreach(var gray in new[]{245,170})
{
    var result=LootSaturationRule.Find(Scene(gray,gray,gray),w,h,stride,settings);
    Check(result.PromptFound && !result.Matched,$"Neutral icon {gray} on blue background rejected");
}
var empty=LootSaturationRule.Find(Scene(0,0,0,icon:false),w,h,stride,settings);
Check(empty.PromptFound && !empty.Matched,"Saturated blue background alone rejected");
Check(!LootSaturationRule.Find(Scene(75,150,235,prompt:false),w,h,stride,settings).PromptFound,"Colored icon without F rejected");
Check(!LootSaturationRule.Find(new byte[8],w,h,stride,settings).Matched,"Truncated input rejected");
Check(!(settings with {PromptMask=Enumerable.Repeat(1,256).ToArray()}).IsValid,"All-white reference is insufficient");
Check(!(settings with {Icon=fbox}).IsValid,"Overlapping icon/prompt boxes rejected");
Check(!(settings with {MinColorPercent=0}).IsValid,"Invalid threshold rejected");
var restored=JsonSerializer.Deserialize<LootSaturationSettings>(JsonSerializer.Serialize(settings));
Check(restored?.IsValid==true && restored.PromptMask.SequenceEqual(mask),"Detector persistence roundtrip");
// Full-height scenes use the same F shape and icon as the original unit tests,
// but place them at arbitrary Y positions, independent of any row spacing.
byte[] TallScene(int height, int promptTop, bool colored = true, bool prompt = true)
{
    var bytes = new byte[stride * height];
    for (var i = 0; i < bytes.Length; i += 4)
    { bytes[i] = 80; bytes[i + 1] = 40; bytes[i + 2] = 20; bytes[i + 3] = 255; }
    var row = colored ? Scene(75,150,235,prompt:prompt) : Scene(245,245,245,prompt:prompt);
    for (var y = 0; y < h; y++)
    {
        var target = y + promptTop - 76;
        if (target >= 0 && target < height) Array.Copy(row, y * stride, bytes, target * stride, stride);
    }
    return bytes;
}
LootSaturationSettings TallSettings(int height) => settings with
{
    Prompt = new LootBox(12d/w, (height / 2d)/height, 22d/w, 20d/height),
    Icon = new LootBox(80d/w, (height / 2d - 4)/height, 28d/w, 28d/height)
};
foreach (var height in new[] { 720, 1080, 1200, 1440, 2160 })
{
    var tall = TallSettings(height);
    foreach (var top in new[] { 4, 5, 17, 113, 287, height / 2, height - 25, height - 24 })
    {
        var result = LootSaturationRule.Find(TallScene(height, top), w, height, stride, tall);
        Check(result.Matched && result.OffsetY == top - height / 2,
            $"Full height {height}, arbitrary prompt top {top}");
    }
}
var tracking = new LootVerticalTracker();
var tallSettings = TallSettings(1080);
var first = tracking.Find(TallScene(1080, 600), w, 1080, stride, tallSettings);
Check(first.Matched && tracking.LastSearchWasFull, "Initial acquisition uses full search");
var nearby = tracking.Find(TallScene(1080, 603), w, 1080, stride, tallSettings);
Check(nearby.Matched && nearby.OffsetY == 63 && !tracking.LastSearchWasFull, "Small motion uses local tracking");
var jump = tracking.Find(TallScene(1080, 41), w, 1080, stride, tallSettings);
Check(jump.Matched && jump.OffsetY == -499 && tracking.LastSearchWasFull, "Long list jump reacquired in same frame");
var bottomJump = tracking.Find(TallScene(1080, 1056), w, 1080, stride, tallSettings);
Check(bottomJump.Matched && bottomJump.OffsetY == 516 && tracking.LastSearchWasFull, "Bottom boundary reacquired");
var white = tracking.Find(TallScene(1080, 1056, colored:false), w, 1080, stride, tallSettings);
Check(white.PromptFound && !white.Matched && !tracking.LastSearchWasFull, "White command retains prompt tracking without loot");
var lost = tracking.Find(TallScene(1080, 500, prompt:false), w, 1080, stride, tallSettings);
Check(!lost.PromptFound && tracking.LastSearchWasFull, "Missing F clears tracking despite colored icon");
var returned = tracking.Find(TallScene(1080, 777), w, 1080, stride, tallSettings);
Check(returned.Matched && tracking.LastSearchWasFull, "F reappearance uses full acquisition");
tracking.Reset();
Check(tracking.Find(TallScene(1080, 777), w, 1080, stride, tallSettings).Matched && tracking.LastSearchWasFull,
    "Focus or window change reset forces full acquisition");
var periodicFull = false;
for (var i = 0; i < 31; i++)
{
    tracking.Find(TallScene(1080, 777), w, 1080, stride, tallSettings);
    periodicFull |= tracking.LastSearchWasFull;
}
Check(periodicFull, "Periodic full scan prevents indefinitely stale local lock");
Check(tracking.Find(TallScene(2160, 1941), w, 2160, stride, TallSettings(2160)).Matched && tracking.LastSearchWasFull,
    "Image size change invalidates tracking");
Check(!tracking.Find(new byte[4], w, 2160, stride, TallSettings(2160)).PromptFound,
    "Tracker rejects a truncated tall image");
// Neighboring colored resources must not turn a selected white command into loot.
var mixed = TallScene(1080, 400, colored:false);
var coloredOtherRow = TallScene(1080, 550, prompt:false);
Array.Copy(coloredOtherRow, 540 * stride, mixed, 540 * stride, 40 * stride);
var mixedResult = LootSaturationRule.Find(mixed, w, 1080, stride, tallSettings);
Check(mixedResult.PromptFound && !mixedResult.Matched && mixedResult.OffsetY == -140,
    "Only the icon paired with the selected F determines loot");
var confirm = new LootMatchGate();
Check(!confirm.Observe(first.Matched, first.OffsetY) && confirm.Observe(first.Matched, first.OffsetY),
    "Input requires two observations");
Check(!confirm.Observe(jump.Matched, jump.OffsetY), "Large row jump requires fresh confirmation");
Check(!confirm.Observe(false) && !confirm.Observe(jump.Matched, jump.OffsetY), "Loss discards prior confirmation");
// Convert a legacy crop in both aspect ratios. The absolute F/icon geometry
// must survive expansion, JSON persistence, and repeated loading unchanged.
foreach (var size in new[] { (1920,1080), (1920,1200), (3840,2160) })
{
    var old = new LootCalibration(size.Item1, size.Item2, .58, .37,
        (double)w/size.Item1, (double)h/size.Item2, 18, new(), Saturation:settings);
    var expanded = old.WithVerticalSearch();
    Check(expanded.IsValid && expanded.Y == 0 && expanded.RegionHeight == 1,
        $"Legacy crop expands to full height at {size}");
    var twice = expanded.WithVerticalSearch();
    foreach (var boxes in new[] { (old.Saturation!.Prompt, expanded.Saturation!.Prompt, twice.Saturation!.Prompt),
        (old.Saturation.Icon, expanded.Saturation.Icon, twice.Saturation.Icon) })
    {
        var a=boxes.Item1; var b=boxes.Item2; var c=boxes.Item3;
        Check(Math.Abs(old.X+a.X*old.RegionWidth - expanded.X-b.X*expanded.RegionWidth) < 1e-9 &&
            Math.Abs(old.Y+a.Y*old.RegionHeight - b.Y) < 1e-9 &&
            Math.Abs(a.Width*old.RegionWidth-b.Width*expanded.RegionWidth) < 1e-9 &&
            Math.Abs(a.Height*old.RegionHeight-b.Height) < 1e-9,
            $"Absolute box geometry preserved at {size}");
        Check(Math.Abs(b.X-c.X)<1e-9 && Math.Abs(b.Y-c.Y)<1e-9 &&
            Math.Abs(expanded.X-twice.X)<1e-9 && Math.Abs(expanded.RegionWidth-twice.RegionWidth)<1e-9,
            $"Repeated expansion is stable at {size}");
    }
    var loaded=JsonSerializer.Deserialize<LootCalibration>(JsonSerializer.Serialize(expanded));
    Check(loaded?.IsValid==true && loaded.Saturation!.PromptMask.SequenceEqual(mask), "Expanded calibration persists mask");
}
var source = new LootCalibration(1920,1080, 1150d/1920, 0, (double)w/1920, 1, 18, new(),
    Saturation: tallSettings);
foreach (var width in new[] { 1440, 1728, 2560, 3840, 720 })
{
    var candidates = LootCalibration.ProjectLayouts(source, new Size(width,1080)).ToArray();
    var moved = candidates[0];
    var left = (int)Math.Round(moved.X * width);
    var stripWidth = (int)Math.Round(moved.RegionWidth * width);
    var detector = moved.Saturation!;
    var box = detector.Prompt.Pixels(stripWidth,1080);
    Check(left + box.X == width / 2 + 202 && box.W == 22 && box.H == 20,
        $"At {width} × 1080 the loot column moves with the center and preserves the F shape");
    // Copy the test row into the candidate capture as it would appear at the new X.
    var scene = TallScene(1080, 750);
    var cropped = new byte[stripWidth * 1080 * 4];
    var sourceOffset = 12 - box.X;
    for (var y = 0; y < 1080; y++)
        Array.Copy(scene, y * stride + sourceOffset * 4, cropped, y * stripWidth * 4, stripWidth * 4);
    var hit = LootSaturationRule.Find(cropped, stripWidth,1080,stripWidth * 4,detector);
    Check(hit is { Matched: true, OffsetY: 210 }, $"Relocated column still finds the row at {width} × 1080");
}

if(args.Length>0)
{
    using var document=JsonDocument.Parse(File.ReadAllText(args[0]));
    foreach(var fixture in document.RootElement.EnumerateArray())
    {
        var fw=fixture.GetProperty("width").GetInt32();var fh=fixture.GetProperty("height").GetInt32();
        var data=Convert.FromBase64String(fixture.GetProperty("bgra").GetString()!);
        var fm=JsonSerializer.Deserialize<int[]>(fixture.GetProperty("mask").GetRawText())!;
        var fp=JsonSerializer.Deserialize<LootBox>(fixture.GetProperty("prompt").GetRawText())!;
        var fi=JsonSerializer.Deserialize<LootBox>(fixture.GetProperty("icon").GetRawText())!;
        var result=LootSaturationRule.Find(data,fw,fh,fw*4,new LootSaturationSettings(fp,fi,fm));
        Console.WriteLine($"IMAGE {fixture.GetProperty("name").GetString()}: prompt={result.PromptFound}, match={result.Matched}, Y={result.OffsetY}, colored={result.ColoredFraction:P1}, area={result.ColoredArea:P1}, bg={result.BackgroundValue}");
        Check(result.PromptFound && result.Matched==fixture.GetProperty("expected").GetBoolean(),"Supplied screenshot "+fixture.GetProperty("name").GetString());
    }
}
Console.WriteLine($"{checks} saturation checks passed");
