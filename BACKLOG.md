# Capybara City backlog

| Priority | Work | Depends on | Finish condition |
| --- | --- | --- | --- |
| P0 | Verify the native iPad prototype | Mac with Xcode, matching templates, Apple development signing, and target iPad | Install in landscape. Check town/build gestures, text entry, selection, walk/look and nearby actions. Run the 12-resident fixture in both camera views and after edits. Record model, OS, renderer, frame times and input defects. |
| P1 | Verify recovery after a trapping edit | Shared walkability graph | Place an obstruction over an active resident and verify they recover to a reachable tile without crossing a wall or losing assigned furniture. |
| P1 | Verify coordinated autosave recovery | Versioned active-town index and existing save files | An interrupted gameplay autosave leaves a recoverable checkpoint across layout, wardrobe and simulation. |
| P1 | Rename existing residents | Resident panel | Change an existing resident’s name and verify it survives reloading the town. |
| P1 | Finish directed action controls | Shared actions and routing | Cancel an individual queued action from the resident card and send the selected resident to a specific valid object from overhead. |
| P1 | Expand building tools and the catalogue | Working editor and device playtest | Complete a longer touch decorating session using more room templates and furnishings, with usable room visibility and editing controls. |
| P1 | Add households, children, and school | Town routines and venue staffing | Children belong to households, attend a staffed school, use seats, and prompt the player when seats run short. |
| P1 | Add a supermarket with capacity | Venue demand and action queues | Queues show shortages. Adding a register or another store reduces the measured wait. |
| P1 | Add surgery and more town jobs | Venue staffing and resident needs | Assign a doctor, then observe a resident wait for and complete a check-up. |
| P2 | Deepen routines and friendships | Needs, timetable, and relationships | Friends choose several shared activities across a town day, alongside time at home and work. |
| P2 | Add the clothes shop, café, and hobby shops | Multiple venue types | A resident tries on clothes at the clothes shop, and friends choose the café as a meeting place. |
| P2 | Add fishing and first person | Direct movement and placeable activity spots | Start fishing at a designated spot and explore player-built rooms in first person with working camera collision. |
| P3 | Add player-built racing | Plot and path editing | Build a valid loop, drive it, and register a completed lap. |
| P3 | Add paid venues and décor packs | Stable base game and distribution model | Test ownership, restore, repeat placement, and cross-device save behavior with one sample venue and décor pack. |

Start with native iPad verification when hardware is available. Start desktop verification with recovery after a trapping edit.


## Play As animation checklist

All improvements from the 3 December 2026 audit are in scope. The order below groups related work. The last group records existing sequences to preserve and specific polish to verify.

Leave an item open until its named variants work in the normal Play As view. When checking it off, append the implementation location and a rendered capture or reproducible visual playtest result. Record partial work beneath the open item. For actions with props, watch the paw meet the object, follow it through use, and watch it leave the paw. Check early cancellation wherever available, including prop cleanup, seat release, queued actions and any inventory or need change.

### Fridge meals and seating

- [x] Plain fridge pickup. Face the fridge, open the door, reach to the shelf, take a portion, close the door and carry it visibly.
  - HomeRoutine.tick_fridge_reach pulls the actual door handle with one paw and lifts food off the shelf with the other. The Play As camera follows the resident’s hands through pickup and departure. All five fridge models passed the contact, door-close and cancellation checks. [Handle pull, shelf pickup and carry for each model](builds/animation-checks/meal-phases/fridge-pickup.jpg).
- [x] Fridge-to-appliance pickup. Carry the ingredients into preparation and carry the finished dish out.
  - HomeRoutine.pose_kitchen_transfer sets the ingredient on the appliance and lifts the finished dish. tests/play_as_meals.gd follows the ingredient onto the appliance and verifies the finished serving stays in the paw on the walk to the seat. [Ingredient carry, loading, collection and dish carry at all five appliances](builds/animation-checks/meal-phases/cooking-transfers.jpg).
