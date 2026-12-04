# Capybara City

Willow Lane is the first playable neighborhood, built in Godot 4.7.2 stable with GDScript and the Mobile renderer. Walk around as Pip, Clover, or Bean. The 76 × 60 tile island starts with open grass for roads, homes, shops, and parks.

## Play

Capybara City is in private alpha. See the story, screenshots, and trailers on the [Capybara City website](https://capybaracity.com/). The [design brief](DESIGN.md#the-story-behind-capybara-city) keeps the creator story and launch pitch.

On Windows 10 or 11 (64-bit), install [CapybaraCity-Setup.exe](https://github.com/rknell/capybara-city/releases/latest/download/CapybaraCity-Setup.exe) once. Open **Capybara City** from the Start menu or desktop to play. The game downloads updates in the background. When an update is ready, choose **Restart now** to save your town and reopen the updated game, or **Keep playing** to install it the next time you open the game. You can play offline. Town saves are stored in `%APPDATA%\Godot\app_userdata\Capybara City` and are preserved during updates.

On Linux x86-64, download [CapybaraCity-x86_64.AppImage](https://github.com/rknell/capybara-city/releases/latest/download/CapybaraCity-x86_64.AppImage), make it executable, and open it. AppImageUpdate can fetch newer builds from GitHub Releases. If your system reports a FUSE error, run the AppImage with `--appimage-extract-and-run`.

To run a local Linux export from this directory, use the following command.

```sh
./builds/CapybaraCity.x86_64
```

Blossom Crossing runs in the background of the title screen. Select a camera for the town square, café, playground, clinic, clothes shop, cinema, or grocery store. Close-ups track capybaras with active orders and return to a wider view when the action ends. **Settings** controls fullscreen and whether the tour changes cameras automatically.

The score crossfades between morning, daytime, evening, and overnight music as the city clock advances. Set **Master**, **Music**, and **Town ambience** under **Audio** in Settings or in the in-game **Menu**. Town ambience controls the birds, rain, and nearby water.

Choose **Start a New City** to name your city and begin with three adult capybaras, a furnished cottage shared by Pip and Clover, and a small public garden. **Load City** opens a previously played city. The game saves during play and when you close the window. Choose **Resume** on your next visit to go straight back to the last city you played.

Open **Menu** while playing to **Quick save**, **Save and return to title**, or **Save and exit to desktop**. In Town view, press **Esc** to open the menu once the current tool or panel is closed. Press **F5** to quick save. If a write fails, the game warns you and keeps the previous checkpoint. On reopening, the game recovers the newest intact checkpoint. Each checkpoint contains the layout, wardrobe, and simulation together.

For a separate test town on Linux, launch with an isolated data directory.

```sh
XDG_DATA_HOME="$(mktemp -d)" ./builds/CapybaraCity.x86_64
```

The original save files at `user://plots.cfg`, `user://home.cfg`, and `user://wardrobe.cfg` are available in Load City as Willow Lane. Each new city gets its own folder under `user://towns/` with a `city.cfg` for its name. The versioned `user://active-town.cfg` remembers the last played city.

To work on the project, import `project.godot` into Godot 4.7.2 and press **F5**. From a terminal, use the path to your Godot editor in place of `godot` if it is outside your PATH.

```sh
godot --path .
godot --path . --rendering-method gl_compatibility
```

The second command selects the Compatibility renderer for a desktop without working Vulkan support. Match the editor and export-template versions. [Godot download](https://godotengine.org/download/archive/4.7.2-stable/)

| Action | Desktop | Touch controls |
| --- | --- | --- |
| Pan in Town view | Left-drag or right-drag on the town | Drag on the town |
| Pan while building or reshaping | Hold **Shift** and left-drag with any tool, or select **Pan** and drag | Drag with two fingers, or select **Pan** and drag with one finger |
| Rotate in Town view | Hold the middle mouse button and drag to orbit and tilt | Open **Camera** to rotate, tilt, or reset the angle |
| Zoom | Mouse wheel, Mac trackpad pinch or two-finger scroll, or **Camera → Zoom in / Zoom out** | Pinch or use **Camera → Zoom in / Zoom out** |
| Select a resident | Click the capybara or open **Residents** in the top right | Tap the capybara or open **Residents** in the top right |
| Follow or take control | **Follow** or **Play as** on the card | Tap the same buttons |
| Locate an assignment | **Find home** or **Find business** on the card | Tap the same buttons |
| Move a resident | **Pick up**, then click a clear tile. **Esc** or **Cancel** to stop. | Tap **Pick up**, then tap a clear tile. |
| Walk | **WASD** or arrow keys | Touch and drag on the left half of the screen |
| Look around | Drag in the scene | Drag on the right half of the screen |
| Interact nearby | **E** or click the action | Tap the action |
| Return overhead | **Town** or **Esc** | Tap **Town** |

Place as many **E-scooters** as you like from **Build → Street → Transport**. Choose the mint original, coral basket scooter, lavender cruiser, or gold sport scooter. In solo play, capybaras pick up scooters on their route or take a one-tile detour to an adjacent scooter when more than five squares of their journey remain, then park them at their destination or outside the entrance. You can also choose **Ride e-scooter** and **Park e-scooter** in **Play as**. Residents can walk straight through parked scooters.

Place a **Scooter ramp** from the same **Transport** menu. Place two matching ramps next to each other and they automatically join into one 2 × 1 ramp for a higher, slightly longer hop. Ride up from the low end and leave space beyond the raised edge for landing.

Place a **Bench** from **Build → Facilities**, then select a capybara and choose **Play as**. Walk up to the front of the bench and use **Sit on bench**. Stand up to continue walking, or return overhead with **Town**. Select any resident and choose **Dress** to open the same appearance editor used during creation. Browse clothes, extras, and expressions, pick a preset or recent colour or mix your own under **Fur**, and adjust proportions under **Body**. Drag the capybara preview to see the outfit from different angles. Choose **Save changes** to apply the look or **Cancel** to discard it. Pip wears a doctor’s coat, Clover wears a police uniform, and Bean wears a pumpkin costume. Looks save in the town’s `wardrobe.cfg` and world layouts save in its `plots.cfg`.

Assigned workers and enrolled pupils can choose from three looks under **Dress → Workwear**. Choose **None** to keep that capybara in casual clothes across jobs. Selecting a uniform turns workwear back on. The town remembers each resident’s choice for that job or school role. Residents change into their casual outfits at closing and put their workwear back on when their workplace reopens.

## Play together

The standalone desktop playtest connects two computers on the same local network. If the code alone cannot find the room, the joining player can also enter the address shown under the owner’s code.

Open your city, then choose **Menu → Play together → Invite a friend**. Your friend chooses **Play together** on the title screen and enters the eight-character code. Choose **Let friend join** when their request arrives. Both players can use the full town and Movie Studio, control different residents, edit the same set, and save their work. **Ready**, **Action**, and **Cut** send cues to the other player. Either player can leave from the same panel.

The Full Game unlock allows independent city play and hosting. The free download includes a starter movie set, access to an invited owner's game, and playback and export of saved collaborations. After upgrading, a former guest can load their shared city and invite someone else. The private desktop alpha includes the full solo game. Local two-client testing and the Steam and iPad store-build setup are in the [multiplayer guide](server/README.md).

## Direct a movie

Choose **Camera → Movie Studio** in town, or open the standalone Movie Studio starter from the title screen. **The invitation** opens with three storyboard cards and two actors. Press **Play**, pick the second card, then open **Lines** and tap the existing line to rewrite the reply. **Movies → New blank movie** starts a production using the current town, cast and wardrobe. A movie keeps its own copy of that set. In solo play the town pauses while you direct. In a shared session your friend can keep playing in town.

- **Storyboard.** Select **+ Shot** to carry the last camera and actor positions into a new shot. The **Shot** tab changes the title, scene, running time, framing format, time of day, floor and roofs. It also duplicates, reorders or removes shots. **Movies → Duplicate for next episode** keeps the set, cast and edit in a separately saved movie.
- **Direct actors.** In **Cast**, choose a capybara, set a pose, expression and held prop, and pick a scene partner to look at. **Move to mark** places an actor where you tap. **Walk to mark** uses the selected duration and the set’s walking routes. Put two actors within reach, give one a prop, and use **Hand over** to transfer it on the current frame.
- **Perform a take.** Press **Record actor take** to play one role against the others. Use WASD or the arrow keys to move. On touch, drag on the left side of the picture to move or the right side to turn. Choose a pose during the take. Press **Stop take**, then replay, keep, retry or discard it. The actor and camera tabs keep previous takes available. An interrupted performance can be recovered as a separate movie when you reopen the production.
- **Frame and cut.** The **Camera** tab offers wide, two-shot, close-up, over-the-shoulder, follow and director POV views. In **Free camera**, drag to aim, move and adjust the lens, then set a key. **Record moving camera** captures a continuous camera pass. Choose **Cut to** before choosing a framing to switch angles on the playhead. An actor’s walk, speech bubble or voice recording can continue across that cut in the same storyboard card.
- **Edit timing.** Press **Tracks** to show the camera, selected actor, lines and sound. Tap a cue to select it or drag it to a new frame. The inspector also accepts frame numbers. **‹** and **›** step one frame. Space plays or pauses, and Ctrl/Cmd+Z undoes an edit. A time such as `0:02.15` means two seconds and fifteen frames at 30 fps.
- **Dialogue and sound.** **Lines** adds timed subtitles, speaker bubbles or narration. **Sound** adds the town score, ambience, WAV, MP3 or Ogg clips, or an opt-in microphone recording while the scene plays. Each sound has start, end, source offset, volume and loop controls. Shared sessions respect the device’s communication restrictions.
- **Save and export.** Edits autosave in the city’s movie library. **Export → Save editable instructions** writes a portable `.capymovie` containing the set, outfits, performances, captions and imported audio. Open it through **Movies → Import instructions**. Choose **16:9** for widescreen or **9:16** for a vertical video, then **Export → Save 1080p video** or **Save 720p video** to render an MP4 with sound and captions. Desktop exports open in your Videos/Movies folder under **Capybara City** by default. Choose **Show in folder** after export to find the file. On iPad, choose a destination in Files and tap **Share video…** to send the finished MP4. The movie frame excludes the editing controls. Keep the instruction file to change the framing or record another take after export.

## Build on Willow Lane

Choose a room or area across the top of Build and an item type down the left. **All rooms** or **All areas** clears the area filter, and **All items** shows every item type for the current area. Scroll the cards with the wheel, scrollbar, or a swipe, then choose the piece or finish you want to place. **Required** opens the building checklist items from any room. Use **Clear tool** on iPad or press **Escape** on desktop to clear your selection and stay in Build.

To label a building, select it in **Build**, close its management panel, and choose **Signs**. Choose **Freestanding** and tap a clear tile beside the entrance path, or choose **Placards** to mount the same designs on a solid wall. Use **Rotate** to turn a freestanding sign or switch the side of the wall a placard faces. Fishing pond signs are under **Outdoor space → Signs**.

Click or tap a placed sign in Town view to edit its lettering. Choose **Save** to keep the new text, or **Use default** and then **Save** to restore the original wording.

Click or tap a wall poster in Town view to see the artwork up close. The makeup poster collection is available under **Walls** in the makeup shop.

For your own artwork, choose **Custom wall poster** or **Custom ground sign** in **Build → Signs**. Place a poster on a solid wall or a sign on a clear ground tile, then click or tap it with **Signs** open to edit it. You can also edit a ground sign from Town view. Use **Pencil**, **Fill**, or **Spray Paint** to colour the surface. Choose **Text** to add lettering in four fonts, resize or rotate it, and drag it into place. The **Stickers** tool has 20 capybara designs you can stamp and paint over. **Save** keeps your design when you reopen the town. **Duplicate** saves the design and lets you place independent copies until you choose **Done** or switch tools.

In **Build** and **Follow**, foreground walls lower to reveal the room. Rotate the camera to change which side is open. You can still pick the low wall strip to edit it. Wall collision stays at full height.


Choose **Build** in Town view to open the outdoor tools and the structure picker. Place roads, paths and landscaping straight away, or scroll the list and choose a building type to open its tools. Close the picker with **×** and reopen it with **Structure type**.

Choose a building type, then tap once for a starter rectangle sized for that type or drag between opposite corners. Use **Add space** to attach a wing and **Trim space** to cut a corner. While drawing a shape on desktop, right-click to trim one tile or right-drag to trim a rectangle. Sports venues must keep a full playing rectangle of the size shown in the guide, and a recycling centre needs a 4 × 3 rectangle. The coloured outline shows where the walls will go. **Undo shape** takes back the last stroke. **Save shape** builds the outside walls and fills every tile. Tap a highlighted wall to place the front door, then tap a sidewalk to lay a path to it. If there’s no road yet, tap open ground to lay a shorter path or choose **Path later**. The **Required** tab opens so you can place the essentials for that building.

Click or tap an existing structure in Town or in Outdoor space with no item selected to open its editing tools and stats. Select the active outdoor item again to clear it, or choose **Done** to return to Town. Close the stats window to keep editing, or choose **Manage** to reopen it. On desktop, Shift + left-drag pans with any build tool. Right-drag also pans while decorating, and middle-drag rotates the camera. The **Pan** button in the Build toolbar lets you drag the view with the left mouse button or one finger. Select **Pan** again to resume drawing or placing pieces. On iPad, you can also drag with two fingers to pan or pinch to zoom. **Pan**, **Move**, and **Demolish** keep the current category open.

While editing an indoor structure, use **Path** in **Floor** to connect its door to the sidewalk. Outdoor sites use **Ground** for paths, pavers, dirt, concrete, gravel, brick paving, boardwalk, and bark. Each finish works as a path, and you can mix finishes along the same route. Use **Fences** to add optional fences and gates, **Facilities** for venue equipment, benches, and drinking fountains, and **Outdoors** for landscaping. Choose **Outdoor space** to access the town-wide tools.

Choose **Road** under **Street → Roads**, then drag to draw a straight stretch. The first movement sets its direction. Use **Rotate** or right-click to switch between north–south and east–west. Begin a second stretch at the end of the first to make a curved bend. The carriageway is three tiles wide with dashed centre markings and sidewalks on both sides. Choose **Crosswalk** and tap a straight stretch in either direction to let capybaras cross there. Drag with **Path** selected to paint a rectangle. Inside a building, drag with a flooring finish to paint a rectangle. Use **Walls** to add partitions and **Door** to connect the rooms. Choose another finish under **Floor** to change it later. Select **Door** or **Window** and click an existing wall section to insert it.

To change the look of a road border, open **Ground**, turn on the **Flood fill** paintbrush, choose a finish, then tap the edge beside the asphalt. The brush follows the connected border around bends and across changes in the existing finish.

Open **Build** to browse trees, garden beds and fountains. Find birdhouses, hedges, ferns and the capybara statue under **Outdoors → Accessories**. Choose **Lighting** for garden lanterns and small lights. You can place these lights on paths and sidewalks and capybaras can still walk through. Select a piece and choose **Rotate** to turn it in place, or right-click on desktop. On iPad, drag a selected piece to preview its new location. Use **Rotate** to turn the preview, **Place** to commit it, or **Cancel** to put it back. Use **Demolish** to tap a single piece or drag a box around an area. An area demolition on iPad shows the count and asks for confirmation. **Undo** reverses the last edit.

If a wall breaks, the indoor venue stays selectable in **Build** and marks the gap in orange. Choose **Repair boundary** and tap a highlighted gap to restore the original section. For a remodel, select the venue in **Build** and choose **Relink area** alongside **Redraw shape**, tap the rebuilt area, then confirm the highlighted outline. The venue keeps its staff and settings.

Open a building and choose **Redraw shape** to change its outline. Your current building stays in place while you try changes. If any items are in the way, the guide shows how many will be removed. Choose **Cancel** to keep the original building, or confirm the redraw to save it and remove those items in one undoable edit. **Demolish** removes furniture and interior partitions while keeping the outside walls and floor intact.

Under **Walls → Paint**, choose **Black wall** or open **Custom paint…** and select a solid colour. Click or tap a wall face to paint that section. Use **Flood fill** to fill an enclosed floor or paint a wall finish. Choose an inside wall face to paint that room, or choose an outside face to paint the connected exterior. The two faces can have different finishes. Fill leaves doors and windows in place, and wall drags skip existing doors. The **Required** tab groups the fixtures for the selected building. The **Required** checklist shows which building, equipment and staffing requirements are complete, missing, or unreachable. Confirmed building edits save locally and reload on launch.

Use **Eyedropper** from any Build category to sample a wall face, floor tile, piece of furniture, or decoration. Click or tap where you want to apply the finish or place another copy. To reuse a sample in another building, open that building for editing. Build keeps the sample ready until you pick a different item.

## Create a capybara

Build a move-in-ready home with a free bed before adding a capybara. Select the free bed in Town or Build and choose **Create capybara**. Type a name or choose **Random name** for an editable suggestion. Browse the **Clothes**, **Extras**, and **Expression** cards, mix a custom colour under **Fur**, and choose an age and adjust height and width under **Body**. The preview updates as you make changes. **Create** saves the resident with the bed you selected and returns to town.

## Existing multi-story towns

New construction is single-story for now. Towns with existing upper floors can still use their lifts and the **Stories** controls in Town view.

<details>
<summary>Parked multi-story build controls for development and testing</summary>

Enable `multi_story_building_enabled` in the plot editor before the town loads to use these tools.

Use the **−** and **+** buttons next to **Story** in Build to switch levels. **+** opens a new story above a completed shape. Draw within the outline of the story below, then choose **Continue** to build its floor and walls. **Appliances → Lifts → Shared lift** connects separate units when you place matching lifts on the same tile on consecutive stories. In **Play as**, step onto a lift and choose **Lift up** or **Lift down**. Residents use lifts automatically when following a route.

In Town view, use the story controls above the Build toolbar to look inside a building. Select **All** to restore the full town. **Follow** and **Play as** show the resident’s current story automatically.

To build a mixed-use block, choose **Build → Doctor** and draw the surgery on the ground floor. Use **+** to switch upstairs, choose **Home** from **Structure type**, and draw the upstairs home. Place matching **Shared lifts** and connect the downstairs door to the sidewalk. Use **Structure type → Assign to room** to change the type of an existing room.

For a separate entrance to the upstairs home, wall off a small ground-floor lobby under part of the home. Choose **Structure type → Assign to room → Shared lobby** and tap inside it. Give the lobby its own outside door and path to the sidewalk, then place matching **Shared lifts** in the lobby and directly above it in the home.

To give one household several stories, edit its **Home**, switch stories, and build enclosed rooms within that same structure. Use **Appliances → Lifts → Private lift** to place matching lifts on consecutive stories. The household can use a bed, fridge, and bathtub on different levels.

</details>

## Move into a house

Choose **Build → Home** and confirm a shape to create a house. Connect a door to a road or sidewalk with path tiles, then add a reachable bed, fridge and bathtub so residents can move in. Rooms joined by an interior door share a household. Residents in older homes keep their beds, and adding a tub makes the home ready for new move-ins.

Find the Oak spindle bed, Rose upholstered bed, Lavender quilt bed, Four-poster bed, Princess bed, Racecar bed, Bunk bed, Cloud bed, Treehouse bed and Boat bed under **Furniture → Beds & wardrobes**. Select a style and tap an existing bed to change its look and keep the primary assignment. A bunk bed sleeps two capybaras, one per bunk. Tap it and select the lower or upper bunk to manage that assignment.

Click or tap a placed bed in Town or Build and choose **Change bedding**. Pick a plain sheet set or an illustrated bedspread. Each bed saves its own choice, and **Frame default** restores its original bedding.

There are five styles each of bathtubs, floor lamps, decorative lights, couches, kitchen counters and fridges. Find couches under **Furniture** and countertops under **Furniture → Kitchen counters**. Fridges, televisions and cooking appliances are under **Appliances**. Every fridge style works with meals and refills.

Exterior windows brighten enclosed rooms evenly during the day. Under **Walls**, choose the original window or a circle, square, arch, picture or diamond window, then place it on an existing wall. Under **Appliances → Lighting**, choose a flush mount, pendant light or track lights and place it above any floor tile in an enclosed room, including tiles with furniture. Tap or click a light to set its intensity, choose a colour, or switch the room’s lights on or off. In **Play as**, approach a fixture and press **E** or tap the room lights action.

Face a television toward a two-seat couch in an enclosed home and leave the two tiles in front of the couch clear. In **Play as**, approach the couch and choose **Invite a friend for movie night**. An available friend travels over, then the pair share popcorn while the film plays.

Place the stand mixer, toaster, home oven or air fryer on a kitchen bench. Each bench has one countertop slot, and neighboring benches join into a continuous worktop, even around corners. Approach the front of an appliance in **Play as** to cook and taste a snack. All four snacks restore half of the missing fullness, up to 85%. For a solo fridge meal in an equipped home, capybaras take turns using the available appliances to cook, then eat the finished dish. Cooking restores roughly half of the missing fullness and eating tops it up. The completed meal uses one fridge portion.

The **Stainless double sink** and **Stone kitchen sink** each take one countertop slot. Place the **Farmhouse sink** as a freestanding unit on a clear tile.

In **Play as**, walk up to a usable object and press **E** or tap the on-screen action. Residents carry fridge meals to an available table or, if none is reachable, sit on an available bed. A free bed can be used without assigning it. Beds reserved for other residents stay private. Press **E** again to wake up, cancel a meal, or stand up from a seat. Residents restore hygiene by bathing in a reachable tub in their own home, either on their own or with **Take a bath** in **Play as**. You can also sit at tables or by a pond, drink from the front of an outdoor fountain, check your outfit in a mirror, water a potted fern, and work out at an exercise mat.

Leave the workshop, select a resident and choose **Assign bed** on their card. Pick a free, reachable bed from the list to assign it and center the camera on their home. They start a meal and sleep routine. **Eat** and **Sleep** on the card queue those actions. You can also click or tap a bed in Town view or the workshop to assign it to a resident. The bed panel shows faces and lists residents who need a bed first. It also explains when a bed is unavailable. On an occupied bed, **Swap with** exchanges two reachable beds, and **Give to** transfers the bed to a resident without a reachable bed and clears the previous owner’s assignment. Confirm a move, swap or transfer after reviewing who is affected. The resident card shows the assigned bed’s grid position. Moving a bed keeps its assignment. If you demolish it, Undo restores the same reservation, or you can place a replacement and select **Assign bed**. Assignments save in the town’s `home.cfg`.

## Needs and food stock

In Town, choose **Select a capybara** in the mayor prompt, then pick a resident from the list. The mayor names a capybara and the need a project would address. The mayor puts building and supply problems first, then household needs. If the town needs another building of the same type, the mayor also shows the area it would serve. Use **What else?** to see other projects. The mayor can suggest household upgrades such as a rubbish bin, laundry equipment, skincare storage, or a setup for movie night. A town with its immediate needs met still gets a project or activity. Select a hint with a location to jump to the affected property. For a pending project, the report explains what is holding up its first use.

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

Place a **Fast food cart**, **Boba cart**, or **Grocery stand** from **Outdoor space → Street**. Place them on open street-side ground outside venues. Leave space in front for customers and behind for operators. Click an unstaffed cart in Town, then click an eligible capybara to assign them as an operator. Use **Visit as** to send a customer, or walk up in **Play as** and interact. The customer calls the operator over when they reach the cart.

The Town clock starts at 09:00. Most services run from 09:00 to 17:00. The café runs from 07:00 to 15:00 and the restaurant from 11:00 to 20:30. The cinema and arcade stay open until midnight. Scheduled closures leave the town’s attention markers for staffing, equipment and access problems.

One daytime hour takes one real minute. The evening runs four times faster, so the six hours from 18:00 to midnight take about 90 real seconds. Residents can eat from a stocked fridge, bathe, do laundry, go out, visit friends, watch TV or use an iPad in bed. Tired residents go home and sleep until morning. At midnight, remaining guests head home and the clock advances to morning in about eight real seconds. Towns with a café wake at 07:00. Other towns wake at 08:00.

Residents stagger their evening plans. Urgent needs take priority, and energetic friends sometimes choose the cinema or arcade. Last call depends on each visitor’s walk, the activity length, staff travel and the walk home. A tired resident can finish a meal or film already underway if there’s time before midnight. After waking, residents take a few moments to eat breakfast, wash or get dressed before resuming errands.

Outdoor and window light dim for the evening and switch to night lighting at midnight. Birds settle into their birdhouses before dark and take flight shortly before dawn. Residents turn on fixtures in a dark room and switch them off when the last awake resident leaves or goes to sleep. The room switch is still available for manual control.

## Run town facilities

Click a home in Town to see who lives there. For a business, click it in Town or choose **Manage** in Build. The panel shows staff portraits and whether the business is ready for visitors or serving customers. The staff picker opens automatically at unstaffed venues. The scrollable portrait roster puts eligible unassigned residents first, lists reassignments below them, and explains who needs a bed. Confirm to replace, transfer or remove a worker. At a staffed venue, open **Manage staff** to pick a worker or choose **Add worker** to fill a free slot. Schools have separate teacher staffing and **Enroll pupil** controls. Each capybara needs their own assigned, reachable bed before they can take a job, operate a stand, or enroll in school.

Grocery stores and makeup shops get one staff slot per usable register or salon chair. Leave clear space for the worker and customer at each fixture. Assign workers in **Manage staff** and they’ll come in as customers arrive. Grocery shoppers pick the shortest checkout line, and salon customers take an open staffed chair.

Workers head over when a customer reaches the service spot. At grocery stores, shoppers call the cashier when they reach the register. After serving the waiting customers, workers return to their usual activities. Venues that need staffing or repairs are marked unavailable.

When oranges run low, a grocer walks to a reachable orange tree, stacks five oranges on their head, and carries them back to the produce display. New towns start with a tree in the public garden. Plant more from **Outdoor space → Outdoors → Trees**.

Add restaurant appliances, including the **Service counter**, from **Restaurant → Appliances**. The **Bus cart** is in **Restaurant → Furniture**. Find potted ferns under **Outdoors** and the hovering **Delivery drone** under **Street**.

Cafés without a food fridge serve coffee. Cafés with a food fridge and restaurants use one stocked portion per diner. Staff shop at the grocery store when food runs low. To send someone sooner, click the fridge and choose **Refill fridge**. Add a cake display from **Appliances** to serve cake at a stocked café. The **Square café table (2×2)** has room for four chairs. Leave a clear aisle to each chair.

For a hand-drawn menu or street ad, open **Build → Signs → Chalkboards**. Mount the **Café chalkboard** on a solid wall, or place the **Chalk A-frame** on a clear sidewalk or outdoor tile. Click or tap either board to draw with coloured chalk or add lettering. Choose **Save** to display your artwork. Both sides of the A-frame show the same design.

| Facility | Required equipment | Resident activity |
| --- | --- | --- |
| Grocery store | Grocery shelf, fridge, register, trolley return | Shop for food or refill a fridge. Select **Shop as** in the facility panel or interact with the register in **Play as**. |
| Clothes shop | Clothes rack, fitting mirror | Try on clothes to restore fun. |
| Makeup shop | Salon chair and nearby mirror | Get rosy cheeks and restore beauty and skin care. |
| Skincare shop | Facial, pimple popping, face mask, cream eye patch and serum stations | Draw a shop from **Build → Skincare shop**, place the required stations, assign a resident as the attendant in **Manage**, then choose **Get a skincare treatment**. The assigned capybara treats one visitor at a time while others can use the waiting chairs. Completing the circuit restores Skin care and gives the visitor a soft glow until the next in-game day. Residents with homes can pick up a product on the way out and put it on their bathroom vanity. |
| Café | Register, espresso machine, café table, reachable chair beside the table | Guests wait while the barista brews espresso, then take their steaming coffee and optional cake to a reserved seat. Pairs gossip and build friendship. The barista wipes spills before the table can be used again. |
| Restaurant | Range, service counter, food fridge, drinks fridge, dining table with adjacent chairs and a clear aisle | Dine to restore fullness and friendship. Assign a chef. Use **Add waiter** to have a second worker bring drinks to the table. |
| Cinema | Ticket counter, movie screen and cinema seats facing the screen | Assign an attendant to run the show. Friends look for nearby seats facing the same screen. |
| Sushi train | Range, a closed sushi belt, and chairs that face the belt | Assign a chef. Visitors sit beside the moving plates, and friends look for neighboring seats. |
| Bakery | Bakery oven, pastry display, takeaway counter | Assign a baker. Visitors pick up two pastries, then look for a bench or picnic table to share with a friend. |
| Library | Return desk, bookshelves, reading chairs, story rug | Assign a librarian. Friends can read side by side, and children choose story time. Interact with a bookshelf in **Play as** to borrow or return a book. |
| Community garden | Raised beds, seed shed, watering station | Friends plant, water, and harvest on successive visits. Residents carry home vegetables they can eat or grill later. |
| Farm | Vegetable bed | Assign a farmer to deliver carrots, tomatoes, lettuce, broccoli, pumpkins, and beetroot to a reachable grocery store. The bed regrows after each delivery. The farmer also shooes away visiting bunnies. |
| Arcade | Two-player cabinet, claw machine, Mandarin Roll, prize counter | In **Play as**, play Pong solo or with a friend, roll five mandarins at baskets and a moving bonus target in Mandarin Roll, or try the 3D claw machine. The claw often drops its grip on capybara, dugong and tardigrade plushes. Residents display their wins on free surfaces when they head home, with extras going into a corner pile. Click or tap the pile in Town or Follow view and choose **Recycle plushies** to clear it. Add Mandarin Roll to an existing arcade from **Build → Appliances**. The prize counter accepts existing arcade tokens. |
| Picnic park | Barbecue, picnic table | Residents grill and then sit down together. Garden vegetables take the place of the park’s picnic supplies when a visitor brings them. |
| Slime Workshop | Slime workbench | In **Play as**, stand near a bench and choose **Make slime**. Hold clear or PVA glue, squeeze in activator, then drag circles in the bowl. Choose **Food colouring** to add drops from six dyes. Yellow and blue mix green, and extra drops deepen the colour. Add shaving cream for a lighter, fluffy batch or scoop from ten topping buckets. Press, stretch, fold and tap bubbles. Choose **Bin slime** or **Keep bucket**. At a free table or counter in the resident’s own home, choose **Set down slime bucket** and later **Open slime bucket** to play again. Residents also make their own batches. |
| Pottery studio | Wheels, 2×2 kiln, clay prep table, pottery shelf | Assign a pottery teacher. Watch residents collect clay from the box on the prep table, retry on the wheel, and fire their work. Potters take cups and plates to an open, staffed café, restaurant, or sushi train, where a worker takes them and puts them under the counter. The dishes wait on the studio shelf when no staffed venue is open. Everything else bursts in the kiln and goes in the bin. |
| Hot springs | Warm pool, changing booth, towel rack | Residents change into swimsuits, swim to recover energy, and towel off afterward. Leave a clear bank where they can enter the water. |
| Playground | Slide, swings, flying fox, seesaw, stepping stones, capybara spring rider, balance beam, merry-go-round, sandpit with ride-on truck | Choose **Build → Playground** and draw an area. Place at least one reachable piece of play equipment from **Facilities** and leave a walkable way in. To expand it, choose **Redraw shape**. Residents cycle through available rides to restore Boredom and Fitness, or you can choose a ride in **Play as**. Playing with a friend also restores Friendship. The seesaw starts when both friends are on opposite sides. |
| School | Teacher desk with blackboard, student desks | Children head to a staffed school together at 08:30 each day to restore fun and friendship. If desks fill up, another class follows. Enroll a child to give them a school uniform and assign their school. |
| Police station | Dispatch desk, evidence locker | Use **Report a case** or wait for the daily report after 08:30. Lost items turn up on town paths and outdoor venue grounds. The capybara who finds one carries it to the dispatch desk. The officer takes it and asks around town, “Is this yours?” Returning it lifts the owner's happiness and earns them a shared friendship heart with the officer. |
| Gym | Weights rack, exercise mat | The trainer faces the group and leads one synchronized workout at a time. Classes rotate through yoga, aerobics, weights, and dance to restore fitness. All four start enabled and can be toggled in the management panel. Each reachable mat fits one capybara. Late arrivals wait for the next class. |
| Doctor | Waiting chair, exam table | Wait for a check-up to restore health. Assign the doctor a reachable bed at home. Children play with the toys while they wait if the clinic has a toy basket. Patients stop at a reachable paw-print scale before the exam. After the check-up, the doctor collects a sticker from a reachable dispenser and puts it on the patient's forepaw. It appears on their resident card and stays on until they finish their next bath. |

Residents choose services autonomously when relevant needs are low. You can send a chosen resident from the facility panel, or use a nearby service in **Play as**. In **Play as**, use **E** at a trolley return to take or return a trolley. Use the shelf or register to open the shopping panel. After you select a product, the shopper picks it up, checks out, and returns the trolley. Each register tracks its stock, and purchases are saved per resident. **Restock shelves and fridge** replenishes products.

## Furnish your first clothes shop and claim the 2026 Christmas Pack

Choose **Build → Clothes shop**, draw the shop, and add a reachable clothes rack, fitting mirror, fitting booth, and register. Connect the entrance to a road or sidewalk with path tiles. You can claim the pack before assigning a shop assistant.

Choose **Find the Christmas parcel**, then tap the parcel by the entrance to claim the free pack. **Build → Christmas** offers the Capybara Christmas tree, wrapped presents, wreath, and fairy lights. Use **Rotate** to switch which face of a wall gets the wreath or lights. Find the Christmas jumper in **Dress → Clothes** and the Santa hat in **Dress → Extras**. The pack stays unlocked for that town. You can place unlimited decorations in November and December, based on the device’s local calendar. From January through October the decorations are stored away. They return in November wherever the space is still clear. The jumper and hat are available year-round.

In **Play as**, walk up to a tree and choose **Pose by the tree**. Friends may also visit a tree together when they have free time.

## Build outdoor venues

For a playground, farm, community garden, picnic park or hot springs, draw the area. The ground finish and edging mark the saved boundary. Use **Redraw shape** to change the area and **Ground** to change the finish. Fences are optional. Leave a walkable way in from outside, such as a gap or an open gate. Community gardens and picnic parks are staff-free.

In **Play as**, walk up to an orange tree and choose **Pick oranges**. The resident stacks five oranges on their head as they pick them. They carry the pile until you choose **Drop off oranges** at a grocery produce display or a fridge with room. Any fruit that doesn’t fit stays on their head. Walk up to any reachable playground equipment and press **E** or tap the ride action. For the seesaw, an available friend joins you on the other side.

If you add a gate to a farm, the farmer can open and close it during deliveries. Add a decorative scarecrow under **Farm → Facilities → Farm extras**.

In **Hot springs → Facilities**, tap or drag **Warm pool** to shape the water and leave a clear bank between the pool and the changing booth and towel rack.

## Paint a fishing pond

Choose **Water** in the outdoor Build catalogue. Tap to place one tile or drag to paint a rectangle. Leave an accessible bank beside the water. In **Play as**, walk to the shore and choose **Fish from the shore**. Fishing is free and needs no staff. Friends can choose to fish on their own where there are two nearby fishing spots.

## Lay out a sushi train

Choose **Build → Sushi train**. Draw the restaurant, then pick **Sushi belt straight** and **Sushi belt corner** under **Appliances**. Rotate the pieces until their ends meet in a closed loop. Place chairs facing the belt from adjacent tiles and leave walking space beside or behind each chair. Connect the room to the town and assign a chef in **Manage**.

You can also place a **Sushi delivery robot** under **Appliances**. Leave a clear aisle from its dock to the seats so it can bring sushi to diners and return to recharge.

## Open a makeup shop

Choose **Build → Makeup shop**. Build a floored room with a door and a path to the sidewalk. Put a **Mirror** next to the **Salon chair** and leave room on two sides of the chair for the customer and artist.

Open **Manage** and click an eligible adult to assign them as the makeup artist. Interested capybaras visit on their own and call the artist over when it’s their turn at the chair. They return when either **Beauty** or **Skin care** gets low, and each visit restores both needs. Use **Get makeup and skin care as** in the facility panel to send a chosen capybara. Customers wear their blush around town, in **Dress**, and after reopening the game. The town request counts down as first-time customers are served. If access breaks, repairing it resumes service automatically.

Choose **Paint Makeup** in the staffed shop, select a capybara, and press **Call** followed by their name. Once they sit down, drag on their face with **Powder**, **Lipstick**, **Liner**, or **Glitter**. Choose **Stencils** to stamp shapes and anime expression marks, including curved impact lines, anger veins, and blush hatching. Pick a design and colour, then click or tap where you want it on the capybara’s face. The arrows turn the stencil by 15° and the flip buttons mirror it horizontally or vertically.

Under **Colours**, choose the gold **Glitter** swatch for a sparkly stamp or open **Custom & recent…** to mix a colour or reuse one of your six latest custom colours. **Save Makeup** keeps the paint on that capybara and remembers the recent swatches. Use **Eraser** on a specific area or **Delete All** to clear the face. Press **Esc** to discard the paint edits from this session.

## Project layout

- `scenes/start.tscn` is the game entry point. It opens `scenes/town.tscn` after a start-screen choice. The street and HUD assemble at runtime.
- `scripts/neighborhood.gd` holds the island terrain and lighting.
- `assets/characters/doll_body.glb` contains the original upright body. The torso, arms and legs are independent pieces. Its Blender source is `art/capybara/sculpt_doll_body.py`.
- `assets/characters/capybara-head.glb` contains the original resident head and ears. Its Blender source is `art/capybara/sculpt_doll_head.py`.
- `scripts/resident.gd` poses the head and limbs. `scripts/face_art.gd` fits expressions to the sculpt, and `scripts/wardrobe_art.gd` fits the clothes and extras. `scripts/town.gd` connects controls, camera modes, and nearby interactions.
- `tests/start.gd` exercises the title tour, named city creation, Load City, Resume, and Settings. `tests/smoke.gd` exercises the town with synthetic input.
- [Design brief](DESIGN.md), [verification](VERIFICATION.md), and [milestone backlog](BACKLOG.md) capture the scope and next work.

## Character base

The resident model pairs the original capybara head and expressions with the smooth-pawed upright doll body. The same model is used in the editor and desktop exports. Shirts and coats fit the torso, sleeves follow the arms, and trouser legs follow the hips. The orange is a removable extra. To inspect the bare silhouette in game, select a resident, open **Dress**, choose **None** under both **Clothes** and **Extras**, and drag the capybara preview.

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

To publish a desktop playtest update, push a higher version tag from the commit you want to ship. The [release workflow](.github/workflows/windows-release.yml) builds and tests the Windows installer and Linux AppImage, then publishes both with their update files to GitHub Releases. The playtest page always links to the latest release.

The standalone Linux and Windows presets include [playtest stats](server/playtest-stats.md). The game asks about sharing at startup and testers can change their choice under **Settings → Playtest stats**.

```sh
git tag v0.3.1
git push origin v0.3.1
```

For Linux, install the matching release export templates in **Editor → Manage Export Templates**, then run the checked-in Linux preset.

```sh
godot --headless --path . --export-release Linux builds/CapybaraCity.x86_64
```

The binary has the game data embedded. The build directory is for local output.

For a Windows Steam depot, use the [store export helper](server/README.md#build-and-run). Set the Steam launch option to `CapybaraCityGame.exe`. SteamPipe delivers the depot and its updates. [SteamPipe documentation](https://partner.steamgames.com/doc/sdk/uploading)

### Movie export packaging

The release workflow bundles a standalone FFmpeg encoder in `media/` beside the game executable on Windows and Linux. Include this folder, its notices and corresponding source archives when preparing a Steam depot. On Linux with a C/C++ toolchain, Make, NASM, pkg-config and curl, run `bash .github/scripts/build-movie-encoder.sh linux builds/movie-encoder` to build the same encoder locally. Editor builds also discover FFmpeg on the system PATH.

For iPad exports, run `bash native/movie_media/build.sh` from a Mac with Xcode and SCons before importing and exporting the Godot project. This builds the device and simulator AVFoundation encoder into `addons/capy_movie_ios/`. Regenerate the Xcode project after building the encoder. Voice recording requests the system microphone permission when you press Record. After saving an MP4, tap **Share video…** to open the iPad share sheet.

### iPad TestFlight

The **iPad** export preset targets iPadOS 18 or later, supports both landscape orientations, and generates the Xcode project. The first beta is version 1.0, build 1. It uses Godot 4.7.2 with the Mobile renderer. Take a postcard from **Camera → Postcard camera**, then find it in **Files → On My iPad → Capybara City → postcards**. New iPad installs keep city saves in the app’s private storage. Find the included game, engine, and font notices under **Settings → Licences**.

1. On a Mac, open the supplied **CapybaraCity.xcodeproj** and keep its adjacent folders and PCK together. To regenerate it, install Godot 4.7.2 and matching templates, fill in the **App Store Team ID** and **Bundle Identifier** in the checked-in **iPad** preset, then export to an empty folder. Name the project `CapybaraCity.xcodeproj`. [Godot iOS export guide](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)
2. In Xcode 26 or later, select the CapybaraCity app target. Under **Signing & Capabilities**, enable automatic signing, choose your Apple Developer team, and set your registered bundle identifier in place of `com.example.capybaracity`. If this is your first upload, create an iOS app record with that identifier in App Store Connect. Keep the identifier for future builds so users retain their installed cities. [Apple upload requirements](https://developer.apple.com/support/upcoming-requirements/) · [Create an app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)
3. Connect an iPad and run the game on it. Use the [iPad beta device checks](VERIFICATION.md#ipad-beta-device-checks) before sharing the first build.
4. Select **Any iOS Device (arm64)** and choose **Product → Archive**. In Organizer, choose **Distribute App → TestFlight & App Store** and upload. Increment the build number for each new upload. [Apple’s Xcode distribution guide](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)
5. In **App Store Connect → TestFlight**, start with an internal group. For friends or other people outside the App Store Connect team, create an external group, add the build, complete the beta information and export compliance questions, and submit the first build to TestFlight App Review. Use email invitations after approval. [Apple’s external testing steps](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers)

**What to Test**

> Start a city, build or furnish a house, and try moving and rotating an item. Play as a capybara and try walking while looking around. Save a postcard, quick-save the city, close the game, and Resume. If something feels awkward or breaks, send TestFlight feedback with your iPad model, iPadOS version, and the steps leading up to it.

## License

You may play, build, modify, and share the game for noncommercial purposes under the [Capybara City Noncommercial License](LICENSE). Commercial rights are reserved to Ryan Knell. [Godot and Velopack notices](launcher/notices) and the .NET runtime notices accompany the official Windows release.

The bundled [DejaVu fonts](assets/plot/sign-editor/DejaVu-LICENSE.txt) and [Pacifico](assets/plot/sign-editor/Pacifico-OFL.txt) use separate licenses. The untouched font files may be bundled with a paid game when accompanied by their copyright and license notices.
