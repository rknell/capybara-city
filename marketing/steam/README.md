# Capybara City — Steam submission pack

Prepared 2 December 2026. Full release, as requested. Local draft; nothing uploaded or published to Steam.

## Review first

Open `preview.html` for the copy, capsule art and screenshot candidates. The launch-page media inventory is in `launch-media.md`. The public site remains unchanged.

`store-short-description.txt` is paste-ready plain text. `store-about.bbcode.txt` is the longer Steam description. `store-fields.json` holds the proposed metadata and unresolved fields. These drafts use the launch site's positioning and implemented features described in the repository, not the design backlog.

The legal partner remains your personal name. SnappyApps is a provisional public developer/publisher credit, not a change to the partner or tax identity. Steam exposes public developer/publisher fields under Edit Store Page → Basic Info. [Creator homepage guidance](https://partner.steamgames.com/doc/store/creator_homepage)

## Artwork

The revised capsule art follows the existing boot splash: honey-coloured capybara, sage cardigan, cream serif title, plum background, cherry blossoms and glowing cottage windows. The character waves mid-step while cuddling a mandarin. The source illustration was generated with built-in ImageGen using the splash and app icon as references. `tools/compose_capsules.gd` creates exact-size exports with native typography. See `art-direction.md` for provenance. These are review candidates, not a claim of Steam approval.

| Asset | Pixels | File under assets/capsules |
| --- | --- | --- |
| Store header | 920 × 430 | header.png |
| Small capsule | 462 × 174 | small.png |
| Main capsule | 1232 × 706 | main.png |
| Vertical capsule | 748 × 896 | vertical.png |
| Library capsule | 600 × 900 | library-capsule.png |
| Library header | 920 × 430 | library-header.png |
| Library hero, no title overlay | 3840 × 1240 | library-hero.png |
| Transparent library logo | 1280 × 720 | library-logo.png |

Dimensions checked against Valve's [store artwork](https://partner.steamgames.com/doc/store/assets/standard) and [library artwork](https://partner.steamgames.com/doc/store/assets/libraryassets) documentation. Capsule copy contains only the game title. Validate the small capsule at Steam's reduced display size and the hero in Steam's crop preview before upload.

## Screenshots and trailer

The gallery leads with a developed, landscaped example city in daylight and evening light, followed by direct native-game captures of building, furnishing, dressing, makeup, the bus, social interactions and playable arcade activities. `screenshot-gallery.json` defines the selected order. The city uses the existing building catalogue and real resident routines, with additional staffed venues, beds and landscaping staged in an isolated profile. See `screenshots-notes.md` for source references and capture details. Illustrated capsule art is kept out of the gameplay gallery.

The existing site's gameplay trailer should be considered for slot one; the cinematic trailer is secondary. See `launch-media.md` for retrieved files and review limits. Trailer music rights and all on-screen claims still need confirmation.

## Build handoff

See `submission-checklist.md` and `build-notes.md`. The Steam game should launch its direct executable, bypassing the separate GitHub/Velopack installer and updater. App and depot IDs cannot be supplied until onboarding is complete. Price, date, system requirements and public support contact remain open decisions.

## Re-render

From the repository root, with Godot 4.7.2 and a rendering display available:

```sh
task_capture_profile=$(mktemp -d)
XDG_DATA_HOME="$task_capture_profile" godot --path . --rendering-method gl_compatibility --script marketing/steam/tools/render_gameplay.gd
```

Rebuild capsule exports with `godot --path . --rendering-method gl_compatibility --script marketing/steam/tools/compose_capsules.gd`. Rebuild the ZIP and checksum manifest with `python marketing/steam/tools/package.py`.

The pack's `.gdignore` keeps marketing material out of Godot resource discovery and game exports. Capture output is local, uses an isolated data profile and does not change gameplay code or user saves.
