"""Comprobar si las celdas Merged también definen uniones. No guarda actores."""
from concurrent.futures import ThreadPoolExecutor
from threading import Lock
from pathlib import Path
from collections import Counter
import os
import json
import auditoria_romfs as rom

out = Path(__file__).resolve().parents[1] / "docs/fisica_local"
out.mkdir(exist_ok=True)
lock = Lock()
report = {}
keys = ("ConstraintLink", "RopeHeadLink", "RopeTailLink", "Rails")

def inspect(path):
    try:
        raw = path.read_bytes()
        with lock:  # contexto zstd compartido
            data = rom.unpack(raw)
        if not data.startswith(b"YB"):
            raise ValueError("cabecera")
        flags = [key for key in keys if key.encode() + b'\0' in data]
        result = Counter(flags)
        if "ConstraintLink" in flags:
            for actor in rom.byml(data).get("Actors", []):
                for joint in actor.get("Phive",{}).get("ConstraintLink",{}).get("Owners",[]):
                    result["union_" + joint.get("Type","?")] += 1
        result["leidos"] = 1
        return result
    except Exception as exc:
        return Counter({"error_" + type(exc).__name__:1})

with ThreadPoolExecutor(max_workers=10) as pool:
    for zone in ("SmallDungeon","LargeDungeon","MainField","MinusField"):
        totals = Counter()
        for folder, dirs, names in os.walk(rom.root/"Banc"/zone/"Merged"):
            paths = [Path(folder)/n for n in names if n.endswith(".bcett.byml.zs")]
            for i in range(0,len(paths),1000):
                for result in pool.map(inspect, paths[i:i+1000]):
                    totals.update(result)
                report[zone] = totals
                (out/"merged.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
        print(zone,totals,flush=True)
