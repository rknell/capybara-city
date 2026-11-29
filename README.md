# Capybara City

Willow Lane is the first playable neighborhood, built in Godot 4.7.2 stable with GDScript and the Mobile renderer. Walk around as Pip, Clover, or Bean. The 76 × 60 tile island starts with open grass for roads, homes, shops, and parks.

## Play

On Windows 10 or 11 (64-bit), install [CapybaraCity-Setup.exe](https://github.com/rknell/capybara-city/releases/latest/download/CapybaraCity-Setup.exe) once. Open **Capybara City** from the Start menu or desktop to play. The game downloads updates in the background. When an update is ready, choose **Restart now** to save your town and reopen the updated game, or **Keep playing** to install it the next time you open the game. You can play offline. Town saves are stored in `%APPDATA%\Godot\app_userdata\Capybara City` and are preserved during updates.

On Linux x86-64, run the local export from this directory.

```sh
./builds/CapybaraCity.x86_64
```

Choose **Resume** on the start screen to open the current town. Choose **New Town** to start with three adult capybaras, a furnished cottage shared by Pip and Clover, and a small public garden with a bench and lily fountain. Most of the island is open for building. If a save exists, choose **Keep current town** or confirm **Replace with New Town**.

For a separate test town on Linux, launch with an isolated data directory.

```sh
XDG_DATA_HOME="$(mktemp -d)" ./builds/CapybaraCity.x86_64
```

Resume can open existing `user://plots.cfg`, `user://home.cfg`, and `user://wardrobe.cfg` files directly. New Town writes those three files to a fresh directory under `user://towns/`. The versioned `user://active-town.cfg` selects the new town after all three files are ready. Previous save files remain available on disk for recovery.

To work on the project, import `project.godot` into Godot 4.7.2 and press **F5**. From a terminal, use the path to your Godot editor in place of `godot` if it is outside your PATH.

```sh
godot --path .
godot --path . --rendering-method gl_compatibility
```

The second command selects the Compatibility renderer for a desktop without working Vulkan support. Match the editor and export-template versions. [Godot download](https://godotengine.org/download/archive/4.7.2-stable/)

| Action | Desktop | Touch controls |
| --- | --- | --- |
| Pan in Town view | Left-drag on the town | Drag on the town |
| Rotate in Town view | Hold the middle mouse button and drag to orbit and tilt | Tap **↶** / **↷** |
| Zoom | Mouse wheel or **−** / **+** | Pinch or tap **−** / **+** |
| Select a resident | Click the capybara or open **Residents** in the top right | Tap the capybara or open **Residents** in the top right |
| Follow or take control | **Follow** or **Play as** on the card | Tap the same buttons |
| Locate an assignment | **Find home** or **Find business** on the card | Tap the same buttons |
| Move a resident | **Pick up**, then click a clear tile. **Esc** or **Cancel** to stop. | Tap **Pick up**, then tap a clear tile. |
| Walk | **WASD** or arrow keys | Touch and drag on the left half of the screen |
| Look around | Drag in the scene | Drag on the right half of the screen |
| Interact nearby | **E** or click the action | Tap the action |
| Return overhead | **Town** or **Esc** | Tap **Town** |

Place a **Bench** from **Build → Outdoors**, then select a capybara and choose **Play as**. Walk up to the front of the bench and use **Sit on bench**. Stand up to continue walking, or return overhead with **Town**. Select any resident and choose **Dress** to mix clothes, extras, and expressions. Choose **Coat** in the wardrobe to change their fur colour. **Turn around** previews the back of the outfit. Pip wears a doctor’s coat, Clover wears a police uniform, and Bean wears a pumpkin costume. Looks save in the town’s `wardrobe.cfg` and world layouts save in its `plots.cfg`.

Assigned workers and enrolled pupils can choose from three looks under **Dress → Workwear**. The town remembers each resident’s choice for that job or school role. Removing the assignment puts them back in their regular clothes.

## Build on Willow Lane

In **Build** and **Follow**, foreground walls lower to reveal the room. Rotate the camera to change which side is open. You can still pick the low wall strip to edit it. Wall collision stays at full height.


Choose **Build** in Town view to open the outdoor tools and the structure picker. Place roads, paths and landscaping straight away, or scroll the list and choose a building type to open its tools. Close the picker with **×** and reopen it with **Structure type**. The first piece or the start of the first stroke sets the structure's location. To place a ready-made building, choose **Use template** and tap the back-left floor tile on clear ground. Click or tap an existing structure in Town or from outdoor mode to open its editing tools and stats. Close the stats window to keep editing, or choose **Manage** to reopen it. Use **Pan** to move the camera while building. On desktop, middle-drag to rotate the camera. On touch, drag with two fingers or pinch to zoom.

While editing a structure, fixture controls and build edits are limited to that structure. Open **Structure type** and choose **Outdoor space** to return to the outdoor tools.

Choose **Road** under **Roads & paths**, then drag to draw a straight stretch. The first movement sets its direction. Use **Rotate** or right-click to switch between north–south and east–west. Begin a second stretch at the end of the first to make a curved bend. The carriageway is three tiles wide with dashed centre markings and sidewalks on both sides. Choose **Crosswalk** and tap a straight stretch in either direction to let capybaras cross there. Drag with **Path** selected to paint a rectangle. When editing a building, drag with a flooring finish to paint a rectangle, or with **Walls** selected to draw a wall. Drag diagonally with **Walls** selected to enclose a room. Select **Door** or **Window** and click an existing wall section to insert it.

Open **Build** to browse trees, garden beds and fountains. Find birdhouses, benches, hedges, ferns and the capybara statue under **Accessories**. Choose **Lighting** for garden lanterns and small lights. You can place these lights on paths and sidewalks and capybaras can still walk through. Right-click or use **Rotate piece** to turn a piece. Use **Move** to relocate it or **Demolish** to tap a single piece or drag a box around an area. **Undo** reverses the last edit.

Use **Move** to drag across a room wall. Drag an exterior wall to resize one room, or drag a shared wall to give space from one room to the other. The rooms stay enclosed, and doors and windows on the dragged wall move with it. Use **Undo** to reverse the resize in one step.

Use **Flood fill** to fill an enclosed floor or repaint adjoining wall sections with the same finish. The structure type filters Furniture and Appliances. The live checklist shows which building, equipment and staffing requirements are complete, missing, or unreachable. Drafts and edits save locally and reload on launch.

## Create a capybara

Build a move-in-ready home with a free bed before adding a capybara. Select the free bed in Town or Build and choose **Create capybara**. Type a name or choose **Random name** for an editable suggestion. The preview updates as you cycle through coats, clothes, extras, and adult or child. **Create** saves the resident with the bed you selected and opens the wardrobe. Choose **Done** to return to town.

## Build multiple stories

Use the **−** and **+** buttons next to **Story** in Build to switch levels. Each upper floor tile needs flooring directly underneath it. **Floor → Shared lift** connects separate units when you place matching lifts on the same tile on consecutive stories. In **Play as**, step onto a lift and choose **Lift up** or **Lift down**. Residents use lifts automatically when following a route.

Choose **Build → Apartment block** and place the template to create two furnished homes on consecutive stories with a shared lift. Connect the ground-floor door to the sidewalk. To add an office above the apartments, switch to the story above them, choose **Office → Use template**, align its footprint with the floor below, and add a shared lift above the existing lift. Use **Manage** to assign a resident to the office.

To give one household several stories, edit its **Home**, switch stories, and build enclosed rooms within that same structure. Place matching **Private lifts** on consecutive stories to connect the rooms. The household can use a bed, fridge, and bathtub on different levels.

## Move into a house

Enclose a room with walls and cover the interior with flooring to create a house anywhere on the island. Connect a door to a road or sidewalk with path tiles, then add a reachable bed, fridge and bathtub so residents can move in. The Home template includes all three. Rooms joined by an interior door share a household. Residents in older homes keep their beds, and adding a tub makes the home ready for new move-ins.

There are five styles each of bathtubs, floor lamps, decorative lights, couches, kitchen counters and fridges. Find couches and the television under **Furniture**, and counters, fridges and cooking appliances under **Appliances**. Every fridge style works with meals and refills.

Exterior windows brighten enclosed rooms evenly during the day. Under **Walls**, choose the original window or a circle, square, arch, picture or diamond window, then place it on an existing wall. Tap or click a lamp or decorative light to open its controls at the bottom of the screen and set its intensity, choose a colour, or switch the room’s lights on or off. In **Play as**, approach a fixture and press **E** or tap the room lights action.

Face a television toward a two-seat couch in an enclosed home and leave the two tiles in front of the couch clear. In **Play as**, approach the couch and choose **Invite a friend for movie night**. An available friend travels over, then the pair share popcorn while the film plays.

Place the stand mixer, toaster, home oven or air fryer on a kitchen bench. Each bench has one countertop slot, and neighboring benches join into a continuous worktop, even around corners. Approach the front of an appliance in **Play as** to cook and taste a snack. All four snacks restore half of the missing fullness, up to 85%. For a solo fridge meal in an equipped home, capybaras take turns using the available appliances to cook, then eat the finished dish. Cooking restores roughly half of the missing fullness and eating tops it up. The completed meal uses one fridge portion.

The **Stainless double sink** and **Stone kitchen sink** each take one countertop slot. Place the **Farmhouse sink** as a freestanding unit on a clear tile.

In **Play as**, walk up to a usable object and press **E** or tap the on-screen action. Residents carry fridge meals to an available table or, if none is reachable, sit on an available bed. A free bed can be used without assigning it. Beds reserved for other residents stay private. Press **E** again to wake up, cancel a meal, or stand up from a seat. Residents restore hygiene by bathing in a reachable tub in their own home, either on their own or with **Take a bath** in **Play as**. You can also sit at tables or by a pond, check your outfit in a mirror, water a plant, and work out at an exercise mat.

Leave the workshop, select a resident and choose **Assign bed** on their card. Pick a free, reachable bed from the list to assign it and center the camera on their home. They start a meal and sleep routine. **Eat** and **Sleep** on the card queue those actions. You can also click or tap a bed in Town view or the workshop to assign it to a resident. The bed panel lists residents who need a bed first and explains when a bed is unavailable. On an occupied bed, **Swap with** exchanges two reachable beds, and **Give to** transfers the bed to a resident without a reachable bed and clears the previous owner’s assignment. The resident card shows the assigned bed’s grid position. Moving a bed keeps its assignment. If you demolish it, Undo restores the same reservation, or you can place a replacement and select **Assign bed**. Assignments save in the town’s `home.cfg`.

## Needs and food stock

Open **Residents** with the two-capybara icon in the top right to see everyone’s happiness and any alerts. The warning icon beside **Residents** shows how many capybaras need attention. Select it to open the first affected resident’s card. Select any flagged roster row to see the issue and available actions. Low needs lead to meals, sleep, play, chats or a wash. Capybaras finish their current activity before starting the next queued task. Needs can reach zero without harm.

Click or tap a fridge to see its portions and choose **Refill fridge**. At home, this gives the task to a random member of the household. Click the assigned capybara’s portrait to follow them and see their current activity and ordered **To-do list**. Fridges start with four portions and hold up to six. At one portion or fewer, an eligible capybara automatically visits the nearest reachable grocer with stock. At a grocery shop they collect a trolley, pick up an available item, check out, and return the trolley before carrying the groceries back. One checkout replenishes the destination fridge to six portions. A sold-out shop can supply refills again as soon as it is restocked. Each meal uses one portion. Hungry capybaras visit an open food cart when they have no food available at home. An open grocery stand can also supply fridge refills.

Grocers can eat from the store fridge and handle refills from other grocery sources. Older untyped workplaces still use **Assign to shop** on the resident card. Stock follows each fridge when you move it and saves alongside household and shop assignments in the town’s `home.cfg`.

The game also saves each capybara’s needs, position and action queue. On reopening, they resume their errands from their saved position. A capybara who already checked out resumes the trolley return or carries the groceries back to the fridge without checking out again. An activity in progress can restart its short animation.

## Make friends

During free time, capybaras walk over to chat on their own. Their remarks and replies appear in speech bubbles. Watch for a green **Friendship ++** when they gain a heart and a red **Friendship −** when a mean remark costs them one.

Select a resident and choose **Say something…**, then pick a capybara who is free and choose **Nice**, **Funny**, **Mean**, or **Flirty**. In **Play as**, walk near an available capybara and use the same action. Replies appear after the chat. Friendly remarks add a heart, and a mean remark can take one away. Flirty is a shy compliment that uses the same friendship hearts.

Both resident cards show the shared hearts, which save in the town’s `home.cfg`. A pair qualifies for friend outings at 2½ out of 5. Chats award whole hearts, so the pair can start going out together when their cards show three hearts.

Friends look for places to eat together and reserve seats at the same table when they can. They also watch movies, eat at sushi trains, fish along the same shore, and share two-seat benches when both residents are free.

## Staff a roadside stand

Place a **Fast food cart** or **Grocery stand** from **Build → Outdoors**. Leave space in front for customers and behind for operators. Click an unstaffed cart in Town, then click an eligible capybara to assign them as an operator. Use **Visit as** to send a customer, or walk up in **Play as** and interact. The customer calls the operator over when they reach the cart.

The Town clock starts at 08:00. Most services close at 18:00. The restaurant, cinema and arcade stay open until midnight. Scheduled closures leave the town’s attention markers for staffing, equipment and access problems.

One daytime hour takes one real minute. The evening runs four times faster, so the six hours from 18:00 to midnight take about 90 real seconds. Residents can eat from a stocked fridge, bathe, do laundry, go out, visit friends, watch TV or use an iPad in bed. Tired residents go home and sleep until morning. At midnight, remaining guests head home and the clock advances to 08:00 in about eight real seconds.

Residents stagger their evening plans. Urgent needs take priority, and energetic friends sometimes choose the cinema or arcade. Last call depends on each visitor’s walk, the activity length, staff travel and the walk home. A tired resident can finish a meal or film already underway if there’s time before midnight. After waking, residents take a few moments to eat breakfast, wash or get dressed before resuming errands.

Outdoor and window light dim for the evening and switch to night lighting at midnight. Birds settle into their birdhouses before dark and take flight shortly before dawn. Residents turn on fixtures in a dark room and switch them off when the last awake resident leaves or goes to sleep. The room switch is still available for manual control.

## Run town facilities

Click a home in Town to see who lives there. For a business, click it in Town or choose **Manage** in Build. The panel shows staff portraits and whether the business is ready for visitors or serving customers. The staff picker opens automatically at unstaffed venues. Capybaras without a job or school enrollment are marked **Unassigned**. Click an eligible capybara to assign them. At a staffed venue, open **Manage staff** and select a worker to replace or remove, or choose **Add worker** to fill a free slot. Each capybara needs their own assigned, reachable bed before they can take a job, operate a stand, or enroll in school.

Workers head over when a customer reaches the service spot. At grocery stores, shoppers call the cashier when they reach the register. After serving the waiting customers, workers return to their usual activities. Venues that need staffing or repairs are marked unavailable.

New restaurant templates include a **Service counter** and a **Potted fern** by the entrance. Add any missing appliances to older restaurants from **Restaurant → Appliances**. The **Bus cart** is in **Restaurant → Furniture**. Find potted ferns and the hovering **Delivery drone** under **Outdoors**.

Café and restaurant templates include an empty food fridge. Add a reachable **Fridge** from **Appliances** to an existing venue. Staff shop at the grocery store when food runs low. To send someone sooner, click the fridge and choose **Refill fridge**. Each diner uses one portion, and the venue stops accepting diners when it runs out.

| Facility | Required equipment | Resident activity |
| --- | --- | --- |
| Grocery store | Grocery shelf, fridge, register, trolley return | Shop for food or refill a fridge. Select **Shop as** in the facility panel or interact with the register in **Play as**. |
| Clothes shop | Clothes rack, fitting mirror | Try on clothes to restore fun. |
| Makeup shop | Salon chair and nearby mirror | Get rosy cheeks and restore beauty and skin care. |
| Café | Coffee counter, café table, food fridge | Have a meal to restore fullness and friendship. |
| Restaurant | Range, service counter, food fridge, drinks fridge, dining table with adjacent chairs and a clear aisle | Dine to restore fullness and friendship. Assign a chef. Use **Add waiter** to have a second worker bring drinks to the table. |
| Cinema | Ticket counter, movie screen and cinema seats facing the screen | Assign an attendant to run the show. Friends look for nearby seats facing the same screen. |
| Sushi train | Range, a closed sushi belt, and chairs that face the belt | Assign a chef. Visitors sit beside the moving plates, and friends look for neighboring seats. |
| Bakery | Bakery oven, pastry display, takeaway counter | Assign a baker. Visitors pick up two pastries, then look for a bench or picnic table to share with a friend. |
| Library | Return desk, bookshelves, reading chairs, story rug | Assign a librarian. Friends can read side by side, and children choose story time. Interact with a bookshelf in **Play as** to borrow or return a book. |
| Community garden | Raised beds, seed shed, watering station | Friends plant, water, and harvest on successive visits. Residents carry home vegetables they can eat or grill later. |
| Farm | Vegetable bed | Assign a farmer to deliver carrots, tomatoes, lettuce, broccoli, pumpkins, and beetroot to a reachable grocery store. The bed regrows after each delivery. The farmer also shooes away visiting bunnies. |
| Arcade | Two-player cabinet, claw machine, prize counter | Friends share a cabinet and set a team high score. Try the claw machine in **Play as**, then redeem the token at the prize counter. |
| Picnic park | Barbecue, picnic table | Residents grill and then sit down together. Garden vegetables take the place of the park’s picnic supplies when a visitor brings them. |
| Pottery studio | Wheels, kiln, pottery worktable | Assign a pottery teacher. Friends can work on neighboring wheels, then display their pots on a **Pottery shelf** in their assigned home. |
| Hot springs | Warm pool, changing booth, towel rack | Residents recover energy by soaking. Leave a clear bank and neighboring water tiles so friends can enter and soak together. |
| Playground | Slide, enclosed slide, swings, flying fox, seesaw | Choose **Build → Playground → Use template** or place the equipment from **Outdoors**. Send a resident to play and relieve boredom, or choose a specific ride in **Play as**. |
| School | Teacher desk, student desk | Children attend class to restore fun and friendship. Enroll a child to give them a school uniform and assign their school. |
| Police station | Dispatch desk, evidence locker | Use **Report a case** or wait for the daily report after 08:30. The officer investigates a random lost item. When they return a parcel to its owner, the two gain a shared friendship heart. |
| Gym | Weights rack, exercise mat | Work out to restore fitness. |
| Doctor | Waiting chair, exam table | Wait for a check-up to restore health. Assign the doctor a reachable bed at home. Children play with the toys while they wait if the clinic has a toy basket. With a sticker dispenser in the clinic, patients earn a sticker after each completed check-up. |

Residents choose services autonomously when relevant needs are low. You can send a chosen resident from the facility panel, or use a nearby service in **Play as**. In **Play as**, use **E** at a trolley return to take or return a trolley. Use the shelf or register to open the shopping panel. After you select a product, the shopper picks it up, checks out, and returns the trolley. Each register tracks its stock, and purchases are saved per resident. **Restock shelves and fridge** replenishes products.

## Open your first mall and claim the 2026 Christmas Pack

Choose **Build → Mall → Use template**, or enclose and floor your own hall. Add a reachable clothes rack and fitting mirror, then connect the entrance to a road or sidewalk with path tiles. The mall opens automatically and needs no staff.

Choose **Find the Christmas parcel**, then tap the parcel by the entrance to claim the free pack. **Build → Christmas** offers the Capybara Christmas tree, wrapped presents, wreath, and fairy lights. Use **Rotate** to switch which face of a wall gets the wreath or lights. Find the Christmas jumper in **Dress → Clothes** and the Santa hat in **Dress → Extras**. The pack stays unlocked for that town. You can place unlimited decorations in November and December, based on the device’s local calendar. From January through October the decorations are stored away. They return in November wherever the space is still clear. The jumper and hat are available year-round.

In **Play as**, walk up to a tree and choose **Pose by the tree**. Friends may also visit a tree together when they have free time.

## Build outdoor venues

Community gardens, picnic parks, and hot springs are staff-free outdoor sites. Use a template or place the first piece at the back-left tile of a clear **6 × 5** area, then build within the outline. In **Hot springs → Outdoors**, tap or drag **Warm pool** to shape the bath.

## Paint a fishing pond

Choose **Water** in the outdoor Build catalogue. Tap to place one tile or drag to paint a rectangle. Leave an accessible bank beside the water. In **Play as**, walk to the shore and choose **Fish from the shore**. Fishing is free and needs no staff. Friends can choose to fish on their own where there are two nearby fishing spots.

## Lay out a sushi train

Choose **Build → Sushi train**. **Use template** gives you a working belt layout you can rearrange. To lay your own, pick **Sushi belt straight** and **Sushi belt corner** under **Appliances**. Rotate the pieces until their ends meet in a closed loop. Place chairs facing the belt from adjacent tiles and leave walking space beside or behind each chair. Connect the room to the town and assign a chef in **Manage**.

You can also place a **Sushi delivery robot** under **Appliances**. Leave a clear aisle from its dock to the seats so it can bring sushi to diners and return to recharge.

## Open a makeup shop

Choose **Build → Makeup shop**. Place the template or build a floored room with a door and a path to the sidewalk. Put a **Mirror** next to the **Salon chair** and leave room on two sides of the chair for the customer and artist.

Open **Manage** and click an eligible adult to assign them as the makeup artist. Interested capybaras visit on their own and call the artist over when it’s their turn at the chair. They return when either **Beauty** or **Skin care** gets low, and each visit restores both needs. Use **Get makeup and skin care as** in the facility panel to send a chosen capybara. Customers wear their blush around town, in **Dress**, and after reopening the game. The town request counts down as first-time customers are served. If access breaks, repairing it resumes service automatically.

Choose **Paint Makeup** in the staffed shop, select a capybara, and press **Call Capybara**. Once they sit down, drag on their face with the powder, lipstick, or liner tool. Use **Eraser** on a specific area or **Delete All** to clear the face. **Save Makeup** keeps the result on that capybara, and **Cancel** discards the edits from this session.

## Project layout

- `scenes/start.tscn` is the game entry point. It opens `scenes/town.tscn` after a start-screen choice. The street and HUD assemble at runtime.
- `scripts/neighborhood.gd` holds the island terrain and lighting.
- `assets/characters/doll_body.glb` contains the original upright body. The torso, arms and legs are independent pieces. Its Blender source is `art/capybara/sculpt_doll_body.py`.
- `assets/characters/capybara-head.glb` contains the original resident head and ears. Its Blender source is `art/capybara/sculpt_doll_head.py`.
- `scripts/resident.gd` poses the head and limbs. `scripts/face_art.gd` fits expressions to the sculpt, and `scripts/wardrobe_art.gd` fits the clothes and extras. `scripts/town.gd` connects controls, camera modes, and nearby interactions.
- `tests/start.gd` exercises New Town and Resume. `tests/smoke.gd` exercises the town with synthetic input.
- [Design brief](DESIGN.md), [verification](VERIFICATION.md), and [milestone backlog](BACKLOG.md) capture the scope and next work.

## Character base

The resident model pairs the original capybara head and expressions with the smooth-pawed upright doll body. The same model is used in the editor and desktop exports. Shirts and coats fit the torso, sleeves follow the arms, and trouser legs follow the hips. The orange is a removable extra. To inspect the bare silhouette in game, select a resident, open **Dress**, choose **None** in both columns, and use **Turn around**.

To rebuild the original resident head, run the following from the repository root with Blender on your PATH.

```sh
blender -b -P art/capybara/sculpt_doll_head.py
```

For clothing authoring, `godot --headless --path . --script art/capybara/export_doll.gd` writes a neutral, fully assembled `builds/stl-fit/capybara-doll.glb`. Import it into Blender to fit a garment around the body. The named shoulder, hip and head pivots match the in-game rig.

## Export

For a standalone Windows build, install the matching Godot export templates and run the Windows preset. Keep the resulting executable and PCK file together.

```sh
godot --headless --path . --export-release "Windows Desktop" builds/CapybaraCityGame.exe
```

To publish an official Windows update, push a higher version tag from the commit you want to ship. The [release workflow](.github/workflows/windows-release.yml) builds and tests the installer on Windows and publishes it and its update package to GitHub Releases.

```sh
git tag v0.1.3
git push origin v0.1.3
```

For Linux, install the matching release export templates in **Editor → Manage Export Templates**, then run the checked-in Linux preset.

```sh
godot --headless --path . --export-release Linux builds/CapybaraCity.x86_64
```

The binary has the game data embedded. The build directory is for local output.

For iPad, open this project on a Mac with Xcode and matching Godot export templates. In **Project → Export**, add an **iOS** preset and set the Apple Team ID and a unique bundle identifier. Export a debug Xcode project into an empty folder using a filename without spaces. Open the generated `.xcodeproj`, choose your development team under **Signing & Capabilities**, connect the iPad, select it as the run destination, then build and run. Accept device trust or enable Developer Mode if Xcode prompts. Keep the Mobile renderer for the target iPad. Use Compatibility if testing in the iOS simulator. [Godot iOS export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)

## License

You may play, build, modify, and share the game for noncommercial purposes under the [Capybara City Noncommercial License](LICENSE). Commercial rights are reserved to Ryan Knell. [Godot and Velopack notices](launcher/notices) and the .NET runtime notices accompany the official Windows release.
