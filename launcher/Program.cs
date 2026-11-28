using System.Diagnostics;
using Velopack;
using Velopack.Locators;
using Velopack.Logging;
using Velopack.Sources;

const int RestartForUpdate = 42;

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
if (!restarted && TryApplyPendingUpdate())
    return 0;

var readyFile = Path.Combine(Path.GetTempPath(), $"CapybaraCity-{Guid.NewGuid():N}.update-ready");
var start = new ProcessStartInfo(Path.Combine(AppContext.BaseDirectory, "CapybaraCityGame.exe"))
{
    WorkingDirectory = AppContext.BaseDirectory
};
if (updates.IsInstalled)
    start.Environment["CAPYBARA_UPDATE_READY_FILE"] = readyFile;
foreach (var arg in args)
    start.ArgumentList.Add(arg);

using var game = Process.Start(start)!;
using var playing = new CancellationTokenSource();
var cancellationToken = playing.Token;
var download = updates.IsInstalled
    ? Task.Run(() => DownloadUpdateAsync(cancellationToken))
    : Task.FromResult(false);

game.WaitForExit();
playing.Cancel();
if (download.GetAwaiter().GetResult())
{
    try
    {
        File.Delete(readyFile);
    }
    catch (Exception error)
    {
        log.Warn(error, "Could not remove the update notification file.");
    }
    if (game.ExitCode == RestartForUpdate && TryApplyPendingUpdate())
        return 0;
}
return game.ExitCode;

bool TryApplyPendingUpdate()
{
    try
    {
        if (updates.UpdatePendingRestart is { } pending)
        {
            updates.WaitExitThenApplyUpdates(pending, silent: true, restart: true, restartArgs: args);
            return true;
        }
    }
    catch (Exception error)
    {
        log.Warn(error, "Could not start the Capybara City update.");
    }
    return false;
}

async Task<bool> DownloadUpdateAsync(CancellationToken cancellationToken)
{
    try
    {
        var update = await updates.CheckForUpdatesAsync().WaitAsync(cancellationToken);
        if (update is null)
            return false;
        await updates.DownloadUpdatesAsync(update, cancelToken: cancellationToken);
        cancellationToken.ThrowIfCancellationRequested();
        File.WriteAllText(readyFile, "");
        return true;
    }
    catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
    {
    }
    catch (Exception error)
    {
        log.Warn(error, "Could not download a Capybara City update.");
    }
    return false;
}