- [x] Bed meal. Test plain and cooked food on a single bed and both bunk levels. Turn toward usable room space, perch on an edge, bring food to the muzzle, finish the last bite and climb down. Rotate the bed and approach from the head end as well as the side.
  - HomeRoutine selects the open side of the bed. The upper bunk now mounts its ladder on a reachable edge and uses those same rungs for the climb and descent. Plain and cooked meals passed on each bed level. The head-end replay faced into the room, brought food to the muzzle and spent one portion. [Head-end bite](builds/animation-checks/headbed58.png) · [Upper-bunk descent, both dishes](builds/animation-checks/meal-phases/bunk-descent.jpg).
- [x] Floor meal. With neither a table nor bed available, lower onto the floor, steady plain or cooked food, eat it and rise.
  - Resident.perch, HomeRoutine.pose_bite and Resident.stand cover lowering, eating and rising. Both plain and cooked floor meals completed and consumed one portion in the ten-case regression. [Plain bite](builds/animation-checks/floor-plain.png) · [Cooked bite](builds/animation-checks/floor-cooked.png) · [Standing again](builds/animation-checks/meal-phases/floor-plain-get-up-22.jpg).
- [x] Unplated table meal. Use the handheld bite when the chosen table has no plate. Verify plain food reaches the mouth.
  - The table cases in tests/play_as_meals.gd assert the chosen seat has a fixture, the plate is absent, and the portion reaches the muzzle. [Plain bite](builds/animation-checks/table-plain.png).
- [x] Private-table meal. Place the plate, take bites and leave it visibly empty. Check a solo resident and two invited diners.
  - HomeRoutine.pose_home_meal sets the plate down with a paw and staggers the invited diners’ bites. tests/home_furniture.gd checks that both friends take a bite and both plates stand empty before clearing. It checks the same finish for a solo diner. [Bites and empty settings](builds/animation-checks/home/table-meals.jpg).
- [x] Invited couch meal. Balance the plate on the lap and alternate the two friends’ bites.
  - HomeRoutine.pose_diner staggers the two helpings. The home furniture regression now requires both servings to reach their diner’s mouth on different frames and verifies the two-portion charge. [Play As capture](builds/animation-checks/home/couch-dinner-100.jpg).
- [x] Meal camera. In a small cottage, verify the paws, food and muzzle are visible together during a bite at the bed, floor and table. Capture the head-end bed case with the normal HUD.
  - The Play As camera now scores candidate angles against walls, physics geometry, neighbouring residents and the distance between diners. The latest paired and solo views are in builds/animation-checks/home.
  - Town._update_camera checks clearance at the indoor camera height and frames the bite from the feeding side. All ten plain and cooked meal variants passed the rendered Play As regression. [Ten bite views](builds/animation-checks/meal-matrix.jpg) · [Rotated bed with normal HUD](builds/animation-checks/headbed58.png).
- [x] Meal regression. Interrupt during carry and mid-bite, then complete a fresh meal. Verify the seat and props release, a completed meal consumes exactly one portion per diner, and the plain bed and floor paths have a measurable bite.
  - The Play As regression now interrupts pickup, carry and mid-bite, then finishes a fresh meal in all ten variants. Run tests/play_as_meals.gd. The bite poses and cleanup are in home_routine.gd.

### Food service and shopping

- [x] Restaurant dinner. Set the serving down, acknowledge the waiter, eat, sip and leave an empty place setting. Check solo and paired diners.
  - The diner turns toward the waiter, puts the plate on the actual tabletop, brings a bite and the rim of the glass to the muzzle, and leaves the place setting empty. Verified the solo and paired meals in tests/play_as_dining.gd. [Both dinners, from service to the last bite](builds/animation-checks/dining/restaurant.jpg).
- [x] Sushi train. Follow the delivery with the eyes, take a piece from the plate and set the empty plate aside. Check belt-only and robot delivery.
  - The diner takes a plate from the moving belt or turns to the robot and brings it around the side of the chair. The topping travels separately to the muzzle and the paw slides the empty plate aside. Belt plates now follow the height of the installed track and stay visible on the correct story. [Belt and robot delivery](builds/animation-checks/dining/sushi.jpg).
