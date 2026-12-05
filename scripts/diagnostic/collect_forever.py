#!/usr/bin/env python3
"""Read-only evidence collector. Never writes to WoW, Config.wtf or SavedVariables."""
import argparse, csv, hashlib, io, json, re, zipfile
from datetime import datetime, timezone
from pathlib import Path

def sanitize(text):
    # Preserve complete event/stack structure, including timestamps and code lines.
    text = re.sub(r'([A-Za-z]:[\\/]|/home/)[^\s\r\n]*', '<LOCAL_PATH>', text)
    text = re.sub(r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b', '<EMAIL>', text, flags=re.I)
    text = re.sub(r'\b(?:\d{1,3}\.){3}\d{1,3}(?::\d+)?\b', '<IP>', text)
    text = re.sub(r'\bPlayer-\d+-[0-9A-Fa-f]+\b', '<PLAYER_GUID>', text)
    text = re.sub(r'(?<=<table: )[0-9A-Fa-f]+(?=>)', '<ADDRESS>', text)
    return text

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--client', type=Path, required=True, help='Exact _forever_ directory')
    parser.add_argument('--output', type=Path, required=True, help='ZIP outside the installation')
    args = parser.parse_args()
    client, output = args.client.resolve(), args.output.resolve()
    if not (client/'Wow.exe').is_file(): parser.error('Wow.exe not found in --client')
    if output.is_relative_to(client.parent): parser.error('Output must be outside the WoW installation')
    if output.exists(): parser.error('Refusing to overwrite an existing archive')
    payload = {}
    inventory = {'captured_utc':datetime.now(timezone.utc).isoformat(), 'read_only':True,
                 'logs':[], 'build_rows':[], 'cvars':{}, 'addon_files':[]}
    build = client.parent/'.build.info'
    if build.is_file():
        rows = list(csv.reader(io.StringIO(build.read_text()), delimiter='|'))
        keys = [k.split('!')[0] for k in rows[0]]
        for row in rows[1:]:
            record = dict(zip(keys,row))
            inventory['build_rows'].append({k:record.get(k) for k in ('Active','Version','Product')})
    config = client/'WTF/Config.wtf'
    if config.is_file():
        for line in config.read_text(errors='replace').splitlines():
            match = re.fullmatch(r'SET (taintLog|scriptErrors) "([^"]*)"',line)
            if match: inventory['cvars'][match[1]] = match[2]
    for name in ('taint.log','taint.log.old','General.log','General.log.old','FrameXML.log'):
        f=client/'Logs'/name
        if not f.is_file(): inventory['logs'].append({'name':name,'present':False});continue
        before=f.stat(); data=f.read_bytes(); after=f.stat()
        inventory['logs'].append({'name':name,'present':True,'bytes_read':len(data),
            'sha256_original':hashlib.sha256(data).hexdigest(),
            'changed_while_reading':(before.st_size,before.st_mtime_ns)!=(after.st_size,after.st_mtime_ns)})
        payload['logs/'+name]=sanitize(data.decode('utf-8',errors='replace')).encode()
    addon=client/'Interface/AddOns/TisteltiUtils_QuestHelper'
    if addon.is_dir():
        for f in sorted(addon.rglob('*')):
            if f.is_file() and not f.is_symlink():
                data=f.read_bytes();rel=f.relative_to(addon).as_posix()
                inventory['addon_files'].append({'path':rel,'sha256':hashlib.sha256(data).hexdigest()})
                payload['installed-addon/'+rel]=data
    payload['inventory.json']=(json.dumps(inventory,indent=2)+'\n').encode()
    payload['READ-ME.txt']=('Read-only collection. No SavedVariables, credentials, CASC keys or account logs.\n'
        'Missing/empty logs are recorded, not reconstructed. Live log reads may not be atomic.\n'
        'Automated redaction is limited: review before public redistribution. No files are uploaded.\n').encode()
    output.parent.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(output,'x',zipfile.ZIP_DEFLATED) as z:
        for name,data in sorted(payload.items()):z.writestr(name,data)
    print(output)
if __name__=='__main__': main()
