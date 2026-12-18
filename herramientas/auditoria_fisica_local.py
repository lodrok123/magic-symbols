"""Lectura local de configuraciones. Emite recuentos, no recursos ni geometrías."""
from collections import Counter, defaultdict
from pathlib import Path
import hashlib
import json
import re
import auditoria_romfs as rom

out = Path(__file__).resolve().parents[1] / "docs/fisica_local"
out.mkdir(exist_ok=True)
counts, packages, components = Counter(), Counter(), Counter()
fields, shapes, modes, links = defaultdict(Counter), Counter(), Counter(), Counter()
examples, errors, conflicts = {}, [], set()
seen, common = {}, {}
combinations = Counter()
body = "RigidBodyEntityParam"
sample = re.compile(r"^(Obj_RaftWood|FldObj_WindmillWheel|SpObj_WindGenerator|Obj_BoxIron|Obj_BoxWood|Obj_Barrel|Obj_TreeBroadleaf|AsbObj_WoodSquare|SpObj_Cart|SpObj_FloatingStone|SpObj_Spring|SpObj_Balloon|SpObj_TiltingDoll|SpObj_LiftGenerator)")

def parents(path, records, visited=()):
    if path in visited:
        links["ciclo"] += 1
        return {}
    data = records.get(path, common.get(path))
    if data is None:
        links["ausente"] += 1
        return {}
    parent = rom.ref(data.get("$parent"))
    if not parent:
        return data
    links["salto"] += 1
    return parents(parent, records, visited + (path,)) | data

def read(name, entries):
    records, groups, comp = {}, set(), set()
    for path, raw in entries:
        if path.startswith("Component/"):
            comp.add(path.split("/")[1])
        if not path.startswith("Phive/") or not path.endswith(".bgyml"):
            continue
        group = path.split("/")[1]
        groups.add(group)
        try:
            data = rom.byml(raw)
            if not isinstance(data, dict):
                raise ValueError("raíz no estructurada")
        except Exception as exc:
            errors.append([name, path, str(exc)])
            continue
        records[path] = data
        digest = hashlib.sha256(raw).digest()
        if path in seen:
            if seen[path] != digest:
                conflicts.add(path)
            continue
        seen[path] = digest
        counts[group] += 1
        fields[group].update(data.keys())
        if group == "ShapeParam":
            shapes.update(k for k in data if k not in ("AutoCalc", "$parent"))
        if group == body:
            modes[str(data.get("MotionType", "sin valor directo"))] += 1
            combinations[(int("WaterFlowScale" in data), int("WaterResistanceScale" in data))] += 1
    if name.startswith("@"):
        common.update(records)
        return
    packages.update(groups)
    components.update(comp)
    for path, data in records.items():
        if path.split("/")[1] != body:
            continue
        effective = parents(path, records)
        if sample.match(name) and path.split("/")[-1].startswith(name + "_"):
            selected = ("MotionType","Mass","BuoyancySettingMethod","DensityForBuoyancy",
                        "WaterFlowScale","WaterResistanceScale","ComAssignMode","MotionProperty")
            examples.setdefault(name, []).append({k:round(v,5) if isinstance(v,float) else v
                                                  for k,v in effective.items() if k in selected})

for pack in ("ResidentCommon.pack.zs", "Bootup.Nin_NX_NVN.pack.zs"):
    try:
        read("@" + pack, rom.pack(pack))
    except Exception as exc:
        errors.append([pack,str(exc)])
read("@externos", ((p.relative_to(rom.root).as_posix(), p.read_bytes())
                   for p in (rom.root/"Phive").rglob("*.bgyml")))
actors = sorted((rom.root/"Pack/Actor").glob("*.pack.zs"))
for i, path in enumerate(actors):
    if i % 2000 == 0:
        print(i, len(actors), flush=True)
    try:
        read(path.name[:-8], rom.pack(path))
    except Exception as exc:
        errors.append([path.name,str(exc)])
report = dict(paquetes=len(actors), rutas_unicas=len(seen), conflictos=len(conflicts),
              por_tipo=counts, paquetes_por_tipo=packages, campos_directos=fields,
              formas=shapes, movimientos=modes, enlaces_cuerpos=links,
              corriente_resistencia={str(k):v for k,v in combinations.items()},
              componentes_por_paquete=components, ejemplos=examples, errores=errors)
(out/"censo.json").write_text(json.dumps(report,indent=2,ensure_ascii=False,sort_keys=True),encoding="utf-8")
print(len(seen),len(errors),len(conflicts),flush=True)
