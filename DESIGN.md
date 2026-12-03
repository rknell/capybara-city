# Capybara City
## Game design and Codex implementation brief

**Target** · Playable 3D prototype for desktop, designed around iPad touch from the first build  
**Engine** · Godot 4, GDScript, native export  
**Audience** · A child who enjoys decorating, dressing characters, and discovering new places to play  
**Player promise** · Build a town for capybaras you create, then see how they make it their own.

## The story behind Capybara City

Capybara City began with two stickers I found while cleaning my daughter’s room. One capybara was at a sewing machine. The other was in a police uniform. I kept thinking about what the rest of their town might look like.

My daughter loves capybaras, and she can spend hours making rooms and dressing characters in The Sims and Toca Boca World. I wanted to make her a place where she could do those things and then watch the characters get on with their lives. The makeup chair seems to be the place she comes back to most. She can paint a capybara’s face, send them out the door, and spot them later walking around town in the look she gave them.

You can play as any resident or give them space to get on with their day. The capybaras have no assigned genders. They make their own friends, and their needs help decide what they do next. There’s no in-game money, so you can spend as long as you like painting walls, laying out a bedroom, or making a park. The reward is seeing someone use the thing you made.

I wanted ordinary errands to feel like little stories. At the cinema, friends can get their tickets, scoop popcorn or fill a drink, find seats by the same screen, and watch a short film. If popcorn falls on the floor, the attendant comes through with a vacuum. A grocer who runs low on oranges can pick some from a tree and balance them on their head for the walk back to the shop. You can go and pick a few yourself, too.

I was going through a hard time when I made the game. Building a small, kind place where I could explore love and friendship became a way to work through some of what I was feeling. Two capybaras in neighbouring beds can reach over and hold paws. At sunset, one can put an arm around the other, and they take a moment to remember something they enjoyed that day. That scene is about gratitude. I wanted to make a world where there’s time to stop and smell the roses, and pick a few oranges.

## Launch pitch

**Make a little town. Watch your capybaras make a life in it.**

Capybara City is a cozy life sim about making a place for your capybaras to call home. Furnish their cottages, mix a paint colour, make a poster, and draw their makeup by hand. Step in and play as a resident, or sit back as they go about their day, make friends and find their own favourite corners of town. Invite a friend over for movie night and share popcorn on the couch. There’s no money to manage. Take your time, pick a few oranges, and stay to watch the sunset.

**Creator pitch.** Capybara City brings together the home decorating and make-believe play my daughter loves in The Sims and Toca Boca World. Give a capybara a makeover, set up their home, and follow them out the door as they get on with their day. For a short first look, decorate a cottage, try the makeup chair, then see who your capybara spends the evening with.

**Footage and screenshots.** Show furnished rooms with patterns, lights, and personal touches. Put the camera close enough to see what the capybaras are doing. The bench embrace from the existing trailers is the signature shot for short promotional cuts. A longer cut can show the whole sunset outing, from the walk to the bench through the exchange about the sky and what made the day good. Keep the current promotional videos and their scores available while new gameplay cuts are reviewed.

## 1. Codex Goal

Put this document at the repository root or attach it to the Codex thread. Paste the following as the Goal. Sections 3–9 define the prototype and its completion criteria.

> Implement a playable Capybara City prototype using the attached design brief. Deliver a runnable Godot 4 project and a desktop build for an available target where tooling permits. Build the complete prototype loop: create and dress a resident, build and furnish an accessible house from a grass plot, see a resident use it, make two residents friends and see them choose to hang out, then open a makeup shop and see customers wear blush around town. Implement touch-first building and both overhead and controllable third-person modes. Verify the acceptance scenarios in the brief and provide a README, a verification report, and a prioritised backlog. Run the iPad build and device checks if the required environment is available. If blocked, finish the independent work, record exactly which iPad checks remain, and give reproducible steps for completing them. Stop after the prototype and handoff are complete. Keep the later roadmap in the backlog.

