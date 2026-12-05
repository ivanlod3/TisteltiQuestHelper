## 1.0.3 (candidato, sin release estable)

- Separa el seguimiento ampliado en un panel con módulos, caché y pools propios para evitar contaminar los campos y métodos del tracker de Blizzard.
- Conserva el plan de zonas, orden, búsqueda, scroll de misiones y profesiones y el acordeón en las instancias propias. El tracker original sigue visible y recibe sus eventos.
- Integra Spoken mediante su API pública en las filas propias; conserva Baganator y las funciones restantes de la 1.0.1.
- Añade comprobaciones de aislamiento y conserva la integración con las dos builds fijadas. La validación en cliente y las acciones de objetos son condiciones pendientes de aceptación, no demostradas por mocks.

# Changelog

## 1.0.1 — 2026-12-05

- Restore the enhanced tracker on Forever 1.60.1 build 71309 (Interface 16001), retaining 71139 and rejecting unreviewed builds.
- Preserve all existing combat, contract and conflict guards. Published native tracker sources are unchanged between the two builds.
- Exercise both pinned builds on Lua 5.1 and 5.4. Live 71309 validation remains pending.

## 1.0.0 — 2026-12-04

- Enable the enhanced original-instance native tracker by default on fresh installations and upgrades from the previous stable release; retain existing opt-out choices from revision 2 onward and all other saved preferences.
- Promote the reviewed 0.7.67 tracker, scroll, sorting, search, zone headers, spacing, professions accordion, native quest/recipe actions, minimap settings entry and existing questing tools to the regular release.
- Retain the exact Forever 1.60.1 build 71139 compatibility gate, combat restrictions and disable/reload recovery. Automated Lua compatibility tests and user playtesting support promotion; live taint and rare positioning edge cases are not formally ruled out.
- Require the full native compatibility contract in CI on main as well as development branches.

## 0.7.67 — 2026-12-03 (experimental)

- Add a small native-relative gap before a zone header that follows a quest. Include the padding in the synthetic row's height so scrolling and layout capacity remain coherent. No extra gap between folded zones or before the first zone.
- Register the main addon settings in Forever's native AddonCompartment menu under the calendar using TOC metadata, without adding a separate minimap button or hooking the menu.
- Regression checks for multiple zones, fold/unfold, height accounting and native menu callback routing. Live visual/menu confirmation pending.

## 0.7.66 — 2026-12-03 (experimental)

- Lay out the entire zone header on the native POI column with Blizzard's AnchorBlock, then place the native menu disclosure arrow inside the row and its title relative to the arrow. No orientation-specific x-offsets or screenshot-derived positioning.
- Native arrow texture, native sizing and spacing, one clickable header, exact module-header text color. Isolate empty-search rows from zone headers.
- Regressions derive the native POI dimensions/anchors, disclosure texture/size and gap from the pinned Forever source. Check changes to native module inset while all zones are folded, and both arrow states. Live visual and combat security confirmation pending.

## 0.7.65 — 2026-12-03 (experimental)

- Align the visible left edge of the zone arrow with the native POI left edge instead of the center; compensate the two textures' different observed transparent insets. Keep all existing native anchors and zone title inset.
- Match zone title and arrow to the current native Misiones header color at full opacity. Regression covers both orientations and color; live visual confirmation pending.

## 0.7.64 — 2026-12-03 (experimental)

- Align the 12-unit zone disclosure arrow horizontally with the native 20-unit quest POI center. Preserve the existing title inset, native quest/POI/item anchors, scroll and module ownership.
- Regression checks for expanded/folded arrow alignment and diagnostic geometry for the custom arrow. Live visual confirmation pending.

## 0.7.63 — 2026-12-03 (experimental client-validation candidate)

- Original quest and profession instances remain registered with their existing headers, content objects, events, AddBlock observers and action methods. No replacement modules.
- Owned scroll viewport preserves the native width and allows POI/item lateral bleed. Existing native callbacks and third-party row children are retained; scroll option can restore the original anchors.
- Scoped native enumeration integration supports grouping, folding, search and seven sort modes. In restricted state native updates are not suppressed; unsafe presentation defers, with live security and clipping still pending.
- Add read-only diagnostic records for header/row children, clipping bounds and method security. Experimental activation requires new opt-in; reload to remove inert wrappers. Only reviewed Forever 71139 is supported.
- Automated tests are not live taint or hardware click verification. No stable release or main merge.

## 0.7.62 — 2026-12-02

