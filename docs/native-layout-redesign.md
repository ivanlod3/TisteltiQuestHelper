# Native layout 0.7.62 experimental

Native-derived quest and profession modules in the original container. Original global tracker identity retained; its registered events are suspended only while the replacement is attached. Native quest item and POI templates and original quest callbacks. Zone headings and empty-search rows constructed inside enumeration, not after EndLayout. Real scroll child bounded by native allocation, accounting for sibling module heights and padding. Existing reversible turn-in watch swap remains unchanged. Recent title-background decoration is retained.

Reference: Gethe/wow-ui-source forever commit d9c22e32cb240afb82bb2ecefbb78ef935333f59, message 1.60.1 (71139), Blizzard_ObjectiveTracker source files. Forever Quest Pins and Magic Quest Tracker are architectural references; no GPL addon source incorporated.

Acceptance: seven sort modes, folding, search including empty result, turn-in filter, wheel, native quest/POI/item callbacks, professions and accordion, highlights, diagnostics, unchanged non-tracker features. No fallback just because an item exists. Restricted dependencies defer changes, leaving the current generation visible. Structural attachment/detachment only outside combat.

Limitations: add-on-created instances of Blizzard templates cannot prove hardware action security or taint in a Lua harness. Test live: item use and cooldown, log index changes, new/recycled quests, map, context menus, combat entry/exit, professions, UI scale/Edit Mode, real wheel dispatch, gamepad transition and conflicts. Keep main unchanged; experimental only.

## Regression closure, 0.7.62

Additional regressions: native log-index swap in ordinary combat; removal and reacquisition of a watched quest and its right-edge item; all seven sort modes combined with search and wheel scroll; search inside folded zone; native container plus profession module and accordion with container resizing. Recipe data and actual hardware clicks are simulated. The production quest item template/attributes/click script remain untouched by the addon.

Recent highlighting now retains cached progress on a readable active native-derived generation during combat; expiry, recycling, and protected-generation suppression are covered. Quest-journal progress scans remain deferred during restricted states; new progress may therefore appear after combat. Zone/search caches are invalidated by journal events rather than rebuilt on every layout.

Remaining live acceptance (not covered by Lua mocks):
- Use several quest items during combat; verify tooltip, item identity, cooldown and charge changes, completing/removing another quest while an item remains actionable, including any genuinely protected frame. Native quest actions use quest-log indices; if protection prevents a refresh after an index change, correct item identity cannot be certified. Do not claim this is solved.
- Repeat the original overlap screenshot scenario with combat, changing objectives, quests, collapsed zones, search, scroll, and professions; verify every native action and header stays aligned.
- Test multi-recipe professions, small tracker heights, UI scale/Edit Mode, gamepad transition and other installed addons. Native profession capacity is retained; recipe overflow beyond its available area needs separate validation.
- Check zero ADDON_ACTION_BLOCKED/FORBIDDEN and no taint; compare /qh perf reset and /qh perf reports with the same gameplay workload and inspect CPU/FPS. No real-game measurements can be inferred from CI.

The experimental prerelease is an installable test build, not a declaration of live acceptance. Keep main untouched.

## Final architecture and test scope

Forever's frame pools are keyed by template, not parent (Blizzard_SharedXMLBase/Pools.lua in the pinned 71139 reference). Synthetic headers and empty-search rows therefore use an isolated virtual XML template inheriting ObjectiveTrackerBlockTemplate. No input scripts or click flags are installed on shared native quest rows. Recent decoration is released before returning a native row to the pool.

Both native-derived modules use independent real ScrollFrames and the same original container/accordion; a 25-recipe case exercises overflow, resizing, reagent rows, selection and both-module restoration. The original global frames remain intact. CI also executes the actual pinned native item mixin (SetUp, OnClick, OnUpdate, tooltip and cooldown) and native profession mixin with mocked game APIs. This is stronger than mock callback identity alone, but is not a live security test.

Release gate: all automated suites and the package must pass on both Lua versions before an experimental prerelease is created from this branch only. The prerelease remains pending live acceptance. No main merge.
