# Family Business (working title)

A single-player PC mafia game in Godot 4. Start as a nobody, run jobs for a family, earn money and respect, and rise toward boss. People remember what you did, and some of them die.

## Run it
Open `project.godot` in Godot 4 (4.3 or newer) and press F5.

## Play (first slice)
- Title screen: New game starts the Santoro opening as one hero, Nico Santoro. Kim and Hernandez are rival gangs.
- Dev flag `Game.MULTI_FAMILY` (scripts/world/game.gd, default false): set true to bring back the family choice and the Kim/Hernandez openings. The code is kept, only gated; tests for those families run only when it is on. Old saves still load.
- Santoro intro: you wash dishes at Nonna Lucia's. Click the floor to walk, click a person to talk. Walk out the door to reach the city.
- City map: click a building to walk there and open its menu. WASD or right-drag scrolls, mouse wheel zooms.
- People & Gangs (top right) shows who you know, how they feel, every gang's stance, and what happened.
- Esc or Menu: save, settings, main menu.

## Layout
- `scripts/world/`: rules and data only, no drawing. `game.gd` (autoload Game: gangs, people, story, dialogue, save/load), `city.gd` (districts, places, roads), `interiors.gd` (walkable rooms).
- `scripts/view/`: drawing only (`city_view.gd`, `interior_view.gd`, `palette.gd` Retro 70s colors). A 3D view could replace this folder later.
- `scripts/city.gd`, `scripts/interior.gd`, `scripts/title.gd`: the three scenes.
- `scripts/ui/`: HUD, dialogue box, menus. Design docs live in the project's shared folder (`design/mafia/`).
- Dev flag `Crew.ABILITIES` (scripts/world/crew.gd, default false): special abilities (player and crew Ultimates) are off in play: no picker, no risk effects, no text. Data and saves are kept; tests for them run only when it is on.
