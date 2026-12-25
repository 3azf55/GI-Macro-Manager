using System.Xml.Linq;
using UMM.UI;

var context = new PumpContext();
SynchronizationContext.SetSynchronizationContext(context);
var checks = 0;
void Check(bool condition, string message)
{
    if (!condition) throw new Exception(message);
    checks++;
    Console.WriteLine("PASS " + message);
}

var amc = XDocument.Load(Path.Combine(AppContext.BaseDirectory, "FASTLOOT.amc"));
var syntax = amc.Root!.Element("DefaultMacro")!.Element("KeyDown")!.Element("Syntax")!.Value;
var commands = syntax.Split('\n', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries);
Check(commands.SequenceEqual(new[] { "Delay 785 ms", "KeyDown 9 1", "Delay 15 ms", "KeyUp 9 1",
    "KeyDown 9 1", "Delay 15 ms", "KeyUp 9 1" }), "AMC contains delay and two F presses, with no jump or wheel");
Check(FastLootPlayback.RepeatDelayMs == 785 && FastLootPlayback.HoldMs == 15, "AMC wait is retained between cycles, with the original 15ms holds");

using (var f = new Fixture(context))
{
    f.Player.Start(); f.Player.Start();
    Check(f.Clock.Delays.Count == 1 && f.Clock.Delays[0].Milliseconds == 15 &&
        f.Events.SequenceEqual(new[] { (0L, true) }), "first F is immediate; start returns during its hold and duplicate starts do not queue cycles");
    for (var step = 0; step < 5; step++) f.Clock.Next();
    Check(f.Events.SequenceEqual(new[] { (0L, true), (15L, false), (15L, true), (30L, false),
        (815L, true), (830L, false), (830L, true), (845L, false) }), "immediate first cycle retains 815ms repeat cadence and immediate F-up/F-down");
    f.Player.Cancel(); f.Clock.CompleteCancelled();
    Check(!f.Player.OwnsF && !f.Player.IsRunning && f.Events.Count == 8, "cancel between cycles sends no extra key-up");
}

for (var position = 0; position < 3; position++)
{
    using var f = new Fixture(context);
    f.Player.Start();
    for (var step = 0; step < position; step++) f.Clock.Next();
    f.Allowed = false; f.Player.Cancel(); f.Clock.CompleteCancelled();
    Check(!f.Player.IsRunning && !f.Player.OwnsF && f.Events.Count == Math.Min(4, (position + 1) * 2),
        $"disable/focus loss at phase {position} releases held F and prevents pending input");
}