Use this brief as the source of truth for scope. Follow existing repository instructions and preserve unrelated work. For an empty repository, initialise the Godot project at the root. Choose and record the installed stable Godot 4.x version. Resolve routine implementation choices in the repository and record meaningful departures in the handoff. Use original placeholder models made in the project or bundled assets with documented redistribution rights. The game must run without paid assets, service credentials, or a network connection. Local project files and builds are the deliverable. Publishing, signing with production credentials, and inviting testers are separate actions.

## 2. Product design

### The experience

The player shapes the town from above. She creates and dresses anthropomorphic capybaras, builds homes wherever there is room, gives residents roles, and establishes places they can use. Capybaras eat, sleep, visit venues, and spend time with friends on their own. The player can direct them or step into third person and walk them around. The reward is seeing a decision persist in the world: a pair meets for a chat again tomorrow, a child walks to school, or a shop customer still has pink cheeks when she goes home.

The loop is **notice → build and style → open or move in → see residents use it → decide what to do next**. Town prompts should describe something concrete and resolve visibly. The player can ignore them while decorating. There is no in-game money, upkeep, deadline, rating penalty, or fail state. Basic needs produce gentle behaviours and readable thoughts.

### Town needs and expansion model

| Signal | Possible player response | Visible result |
| --- | --- | --- |
| Children need places at school | Build a classroom, furnish it and assign a teacher | Children start turning up and taking seats |
| Supermarket queues are persistent | Add a register or open a second shop | Shoppers spread across registers or stores |
| Several residents want to try makeup | Furnish and staff a makeup shop | Residents arrive, use the chair, and leave wearing blush |
| A resident needs a check-up | Build a surgery and assign a doctor with a home of their own | Patients arrive, sit in the waiting room and see the doctor |

The storefront game is a free download with a single Full Game unlock for independent play and hosting. An invited friend gets the same creative and gameplay tools as the owner while they play together. Each keeps the shared town and movies. Buying the Full Game lets a guest continue or host from that copy. The standalone desktop playtest includes the full built-in catalogue and offline play.

Future expansions could add venues with distinctive interactions, such as a squishy shop, or themes such as Christmas furniture and tinsel. The catalogue grants unlimited placement of available items. Prompts only suggest venues available in the current town. Use original fictional venues and names for shipped content unless licensed branding is available.

## 3. Prototype scope and starting town

- An open island with player-drawn roads that include sidewalks, placeable outdoor pieces, and buildings. Customers call an assigned capybara to the roadside stand when they arrive. Enclosing and flooring a room creates a building footprint.
- Three adult capybaras at the start. Two can share the starter house and the third can serve as the shop worker once they have a reachable bed. Allow creation and editing through a resident panel. Creating a resident requires a free reachable bed in a move-in-ready home and assigns that bed on creation. The reference playthrough builds the new house before creating the fourth resident. A housed resident gets a home marker and autonomous access to its bed and kitchen. Unhoused residents can use the public space and receive a gentle housing prompt.
- One original, recognisably capybara character model with a round muzzle, small ears, and upright posture. Provide idle, walk, and clearly readable sit or use poses. Support a name, at least three coat colours and three distinct outfit choices. Appearance must carry through to all views and survive a save. Simple original geometry is sufficient if the capybaras and functional objects are easy to recognise.
- One editable home template that uses the same walls, floors, catalogue objects, and rules as a home drawn from scratch. Include enough furniture and finish options to make two houses feel different: bed, fridge, table, chair, rug or plant, at least three wall finishes, and at least two floor finishes. Supply doors, windows, and outdoor path tiles. Give the shop a makeup chair and mirror. Decorative items can be placed in either type of building when their footprints fit.
- One commercial venue, a makeup shop that delivers the whole prompt-to-visit loop. One stable local town save. One optional seeded test town is permitted for fast testing. The regular New Town entry must provide open land for the full building loop.

## 4. Building and touch controls

