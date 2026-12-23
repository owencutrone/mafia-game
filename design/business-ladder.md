# Business growth ladder (trailer to city empire)

Code: `scripts/world/warehouses.gd` (rules), `scripts/ui/warehouse_panel.gd` (tab "Warehouses" + yard picture), test `tests/test_warehouses.gd`. State: `biz.wh` (JSON-safe).

## Rungs (Warehouses.stage)
0 Trailer hustler (storage 0) · 1 Corner dealer (lockup) · 2 Warehouse boss (warehouse) · 3 Distributor (1 depot, 10 staff) · 4 Wholesaler (2 depots, 40) · 5 Logistics baron (3, 90) · 6 Port king (5, 200) · 7 Ruler of the city (6 depots, 300 staff, morale 50+).
The tab is visible all of Part 2 (hidden in the Santo Perro story period). Buying depots needs a real warehouse (Business storage 2+).

## Depots (up to 6, bought in order)
Price / rent per week / staff cap: $80k/1.5k/24, $150k/3k/40, $350k/5.5k/60, $700k/9k/80, $1.4M/14k/100, $2.5M/22k/120 (424 staff in total). Each adds boxes of room (Business.capacity) and opens two wholesale routes.

## Staff
Hands ($250/wk, 0.4 pallets/day), foremen ($900/wk, one watches 10 hands; unwatched hands work at 40-100%), one manager per depot ($2,500/wk, +10% output, morale, less heat). Hire fee $150 each (x2 foreman, x3 manager). "Staff up" fills a depot. Shifts per depot: day, double (1.7x output, 1.5x wages, tired, more heat), closed (half wages).
Payroll and depot rent are weekly ledger lines. A short week costs 25 morale; below 50 output falls, below 15 people walk out.

## Trade
Pallet = 5 boxes. Each night staff sell pallets at 80% of street price in your 4 districts plus 2 routes per depot, always the best-paying route first. Shelf stock sells down to 30% of base; the buyer restocks (Old Marco price, minus 5% per depot) only when a pallet sells for 12% over cost (toggle on the tab). Dumping raises that route's supply (-3% price per pallet, recovers 40%/day), so more depots = more routes = more money, not more hands. Heat 0.25 x the good's heat per pallet.

## Money curve (tests print it; net per week after payroll and rent, full staff)
1 depot ~$27k · 2 ~$72k · 3 ~$135k · 4 ~$250k · 5 ~$275k · 6 ~$450k. Test fails above $600k.

## Phase 2 (PRs 473 and next)
- Raids (warehouses.gd bottom): weekly roll per depot, cops when heat is high, gangs you are on bad terms with. Answer: pay, fight (odds from guards, manager, hands), bribe captain (cops), retaliate (gangs). Unanswered = paid next night. Guards per depot: 4 levels, weekly fee, cut raid chance.
- Map: depot i stands at city place `Warehouses.PLACES[i]` (dock12, cannery, scrap, railyard, marina, docks). Owned depots get a crate pin (LandmarkPins); the place card (city.gd) offers buy-next-depot, send the manager round (+15% output tonight, +3 morale, once a day), walk the floor, staff/shifts/guards.
- Walk-in room: `DepotRooms.room(i, game)`, location "depot_<i>", workers = your hands (max 70), orange-vest foremen, white-shirt manager; closed depot is empty.
- Screenshot tools: tools/warehouse_shots.gd, tools/depot_shots.gd (Godot 4.3, xvfb-run --rendering-driver opengl3, Driver autoload).