- [x] Bakery pastries. Break off a piece, pass one when sharing, and eat the last bite. Check solo and paired servings at both a bench and a picnic table.
  - HomeRoutine.pose_shared_pastry separates the browned crust, passes a portion between friends, and brings both the torn end and the remaining roll to each diner’s mouth. All four meals ended with empty paws and consumed the expected pastries. [Bench servings](builds/animation-checks/pastries/bench.jpg) · [Picnic table servings](builds/animation-checks/pastries/picnic.jpg).
- [x] Home movie night. Offer the popcorn tub, let the friend reach and show a kernel moving to the mouth while the film continues.
  - HomeRoutine.pose_movie_popcorn alternates the offer. The home furniture regression detects both kernels at their viewer’s muzzle during playback and verifies leaving the couch stops the film. [Play As capture](builds/animation-checks/home/popcorn-70.jpg).
  - Implemented alternating tub and kernel gestures in HomeRoutine.pose_movie_popcorn.
- [x] Fast-food cart. Pass the bag from operator to customer, carry it, then reach inside for the burger. Verify eating on a bench and the standing fallback.
  - The operator packs the burger and passes the open bag. The same burger comes out at the bench or a clear standing spot and gets smaller with each bite. The stands regression covers carrying and reloading. [Bench and standing meals](builds/animation-checks/carts/takeaway.jpg).
- [x] Grocery stand. Bag the product, pass it across the counter and keep it in the customer’s grip on departure.
  - The operator lowers an apple through the opening before handing over the bag. The customer keeps the handle in their paw while walking. The stands regression follows the item into the same bag that leaves the counter. [Packing, handoff and departure](builds/animation-checks/carts/grocery-stand.jpg).
- [x] Trolley pickup, pushing and return. Pull it from the bay, keep contact with the handle while pushing and roll it back into the bay.
  - Manual borrowing and grocery trips now move the trolley out of and back into the rack. The grocery regression measures both paws against the moving handle. An adult and a child completed the trip in Play As. [Both trolley trips](builds/animation-checks/carts/trolley.jpg).
- [x] Grocery checkout. Scan a representative item and hand over the bag. Preserve shelf-to-basket pickup and the bakery-cart loaf handoff.
  - The shopper parks beside the register, moves an item across the scanner and takes the packed bag in the trolley. At the return bay the shopper lifts their purchase out. tests/grocery.gd checks the scanner position, bag position, stock and purchase counts. [Adult and child checkout, with bakery-cart pickup](builds/animation-checks/carts/checkout.jpg).

### Home and social actions

- [x] Sleep and wake. Sit, turn, lie down, breathe, then get up. Check the single bed and both bunk levels, including early wake and the paired overnight paw hold.
  - Single beds and both bunks now have a seated turn, recline, breathing and wake-up sequence. The upper bunk adds an alternating ladder climb and descends from the current rung if interrupted. All three ran through full sleep and early wake, and the paired overnight paw-hold regression passes. The camera keeps the same view through entry and wake and avoids nearby walls and furniture. [Single bed, bunks and paired overnight sleep](builds/animation-checks/home/sleep.jpg).
- [x] Bath. Step over the tub rim, settle, wash and step back out.
  - HomeRoutine lifts the leading leg across the rim, submerges the resident to the water surface and alternates the washing paws. tests/home.gd checks rim clearance, hygiene, early exit and removal of an occupied tub. [Bath entry, wash and exit](builds/animation-checks/home/bathing.jpg).
- [x] Spa tub. Enter and leave the assigned seat naturally and check facing and spacing with another bather.
  - Captured a paired soak through exit. tests/home_furniture.gd also checks all four occupied seats face the water, clearance between settled bathers, refusal of a fifth bather and immediate seat reuse. [Paired spa sequence](builds/animation-checks/home/bathing.jpg).
