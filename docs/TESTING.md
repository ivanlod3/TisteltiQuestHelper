# Testing

## 1.0.2 containment

The 1.0.1 enhanced engine contract remains in history, but is not the shipping contract for this containment build. CI verifies the unmodified tracker path with the pinned native references plus a strict no-native-writes guard; normal independent tests remain. This is not a live taint simulator. Reproduce level-up in combat and Edit Mode before considering the incident resolved.

## 1.0.1 compatibility update

CI exercises both reviewed Forever builds (71139 and 71309) with their pinned native references on Lua 5.1 and 5.4. Unknown builds, versions and interface numbers must be rejected. Live 71309 testing remains pending.

## Previous release: 1.0.0

The original-instance engine is enabled by default; a saved opt-out from revision 2 onward remains respected. CI runs both the ordinary regression suite and the native identity contract against the pinned Forever 71139 source, on Lua 5.1 and 5.4. The older testing notes below are historical. The 1.0 engine keeps the exact build gate and combat restrictions. 0.7.67 user playtesting supports promotion, but does not certify live taint safety or rule out intermittent overlap with lateral action bars. Use `/tqhdiag` snapshots and `/qh perf` before reloading if a problem occurs.


Run `python3 scripts/test.py --lua lua5.1` or `--lua lua5.4`.
The default suite checks all TOC-loaded Lua files, status, stable sorting, reversible watch swaps, diagnostics, geometry/search, detached native quest item alignment, mass journal updates without false progress, recycled highlight guards and empty turn-in recovery.

The optional native-engine harness needs four local reference files from the client being tested: `MixinUtil.lua`, `Blizzard_ObjectiveTrackerModule.lua`, `Blizzard_QuestObjectiveTracker.lua`, `Blizzard_ObjectiveTrackerContainer.lua`. These are not bundled.

```sh
python3 scripts/test.py --lua lua5.1 --native-reference /path/to/local/reference
```

The local G8 build passed 9 groups on both Lua 5.1 and 5.4 (18 executions), including this optional native harness. The empty-result regression fails against G7 and passes against G8. Tests cover zero matches at activation, matches disappearing between reads, the last quest being turned in or becoming incomplete, combat deferral, failed restoration, and recovery after reload.

Live checks on Forever 1.60.1 build 71037 verified search X and magnifier, both blur preferences, no placeholder overlap, native tracker alignment/paging, and empty turn-in messages while the tracker remains visible. The public package changes only version/attribution metadata and documentation from G8; its runtime tests are rerun during packaging.

The obsolete auxiliary-row harnesses (`test_v51_layout.lua`, `test_v51_overflow.lua`) have been removed. New regression coverage is in `test_native_geometry.lua` and `test_recent_progress.lua`.

## Pending in-client verification for this branch

The native-only presentation and taint behaviour require a real Forever 1.60.1 session. The historical build-height strategy (32768) has been removed. Static Lua tests do not certify protected-frame safety. On a disposable copy of the addon, use `/tqhdiag start`, change page, fold/unfold zones, search, enter/leave combat, and `/tqhdiag stop` then `/tqhdiag export` **before reload**. Inspect `ItemButton` parent/anchors/rect and `RECENT` reasons; test multiple simultaneously tracked item-objective quests. If unrelated wheel handlers exist, verify a single wheel notch changes only one page step and does not also scroll another control. Do not modify live addon files while playing.

## Performance validation

Use `/qh perf reset`, stand still for 60 seconds, then `/qh perf`. Repeat while moving, collecting one quest item, scrolling, filtering and leaving combat. Compare event counts, native journal reads/cache hits, render attempts, anchor/height/clamp writes, texture writes and Baganator refreshes. Stable native geometry must not cause repeated quest anchor writes. A native rebuild may require reapplying anchors even when quest data are unchanged. Keep /tqhdiag disabled for representative measurements. The shared read cache is event-invalidated with a 350 ms maximum age; the reversible turn-in watch swap deliberately retains fresh reads for safety. The tracker must perform zero container-height, tracker-height and clamp writes.

### Native-only presentation

The beta.4 report showed 29,425 renders and 39,298 height writes in 617 seconds. The artificial expansion and its feedback protection have been removed, not tuned. TrackerZones now uses one native post-layout hook plus explicit UI actions and combat recovery; the viewport module is read-only and has no subscriptions. Other modules retain independent data events. The turn-in filter still explicitly changes watches when selected by the user; scrolling, grouping and searching never do. The wheel only pages blocks already constructed by Blizzard. Missing native rows are not fabricated and cannot be recovered by this presentation-only approach. Optional native-engine harness now checks the native construction limit instead of expecting expansion to 23 rows. Its required client reference files are not bundled.

`/qh perf` opens a selected, copyable text window (Ctrl+C, or Ctrl+A then Ctrl+C); `/qh perf reset` resets counters and the bounded trace. TQHPERF/2 includes origin request/render counts (coalesced origins are inclusive), options, capacity geometry, rates and the first 24/last 64 trace records. It records actual geometry writes, native clamp/resize and render sources without polling. Use the compact perf report rather than `/tqhdiag start` for representative measurements.

### Bounded presentation with wheel disabled
The native viewport is mandatory for all custom layouts, including fold/unfold with trackerScrollBeta=false. Overflow activates a compact previous/next control; the option only controls the mouse wheel. No native height or clamp writes. If a single row cannot fit or the viewport is unreadable, restore Blizzard's original presentation. Regression covers repeated folding and access to all existing rows with the wheel disabled.

