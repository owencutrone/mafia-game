# Business Empire (no story): design and build plan (Dec 23)
Owen: the business end IS the game. Start in a trailer selling cheap junk, grow to several huge warehouses, tens to hundreds of employees, rule the city. Keep the Made Man art, UI and the nice building interiors. Casino stays, ownable, late game.

## Entry
Title: "Business Empire" (top button) -> Perro.start_empire() -> PerroBiz.start("E"). Story mode stays second. Save = a normal perro save with p2.ending "E", so every existing Part 2 system is live (fronts, law, turf, heat, nightclub, casino, endgames).

## Growth arc (each step changes the place on screen and the staff count)
1. Trailer: $300, Kee, a beater. Sell cheap junk (cigarettes, stereos). Goal: $1,000.
2. Corner stall / van route: first hire, first delivery. Goal: $5,000.
3. Small shop + laundromat front. Goal: first warehouse ($25k).
4. Warehouse 1 -> 3: production lines, 10+ staff, rivals notice (peace ends week 3).
5. Fronts, laundering, officials, turf control, clubs.
6. Casino (own it; games, house edge, staff, security, laundering, raids).
7. Tower / city hall / kingpin endings (Endgame.PATHS). Lose: raids x3 = Taken Down, 3 broke weeks = Bankrupt.
Daily loop: buy/produce, sell, hire/pay, launder, expand, handle events (rival, raid, newspaper). Weekly: bills, report, goals.

## Work areas (helper threads), fix order from design/slop-list.md
A UI cleanup: one news strip, drop stale Week 1 banner, panel ~85% window, fixed height, grouped tabs with icons, greyed buttons with reasons.
B Pictures: product tiles, crew portraits on Hire, property cards, cutaway readable, money feedback.
C Money scale + progression: a visible goals ladder (Empire tab) from $300 to first warehouse to casino; rebalance prices.
D Scale of staff: tens to hundreds of employees (headcount, payroll, groups, managers) and multiple big warehouses.
E Names: remove Made Man leftovers in perro games (Deluca, El Triangulo, Vaughn, chop-shop news).
F City map: owned-property markers, crew/trucks visible; walk-in shops/offices as main play spaces.
G Casino ownership.
H Playtest bot + critic loop on the real screen for the E start.

Status: entry + E start + bankrupt ending done (this PR).

## Owen's later rules (Dec 23)
- No open world: travel = a city map screen, click a destination, short animated trip with in-game time cost and the odd street event. Later a phone dispatch (send a manager) so tens of sites stay manageable.
- Money must FEEL rewarding: cash pop-ups and counters, coin sounds, a satisfying daily profit tally, milestone fanfares (first $1k, first hire, first warehouse), streak bonuses, big payout moments. Reuse existing audio and UI kits.
- Build around the walk-in building interiors (shops, fronts, homes, offices); keep all existing art styles.
- Reference feel: the Basement-style cutaway sim (research/pixel-art-and-basement.md, pixel-art-masters.md): cutaway rooms, worker sprites, buy/sell bar, shop tray, own item icons. Check the project chat for other reference videos.
- Slop list (design/slop-list.md) is the UI fix order.

## Daily opportunity deck (Dec 23, scripts/world/biz_deck.gd, tests/test_biz_deck.gd)
22 cards (tips, bulk deals, sealed-crate gamble, cop envelope, supplier betrayal, candidates with personality, celebrity, rival bulk offer, blackout, walkout, investor, charity, reporter, mayor's aide...). Each has a growth-stage range (Warehouses.stage); money is a share of BASE (last 7 days' takings, floored per stage) so it scales from trailer to empire. 40% chance a day, one card at a time, 9-day cooldown per card, 1 quiet day after, expires in 3 days. Shows on every business tab. Buff = temporary sell-price multiplier (Business.price). Fronts-side events stay in fx_events.gd. Screens: tools/deck_shots.gd.
