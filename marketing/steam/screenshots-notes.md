# Gameplay gallery provenance

The city overview is a developed example town, not a new-game starting state. The marketing helper extends `scripts/title_city.gd` using the actual editor, templates, catalogue pieces, jobs, beds and resident routines. It adds skincare, sushi, arcade and pottery venues; extra inhabitants; flower beds, hedges, trees and lanterns. Cameras and time of day are staged. No image generation, pasted characters or added marketing captions are used for gameplay screenshots.

## Implemented gameplay inspected

- `scripts/title_city.gd`: resident service interactions, neighbourhood routes, café, playground, clinic, clothes and grocery activities.
- `scripts/town.gd` and `scripts/plot_editor.gd`: building shape tools, furniture/appliance catalogue, native cutaways and fixture lighting controls.
- `scripts/resident.gd` and the town wardrobe flow: clothes, appearance and expressions.
- The native salon canvas: editable makeup with brush strokes applied in-game.
- `town.home.bus`: staffed depot, driving and passenger boarding; captures use the real bus model and service state.
- The home's sunset scheduler: paired bench outing and social animation.
- The native arcade overlay: playable Plush Claw and Mandarin Roll.
- `tests/home_furniture.gd`: inspected and verified invitation, two residents seated together and popcorn for movie night. Its isolated test-room capture was excluded from the final gallery because the environment was too bare.

`tools/capture_city.gd`, `tools/capture_activities.gd`, `tools/capture_movie.gd` and `tools/marketing_city.gd` preserve the staging for reproduction. Use an isolated XDG_DATA_HOME. Large-town captures require a renderer with enough shader instance capacity; this machine's Compatibility renderer reaches its instance limit, so final city captures use the Mobile renderer. Capture settings do not change the shipped project.

The preview order is an editorial draft for store review. All demonstrated features must also be verified in the actual Steam release build before submission.
