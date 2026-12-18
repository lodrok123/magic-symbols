"""Coincidencias de registro temporal en paquetes locales, sin extraer recursos."""
import hashlib
import json
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import auditoria_romfs as rom

def auditar():
    packs = sorted((rom.root/"Pack/Actor").glob("*.pack.zs"))
    if not packs:
        raise FileNotFoundError("Pack/Actor")
    campos = Counter()
    variantes = defaultdict(set)
    errores = []
    with ThreadPoolExecutor(max_workers=5) as pool:
        for i in range(0,len(packs),64):
            lote = packs[i:i+64]
            for p, raw in zip(lote,pool.map(Path.read_bytes,lote)):
                try:
                    datos = rom.unpack(raw)
                    if b"ReverseRecord" not in datos:
                        continue
                    campos["paquetes_con_marca"] += 1
                    entradas = list(rom.sarc(datos))
                    quimica = any(k.startswith(("Chemical/","Component/ChemicalParam/")) for k,_ in entradas)
                    union = b"Constraint" in datos
                    if quimica:
                        campos["quimica"] += 1
                    if union:
                        campos["constraint"] += 1
                    if union and quimica:
                        campos["ambos"] += 1
                    for k,v in entradas:
                        if b"ReverseRecord" not in v:
                            continue
                        variantes[k].add(hashlib.sha256(v).digest())
                        if b"Constraint" in v:
                            campos["misma_entrada_constraint"] += 1
                        if b"Chemical" in v:
                            campos["misma_entrada_chemical"] += 1
                except Exception as exc:
                    errores.append(type(exc).__name__)
    return dict(paquetes=len(packs),conteos=campos,rutas=len(variantes),
                rutas_con_variantes=sum(len(v)>1 for v in variantes.values()),
                variantes=sum(map(len,variantes.values())),errores=errores)

if __name__=="__main__":
    resultado=auditar()
    destino=Path(__file__).resolve().parents[1]/"docs/fisica_local/registro_conjuntos.json"
    destino.write_text(json.dumps(resultado,ensure_ascii=False,indent=2,sort_keys=True),encoding="utf-8")
    print(resultado)
