# Willow Lane verification

Tested 28 November 2026 on Linux Mint 22.3 x86-64 with Godot 4.7.2 stable (ed1daf0bf), AMD Radeon 760M Graphics, Mesa 25.2.8 and Vulkan 1.4.318. The release ran at a 1120 × 700 window size with the Mobile renderer. The source project also launched with Compatibility/OpenGL.

| Brief item | Result | Observed result or remaining work |
| --- | --- | --- |
| A1 · Launch | Pass | The main entry opens the start screen. New Town loads the furnished starter cottage, three adults, and a public bench with room to build. Resume opens both older saves and the new starter save. The Linux x86-64 export launched with an isolated user-data directory and the Mobile renderer. |
| A2 · Build | Pass | The reference run drew, finished and furnished a home from grass, placed a door and window, connected it to the sidewalk, rejected overlapping furniture and undid a placement. The separate plot regression placed and edited a home template. |
| A3 · Validate and route | Pass | Removing the path interrupted an active home route, preserved the bed assignment and produced feedback on the resident card. Maple subsequently walked to the bed through a relocated door and new path. |
| A4 · Resident and care | Pass | Maple was created with a chosen coat and outfit, moved into the new home, queued Eat and Sleep overhead, used the fridge in third person and continued to sleep after leaving direct control. Native touch and text entry remain in A8. |
| A5 · Friends | Pass | Maple and Clover completed Chat, showed matching hearts on their cards and shared the bench on their own after 1.8 simulated seconds. The separate friendship test covers all four replies and seat release. |
| A6 · Demand and shop | Pass | Maple and Clover chose to visit the staffed shop and wore blush outside in the same save as the house and friendship. The separate makeup test also interrupted a seated customer's visit by breaking access and verified that visits resumed after repair. |
| A7 · Persistence | Pass | The hand-built home, shop, furnishings, bed assignment, appearance, friendship, artist and blush survived a reload. Placing two plants left Plant available in the catalogue. |
| A8 · iPad and load | Unverified | Linux synthetic touch checks passed. The rendered Linux load fixture showed 12 moving residents at once in overhead and third-person views. Native export, touch checks and the 30 fps device target remain unverified. |

## Desktop and input reproduction

```sh
godot --headless --path . --quit-after 20
godot --headless --path . --script tests/smoke.gd
godot --headless --path . --export-release Linux builds/CapybaraCity.x86_64
./builds/CapybaraCity.x86_64
godot --path . --rendering-method gl_compatibility --quit-after 16
```

In the windowed release, select **Clover**, click **Play as**, press **E** to sit, drag to rotate the camera, press **E** to stand, walk with **W**, and return to overhead with **Esc**. Scroll the wheel to zoom and drag the scene to pan. This sequence was run with desktop mouse and keyboard events sent through X11 and checked in the rendered window.

The smoke script uses the main scene and passed 32 checks with the local STL head and 29 with the standalone sculpt. It covers mouse selection and wheel zoom, a simulated two-finger gesture, touch buttons, Follow and Play as, the bench action, simultaneous thumb-stick movement and right-side look, and canceled touches. Wardrobe coverage includes changing and removing independent clothing and extras, switching expressions, turning the preview, returning to the prior view, and loading a saved look for the right resident. The character checks also exercise the head and limb mounts, garment shell continuity, both muzzle expressions, and saving the removable orange independently per resident. Those checks exercise Godot's input path with synthetic events.

The neutral clothing reference imported into Blender with working head, shoulder and hip pivots and both muzzle shape keys. The Linux executable opened the converted head from its adjacent `stl-fit` folder on the Mobile renderer.

## iPad beta device checks

On 2 December 2026, all 48 automated scenarios passed on Linux using Godot 4.7.2. The Mobile renderer displayed the iPad workshop and camera controls in a 1024 × 768 window. The unsigned iPad Xcode export passed checks for the iPad target, landscape orientations, launch screen, app icon, engine libraries, and privacy manifest. The exported game data opened the title, displayed the licences, and created and saved a city in a separate Linux run.

The iPad-specific input regression runs with `godot --headless --fixed-fps 60 --path . --script tests/ipad_controls.gd`. It exercises touch rotation on a selected furnishing and during a drag, confirmed movement, area demolition and Undo, interruption by a pinch or backgrounding, and Postcard pinch and panel ownership. It also checks that the resident creator stays above a simulated keyboard.