- Isolated synthetic header templates from Forever's shared pools; no mouse/input changes to pooled native quest rows.
- Native-derived recipe scroll and accordion support; all recipes reachable in overflow. Cached title highlights retained in readable combat layouts. Event-driven metadata caches and consistent sort with a combat search.
- Extended pinned native regression suite: original item callbacks, cooldown/charges, log-index changes, recipe layout, reagent rows, 25-recipe overflow, search, folding and safe restoration.

- Experimental native-derived quest module for Forever 1.60.1: original quest, item, POI, header and animation templates, native container, zone rows in enumeration and real ScrollFrame.
- Existing sort modes, folding, search, ready filter and title highlights integrated. Native professions stay in the original container; the engine setting restores the stock tracker out of combat.
- No item-specific blanket fallback. Actual protected or unreadable dependencies defer a generation rather than mixing positions. Native hardware action and taint validation remain pending in the game.

## 0.7.61 — 2026-12-02

- Experimental action-first policy: never mutate native quest item buttons. Reject action-bearing or protected layouts before combat; do not write native quest geometry during combat.
- Move zone headings, pager and custom wheel onto an independent layer; hide it on fallback and combat entry.
- Bound recent highlights to the title background; suppress overlapping or unknown item geometry and clear stale combat highlights.
- Tradeoff: action-bearing trackers use native presentation; itemless rows may retain pre-combat placement until a genuine native rebuild. In-client validation required.

## 0.7.60 — 2026-11-29

- Experiment: apply safe quest block presentation during combat instead of freezing headings on entry. Preflight protected frames, ancestors, anchors, descendants and quest item buttons; reject ambiguous layouts before writing anchors.
- Retain native height modifier, accordion and structural search/input restrictions until their combat side effects are verified. Defer recovery when needed; do not request native layouts.
- Add regression coverage for genuine native combat rebuilds, folding and protected dependencies. Pending validation in WoW Forever.

## 0.7.59 — 2026-11-28

- Remove live unmanaged-block offsets from custom geometry, including the external predecessor path in native slot recovery.
- Use native presentation when mixed native blocks cannot be measured safely; clear stale presentation metrics on fallback.
- Report native quest/container dirty state and container MarkDirty completions without modifying Blizzard's scheduler.

## 0.7.58 — 2026-11-28

- Fall back to native presentation when a stale quest block is no longer in the watch list, or a nonempty page cannot draw any row.
- Observe native dirty, begin-layout, end-layout and container-update completion via secure post-hooks; never request a native update.

## 0.7.57 — 2026-11-28

- Freeze the current zone presentation on combat entry without changing native geometry or height.
- Hide only addon-owned overlays after a native combat layout invalidates their geometry.
- Suspend tracker interactions in combat and restore the presentation on exit.

## 0.7.56 — 2026-11-28

- Grouped complete lists reuse the verified native quest footprint and add only the granted header height.
- Bound the allowance against the larger of the physical native module and the verified native footprint.
- Expose requested, granted, limit, native extent and reason in performance diagnostics.

## 0.7.55 — 2026-11-28

- Preserve the original native quest footprint when only sorting; do not page already-built native blocks.
- Fall back to the native order if the original chain cannot be verified.

## 0.7.54 — 2026-11-28

Experimental branch; pending real-client validation.

- Preserve immediate quest presentation after native layout.
- Use native collapse calls to switch between quests and professions.
- Bound additional heading height by available space; no parent capacity writes.
- Exclude trailing quest spacing from full-list and page fit checks, preserving native inter-row spacing.
- Align diagnostic and TOC versions.

## 0.7.52 — 2026-11-22

First public package of the tested local G8 build.

- Preserve tracker visibility when the ready-to-turn-in filter has no matches; restore the saved tracking selection if the last matching quest is turned in or stops being ready.
- Fix search X so it clears the filter and closes the input in one click.
- Fix magnifier reopening after focus loss and respect the keep-search-on-blur preference.
- Preserve the native search placeholder behavior, preventing overlapping text.
- Retain the native tracker geometry/capacity fixes, consistent alignment, zone grouping, stable sorting and paging.
- Add public documentation, MIT license, upstream credits, automated checks and an installable release ZIP.
- Normalize the displayed version in the TOC and diagnostic labels; gameplay logic is the same as local G8.

In-game verification: Forever 1.60.1 build 71037. Automated validation: Lua 5.1 and 5.4. Earlier development notes are preserved under `docs/history` and describe historical versions, including superseded behavior.
