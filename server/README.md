# Guest Pass and online play

One Full Game owner opens a private room. A guest downloads the same store app for free and enters the invite code. Both devices render the town and retain a local checkpoint. For publishing rights for rendered movies with the original assets and music, see the [game license](../LICENSE).

## Run a local playtest

Two standalone desktop players on the same network can start from **Play together** in the game. The owner shares the code and accepts the joining player. The address under the code can be entered on the guest's device when discovery is unavailable.

To exercise the online relay locally instead, use Python 3.10+ with the dependencies in `server/requirements.txt`. From the project directory:

```bash
python3 server/relay.py --playtest
```

Set `CAPY_RELAY_URL=ws://127.0.0.1:8742` for both game processes and use separate user-data directories. In the owner's city open **Menu → Play together → Invite a friend**. Launch the second client with `-- --guest-pass` for the free title screen. Join using the displayed code, then accept on the owner. For an automated two-process test run:

```bash
python3 server/test_game_session.py --godot /path/to/godot
python3 server/test_game_session.py --lan --godot /path/to/godot
python3 tests/test_coop_lan.py --godot /path/to/godot
python3 -m unittest discover -s server -p test_relay.py
```

The playtest switch on the relay accepts local development ownership proofs and binds only to loopback. Ordinary store builds verify purchases. The standalone desktop alpha preserves full offline access.

## Prepare storefronts

**Steam** uses a free base app and a single paid Full Game DLC. Configure the DLC as a license for content included in the base depot. The Steam build uses a version-matched GodotSteam template, initializes Steamworks, opens the DLC store overlay, and checks the DLC license. For online hosting the relay authenticates the base game's Web API ticket with the service identity `capy-city-coop`, then checks ownership of the DLC on Valve's partner API. The relay needs `CAPY_STEAM_PUBLISHER_KEY`, `CAPY_STEAM_APP_ID`, and `CAPY_STEAM_FULL_DLC`. Keep the publisher key on the server. [Steam ownership](https://partner.steamgames.com/doc/features/auth) · [Steam DLC](https://partner.steamgames.com/doc/store/application/dlc)

**iPad** uses a free App Store app and one non-consumable Full Game product. Set up the bundle, product, Game Center entitlement, and In-App Purchase capability in your Apple account. The native bridge checks current StoreKit entitlements, listens for transactions, and restores purchases. For online hosting, the relay verifies the signed transaction and retrieves its current status. Provide these server settings:

| Setting | Value |
| --- | --- |
| `CAPY_APPLE_ENVIRONMENT` | `Sandbox` for TestFlight or `Production` for production |
| `CAPY_APPLE_BUNDLE_ID`, `CAPY_APPLE_APP_ID`, `CAPY_APPLE_FULL_PRODUCT` | Bundle identifier, numeric App Store ID and full-game product ID |
| `CAPY_APPLE_ROOT_CERTS` | Directory containing the Apple root CA certificates in DER .cer format |
| `CAPY_APPLE_SIGNING_KEY`, `CAPY_APPLE_KEY_ID`, `CAPY_APPLE_ISSUER` | Server-side path to the App Store Connect In-App Purchase .p8 key, its key ID and issuer ID |

Store purchases restore on the purchasing storefront. Room codes work across storefronts and carry session access only. [Apple premium games](https://developer.apple.com/videos/play/meet-with-apple/246/) · [Apple Server API](https://developer.apple.com/documentation/appstoreserverapi) · [Apple root certificates](https://www.apple.com/certificateauthority/)

## Build and run

1. Deploy `server/relay.py` in an environment with the matching store settings, using `--bind 0.0.0.0 --port 8742 --cert fullchain.pem --key privkey.pem`, or bind to loopback behind a TLS reverse proxy with WebSocket forwarding. Store clients connect over `wss://`. An internet deployment needs its own domain, TLS and process supervision. The relay holds rooms in memory and forwards packets between two devices. A service restart ends active rooms.
2. For a desktop depot, build the offline encoder with `.github/scripts/build-movie-encoder.sh linux builds/movie-encoder-linux` or the corresponding `windows` target. On macOS run `native/movie_media/build.sh` first for an iPad build. Use the Godot 4.7.2 editor and matching templates.
3. Build using the helper below. It stages an isolated project, includes the public product IDs and relay address, and writes the game into a new output directory. Steam builds also include the matching native Steam runtime, encoder, and notices. iPad produces an Xcode project for signing and device testing.

```bash
python3 .github/scripts/export-store.py linux --output builds/steam-linux \
    --relay "$PUBLIC_RELAY" --steam-app "$STEAM_APP_ID" --steam-dlc "$STEAM_DLC_ID" \
    --media builds/movie-encoder-linux

python3 .github/scripts/export-store.py ipad --output builds/ipad-store \
    --relay "$PUBLIC_RELAY" --apple-team "$APPLE_TEAM" \
    --apple-bundle "$APPLE_BUNDLE_ID" --apple-product "$APPLE_FULL_PRODUCT"
```

Use the `windows` target and its Windows encoder for a Windows depot. For a Steam purchase test install through Steam using a test package and account for the correct App IDs. Use Apple sandbox or TestFlight accounts for iPad. Exercise each hosting direction, restoration, purchase cancellation, a new guest upgrading in the existing town, app backgrounding, and network interruption.

## How changes are saved

The owner's device orders changes. Construction uses revision-checked changes to the plot. The players' cameras, local controls, and Undo histories are independent. Each device writes the shared city to a town slot, with its identity and last synchronized digest in `collaboration.cfg`. A divergent local save opens as a separate version on the next join. Movies travel as data and media, with each movie's shot IDs used to apply independent edits. Original movie files live in the town's `movies` folder. The guest's local library remains available after a session ends.
