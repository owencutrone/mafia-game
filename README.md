# Santo Perro: The Terrace Saint

A single-player PC mafia game in Godot 4.8. You start at the bottom of a crime family, run errands, learn the city, and rise through the ranks. Then you either leave to build your own outfit or stay for one big heist first. People remember what you did, and some of them die.

## How to run
- **On Owen's PC:** double-click the desktop icon. It runs `launcher/play.bat`, which pulls the latest `main` and starts the game in Godot. The first time, run `Mafia-Game-Setup.bat` from the project files, or see `launcher/SETUP.md`.
- **By hand:** open `project.godot` in Godot 4.8 and press F5.

## Controls
Press **H** in the game at any time to see the full list (`scripts/ui/help.gd`).
- **City map:** WASD drives (the camera follows). Click a place to drive there by road. Shift+click takes a taxi. Arrow keys or right-drag move the camera, and the mouse wheel zooms. **T** opens the territory map, **B** opens your business (Part 2), and **Tab** opens your desk.
- **Inside buildings:** walk with WASD. **E** (or Space/Enter) talks to the person next to you, or uses a bed, safe, coffin or front desk. In the casino, **G** opens the tables.
- **Anywhere:** **Esc** opens the pause menu (save, settings, People & Gangs), and **H** opens help.

## The story
1. **Chapter 1, Errands:** small runs for your family. You play one hero, Rocco Santoro, in the Santoro family. Kim and Hernandez are rival gangs (their playable openings sit behind a flag, below).
2. **Chapter 2, The City:** grittier jobs, more gangs, and the map opens up. Fog of war hides what you haven't seen yet.
3. **Chapter 3, The Boss's Lessons:** the boss teaches you how to run an outfit. At the end you choose to **Leave** (a trailer and a little cash) or **Stay**.
4. **Chapter 4, The Heist** (only if you stay): a playable gunfight heist. You have 3 HP, can be wounded or downed, and a downed friend bleeds out unless you stabilize them (E) or drag them (F).
5. **Part 2, Your Outfit:** run the business until you reach one of five endings: Top of the City, Kingpin, The Quiet Life, Gone, or Taken Down. After finishing, the title screen offers "Play another family" only when `Game.MULTI_FAMILY` is on.

Ranks climb slowly with respect: four earned ranks per gang, then the right-hand and boss seats. Crew arrive as you rank up.

## Gun range (Chapter 3 side mission)
After the Dooho sit-down, Uncle Frankie asks Rocco "you ever shot a gun?" and drives him to Sarge's range (`story_scenes.json` c3_gun_range, `content/range.json`, `scripts/world/gun_range.gd`, lanes in `scripts/ui/range_game.gd`). Four lanes teach aim, reload and jams, hit locations and cover. Rocco leaves with the Hand-Me-Down (spread x1.5, 9% jam); the Tidy .38 (Harbor Arms or the Services app) fixes it. No gun shop, heist or Sal's leave/stay offer before this scene.

## Systems (files under `scripts/world/`, rules only, no drawing)
- `game.gd` (autoload Game): gangs, people, story, chapters, ranks, clock, fog of war, phone texts, newspaper, and save/load (3 slots plus a separate replay file).
- `crew.gd`, `crew_life.gd`, `hiring.gd`: crew risk (shown only as risk words, with death capped at 40%), paydays, moods, skimming, and hiring with interviews and locked Ultimates.
- `fronts.gd`, `legal.gd`, `city_hall.gd`, `fx_events.gd`, `sabotage.gd` (business tab "Fronts & Law"): fronts that earn and wash dirty cash, scrutiny and audits, accountant and taxes, bribed officials, lawyers and court cases, buildings to flip or rent, owned supply sources, elections and inflation, rival sabotage and buyouts, and an event deck. Also `finance.gd` (shell companies, offshore account, stocks with insider tips), `trade.gd` (trucks and import routes with customs risk) and `staff.gd` (front staff and regulars). `tower.gd` (the staged Santoro Tower skyscraper) and `politics.gd` (a mayoral campaign with polls, scandal and favors) are the two endgame sinks. State is `biz.fx`.
- `business.gd`, `biz_options.gd`, `production.gd`, `delivery.gd`: buying and selling goods, prices with named causes, storage, bills, the loan shark, production lines, and the delivery van. Every action has options with their own risks.
- `turf.gd`, `rival_ai.gd`, `heat_case.gd`, `endgame.gd`: territory, rival gangs' moves, the detective's case against you, and the endings.
- `shops.gd`, `property.gd`: six stores (deli gifts, tailor suits, barber, tattoo, gun shop, furniture) and phone-bought buildings that pay rent. `ShopPanel` (`scripts/ui/shop_panel.gd`) is the one list window for all of them, the car lot and the phone's Cars/Homes apps.
- `inventory.gd` (+ `ui/inventory_panel.gd`, key I): guns and vests on you, in the car trunk (size from car stats), in the hideout stash, and on crewmen (lowers their job risk words). Traffic stops can seize trunk guns. Other systems hand out guns with `Inventory.add(game, "pistol")`.
- `casino.gd`, `poker.gd`, `cars.gd`, `rites.gd`, `weather.gd`, `schedule.gd`, `chatter.gd`: the casino and poker, cars and the garage, apartment/funerals/police desk, weather, and a living cast.
- `scripts/view/`: all drawing. `scripts/ui/`: HUD, panels, dialogue, phone. All writing lives in `content/*.json`.

## Tests
Each `tests/test_*.gd` runs headless. Most run as a `Driver` autoload in a copy of the project: add `Driver="*res://tests/test_x.gd"` under `[autoload]` and run `godot --headless`. A few (crew, crews, crew_life) run with `godot --headless -s tests/test_x.gd`. All GDScript must be explicitly typed, because Godot 4.8 treats Variant-inferred `:=` as an error.

## Dev flags
- `Game.MULTI_FAMILY` (scripts/world/game.gd, default false): true brings back the family choice and the Kim/Hernandez openings. Code is kept, only gated; their tests run only when it is on. Old saves still load.
- `Crew.ABILITIES` (scripts/world/crew.gd, default false): special abilities (player and crew Ultimates) are off: no picker, no risk effects, no text. Data and saves are kept; their tests run only when it is on.
- `Game.DEV_ARENA` (default true, temporary): title button "[TEST] Arena" opens a room-to-room combat test (`scripts/dev/arena.gd` view + `arena_sim.gd` rules, `scenes/arena.tscn`). Agents call `Arena.start(get_tree(), config)` or drive `ArenaSim` headless (`tests/test_arena.gd`). Keys are listed at the top of arena.gd. Delete those files, the title button and the flag to remove it.
