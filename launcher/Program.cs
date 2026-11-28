using System.Diagnostics;
using Velopack;
using Velopack.Locators;
using Velopack.Logging;
using Velopack.Sources;

var restarted = false;
VelopackApp.Build()
    .SetAutoApplyOnStartup(false)
    .OnRestarted(_ => restarted = true)
    .Run();

// Keep a second shortcut click from starting an update while the game is open.
using var instance = new Mutex(true, @"Local\RKnell.CapybaraCity", out var firstInstance);
if (!firstInstance)
    return 0;

var log = VelopackLocator.Current.Log;
var updates = new UpdateManager(new GithubSource(
    "https://github.com/rknell/capybara-city", null, false));
try
{
    if (!restarted && updates.UpdatePendingRestart is { } pending)
    {
        updates.WaitExitThenApplyUpdates(pending, silent: true, restart: true, restartArgs: args);
        return 0;
    }
}
catch (Exception error)
{
    log.Warn(error, "Could not start the Capybara City update.");
}

var start = new ProcessStartInfo(Path.Combine(AppContext.BaseDirectory, "CapybaraCityGame.exe"))
{
    WorkingDirectory = AppContext.BaseDirectory
};
foreach (var arg in args)
    start.ArgumentList.Add(arg);

using var game = Process.Start(start)!;
using var playing = new CancellationTokenSource();
var cancellationToken = playing.Token;
if (updates.IsInstalled)
    _ = Task.Run(() => DownloadUpdateAsync(cancellationToken));

game.WaitForExit();
playing.Cancel();
return game.ExitCode;

async Task DownloadUpdateAsync(CancellationToken cancellationToken)
{
    try
    {
        var update = await updates.CheckForUpdatesAsync().WaitAsync(cancellationToken);
        if (update is not null)
            await updates.DownloadUpdatesAsync(update, cancelToken: cancellationToken);
    }
    catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
    {
    }
    catch (Exception error)
    {
        log.Warn(error, "Could not download a Capybara City update.");
    }
}
