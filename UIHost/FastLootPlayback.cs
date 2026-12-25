namespace UMM.UI;

// Adapt FASTLOOT.amc for detection: F-down, wait 15ms, F-up, F-down,
// wait 15ms, F-up, then wait 785ms before repeating. A new detection
// starts immediately; the original leading wait is now between cycles.
// Call on the UI synchronization context; delay never blocks that thread.
internal sealed class FastLootPlayback : IDisposable
{
    internal const int RepeatDelayMs = 785;
    internal const int HoldMs = 15;
    private readonly Func<bool> _canContinue;
    private readonly Func<bool, (bool Sent, string? Error)> _sendF;
    private readonly Func<int, CancellationToken, Task> _delay;
    private CancellationTokenSource? _active;
    private bool _held, _disposed;
    public bool IsRunning => _active is not null;
    public bool OwnsF => _held;
    public string? LastError { get; private set; }
    public event Action<string>? ErrorOccurred;

    public FastLootPlayback(Func<bool> canContinue,
        Func<bool, (bool Sent, string? Error)> sendF,
        Func<int, CancellationToken, Task>? delay = null)
    {
        _canContinue = canContinue;
        _sendF = sendF;
        _delay = delay ?? ((ms, token) => Task.Delay(ms, token));
    }

    public void Start()
    {
        if (_disposed || _active is not null || !ReleaseHeld()) return;
        LastError = null;
        var owner = new CancellationTokenSource();
        _active = owner;
        _ = RunAsync(owner);
    }

    private async Task RunAsync(CancellationTokenSource owner)
    {
        var token = owner.Token;
        try
        {
            while (_canContinue())
            {
                if (!await PressAsync(token)) break;
                if (!await PressAsync(token)) break;
                await _delay(RepeatDelayMs, token);
                token.ThrowIfCancellationRequested();
            }
        }
        catch (OperationCanceledException) when (token.IsCancellationRequested) { }
        catch (Exception exception) { ReportError(exception.Message); }
        finally
        {
            // A cancelled generation must never release a new generation's F.
            if (ReferenceEquals(_active, owner))
            {
                ReleaseHeld();
                _active = null;
            }
            owner.Dispose();
        }
    }

    private async Task<bool> PressAsync(CancellationToken token)
    {
        token.ThrowIfCancellationRequested();
        if (!_canContinue()) return false;
        var result = _sendF(true);
        if (!result.Sent) throw new InvalidOperationException(result.Error ?? "F-down failed.");
        _held = true;
        await _delay(HoldMs, token);
        token.ThrowIfCancellationRequested();
        if (!ReleaseHeld()) throw new InvalidOperationException(LastError ?? "F-up failed.");
        token.ThrowIfCancellationRequested();
        // Check a current detector/focus decision before the second press.
        return _canContinue();
    }

    private bool ReleaseHeld()
    {
        if (!_held) return true;
        (bool Sent, string? Error) result;
        try { result = _sendF(false); }
        catch (Exception exception) { ReportError(exception.Message); return false; }
        if (!result.Sent)
        {
            ReportError(result.Error ?? "F-up failed.");
            return false;
        }
        _held = false;
        return true;
    }

    private void ReportError(string message)
    {
        LastError = message;
        ErrorOccurred?.Invoke(message);
    }

    public void Cancel()
    {
        var owner = _active;
        _active = null;
        owner?.Cancel();
        ReleaseHeld();
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        Cancel();
    }
}