- [x] Ordinary seating. Turn, lower and rise at a bench, chair, table, stool, couch cushion and floor seat where supported. Check early stand-up and the return to walking.
  - The knees bend as the resident lowers or rises. Verified both couch cushions, benches, chairs, dining and floor seats, including standing during the descent and walking away. The skincare attendant uses the only footstool. [Seating and early stand-up](builds/animation-checks/home/seating.jpg).
- [x] Indoor fern. Reach for the can, tilt it until the stream hits the pot, let a leaf dip, then put the can away.
  - HomeRoutine and PlanterWatering now narrow the stream to the pot. The Play As interaction regression detects a falling drop inside the rim, a bent leaf and prop cleanup on cancellation. [Watering sequence](builds/animation-checks/fixtures/sequence.jpg).
  - The watering sequence now uses the watering-can prop and animates the leaf.
- [x] Home exercise mat. Set up for a recognizable equipment-free movement, perform two repetitions and recover.
  - HomeRoutine moves the resident onto the mat, plays two star jumps and steps back. The Play As test counts two distinct airborne phases and a grounded finish. [Both repetitions](builds/animation-checks/fixtures/sequence.jpg).
  - The home mat now plays two equipment-free aerobics cycles within the existing action duration.
- [x] Nice conversation. Give the compliment and time the listener’s warm response to the reply.
  - Gestures.conversation times the offered paw and head tilt to the speaker and answering friend. [Opener](builds/animation-checks/conversation/Nice-40.jpg) and [reply](builds/animation-checks/conversation/Nice-162.jpg).
  - Four delivery and reply poses are implemented in leisure_gestures.gd. Conversation destinations now avoid an occupied spot so unrelated residents do not overlap. The friendship and makeup-shop regressions both pass.
- [x] Funny conversation. Deliver the line, then let the listener laugh.
  - The speaker leans into the line, and the listener rocks forward with laughing beats after the reply caption appears. [Opener](builds/animation-checks/conversation/Funny-40.jpg) and [reply](builds/animation-checks/conversation/Funny-181.jpg).
- [x] Mean conversation. Show the speaker’s sharp gesture and the listener’s reaction.
  - The speaker leans forward with a sharp paw and the listener recoils and turns away. [Opener](builds/animation-checks/conversation/Mean-40.jpg) and [reply](builds/animation-checks/conversation/Mean-162.jpg).
- [x] Flirty conversation. Show a shy delivery and a distinct reply gesture.
  - The speaker looks aside and tucks a paw. The friend tilts toward the speaker with a short answering wave. All four tones played through their own replies in Play As. [Opener](builds/animation-checks/conversation/Flirty-40.jpg) and [reply](builds/animation-checks/conversation/Flirty-162.jpg).

### Outdoor, library and seasonal actions

- [x] Shore fishing. Cast, settle the float, react to a nibble, retrieve the line and finish, including an empty hook.
  - LeisureGestures animates both paws, the reel and the float. Checked the nibble, the empty hook and a fish slipping back into the water in Play As. The outing regression checks both outcomes and cancellation when the water is removed. [Fishing sequence](builds/animation-checks/leisure/fishing.jpg).
- [x] Borrow a book. Reach to the shelf and draw the book into the paw.
  - The shelf prop and held book share the lending slot, and the resident draws it clear of the shelf. The rendered fixture probe measured 0.53 scene units of local travel. [Play As capture](builds/animation-checks/rides/Borrowing%20a%20book-145.jpg).
- [x] Return a book. Carry it to the shelf, slide it into place and release it.
  - The same shelf motion plays toward the named slot, where the resident releases the book and the spine reappears. [Play As capture](builds/animation-checks/rides/Returning%20a%20book-237.jpg).
- [x] Read. Open the book and turn a page with the paw, including when reading beside a friend.
  - LeisureGestures.reading opens the book and follows the illustrated leaf with a paw while the other paw supports the cover. The library regression measured both friends’ page turns. [Solo and paired readers](builds/animation-checks/library/reading.jpg).
- [x] Story time. Have the storyteller show a page and the children look up at it.
  - The librarian walks from the desk to a reachable spot beside the rug, raises the picture book and turns a page toward the child. The child turns and looks up. tests/leisure_venues.gd checks the page direction, the librarian’s paw and the child’s gaze. [Story time from the child’s Play As view](builds/animation-checks/library/story.jpg).