The visual style is a bright, readable 3D toy town. Use an angled orthographic camera in Build and Town views. Allow pan and zoom and keep plot edges and target cells clear. Use cutaway walls or lower the walls that obscure the current room. Use a perspective camera that follows behind the controlled resident, handles walls gracefully, and can be rotated.

| Action | iPad | Desktop |
| --- | --- | --- |
| Town camera | Drag empty ground to pan, pinch to zoom | Drag to pan, wheel to zoom |
| Build | Tap a tool in the catalogue, then tap or drag on the grid. Use two fingers to move the camera when a tool is active. | Click or drag with the tool selected. Keep camera panning on a separate input. |
| Edit furniture | Select, then tap a clear Move, Rotate or Remove control. Offer Undo. | Same controls, with optional shortcuts |
| Select a resident | Tap to open their card | Click to open their card |
| Walk and interact | Left thumb stick, drag the right side to look, tap the nearby action | WASD, mouse look or drag, an interact key or on-screen action |

Expose every required action through touch. Avoid hover-only controls. While using an active build tool, a camera gesture or tap on UI must never commit an edit. Keep one-finger wall drawing responsive. Show the proposed wall, furniture footprint, or door position before committing. Cancel a gesture cleanly. Provide immediate feedback for an invalid placement, plus undo for committed build edits. Keep destructive reset behind confirmation.

**Building rules.** Walls occupy grid edges, doors open those edges for travel, and floors, paths and objects occupy cells. A front door must connect via player-laid path to the public sidewalk. Exterior windows let daylight into enclosed rooms. Indoor lamps start on, and the player can switch a room’s fixtures on or off together. Floors are paintable by room or by area. Checklists use icons and plain language as well as green ticks.

- Home requirements are an enclosed floored room with a usable entrance, a connected path, and a reachable bed and fridge. Both can be in the same room. Empty or unfinished builds can be saved and decorated. A resident can move in when the home is ready and a bed is free.
- Makeup shop requirements are an enclosed floored room, a usable entrance and path, a reachable makeup chair, a mirror placed by the chair, and an assigned worker. Customers call the artist over once they reach the chair. Assigning a resident to a job, stand, or school requires that they already have an assigned, reachable bed.
- Show the distinction between missing and unreachable. If a player moves the front door or blocks access after opening, refresh the checklist. Stop sending new visitors until the venue is usable. Cancel or reroute affected actions gracefully and resume operation when repaired. Keep homes and assignments in the save even if temporarily unusable.

## 5. Residents, direct control, and the shop

### Resident behaviour

Track hunger, energy and social interest with simple states or values. Run decisions at a modest interval. Use a short, deterministic test schedule or a seeded fixture so the key outcomes are reproducible. Residents look for accessible objects or people to meet needs. When a suitable target is missing they continue with other reasonable activities and can show a short thought or town prompt. A need reaching its limit does not harm the resident or stop play.

A resident card provides appearance, home, current action, and actions for **Dress**, **Follow** and **Play as**. In overhead view, select a resident and tap a suitable object or neighbour to choose an action. In third person, walk up to the target and use the same actions through a proximity prompt. Support a short visible queue of at least two actions for the selected resident, with cancellation and feedback if a target becomes invalid. Manual steering can interrupt an active approach without deleting queued actions. A nearby interaction can start its own action, and the queue can continue afterward. Leaving direct control returns the resident to ordinary autonomy. Build mode returns to the overhead camera and releases direct control.

Implement one short social verb, **Chat**. A completed directed chat between two available capybaras creates a friendship for the prototype. Show the relationship in their cards. On a later autonomous decision, the pair should sometimes choose to sit together on the public bench. Reserve both seats, give the shared visit a readable animation or thought, and release seats if either character is diverted. In the reference playthrough the first autonomous meet happens within roughly 90 seconds once both friends and two seats are available. Provide a predictable test scenario for that moment. No dialogue tree is required.

