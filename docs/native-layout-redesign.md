# Native layout 0.7.62 experimental

Native-derived quest module in the original container. Original global tracker identity retained; its registered events are suspended only while the replacement is attached. Native quest item and POI templates and original quest callbacks. Zone headings and empty-search rows constructed inside enumeration, not after EndLayout. Real scroll child bounded by native allocation, accounting for sibling module heights and padding. Existing reversible turn-in watch swap remains unchanged. Recent title-background decoration is retained.

Reference: Gethe/wow-ui-source forever commit d9c22e32cb240afb82bb2ecefbb78ef935333f59, message 1.60.1 (71139), Blizzard_ObjectiveTracker source files. Forever Quest Pins and Magic Quest Tracker are architectural references; no GPL addon source incorporated.

Acceptance: seven sort modes, folding, search including empty result, turn-in filter, wheel, native quest/POI/item callbacks, professions and accordion, highlights, diagnostics, unchanged non-tracker features. No fallback just because an item exists. Restricted dependencies defer changes, leaving the current generation visible. Structural attachment/detachment only outside combat.

Limitations: add-on-created instances of Blizzard templates cannot prove hardware action security or taint in a Lua harness. Test live: item use and cooldown, log index changes, new/recycled quests, map, context menus, combat entry/exit, professions, UI scale/Edit Mode, real wheel dispatch, gamepad transition and conflicts. Keep main unchanged; experimental only.
