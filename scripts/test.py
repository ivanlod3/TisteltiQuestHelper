"""Portable Lua regression suite; no game access or installed-addon writes."""
from pathlib import Path
import argparse
import subprocess
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / 'TisteltiUtils_QuestHelper'

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--lua', default='lua')
    parser.add_argument('--native-reference', type=Path)
    parser.add_argument('--identity-contract', action='store_true',
                        help='Run the native identity and compatibility contract.')
    parser.add_argument('--method-identity-contract', action='store_true',
                        help='Require unchanged native methods; fails on the 1.0.1 engine. Does not certify live taint safety.')
    args = parser.parse_args()
    if args.identity_contract and not args.native_reference:
        parser.error('--identity-contract requires --native-reference')
    if args.method_identity_contract and not args.native_reference:
        parser.error('--method-identity-contract requires --native-reference')
    # Lua 5.1 uses unpack; 5.4 uses table.unpack. Normalize only in the harness.
    command = [args.lua, '-e', 'unpack=unpack or table.unpack; table.unpack=table.unpack or unpack']
    toc = ADDON / 'TisteltiUtils_QuestHelper.toc'
    runtime = [line.strip() for line in toc.read_text().splitlines() if line.strip() and not line.startswith('#')]
    lua_files = [f for f in runtime if f.endswith('.lua')]
    xml_files = [f for f in runtime if f.endswith('.xml')]
    assert len(lua_files) + len(xml_files) == len(runtime)
    code = ';'.join('assert(loadfile(' + repr(str(ADDON / f)) + '))' for f in lua_files)
    subprocess.run(command + ['-e', code], check=True)
    for f in xml_files:
        ET.parse(ADDON / f)
    print(f'PASS syntax: {len(lua_files)} Lua modules and {len(xml_files)} XML files', flush=True)
    cases = [
        ('test_filter_incomplete.lua', [ADDON]),
        ('test_diagnostics.lua', [ADDON]),
        ('test_empty_filter.lua', [ADDON]),
        ('test_v51_status.lua', [ADDON/'QuestHelper_Status.lua', ADDON/'QuestHelper_TurnInFilter.lua']),
        ('test_v51_sort.lua', [ADDON/'QuestHelper_TrackerSort.lua']),
        ('test_v51_filter_swap.lua', [ADDON/'QuestHelper_Status.lua', ADDON/'QuestHelper_TurnInFilter.lua']),
        ('test_native_layout_plan.lua', [ADDON]),
        ('test_tracker_accordion.lua', [ADDON]),
        ('test_recent_progress.lua', [ADDON]),
        ('test_quest_state.lua', [ADDON]),
        ('test_capacity_feedback.lua', [ADDON]),
        ('test_header_space.lua', [ADDON]),
        ('test_manual_menu_safety.lua', [ADDON]),
        ('test_addon_compartment.lua', [ADDON]),
        ('test_config_defaults.lua', [ADDON]),
        ('test_owned_contract.lua', [ADDON]),
    ]
    # Legacy post-layout geometry assertions are archived in the 0.7.61 tag.
    # Native reference integration is mandatory in CI.
    if args.native_reference:
        for filename in ('FunctionUtil.lua','Blizzard_ObjectiveTracker.lua','Blizzard_ObjectiveTrackerManager.lua','Blizzard_ScenarioObjectiveTracker.lua','Blizzard_MawBuffs.lua','MixinUtil.lua','Blizzard_ObjectiveTrackerModule.lua','Blizzard_QuestObjectiveTracker.lua','Blizzard_ObjectiveTrackerContainer.lua','Blizzard_ObjectiveTrackerShared.lua','Blizzard_ProfessionsRecipeTracker.lua','Blizzard_ObjectiveTrackerQuestPOIBlock.lua','POIButton.xml','MenuVariants.lua','ListTemplates.xml'):
            if not (args.native_reference / filename).is_file():
                parser.error('Missing native reference: ' + filename)
        cases.append(('test_native_engine.lua', [ADDON,args.native_reference.resolve()]))
        cases.append(('test_native_engine.lua', [ADDON,args.native_reference.resolve(),'--enumeration-prototype']))
        if args.identity_contract:
            cases.append(('test_native_engine.lua', [ADDON,args.native_reference.resolve(),'--identity-contract']))
        cases.append(('test_native_dirty_path.lua', [args.native_reference.resolve()]))
        if args.method_identity_contract:
            cases.append(('test_native_engine.lua', [ADDON,args.native_reference.resolve(),'--method-identity-contract']))
    for name, paths in cases:
        subprocess.run(command + [str(ROOT/'tests'/name), *map(str,paths)], check=True)
        print('PASS ' + name, flush=True)
    print(str(1 + len(cases)) + ' test groups passed')

if __name__ == '__main__':
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
