"""Resumen de campos explícitos del RomFS local. No exporta recursos."""
from pathlib import Path
from collections import Counter
import json
import auditoria_romfs as rom

def auditar():
    grupos = {"Component/ZonauGearControlParam/": {}, "Chemical/MaterialParam/": {},
              "Chemical/ElementParam/": {}}
    def leer(entradas):
        for ruta, raw in entradas:
            if not ruta.endswith(".bgyml"):
                continue
            for prefijo, tabla in grupos.items():
                if ruta.startswith(prefijo) and ruta not in tabla:
                    tabla[ruta] = rom.byml(raw)
    leer((p.relative_to(rom.root).as_posix(),p.read_bytes()) for p in (rom.root/"Chemical").rglob("*.bgyml"))
    for nombre in ("ResidentCommon.pack.zs","Bootup.Nin_NX_NVN.pack.zs"):
        leer(rom.pack(nombre))
    archivos = sorted((rom.root/"Pack/Actor").glob("*.pack.zs"))
    if not archivos:
        raise FileNotFoundError("Pack/Actor")
    for p in archivos:
        leer(rom.sarc(rom.unpack(p.read_bytes())))
    controles, materiales, elementos = [list(t.values()) for t in grupos.values()]
    def hist(datos,k):
        return dict(Counter(str(d.get(k,"ausente")) for d in datos))
    def positivo(d,k):
        return isinstance(d.get(k),(float,int)) and d[k]>0
    return dict(paquetes_actor=len(archivos), rutas={k:len(v) for k,v in grupos.items()},
        consumo=hist(controles,"EnergyConsumptionRate"),
        materiales={k:hist(materiales,k) for k in ("Capacitance","ChargingSpeed","IgnitionFrame","BurnSpeedRate")},
        carga_y_capacidad=sum(positivo(m,"Capacitance") and positivo(m,"ChargingSpeed") for m in materiales),
        capacidad_y_conduccion=sum(positivo(m,"Capacitance") and m.get("IsConductor") is True for m in materiales),
        elementos={k:hist(elementos,k) for k in ("ElementType","AffectType","FireLevel","WaterAmountLevel")},
        familias={k:sum(k in p.name for p in archivos) for k in ("BalloonEnvelope","LightMirror","SwitchGear","SpurGear","EnergyBank","SpringPiston","FastWheel")})

if __name__=="__main__":
    destino=Path(__file__).resolve().parents[1]/"docs/fisica_local/variedad.json"
    destino.write_text(json.dumps(auditar(),indent=2,sort_keys=True)+"\n",encoding="utf-8")

