# Steam build handoff

The existing Windows release includes a .NET/Velopack launcher that checks GitHub Releases. The Steam depot should instead contain `CapybaraCityGame.exe`, its matching `CapybaraCityGame.pck`, and applicable third-party notices. Set the Steam launch executable to `CapybaraCityGame.exe`, working directory to the install root, with no update environment variable. Steam manages distribution of this build. No .NET launcher dependency is required for the direct Godot executable.

The Linux preset embeds the game data in `CapybaraCity.x86_64`; keep the executable bit set. Use separate OS-specific depots. Local Godot saves remain under the existing Capybara City data folder. Do not configure Cloud until tested with the complete town-save structure.

## Local staging

```sh
mkdir -p builds/steam/windows builds/steam/linux
godot --headless --path . --export-release "Windows Desktop" builds/steam/windows/CapybaraCityGame.exe
godot --headless --path . --export-release Linux builds/steam/linux/CapybaraCity.x86_64
```

Use matching Godot 4.7.2 templates. These commands stage local builds only; they do not upload or release anything. Export success does not establish Windows runtime compatibility.

Copy the Godot license/copyright notices and bundled font licenses into both depots. Confirm the final customer license before release. Preserve the source repository's existing license.

Once AppID and depot IDs are known, use Valve's SDK ContentBuilder/SteamPipe workflow. Keep credentials outside the repository, upload first for private testing, and do not set a public branch live before testing and release review. [Valve upload documentation](https://partner.steamgames.com/doc/sdk/uploading)

## Reviewer smoke path

Start a New City → name it → inspect the three starting residents and cottage → Build → place a furnished home and connect its path → select a resident → Dress → save an outfit → Play as → walk and interact → return to Town → exit and relaunch → Resume. Confirm the town and appearance persist. Repeat with a Steam-delivered update. Add a short café or shop visit once its staffing and access requirements are satisfied.
