"""Distribuciones físicas de valores explícitos por ruta, sin duplicar plantillas."""
from concurrent.futures import ThreadPoolExecutor
from collections import Counter, defaultdict
from pathlib import Path
import json
import math
import auditoria_romfs as rom

out = Path(__file__).resolve().parents[1] / "docs/fisica_local"
out.mkdir(exist_ok=True)
seen = set()
numeric = defaultdict(list)
flags = defaultdict(Counter)
pairs = Counter()
families = Counter()
errors = []

def collect(entries):
    for path,raw in entries:
        if not path.startswith("Phive/") or not path.endswith(".bgyml") or path in seen:
            continue
        seen.add(path)
        family = path.split("/")[1]
        if family not in ("RigidBodyEntityParam","CharacterMatterRigidBodyParam",
                          "CharacterControllerParam","ClothReaction","RigidBodySensorParam"):
            continue
        data = rom.byml(raw)
        families[family] += 1
        for field,value in data.items():
            group = family + "." + field
            if type(value) in (float,int) and math.isfinite(value):
                numeric[group].append(value)
            elif isinstance(value,bool) or (field in ("MotionType","BuoyancySettingMethod",
                                                     "ComAssignMode","ApplyForcePoint") and isinstance(value,str)):
                flags[group][str(value)] += 1
        if family == "CharacterMatterRigidBodyParam":
            for a,b in (("Mass","MassForWater"),("ContactMassScalePushedCharacter","ContactMassScalePushedObject")):
                if a in data and b in data:
                    pairs[a + ("_igual" if data[a]==data[b] else "_distinto")] += 1

collect((p.relative_to(rom.root).as_posix(),p.read_bytes()) for p in (rom.root/"Phive").rglob("*.bgyml"))
packs = [rom.root/"Pack"/name for name in ("ResidentCommon.pack.zs","Bootup.Nin_NX_NVN.pack.zs")]
packs += sorted((rom.root/"Pack/Actor").glob("*.pack.zs"))
with ThreadPoolExecutor(max_workers=5) as pool:
    for start in range(0,len(packs),64):
        group = packs[start:start+64]
        for p,raw in zip(group,pool.map(Path.read_bytes,group)):
            try:
                collect(rom.sarc(rom.unpack(raw)))
            except Exception as exc:
                errors.append([p.name,str(exc)])
        if start % 2048 == 0:
            print(start,flush=True)

def stats(seq):
    values = sorted(seq)
    return dict(n=len(seq),ceros=seq.count(0),unos=seq.count(1),
                percentiles={str(p):round(values[round((len(seq)-1)*p/100)],6) for p in (0,10,50,90,100)})

report = dict(rutas=len(seen),familias=families,pares=pairs,opciones=flags,errores=errors,
              distribuciones={k:stats(v) for k,v in numeric.items()})
(out/"parametros.json").write_text(json.dumps(report,indent=2,sort_keys=True),encoding="utf-8")
print(len(seen),pairs,len(errors))