After signing and installing from Xcode, complete these on a physical iPad and record its model, OS, renderer, and build number.

- Start and name a city with fingers alone. Open and dismiss the keyboard in the creator, resident search, and sign editors. Check that text and confirmation buttons stay visible. Try both landscape orientations and resize the window on iPadOS 26 or later.
- Pan and pinch in Town and Build. Draw and trim a shape, place a furnished template, move and rotate a furnishing, and undo a demolition. Open a toolbar button with a finger still on the world and check that only the intended action runs.
- Select a resident, switch to **Play as**, hold movement while looking around, and use a nearby fixture. Try the same controls after a system gesture or app switch. Check scrolling, the salon, arcade, and postcard saving to Files.
- Quick-save, background, relaunch, and Resume. Install a newer build with the same bundle identifier and check that the city is still present.
- On the oldest iPad the beta will support, test a busy furnished town with about 12 visible moving capybaras. Check overhead and close-up views during travel and after a build edit against the 30 fps target.

The plot regression runs with `godot --headless --path . --script tests/plots.gd`. It exercises the home template, bed footprint, move, grouped wall placement, undo, independent plots and reload. The workshop was rendered with the Linux Mobile renderer.

The Home route regression runs with `godot --headless --fixed-fps 60 --script tests/home.gd`. It checks assignment, saved occupancy, doorway traversal, fridge and bed use, café fallback and home-route recovery after undoing a broken path, the camera control, and rejection of an unattached window.

The household regression also checks full capacity with one bed, two residents eating and sleeping in the same house with separate beds, preservation through moving and undoing demolition, and restoration of both reservations on reload.

The needs regression runs with `godot --headless --fixed-fps 60 --script tests/needs.gd`. It checks food consumption, café fallback, refill dispatch and queue order, both grocery destinations, workplace stock, fridge moves, save reload, happiness, chats, play and washing.

The same test closes and reopens the town on both legs of a grocery trip, checks that the resident still has their groceries on the return leg, and verifies that delivery updates the stock and queue together. It also covers a pending chat and saves created before resident needs and queues were stored.

The grocery test runs with `godot --headless --fixed-fps 60 --script tests/grocery.gd -- 0` and again with `-- 1` for the opposite plot. Both test a shop and home on interchangeable plots, shelf and chilled purchases, the trolley route, checkout removal and undo, and stock and purchase reload.

## Structure types and staffed facilities

Run `godot --headless --fixed-fps 60 --path . --script tests/facilities.gd` to verify the type picker and filtered catalogue, template requirements, unreachable fixture feedback, visit cancellation and recovery after a path edit, staffed grocery checkout, need recovery at each venue, class enrollment, police response, and assignment, layout and uniform persistence. The type picker, grocery checklist and management panel were also inspected in a 1120 × 700 Linux window with the Mobile and Compatibility renderers.

Run `godot --headless --fixed-fps 60 --path . --script tests/stands.gd` to verify that stands close at 17:00 and reopen at 09:00. During opening hours a customer calls the worker at the stand and waits for them to arrive. The worker can resume a queued errand after service.

Run `godot --headless --fixed-fps 60 --path . --script tests/night_routine.gd` for scheduled closures without warnings, staggered evenings and mornings, evening dining and chores, TV and iPad use, route-based last call, leisure outings, bedtime after an ongoing meal, and the accelerated clock. Run `godot --headless --fixed-fps 60 --path . --script tests/lighting.gd` for twilight, overnight darkness and room lights responding to occupancy.

## Friendships

Run `godot --headless --fixed-fps 60 --path . --script tests/friendships.gd`. The test opens the main scene, uses synthetic touch to talk, checks both resident cards before and after reload, and checks that an interrupted chat leaves hearts unchanged. Pip and Clover shared a bench on their own about 1.7 seconds after it was placed in the fixture. The test also checks that they remain seated, that taking control and standing releases both seats, that a pending conversation resumes with the same tone, and that removing an occupied bench releases both friends.