- [x] Plant seeds. Press a seed into a particular spot and cover it.
  - leisure_gestures.gd presses the visible seed into the bed and sweeps the second paw over the planting spot. [Play As capture](builds/animation-checks/rides/Planting%20seeds-145.jpg).
- [x] Water seedlings. Sweep the stream across the planted row.
  - leisure_gestures.gd retargets the can, nozzle and falling drops to the bed. [Start of pour](builds/animation-checks/leisure/Watering%20seedlings-90.jpg) and [sweep](builds/animation-checks/leisure/Watering%20seedlings-145.jpg).
- [x] Harvest vegetables. Pull until the vegetable releases from the soil into a paw.
  - leisure_gestures.gd takes over the nearest visible vegetable, rocks it loose and carries it upward. The original is restored on interruption. [Play As capture](builds/animation-checks/rides/Harvesting%20vegetables-205.jpg).
- [x] Prize counter. Place the token and lift the awarded prize. Check an unsuccessful redemption too.
  - HomeRoutine moves the token onto the tray and lifts the pink display prize into the paw. The empty-handed resident checks the same tray and sees the one-token price. The leisure venue regression verifies contact, the award, and unchanged inventory on the empty-handed visit. [Both counter visits](builds/animation-checks/arcade/prize-counter.jpg).
- [x] Christmas tree pose. Turn toward the camera or friend, wave, hold the pose and relax.
  - HomeRoutine turns each resident toward the photograph, raises a paw for two waves, holds it still and lowers it. Checked solo and paired poses through the Play As camera and cancellation with the paw raised. [Solo and paired sequences](builds/animation-checks/seasonal/tree.jpg).
- [x] Christmas parcel. Lift the lid before the ribbon burst and unlock feedback.
  - ChristmasArt builds an open box with a separate ribboned lid. The resident lifts it before the confetti and unlock notice appear. The Christmas regression checks the order and the saved reward after reload. [Opening sequence](builds/animation-checks/seasonal/opening.jpg).

### Travel, rides and controls

- [x] E-scooter. Step on, push off, lean through a turn and plant a foot to park. Preserve ramp motion.
  - Resident and Town align both paws to the moving handlebar, lift the push-off foot and step beside the deck when parking. The scooter regression checks the grip, parked position and both ramp sizes. [Ride, turn and dismount](builds/animation-checks/controls/scooter.jpg).
- [x] Lift. Show boarding or settling, a visible floor change, and arrival in both directions.
  - Town moves the platform with the rider, who taps the button as the floor display changes. Tested both directions and reversing a ride between floors. [Ascending and descending](builds/animation-checks/controls/lift.jpg).
- [x] Slide. Alternate feet on the climb, settle at the top and land at the bottom.
  - Playground.ride and HomeRoutine.pose_playground now pair alternating limbs on the ladder with the climb, slide and landing. Captured at four points in the ride. [Play As capture](builds/animation-checks/rides/ride-sequences.jpg).
- [x] Swings. Pump legs in time with the arc and plant feet on dismount.
  - Widened the seat and moved each grip onto its rope. HomeRoutine.pose_playground phases the legs with the swing, settles the seat and plants the rider on the path. Verified both grips through the arc and the standing finish with adult and child residents. [Child sequence, first row](builds/animation-checks/ride-exits/child/sequence.jpg).
- [x] Seesaw. Both riders push and brace on opposite beats.
  - Playground.ride eases the board to rest for the step off. The paired Play As check measured opposite body lean and moving-handle contact. Both riders release when either cancels. [Child and adult, bottom row](builds/animation-checks/ride-exits/child/sequence.jpg).
- [x] Flying fox. Reach up to grab, ride, release and land.
  - HomeRoutine routes the rider to the ladder, lifts them to the grab bar and releases them onto a reachable path at the far end. The fixed camera shows the whole cable. Both paws tracked the bar during travel. The leisure regression checks early cancellation, the landing and continued solo and shared visits. [Eight Play As frames](builds/animation-checks/ride-exits/flying-fox.jpg).
