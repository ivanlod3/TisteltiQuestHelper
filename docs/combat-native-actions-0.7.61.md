# 0.7.61 experimental — combat/action safety

## Root causes
0.7.60 permits custom row writes in combat while the height modifier and sibling layout remain restricted. Failed preflight can leave stale headings or mixed generations. Item buttons were moved by ClearAllPoints/SetPoint and hidden directly or indirectly. Successful pcall does not prove security. Recent textures used OVERLAY and extended beyond title bounds.

## Changes and rationale
- TrackerZones: fail closed on any item-button reference (including hidden/unknown) or protected/unverifiable active dependency, before custom layout. Remove direct item mutators. No native row writes in combat/secret states. Never request native layouts or mutate watches.
- Independent overlay: UIParent-only parent and anchor; copy readable native coordinates and scale. Hide headings/pager and disable addon wheel on fallback/entry. Native mouse input is not modified.
- Recent: exact title bounds on BACKGROUND, no external edge. Suppress overlapping/unknown item rectangles, clear stale decoration during combat and restore safe highlights afterward.
- HeaderSpace, NativeCapacity, Accordion: keep their existing restrictions; clear owned height allowance outside combat when falling back.

## Tradeoffs and residual risks
Custom ordering, folding, search filtering and paging are unavailable in native-only mode, including item-bearing trackers out of combat. An itemless pre-combat layout can retain its placement/visibility until Blizzard next performs a genuine native rebuild; do not claim that PLAYER_REGEN_DISABLED permits restoration of protected frames. If the client introduces a new action without a rebuild, further client testing is needed. Absolute overlay coordinates, frame layering and wheel dispatch need verification under actual UI scale/Edit Mode. Lua mocks cannot prove secure action execution or absence of taint.

## Regression
Automated: native external/child item buttons with mutators that throw; dynamic protection and simulated native rebuild; unchanged native anchor/height counts; visible click callbacks; independent overlay/wheel removed at combat entry; native-only fallback before/after combat; recovery and fold state; protected descendant; exact highlight layer and title anchors; unknown/overlap/disjoint item rectangles; recycled highlight. Existing search, scrolling, sorting, geometry, filter, capacity, accordion, diagnostics and progress suites remain enabled.

Real WoW Forever 1.60.1: reproduce the Azshara/Feralas/Pícaro/Tanaris tracker; use actual quest items in combat with active search, folded zones and scroll; complete objectives; vary cooldowns, charges, quests and professions; collapse/move tracker and change UI scale; check native tooltip, click/action, other abilities and context menus, ADDON_ACTION_BLOCKED/FORBIDDEN, taint, stale headings, highlights and icon position. Check combat entry/exit with and without native rebuild. Capture /qh perf, screenshot, client build. Do not merge to main before real-client validation.