The free-time scenario starts with healthy residents and lets the simulation choose both conversations. It checks that the opener and reply appear in compact speech bubbles and that the green **Friendship ++** and red **Friendship −** correspond to a heart gained or lost. Both outcomes were inspected at 1120 × 700 on the Linux Mobile renderer.

The conversation panel and the two seated residents were inspected in the 1120 × 700 Linux window using Compatibility/OpenGL. The updated standalone Linux export launched using the Mobile renderer. Native iPad input remains unverified.

## Makeup shop

Run `godot --headless --fixed-fps 60 --path . --script tests/makeup.gd`. The main-scene test checks move-in demand, missing and misplaced mirrors, touch staffing controls, an occupied chair and waiting customers, and an interruption while a customer is seated. After the path is restored, Clover, Bean, and the player-created Peaches take turns and walk out to separate sidewalk spots with visible blush. Reload preserves each customer's blush and the shop's artist. The blush was also inspected in the 1120 × 700 Linux window on both head models. Native iPad input remains unverified.

## Fresh-town reference playthrough

Run `godot --headless --fixed-fps 60 --path . --script tests/prototype.gd`. To render the same scenario in a Linux desktop window, omit `--headless`. The script loads the town scene directly with empty test saves and cleans them up afterward. The start-screen regression covers the normal launch path. It builds the home with the normal plot tools, drives the creator, resident actions, conversation and shop staffing with synthetic taps, and steers Maple through the third-person movement path. The home, friendship and shop all coexist in one test town. The same town also reopened in a separate Godot process using an isolated profile and the default save paths.

Run `godot --path . --disable-vsync --script tests/prototype_load.gd` for the rendered load fixture. It uses a furnished home and 12 moving residents, with a furniture edit during each five-second timed camera sample. Use the Mobile renderer on the target device.

| Linux Mobile, 1120 × 700 | Visible and moving | 95th percentile frame | Slowest sampled frame | Edit time |
| --- | --- | --- | --- | --- |
| Overhead | 12 of 12 | 3.9 ms | 25.7 ms | 24.0 ms |
| Third person | 12 of 12 | 6.8 ms | 27.0 ms | 23.6 ms |

All existing desktop regression scripts passed, including both grocery plot locations. The 12-resident fixture is separate from the normal starting town.

## Remaining prototype gaps

- **Native iPad verification.** Build, sign and install from macOS/Xcode. Test landscape layout, text entry, touch selection, pinch and pan, one-finger wall drawing, interrupted gestures, simultaneous walking and looking, and nearby interactions. Record the device and frame timings with the load fixture, including a build edit.
- **Autosave recovery.** The versioned start-screen index switches towns after all three new files are ready. Normal gameplay still autosaves layout, wardrobe and simulation independently. Coordinated recovery from interrupted writes during gameplay remains unverified.
- **Navigation after trapping edits.** Automatic recovery after building a resident into a blocked tile still needs a targeted check.
- **Resident controls.** Coats, clothes and expressions can be changed after creation. Existing residents still need name editing. The visible action queue needs per-action cancellation on the card, and overhead actions need broader support for sending a resident to a chosen object.

## New Town and Resume

Run `godot --headless --fixed-fps 60 --path . --script tests/start.gd` or omit `--headless` for the rendered Linux run with synthetic touch. The test resumes a legacy save, checks that canceling replacement leaves all three files byte-for-byte intact, and confirms two successive New Town replacements while retaining the previous files. An incomplete staged town cannot become active. It also checks that New Town starts with three adults, two reachable assigned beds, a usable public bench and open building land, and that those details survive Resume.

## Wall cutaways

Run `godot --headless --fixed-fps 60 --path . --script tests/cutaways.gd`. The test checks which walls lower in Build, verifies that an orbit switches the lowered side, and confirms that furniture and the remaining wall strip both remain selectable. Replacing a lowered wall with a window and undoing the change also pass. A physics ray still hits the wall above the reduced trim, and changing only the camera leaves the save untouched. Follow lowers the occupied room’s foreground and clears a standalone wall on the sightline, then restores height when the resident moves clear or leaves Follow. The Build, orbit and Follow views were inspected in the rendered Linux Mobile window.
## Cosmetic resident clipping

