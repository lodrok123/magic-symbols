"""Censo local de firmas de tipos. No extrae geometrías ni interpreta el solver."""
from concurrent.futures import ThreadPoolExecutor
from collections import Counter
from pathlib import Path
import re
import json
import auditoria_romfs as r

out = Path(__file__).resolve().parents[1]/'docs/fisica_local'
out.mkdir(exist_ok=True)
report = {}
tags = re.compile(rb'\b(?:hknp|hkai|hkcd|hka|hkp)[A-Z][A-Za-z0-9_]{2,64}\x00')
for folder in ('Ragdoll','NavMesh','StitchedNavMesh','Shape','StaticCompoundBody'):
    counts,types,errors = Counter(),Counter(),Counter()
    files = sorted(p for p in (r.root/'Phive'/folder).rglob('*') if p.is_file())
    with ThreadPoolExecutor(max_workers=4) as pool:
        for i in range(0,len(files),16):
            batch = files[i:i+16]
            for path,raw in zip(batch,pool.map(Path.read_bytes,batch)):
                try:
                    data = r.unpack(raw) if path.suffix=='.zs' else raw
                    counts['leidos'] += 1
                    counts['cabecera_phive'] += int(data.startswith(b'Phive'))
                    found = {match[:-1].decode('ascii') for match in tags.findall(data)}
                    counts['con_marcadores'] += bool(found)
                    types.update(found)
                except Exception as exc:
                    errors[type(exc).__name__]+=1
    report[folder] = dict(archivos=len(files),lectura=counts,marcadores=types,errores=errors)
    print(folder,counts,errors,flush=True)
    (out/'binarios.json').write_text(json.dumps(report,indent=2,sort_keys=True),encoding='utf8')
