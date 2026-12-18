"""Recuento agregado de componentes conexos por tipo y escenario."""
from collections import Counter, defaultdict
from pathlib import Path
import json
import auditoria_romfs as rom

out = Path(__file__).resolve().parents[1] / "docs/fisica_local"
out.mkdir(exist_ok=True)
results = defaultdict(Counter)
totals = Counter()
zeros = defaultdict(Counter)
stages = defaultdict(list)
for zone in ("SmallDungeon","LargeDungeon","MainField","MinusField","NormalStage","BossVehicle"):
    root = rom.root/"Banc"/zone
    dirs = [root] + [p for p in root.iterdir() if p.is_dir() and p.name != "Merged"]
    for folder in dirs:
        for p in folder.glob(("**/" if folder != root else "")+"*.bcett.byml.zs"):
            stages[str(p).split(".bcett")[0].removesuffix("_Static").removesuffix("_Dynamic")].append(p)

def summarize(kind, edges):
    adj = defaultdict(list)
    for a,b in edges:
        adj[a].append(b)
        adj[b].append(a)
    done = set()
    stats = results[kind]
    for origin in adj:
        if origin in done:
            continue
        todo, degrees = [origin], []
        while todo:
            u = todo.pop()
            if u in done:
                continue
            done.add(u)
            degrees.append(len(adj[u]))
            todo.extend(adj[u])
        n = len(degrees)
        stats["grupos"] += 1
        stats["max_nodos"] = max(n,stats["max_nodos"])
        stats["enlaces"] += sum(degrees)//2
        if n == 2 and degrees == [1,1]:
            stats["parejas"] += 1
        elif n > 2 and max(degrees)==2 and degrees.count(1)==2:
            stats["cadenas_simples"] += 1
            stats["enlaces_en_cadenas"] += n - 1
        else:
            stats["otros"] += 1

for i,paths in enumerate(stages.values()):
    edges = defaultdict(list)
    refs = Counter()
    owners = Counter()
    for path in paths:
        data = rom.byml(rom.unpack(path.read_bytes()))
        totals["archivos"] += 1
        for actor in data.get("Actors",[]):
            c = actor.get("Phive",{}).get("ConstraintLink",{})
            for entry in c.get("Refers",[]):
                refs[entry.get("Type"),entry.get("Owner"),c.get("ID")] += 1
            for entry in c.get("Owners",[]):
                a,b = c.get("ID"),entry.get("Refer")
                if a is None or b is None:
                    totals["sin_extremo"] += 1
                    continue
                if a == 0 or b == 0:
                    totals["extremo_cero"] += 1
                    zeros[entry.get("Type")][actor.get("Gyaml","?").split("_")[0]] += 1
                    continue
                edges[entry.get("Type")].append((a,b))
                owners[entry.get("Type"),a,b] += 1
    totals["reciprocos"] += sum((owners & refs).values())
    totals["sin_inversa_local"] += sum((owners - refs).values())
    totals["solo_inversa_local"] += sum((refs - owners).values())
    for kind, pairs in edges.items():
        summarize(kind,pairs)
    summarize("conjunto",[pair for links in edges.values() for pair in links])
    if i % 100 == 0:
        print(i,flush=True)
(out/"cadenas.json").write_text(json.dumps(dict(totales=totals,grafo=results,extremo_cero_por_prefijo=zeros),indent=2,sort_keys=True),encoding="utf-8")
print(totals, results["BallAndSocket"])