### Automatic overflow wheel
The visible area is bounded by the actual native module height. Overflow automatically enables whole-row wheel navigation, even with legacy trackerScrollBeta=false. When content fits, restore prior wheel state. No pager when the wheel is available; previous/next remains a fallback only for protected/occupied wheel targets. No native dimensions, reparenting or watch changes. Regression covers wheel on/off legacy preferences, all rows reachable, and repeated fold/unfold.

### Item button visibility and unit menu safety
For each native row, hide independently parented, non-protected item buttons only if shown; restore only addon-owned hidden state with matching quest ID, button and parent. Child buttons inherit row visibility. Regression covers folding, search, wheel, native re-show, replacement and disabling presentation. Do not extend unit menus during instances, combat or secret/unknown safety checks; commands remain. Real client taint and protected item buttons still require validation.

### Experimental immediate native presentation
On clients with EndLayout, the existing secure post-hook applies the complete visual presentation synchronously. The LayoutContents fallback remains deferred; other requests still use the existing scheduler. No changes to the native event stream, geometry budgets, watched IDs, hooks or alpha. The geometry regression holds timers pending during a native rebuild of a folded zone and asserts that rows and external item buttons are hidden before the next frame. The optional native harness checks visible blocks against the current page before draining callbacks. Actual client taint, performance and visual flicker remain live-test requirements.

### Native accordion experiment (replaces visual compaction)
Misiones and Profesión share the original container and native SetCollapsed. Secure post-hooks reconcile competing expanded modules synchronously after a native opening; initial startup prefers Misiones, subsequent openings select the requested module. Both may be collapsed. No anchor/height/alpha writes, direct Update/MarkDirty calls, new events or timers. The original native setter schedules the native layout. Restricted or protected contexts fail closed; mutual exclusion is restored at the next existing safe lifecycle boundary, not guaranteed inside a native setter or combat. Profession layout is entirely native; there is no custom deferred repositioning to flash. Immediate quest presentation remains unchanged. Regression covers startup, rapid switches, both closed, no duplicate hooks, combat/secret recovery and distinct containers. Real-client safety and native header availability remain to verify.

### Experimental bounded zone heading allowance
Only the additional heading pixels actually needed may extend the quest module, through native SetHeightModifier/ClearHeightModifier with a dedicated key. The base measurement excludes that key; all other modifiers remain intact. The grant is limited by the native available height and the container's physical slack after all displayable modules, spacing and padding (including a collapsed profession header reserve). Existing sibling EndLayout and container OnSizeChanged post-hooks re-evaluate only when the allowance changes, without requesting native layouts. Unknown or unobserved modules disable the allowance; protected contexts defer mutation. No parent size/clamp, native contentsHeight/availableHeight, watches or native method replacements. Tests cover 200 stable iterations, sibling growth, resize, restoration and unknown geometry. Actual protected-frame behavior and indirect layout effects require in-client verification. This does not construct additional native blocks.

### 0.7.54 exact-fit regression
Native quest spacing is between blocks, not after the final row. Full-content measurement and per-page quest fit checks exclude the trailing gap while placement preserves spacing for subsequent rows. Tests cover sorting a list that exactly fits the native viewport and the same list with one zone heading and its exact allowance. No changes to height modifier or accordion policy.

### 0.7.55 native-slot sorting
Sorting without grouping or filtering reconstructs the saved native block chain and permutes only the managed quests using its original slot offsets. No second paging decision, no height extension, and no loss of already-built native rows if the computed viewport differs from the native extent. Ambiguous, disconnected or protected chains fall back to original native presentation. Regressions reproduce a viewport smaller than the visible native chain and nonuniform native slot offsets. Grouped and filtered presentation retain existing bounded paging.

### 0.7.56 grouped native footprint
Complete unfiltered lists use the verified native chain for grouping as well as pure sorting. The viewport baseline is the larger of the native block extent and the read-only frame viewport. Only the actual granted header modifier is added. Grant calculation reserves the verified native footprint if larger than the physical module. Partial/group-folded/filter paths retain their previous bounded paging. Performance report includes headers.requested, applied, limit, nativeExtent, reason. Real-client grant and geometry remain to verify.

### 0.7.57 combat freeze
Test entering combat with a visible zone heading, attempting to fold and scroll, native EndLayout during combat, repeated native repaint, and restoration on leaving combat. Native anchors and height must not be written by the addon during combat. Real-client protected-action and taint validation remains required. The heading allowance is intentionally not cleared during combat.

### 0.7.58 stale native layout
The native tracker may stop rebuilding even though journal events continue. Simulate removing a watched quest while its native block remains used: grouping must fall back and preserve current quest visibility. Counters native.quest.MarkDirty, native.quest.BeginLayout, native.quest.EndLayout and native.container.Update record successful native calls, not attempts; no forced updates, events or polling. The fallback cannot repair a stalled Blizzard update pipeline. Client validation required.

### 0.7.59 native geometry isolation
The former unmanaged-block offset read live GetTop coordinates, including blocks anchored to addon-displaced quest frames. Repeated rendering must not use those coordinates. Test mixed used-block templates with a dependent anchor over 50 renders, native visibility fallback, and recovery when the native list is clean. A native update exception can leave DirtiableMixin.dirty true because cleanup follows the callback. Report dirty flags outside combat only; never reset native dirty or call Update from addon code. Actual stuck state and the source of the exception require in-game confirmation.