- [x] Spring rider. Establish a handhold and shift weight as the spring slows.
  - Both paws stay on the crossbar as the spring rocks and slows. HomeRoutine.pose_playground returns the rider to the approach tile before releasing the ride. Checked both resident sizes. [Child sequence, second row](builds/animation-checks/ride-exits/child/sequence.jpg).
- [x] Merry-go-round. Grip the rail and shift weight to step off.
  - The rider grips the rotating rail, eases around a full turn, releases and shifts weight onto the path. Verified both paws at the rail during rotation and a grounded finish in the adult and child runs. [Child sequence, third row](builds/animation-checks/ride-exits/child/sequence.jpg).
- [x] Sandpit truck. Show steering and coming to a stop before dismounting.
  - Both paws reach for the moving steering wheel. The track eases to a stop and the arms release. [Play As capture](builds/animation-checks/rides/Drive%20the%20truck%20around%20the%20sandpit-237.jpg).
- [x] Stepping stones. Verify foot contact on the first stone and the final landing.
  - Checked the entry stone, intermediate hops and final planted pose after changing the Play As ride camera. The path and foot poses are in playground_art.gd and home_routine.gd. [Play As capture](builds/animation-checks/rides/ride-sequences.jpg).
- [x] Balance beam. Verify entry footing, wobble and landing from the player camera.
  - Checked the first stride, mid-beam balance, jump and ground landing with the Play As ride camera. [Play As capture](builds/animation-checks/rides/ride-sequences.jpg).
- [x] Pong. Touch the control on entry and react to the result on exit.
  - Town opens the game as the paw depresses the button at the chosen player station. Resident.react_to_arcade turns the player and raises a paw after a win. The arcade regression measures contact. [Entry and results](builds/animation-checks/arcade/cabinet-sequences.jpg).
- [x] Claw machine. Touch the control, react to a near miss, and briefly hold a won plush.
  - Resident.react_to_arcade shakes the head after a toy slips near the chute and lifts the actual awarded plush on a win. tests/arcade.gd checks button contact, head movement and plush contact. [Near miss](builds/animation-checks/arcade/near-miss-29.jpg) · [Won plush](builds/animation-checks/arcade/won-plush-29.jpg).
- [x] Mandarin Roll. Connect the resident to starting the game and reacting to the score.
  - Town moves the physical orange from the starting ramp to the paw and back up the lane. The arcade regression measures contact before the roll and covers scoring. [Roll release](builds/animation-checks/arcade/roll-control-29.jpg) · [Score reaction](builds/animation-checks/arcade/roll-score-29.jpg).
- [x] Home slime bucket. Follow the bucket down with a paw and lift the lid on reopening.
  - The left paw holds the handle as the bucket moves onto the tabletop. Reopening lifts the lid with the left paw and pulls the saved batch out with the right. The workshop regression checks contact during placement and opening, plus reload and peer state. [Placement and reopening](builds/animation-checks/slime-workshop/bucket.jpg).
- [x] Gate. Touch the latch in sync with the existing gate swing.
  - The paw follows the actual latch while the gate swings, with a lean for the far end of the closing arc. Verified opening and closing from the path. The farm regression checks moving-paw contact, navigation, collision and the occupied-gate rule. [Opening and closing](builds/animation-checks/controls/gates.jpg).
- [x] Mirror. Glance at the reflection as Dress opens and preserve immediate input.
  - The resident faces the mirror and Dress opens immediately. The wardrobe preview looks down at the outfit and back up. The interaction regression measures the head turn and return while the controls are available. [Wardrobe preview](builds/animation-checks/controls/mirror.jpg).
- [x] Room lights, fridge and grocery panels, and tutorial. Verify immediate activation and visible feedback for each utility control.
  - The room switch changes the actual lamps, and the fridge and grocery actions open their stock panels on the same input. The workshop TV now frames the screen as the resident presses its button. The rendered check intercepted the desktop launch and verified the lesson URL. [All four Play As controls](builds/animation-checks/controls/utilities.jpg).

