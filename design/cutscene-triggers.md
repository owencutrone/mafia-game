# Cutscene triggers

A story scene fires only when ALL hold: Santoro story, chapter card shown, its `ready()` condition (story step / lesson / chapter),
it is next in ORDER, none already played today (after ch.1), the player is on the city map, stopped for 0.5s (never mid-drive),
and standing within 7 tiles of the scene's place (`StoryScenes.AT`). On start the game clock is set to the scene's time of day;
hours inside the scene advance the clock; `SLEEPS` scenes end with sleep (next morning).

| Place | Scenes |
|---|---|
| Nonna Lucia's | c1_meet_nicky, c2_sal_fight, c2_nonna_night, c2_uncle_frankie, c2_cousin_joey, c2_cousin_angie, c3_gun_range, c3_sunday_dinner, c3_offer, c3_leave_goodbye, p2_vince_funeral |
| Pier 9 (docks) | c1_pier9_handoff, c1_last_run, c1_alley, c2_napkin_map, c2_vince_casserole, c3_donna_books, c4_planning, c4_vince_before_heist, c4_heist_crash, c4_dawn_ending |
| Gino's Pizzeria | c1_vince_and_paulie, c3_tony_risk, c4_gino_gear |
| Rosie's Diner | c2_ray_diner, c4_ray_tip |
| Church / Club / Bathhouse / Karaoke / Produce | c1_dom_envelope / c2_rosa / c2_pastel_bathhouse / c3_sitdown_dooho / c2_mateo_border |
| Your apartment | c3_night_walk, p2_vince_arrives |

Other: c1_dish_pit = new game (title); c4_briefing_watch = heist launch. Mourning/funeral scenes: day after a death, stopped on the map.
Calls and texts: a text never shows while a call rings (it waits until the call ends); no text tells you to pick up a call.
Test: tests/test_story_triggers.gd.