Run `godot --headless --fixed-fps 60 --path . --script tests/resident_clipping.gd` for wall-side, corner, open/closed arched door, window, cutaway, build-edit, direct scooter-move, furniture-clearance, body-size, seated/sleeping, preview isolation and deterministic movie-seek checks. Physics shapes and gameplay positions remain unchanged. Parked scooters retain their intentional walk-through behavior.

Run the same script without `--headless`, once with `--rendering-method mobile` and once with `--rendering-method gl_compatibility`. It writes before/after, turning and movie-frame comparisons to `builds/clipping-checks/`. Faces, hats and newly changed clothes share the resident mask. The material-adaptation comparison has mean luminance error below 0.00003; both renderers hide the face and clothing protruding beyond the test wall. The movie check exercises the production export viewport/seek/capture path and compares its raw frame with playback; codec encoding is separate in `tests/movie_export.gd`.

The renderer caches nearby visible solid surfaces and invalidates them after layout changes and direct piece redraws. Box, ellipsoid, tapered-cylinder and annotated door-arch profiles preserve openings and moving door leaves. Arbitrary decorative meshes are not approximated as solid boxes. Masks are limited to 32 nearby surfaces, with walls prioritized; grid-aligned boxes use a shorter shader path. Furniture pose offsets ease toward a maximum of 0.08 world units and do not alter route or activity anchors. Occupied equipment is exempted, while surrounding walls still mask protrusions.

Verified on 3 December 2026 with Godot 4.7.2, Intel ADL GT2 and Mesa 25.1.9. The isolated 24-resident masking update measured roughly 1.2–1.7 ms per frame on this machine. The populated-town fixture (`tests/prototype_load.gd`) kept 12/12 residents visibly moving in both views: overhead averaged 16.8 fps with 114.0 ms p95, and third person averaged 11.8 fps with 132.3 ms p95. A clipping-disabled comparison measured 128.6/126.9 ms p95 respectively. Edit spikes and memory/GPU pressure made these runs variable; they do not establish a stable frame-rate impact or certify the iPad frame budget. Physical iPad verification remains outstanding.

## Movie Studio and Guest Pass

- **Pass on desktop.** Movie Studio opened from the title screen and from an existing town. The editor tests cover the storyboard, independent camera cuts, actor and camera takes, dialogue, project save and reopen, and simultaneous recording by two editors. The tablet-sized desktop layout was exercised with synthetic touch input.
- **Pass for tested co-op flows.** Two separate Linux game processes, one acting as a free guest, joined through LAN discovery and through the loopback relay. They built concurrently, played different residents, and exchanged movie changes. Reconnect preserved the room. After leaving, the guest retained their changes and opened the shared town after a simulated Full Game unlock. The direct-address transport also passed. Separate two-town tests cover grocery checkout, bench occupancy, pickup, swimming and Pong.
- **Pass for tested media.** The packaged Linux game opened the starter and saved a 1280 × 720 video through the Export menu. The separate eight-second sample film decoded as H.264/AAC in both 1920 × 1080 and 1080 × 1920. A 160 × 90 ten-minute fixture decoded all 18,000 frames at 30 fps and matched audio and picture markers at the start, middle and end. A virtual microphone recorded a known tone through the normal desktop Record action.
- **Unverified outside local tests.** Store purchases and restoration, an internet deployment with real Steam and Apple entitlement checks, media capture and sharing on a physical iPad, and multiplayer across physical devices still require verification. First-time usability with narrative creators also remains unverified.

## Slime Workshop

On 3 December 2026, the workshop playthrough passed on Linux using Godot 4.7.2 with the Mobile and Compatibility renderers. Run `godot --path . --fixed-fps 60 --script tests/slime_workshop.gd`. The rendered checks drive mouse and synthetic touch events, measure the workbench’s stereo audio output, and exercise both glue types, all ten toppings, free play, disposal, and taking a batch home. The scenario also checks independent NPC visits, simultaneous benches, interrupted pours, removed furniture, save recovery, and recipe retention on a reconnecting co-op copy.

The leisure, signs, tabletop toys, iPad controls, co-op activity and co-op world suites passed. The broader facilities suite still reports its clinic furniture palette assertion. Compatibility reports small texture leaks on shutdown when the test creates and destroys multiple towns. The same diagnostic also occurred in a run with empty towns. Physical iPad input and busy-workshop frame timing remain unverified.