### Reference sequences and remaining polish

- [x] Boba. Verify the pour, shake, seal, handoff, walk, straw-to-mouth contact, falling tea level and disposal at a reachable bin.
  - scripts/boba_order.gd and HomeRoutine.pose_boba. The rendered stands.gd run followed the same cup through filling, shaking, sealing, handoff, walking, repeated sips and disposal. [Play As capture](builds/animation-checks/boba/Handing%20over%20the%20boba.jpg).
- [x] Café. Preserve sips, shrinking cake, crumbs, newspaper and timed partner reactions.
  - HomeRoutine.pose_cafe sets the refreshments on the table, brings the cup rim and shrinking slice to the muzzle and lets the solo reader lower and raise the paper. Paired guests take turns speaking. tests/play_as_dining.gd checks the grips, crumbs, paper and both replies. [Solo and paired café visits](builds/animation-checks/dining/cafe.jpg).
- [x] Cinema. Show the ticket counter handoff. Preserve the optional snacks, kernel-to-mouth contact, recliner entry and exit, and disposal.
  - The attendant and guest now grasp opposite edges of the ticket. HomeRoutine poses the scoop and filling cup at the stand, kernels reach the muzzle and the film plays from the guest’s seat. The four snack choices and recliner entry and exit were rendered. The guest drops the empties into the opening from the adjacent aisle. The disposal camera checks the swinging door before choosing its angle. [Ticket, concessions, screening and exit](builds/animation-checks/cinema/visit.jpg) · [All four orders](builds/animation-checks/cinema/orders.jpg).
- [x] Kitchen. Verify the tool or food remains visible through use and tasting at the mixer, toaster, oven, air fryer and microwave.
  - Kitchen.handhold follows the mixer bowl, toaster lever, oven handle, fryer drawer and microwave door. In Play As the resident looks down at the appliance, lifts the finished dish and returns to view for the taste. tests/home_furniture.gd checks both paw contacts, muzzle contact, appliance reset and fullness for each dish. [Five appliances through use, pickup and tasting](builds/animation-checks/kitchen/cooking.jpg).
- [x] Barbecue. Verify tongs, food movement, carry and eating from the approach angle.
  - The tongs lift and turn a mushroom and a sausage, then transfer them to the plate. Each diner raises individual bites to the muzzle. The paired outing regression measures tongs and bite contact and checks the waiting diner receives a serving. [From grill to picnic table](builds/animation-checks/dining/barbecue.jpg).
- [x] Bakery. Preserve the display pickup, shared loaf handoff and storage at the counter or fridge.
  - The baker takes the displayed loaf and both residents grasp it during the handoff. Adult and child customers carry it home. The baking regression checks all four paws at the exchange and verifies both storage destinations. [Display, handoff, counter and fridge](builds/animation-checks/dining/bakery.jpg).
- [x] Laundry. Add a second fold and smoothing gesture. Verify load, wash, dry and storage, including wardrobe and floor paths.
  - Both machine doors open for loading and unloading. The resident carries the wet load to the dryer, folds across the width and depth, smooths the seam, and hangs the shirt and puts the stack in a drawer, or lowers the bundle to the floor. The laundry regression checks both transfers, folding contact, storage and interrupted pickup. [Basket to wardrobe and floor](builds/animation-checks/home/laundry.jpg).
- [x] Drinking fountain. Verify reach, lean, water arc and sipping.
  - The paw presses and releases the button. Adults lean down and children stretch up to the water. The leisure regression measures button and muzzle contact and checks that cancellation shuts off the stream and releases the button. [Adult and child drinking in Play As](builds/animation-checks/fountain/drink.jpg).
- [x] Oranges. Verify each fruit’s path from paw to head and from the pile to the destination, including a partial drop-off.
  - Each fruit passes through a paw on its way to the head. The interaction regression checks all five pickups, cancellation and delivery to the open shelf when the fridge has one free space. The four remaining oranges went to the produce display. [Harvest and both deliveries](builds/animation-checks/fixtures/oranges.jpg).