### Makeup shop

After the new resident moves in, show a town prompt that counts the available interested residents. Use a small fixed set of likes in the starter town so the feature can be verified without a random wait. Interested residents should choose to visit a ready shop with an assigned artist. A customer walks to the shop, calls the artist from the chair, and comes out with visible blush after service. Give customers a place to wait if the chair is occupied. Keep blush on the same character outside the shop and through reload for the prototype. Trigger at least two genuine visits through resident decisions, including the player-created resident in the reference playthrough. Manual commands can also send a resident to visit. Let the prompt update as demand is served.

## 6. Implementation design

- **Data and saves.** Store grid coordinates for cells and edges and stable IDs for placed objects, appearance, residents, home and role assignments, relationships and active appearance effects. Put object footprints, interaction slots and visual references in catalogue definitions. Rebuild scenes and routes from saved data. Use a versioned save under the Godot user directory and preserve the last good save if a write or load fails. Transient queues, routes, and claims may reset safely on load. Start can resume the saved town or create a new one.
- **Editable navigation.** Use a shared walkable-cell graph with explicit links through doors, sidewalk connections and blocking footprints, or an equivalent implementation proven by the edit tests. Recalculate the affected navigation after committed edits. Use the same reachability checks for checklists and resident routing. No walking through walls or furniture. If an edit would trap a resident, allow them to recover to a reachable nearby tile or the sidewalk. Ensure released or invalid interaction slots become available again.
- **Action lifecycle.** Route directed and autonomous requests through the same target validation and execution. Actions claim a slot, reach it, perform a pose and effect, then release the claim. Cancellation and target removal release claims too. Use the same movement collision rules in direct control and autonomous travel. Keep decisions and interaction effects testable separately from presentation.
- **Performance.** Start with Godot's Mobile renderer and native 3D. Document a Compatibility renderer override if the test desktop needs it. Keep geometry, materials and lighting modest, reuse meshes, and avoid running every resident's decision or path search each frame. Include a repeatable test with a furnished house and about 12 visible, moving capybaras to exercise overhead and close-up views. On the actual target iPad aim for stable 30 fps at minimum during travel and after committing build edits. Record measured behaviour and device details if tested. Treat this load scene as a test fixture. The normal starting town is smaller.
- **Platform delivery.** Verify desktop input on a real running build where available. Exercise touch input on an actual iPad when possible. Desktop touch emulation and headless checks provide partial evidence. Native iPad export needs macOS, Xcode, and the matching Godot export templates. Include exact steps tested or required for export, signing and device installation, and list which steps need the owner's hardware or credentials. Document the selected Godot version and renderer in the README. [Godot iOS export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) · [Godot renderer overview](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)

## 7. Build sequence

| Milestone | Playable result |
| --- | --- |
| **M1 · Device and controls** | Run a test street with overhead camera, touch and desktop input, and one capybara with third-person movement. Check native iPad export early if the environment permits. |
| **M2 · Build and inhabit** | Draw and furnish a house on grass, connect it to the sidewalk, assign a resident, then see them enter, eat, and sleep. Verify rerouting after an edit and save/load. |
| **M3 · Character and friendship** | Create and dress a resident, try both control modes and action queues, introduce them to another resident, and see the pair later choose to sit together. |
| **M4 · Town demand** | Build and staff the makeup shop, open it, and see residents visit and keep the blush. Verify recovery after breaking and repairing access. |
| **M5 · Handoff** | Exercise the end-to-end playthrough, run the load fixture, produce runnable project/build instructions, and record test evidence and unfinished work. |

## 8. Acceptance checklist

Use the actual game entry point for the reference playthrough. Automated checks are particularly useful for reachability, action cancellation, friendship and save round trips. Document manual checks for play feel, appearance, input and device performance. Mark each item **Pass**, **Fail**, or **Unverified** and include the command or reproduction steps and observed result.

