"""Inventario temporal del RomFS local. Solo guarda conteos y campos escalares."""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import re
import auditoria_romfs as rom

def auditar():
    packs = sorted((rom.root/"Pack/Actor").glob("*.pack.zs"))
    if not packs:
        raise FileNotFoundError("Pack/Actor")
    campos, familias, nombres = Counter(), Counter(), Counter()
    acepta, detalles, pausas = Counter(),Counter(),{}
    vistos, afectados, errores = set(), set(), []
    def recorrer(obj):
        if isinstance(obj, dict):
            for k, v in obj.items():
                if "ReverseRecord" in str(k):
                    campos[str(k)+"="+(str(v) if type(v) in (bool,int,float) else type(v).__name__)] += 1
                    if k=="AcceptReverseRecorder":
                        acepta[str(v)] += 1
                    if k in ("ReverseRecorder","ReverseRecorderPosition") and isinstance(v,dict):
                        detalles.update([k+"."+str(n) for n in v])
                recorrer(v)
        elif isinstance(obj, list):
            for v in obj:
                recorrer(v)
    with ThreadPoolExecutor(max_workers=5) as pool:
        for i in range(0,len(packs),64):
            lote = packs[i:i+64]
            for p, raw in zip(lote,pool.map(Path.read_bytes,lote)):
                try:
                    datos = rom.unpack(raw)
                    if b"ReverseRecord" not in datos:
                        continue
                    afectados.add(p.name)
                    for k,v in rom.sarc(datos):
                        if k in vistos or b"ReverseRecord" not in v:
                            continue
                        vistos.add(k)
                        familias["/".join(k.split("/")[:2]) if k.count("/")>1 else k.split("/")[0]] += 1
                        nombres.update(set(x.decode() for x in re.findall(rb"[A-Za-z_]*ReverseRecord[A-Za-z_]*",v)))
                        if k.endswith(".bgyml"):
                            recorrer(rom.byml(v))
                except Exception as exc:
                    errores.append([p.name,type(exc).__name__])
    arranque = {}
    for k,v in rom.pack("Bootup.Nin_NX_NVN.pack.zs"):
        if b"ReverseRecord" in v and k.endswith(".bgyml"):
            arranque[k.split("/")[-1].split(".")[0]] = len(set(re.findall(rb"[A-Za-z_]*ReverseRecord[A-Za-z_]*",v)))
            datos=rom.byml(v)
            if "CellList" in datos:
                filas=datos["CellList"]
                modo="ReverseRecorderPause" if "__system__" in k else "ReverseRecorder"
                sub=[x for x in filas.values() if x.get("ColumnKey")==modo]
                pausas[modo]=dict(total=len(filas),columna=len(sub),campos=Counter(
                    str(a)+"="+str(b) for fila in sub for a,b in fila.items() if isinstance(b,bool)))
            if "ReverseRecorderRendererParam" in datos:
                detalles.update(["visual."+a for a in datos["ReverseRecorderRendererParam"] if "Path" in a or "Focus" in a])
    return dict(paquetes=len(packs),coincidencias=len(afectados),rutas_unicas=len(vistos),
                familias=familias,campos=campos,nombres=nombres,arranque=arranque,errores=errores,
                acepta=acepta,detalles=detalles,pausas=pausas)

if __name__=="__main__":
    resultado=auditar()
    destino=Path(__file__).resolve().parents[1]/"docs/fisica_local/tiempo_local.json"
    destino.write_text(json.dumps(resultado,ensure_ascii=False,indent=2,sort_keys=True),encoding="utf-8")
    print(destino,resultado["paquetes"],resultado["coincidencias"],len(resultado["errores"]))
