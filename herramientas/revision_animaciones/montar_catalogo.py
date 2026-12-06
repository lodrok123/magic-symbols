# Junta la revisión de animaciones en un catálogo para el laboratorio (REVISION_ANIMACIONES.cmd) y la lámina.
# Entrada: candidatos.json (avisos medidos), veredictos_*.json (revisión a ojo de las tiras) y las valoraciones que Pablo ya guardó en el lab
# (%APPDATA%\Godot\app_userdata\Magic_Symbols\revision_animaciones.json). Lo que Pablo validó (1) o descartó (3) queda fuera: su decisión manda.
# Salida: catalogo.json y CATALOGO.md en docs/revision_animaciones_2026-12-06.
import json, glob, os
BASE = r"E:\magic-symbols\docs\revision_animaciones_2026-12-06"
PABLO = os.path.join(os.environ["APPDATA"], r"Godot\app_userdata\Magic_Symbols\revision_animaciones.json")
cand = {(c["id"], c["clip"]): c for c in json.load(open(os.path.join(BASE, "candidatos.json"), encoding="utf-8"))}
pablo = json.load(open(PABLO, encoding="utf-8")) if os.path.exists(PABLO) else {}
ESTADOS = ["Pendiente", "Validada", "Necesita cambios", "Descartada"]
ver = []
for f in sorted(glob.glob(os.path.join(BASE, "veredictos_*.json"))):
    ver += json.load(open(f, encoding="utf-8"))
salida, fuera = [], []
for v in ver:
    c = cand.get((v["id"], v["clip"]), {})
    p = pablo.get("%s/%s" % (v["id"], v["clip"]), {})
    est = int(p.get("estado", 0))
    e = {"id": v["id"], "clip": v["clip"], "veredicto": v["veredicto"], "instante": float(v.get("instante", 0) or 0),
         "problema": v["problema"], "arreglo": v.get("arreglo", ""), "avisos_falsos": v.get("avisos_falsos", ""),
         "roles": c.get("roles", []), "dur": c.get("dur", 0), "pablo_estado": ESTADOS[est], "pablo_comentario": p.get("comentario", "")}
    if v["veredicto"] == "bien" or est in (1, 3):
        fuera.append(e)
    else:
        salida.append(e)
orden = {"mal": 0, "mejorable": 1}
salida.sort(key=lambda e: (orden[e["veredicto"]], e["id"], e["clip"]))
json.dump({"fecha": "2026-12-06", "clips": salida, "fuera": fuera}, open(os.path.join(BASE, "catalogo.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
with open(os.path.join(BASE, "CATALOGO.md"), "w", encoding="utf-8") as m:
    m.write("# Catálogo de animaciones a mejorar (6/12/2026)\n\nRevisión a ojo de tiras de fotogramas (frente y lado, con esqueleto) de los clips que marcó el medidor. "
            "Se abre en el laboratorio con `REVISION_ANIMACIONES.cmd`. Fuera quedan las que Pablo ya validó o descartó en el laboratorio y las que se ven bien.\n\n")
    for g in ("mal", "mejorable"):
        m.write("## %s\n\n" % ("Mal: hay que arreglarlas" if g == "mal" else "Mejorables"))
        for e in [x for x in salida if x["veredicto"] == g]:
            m.write("- **%s · %s** (%s; peor instante %.2f s). %s Arreglo: %s%s\n" % (e["id"], e["clip"], ", ".join(e["roles"]) or "sin rol", e["instante"], e["problema"], e["arreglo"],
                    (" Pablo: «%s» (%s)." % (e["pablo_comentario"].strip(), e["pablo_estado"])) if e["pablo_comentario"].strip() else ""))
        m.write("\n")
    m.write("## Fuera del catálogo\n\n")
    for e in fuera:
        m.write("- %s · %s: %s\n" % (e["id"], e["clip"], ("Pablo: " + e["pablo_estado"]) if e["pablo_estado"] in ("Validada", "Descartada") else "se ve bien"))
print(len(salida), "a mejorar,", len(fuera), "fuera;", sum(1 for e in salida if e["veredicto"] == "mal"), "mal")