| ID | Evidence required |
| --- | --- |
| A1 · Launch | Open the project and start a new town. Show the starting residents, the island and overhead camera. Run a desktop build if available and record target and path. |
| A2 · Build | From grass, draw walls, insert a door and window, place floor and path, apply finishes, and position bed, fridge and décor. Show a blocked-placement message and undo an edit. Load the home template onto grass in a separate run and change its layout. |
| A3 · Validate and route | The home checklist responds to disconnecting and reconnecting the path. Relocate the door or move an obstruction during an active route. The resident takes the new route or gets clear feedback and recovers when access returns. |
| A4 · Resident and care | Create a resident, set their name and appearance, and move them into the finished home. Queue a meal and sleep from overhead. Walk them to an object in third person, interact, then release control and observe autonomy resume. |
| A5 · Friends | Complete **Chat**, see the friendship on both cards, and see the two later share the bench through autonomous decisions. Observe this with no direct command to sit. |
| A6 · Demand and shop | See the town prompt, build and furnish the shop, assign a worker, and open it when ready. Observe at least two autonomous visits and identifiable blush outside. Break and restore the shop path and confirm visits resume. |
| A7 · Persistence | Restart the game and verify the town layout, assignments, appearance, friendship, shop, and blush. Confirm two copies of the same item can be placed without reducing catalogue availability. |
| A8 · iPad and load | Test wall drawing, pinch, selection, direct walking and interaction on the target iPad. Run the load fixture and record performance and any input problems. If blocked, record simulator or emulation evidence separately and name every remaining device check. |

A successful handoff requires a running prototype with the core loop demonstrated. A desktop build with iPad checks pending is a desktop-verified prototype. Report the iPad as verified only after running on the device.

## 9. Handoff the implementation agent should leave

- **Runnable Godot project** including source, scenes and original or licensed assets. Provide a desktop export if the toolchain permits. Record the build location and launch instructions. Keep machine-specific paths and credentials out of the project.
- **README.md** with engine version, editor and command-line launch steps, desktop and iPad controls, a short reference playthrough, save location and reset instructions, export steps, and asset credits where applicable.
- **VERIFICATION.md** with results for A1–A8, environment and device details, exact commands or manual steps used, known defects and workarounds. Distinguish checks run from checks still to run.
- **BACKLOG.md** with priority, dependency, and a testable finish condition per item. Include every spec item left unfinished and later features from the roadmap. Identify the first task the next agent should pick up. The final message should link to the project and these files and say how to launch the prototype.

## 10. Backlog seed and order

| Priority | Work waiting to be implemented | Finish condition |
| --- | --- | --- |
| P0 if pending | Native iPad build and device playtest | A8 is exercised on the target iPad and observed touch and performance defects are documented or fixed. |
| P1 | Building tools and catalogue depth | Room templates, furnishing variety, camera visibility and editing quality support a longer house-building session on touch. |
| P1 | Households, children and school | Children can belong to households, attend a reachable staffed school and use seats. A shortage produces a useful prompt. |
| P1 | Capacity and supermarket | Queues show a real shortage. Adding a register or second store measurably reduces waits. |
| P1 | Surgery and additional jobs | Player creates or assigns a doctor. Residents with a minor care need visit and visibly complete treatment. |
| P2 | Social and routine depth | Friends choose several shared activities. Home, work and relaxation are visible over a town day. |
| P2 | Clothes shop, café and hobby shops | Shops have distinct interactions. A capybara can try on clothes at the clothes shop. A café becomes an autonomous meeting spot. |
| P2 | Fishing and first-person exploration | Player can walk to a fishing spot and start a short activity. First person can tour player-built rooms with usable camera collision. |
| P3 | Player-built racing | Build a valid loop on a plot, drive it and complete a lap. |
| P3 | Paid venue and décor packs | One sample venue pack and one reusable décor pack demonstrate ownership and restore. Purchased items can be placed repeatedly. Test cross-device save and purchase behaviour against the distribution model chosen at that point. |
