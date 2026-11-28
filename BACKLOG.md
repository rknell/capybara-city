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
| P2 | Add the mall, café, and hobby shops | Multiple venue types | A resident visits multiple mall stores with distinct interactions, and friends choose the café as a meeting place. |
| P2 | Add fishing and first person | Direct movement and placeable activity spots | Start fishing at a designated spot and explore player-built rooms in first person with working camera collision. |
| P3 | Add player-built racing | Plot and path editing | Build a valid loop, drive it, and register a completed lap. |
| P3 | Add paid venues and décor packs | Stable base game and distribution model | Test ownership, restore, repeat placement, and cross-device save behavior with one sample venue and décor pack. |

Start with native iPad verification when hardware is available. Start desktop verification with recovery after a trapping edit.
