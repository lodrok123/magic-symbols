"""Recuento local de uniones en los mapas principales, sin extraer mapas."""
import json
from collections import Counter, defaultdict
from pathlib import Path
import auditoria_romfs as rom

out = Path(__file__).resolve().parents[1] / "docs/fisica_local"
out.mkdir(exist_ok=True)
report = {}
zones = ["SmallDungeon","LargeDungeon","MainField","MinusField","NormalStage","BossVehicle"]
extra = [p.relative_to(rom.root/"Banc").as_posix() for z in zones
         for p in (rom.root/"Banc"/z).iterdir() if p.is_dir() and p.name != "Merged"]
for zone in zones + sorted(extra):
    types, fields, switches, phive = Counter(), defaultdict(Counter), defaultdict(Counter), Counter()
    stages, used, errors = set(), defaultdict(set), []
    files = sorted((rom.root/"Banc"/zone).glob(("**/" if "/" in zone else "")+"*.bcett.byml.zs"))
    if not files:
        continue
    actors = 0
    for path in files:
        try:
            data = rom.byml(rom.unpack(path.read_bytes()))
        except Exception as exc:
            errors.append([path.name,str(exc)])
            continue
        stage = str(path.relative_to(rom.root/"Banc")).split(".")[0].removesuffix("_Static").removesuffix("_Dynamic")
        stages.add(stage)
        for actor in data.get("Actors",[]):
            actors += 1
            info = actor.get("Phive",{})
            phive.update(info.keys())
            for joint in info.get("ConstraintLink",{}).get("Owners",[]):
                kind = joint.get("Type","?")
                types[kind] += 1
                used[kind].add(stage)
                for section in ("ParamData","UserData","ClusterData","PivotData"):
                    for field,value in joint.get(section,{}).items():
                        key = section + "." + field
                        fields[kind][key] += 1
                        if value is True:
                            switches[kind][key] += 1
    report[zone] = dict(archivos=len(files),zonas=len(stages),actores=actors,phive=phive,
                        uniones=types,zonas_con_tipo={k:len(v) for k,v in used.items()},
                        campos=fields,activados=switches,errores=errors)
    print(zone,len(files),actors,types,len(errors),flush=True)
    (out/"uniones.json").write_text(json.dumps(report,indent=2,sort_keys=True),encoding="utf-8")