- [x] Doctor. Check instrument and sticker contact with small and large residents in the player camera.
  - DoctorExam places the needle and reflex hammer against the patient’s limb. HomeRoutine follows the sticker from dispenser to wrist and pauses so the player can see it. The facilities regression checks tool and sticker contact. [Adult and child examinations](builds/animation-checks/leisure/doctor.jpg).
- [x] Makeup. Check facial treatment contact and framing across resident sizes.
  - SkinCare moves the chair’s assigned artist alongside the guest to place and lift both cucumber slices, then brush blush onto each cheek. The makeup regression checks the brush against the cheek and the artist’s grip. [Adult and child salon visits](builds/animation-checks/leisure/makeup.jpg).
- [x] Skincare. Check worker, tool and guest contact across stations and resident sizes.
  - The skincare visit follows the attendant’s hands and tools through the wash, blemish treatment, mask, eye patches and serum. The skincare regression checks the brush tip, dropper grip and treatment sequence. [Five treatments on adult and child guests](builds/animation-checks/leisure/skincare.jpg).
- [x] Clothes shop. Preserve booth, mirror and checkout beats, and check framing across resident sizes.
  - ClothesVisit follows the guest through the booth and mirror. The clerk packs the folded purchase and offers the bag by its handle. The guest takes that same bag outside. The facilities regression checks the handoff. [Adult and child fittings through checkout](builds/animation-checks/leisure/clothes-shop.jpg).
- [x] Pottery. Follow the clay through shaping, firing and delivery.
  - PotteryVisit follows the clay from the crate onto the wheel and into the kiln. The door closes during firing. The potter lifts the glazed dish off the shelf for delivery or carries the broken pieces to the bin. The leisure venue regression covers shaping, retrieval and both outcomes. [Wheel, kiln, delivery and disposal](builds/animation-checks/leisure/pottery.jpg).
- [x] Hot springs. Verify water entry, strokes, exit and towel contact.
  - Swimmers shift their weight at the pool edge, paddle, step out and unfold a towel from the rack against their cheeks. The paired visit regression checks the towel leaves its roll, both paws reach the cloth at the face and the roll returns to the rack. [Pool entry, swimming, exit and towel](builds/animation-checks/leisure/hot-springs.jpg).
- [x] Slime workshop. Keep the paws, ingredients and bowl visible through mixing and deformation.
  - The pouring paw follows the tilted bottle body. The workshop regression checks grip and flow for glue and activator, then follows the spatula and finished slime. [Pouring, stirring and stretching](builds/animation-checks/slime-workshop/workshop.jpg).
- [x] Tabletop toys. Verify contact, squeeze or cuddle, release and return to the play camera.
  - Stuffies lift off the table into a two-paw hug, compress and settle back on release. The tabletop regression checks both paw positions, slime pokes, squishy deformation and walking away. [Grabbing, stretching, hugging and releasing](builds/animation-checks/toys/toys-review.jpg).
- [x] School. Check arrival, looking up, writing and leaving the desk.
  - Pupils turn and lower into their seats, follow the board, steady their workbooks and draw three lines of pencil marks before rising. The school regression measures pencil grip and written marks for each pupil across two days. [Arrival, lesson and departure](builds/animation-checks/leisure/school.jpg).
- [x] Gym. Check entry and exit for yoga, aerobics, weights and dance.
  - HomeRoutine turns the guest toward the trainer, synchronizes the class poses and steps the guest off the mat. Both dumbbells lift from the mat and return to it. The facilities regression exercises all four classes and checks both grips. [Entry, exercise and exit in all four classes](builds/animation-checks/leisure/gym.jpg).
- [x] Sports. Check entry, equipment contact and exit in baseball, soccer, tennis, swimming and skating.
  - SportsMatch starts each ball at the throw, kick or racket contact and releases the bat after the swing. The player camera follows the action and departure. The sports regression checks ball contact and walk-off. [Entry, play and exit across all five sports](builds/animation-checks/sports/play-as-sequences.jpg).