using (var f = new Fixture(context))
{
    f.Allowed = false; f.Player.Start();
    Check(f.Events.Count == 0 && f.Clock.Delays.Count == 0 && !f.Player.IsRunning,
        "invalid detector decision before start prevents immediate F-down");
}
using (var f = new Fixture(context))
{
    f.Player.Start(); f.Allowed = false; f.Clock.Next();
    Check(f.Events.SequenceEqual(new[] { (0L, true), (15L, false) }), "negative detector decision between presses skips the second F");
}
using (var f = new Fixture(context))
{
    f.Player.Start(); f.Clock.Next(); f.Clock.Next();
    f.Allowed = false; f.Clock.Next();
    Check(f.Events.Count == 4 && !f.Player.IsRunning && !f.Player.OwnsF,
        "lost or stale detector result during repeat wait prevents another cycle");
}
using (var f = new Fixture(context))
{
    f.Player.Start(); f.Clock.Next(); f.Clock.Next();
    f.Allowed = false; f.Player.Cancel(); f.Clock.CompleteCancelled();
    f.Allowed = true; f.Player.Start();
    Check(f.Events.Last() == (30L, true) && f.Player.OwnsF,
        "reacquiring after cancellation presses F immediately without the old repeat wait");
}
using (var f = new Fixture(context, ignoreCancellation: true))
{
    f.Player.Start();
    var staleHold = f.Clock.Delays.Last();
    f.Player.Cancel(); f.Player.Start();
    Check(f.Player.OwnsF, "new generation can begin after cancellation");
    var count = f.Events.Count;
    f.Clock.Complete(staleHold);
    Check(f.Player.OwnsF && f.Player.IsRunning && f.Events.Count == count,
        "late completion of old hold never releases or cancels a newer generation");
}
using (var f = new Fixture(context))
{
    f.Player.Start();
    f.PhysicalF = true; f.Allowed = false; f.Player.Cancel();
    Check(f.Events.SequenceEqual(new[] { (0L, true) }) && !f.Player.OwnsF,
        "manual F takeover hands back the key without a synthetic up");
}
using (var f = new Fixture(context))
{
    f.FailDown = true; f.Player.Start();
    Check(f.Player.LastError is not null && f.Events.Count == 0 && !f.Player.IsRunning, "failed F-down stops playback and reports an error");
}
using (var f = new Fixture(context))
{
    f.Player.Start(); f.FailUp = true; f.Player.Cancel();
    f.Player.Start();
    Check(f.Player.OwnsF && !f.Player.IsRunning && f.Events.Count == 1, "failed release preserves ownership and blocks further presses");
    f.FailUp = false; f.Player.Cancel();
    Check(!f.Player.OwnsF && f.Events.Count == 2, "release can retry after native failure");
}
using (var f = new Fixture(context))
{
    f.Player.Start(); f.Player.Dispose(); f.Clock.CompleteCancelled(); f.Player.Start();
    Check(!f.Player.IsRunning && !f.Player.OwnsF && f.Events.Count == 2, "dispose releases and permanently prevents playback");
}
using (var guard = new PhysicalFKeyState())
{
    guard.Observe(0x46, 0x10, 0x0100);
    Check(!guard.IsDown, "injected F-down is not physical F");
    guard.Observe(0x46, 0, 0x0100); guard.Observe(0x46, 0x10, 0x0101);
    Check(guard.IsDown, "injected F-up never erases a physical hold");
    guard.Observe(0x45, 0, 0x0101);
    Check(guard.IsDown, "other physical keys do not affect F guard");
    guard.Observe(0x46, 0, 0x0105);
    Check(!guard.IsDown, "physical system F-up clears the guard");
}
Console.WriteLine($"PASS: {checks} FASTLOOT playback/guard checks. Native Windows delivery is not simulated.");

sealed class PumpContext : SynchronizationContext
{
    private readonly Queue<Action> _pending = new();
    public override void Post(SendOrPostCallback callback, object? state) => _pending.Enqueue(() => callback(state));
    public void Drain() { while (_pending.TryDequeue(out var action)) action(); }
}

sealed class FakeClock(PumpContext context, bool ignoreCancellation)
{
    public sealed record Delay(int Milliseconds, TaskCompletionSource Source, CancellationTokenRegistration Registration);
    public long Now;
    public readonly List<Delay> Delays = [];
    public Task Wait(int ms, CancellationToken token)
    {
        var source = new TaskCompletionSource();
        var registration = ignoreCancellation ? default : token.Register(() => source.TrySetCanceled(token));
        Delays.Add(new(ms, source, registration));
        return source.Task;
    }
    public void Next() => Complete(Delays.First(d => !d.Source.Task.IsCompleted));
    public void Complete(Delay delay)
    {
        Now += delay.Milliseconds;
        delay.Source.TrySetResult(); context.Drain(); delay.Registration.Dispose();
    }
    public void CompleteCancelled() => context.Drain();
}

sealed class Fixture : IDisposable
{
    public bool Allowed = true, PhysicalF, FailDown, FailUp;
    public readonly FakeClock Clock;
    public readonly FastLootPlayback Player;
    public readonly List<(long, bool)> Events = [];
    public Fixture(PumpContext context, bool ignoreCancellation = false)
    {
        Clock = new(context, ignoreCancellation);
        Player = new(() => Allowed && !PhysicalF, down =>
        {
            if (!down && PhysicalF) return (true, null);
            if ((down && FailDown) || (!down && FailUp)) return (false, "test SendInput failure");
            Events.Add((Clock.Now, down)); return (true, null);
        }, Clock.Wait);
    }
    public void Dispose() => Player.Dispose();
}
