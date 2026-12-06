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
# arreglos.json (6/12, noche): lo que se arregló tras la revisión, o se reclasificó. Cambia el veredicto («arreglada», «bien», «mejorable») y, si lo trae,
# el problema y el arreglo; «hecho» dice qué se cambió y «motivo» por qué sale del catálogo. Las fotos de después están en fotos_despues/.
ARR = os.path.join(BASE, "arreglos.json")
arreglos = {(a["id"], a["clip"]): a for a in json.load(open(ARR, encoding="utf-8"))} if os.path.exists(ARR) else {}
salida, fuera = [], []
for v in ver:
    c = cand.get((v["id"], v["clip"]), {})
    p = pablo.get("%s/%s" % (v["id"], v["clip"]), {})
    est = int(p.get("estado", 0))
    a = arreglos.get((v["id"], v["clip"]), {})
    e = {"id": v["id"], "clip": v["clip"], "veredicto": a.get("veredicto", v["veredicto"]), "instante": float(a.get("instante", v.get("instante", 0)) or 0),
         "problema": a.get("problema", v["problema"]), "arreglo": a.get("arreglo", v.get("arreglo", "")), "avisos_falsos": v.get("avisos_falsos", ""),
         "hecho": a.get("hecho", ""), "motivo": a.get("motivo", ""), "antes": v["veredicto"] if a else "",
         "roles": c.get("roles", []), "dur": c.get("dur", 0), "pablo_estado": ESTADOS[est], "pablo_comentario": p.get("comentario", "")}
    if e["veredicto"] == "bien" or est in (1, 3):
        fuera.append(e)
    else:
        salida.append(e)
# 7/12: los arreglos de clips que no estaban en la revisión a ojo (los pidió Pablo en el lab): entran con su comentario como problema.
vistos = {(v["id"], v["clip"]) for v in ver}
for (i, clip), a in arreglos.items():
    if (i, clip) in vistos:
        continue
    c = cand.get((i, clip), {})
    p = pablo.get("%s/%s" % (i, clip), {})
    est = int(p.get("estado", 0))
    hist = p.get("historial", [])
    coment = (p.get("comentario", "") or (hist[-1].get("comentario", "") if hist else "")).strip()
    e = {"id": i, "clip": clip, "veredicto": a.get("veredicto", "arreglada"), "instante": float(a.get("instante", 0) or 0),
         "problema": a.get("problema", ("Pablo: «%s»" % coment) if coment else "Pedido por Pablo en el lab."), "arreglo": a.get("arreglo", ""), "avisos_falsos": "",
         "hecho": a.get("hecho", ""), "motivo": a.get("motivo", ""), "antes": "pablo",
         "roles": c.get("roles", []), "dur": c.get("dur", 0), "pablo_estado": ESTADOS[est], "pablo_comentario": p.get("comentario", "")}
    (fuera if e["veredicto"] == "bien" or est in (1, 3) else salida).append(e)
orden = {"arreglada": 0, "mal": 1, "mejorable": 2}
salida.sort(key=lambda e: (orden[e["veredicto"]], e["id"], e["clip"]))
json.dump({"fecha": "2026-12-06", "clips": salida, "fuera": fuera}, open(os.path.join(BASE, "catalogo.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
with open(os.path.join(BASE, "CATALOGO.md"), "w", encoding="utf-8") as m:
    m.write("# Catálogo de animaciones a mejorar (6/12/2026)\n\nRevisión a ojo de tiras de fotogramas (frente y lado, con esqueleto) de los clips que marcó el medidor. "
            "Se abre en el laboratorio con `REVISION_ANIMACIONES.cmd`. Fuera quedan las que Pablo ya validó o descartó en el laboratorio y las que se ven bien.\n\n")
    for g in ("arreglada", "mal", "mejorable"):
        m.write("## %s\n\n" % {"arreglada": "Arregladas: falta que Pablo las compruebe (fotos de después en fotos_despues/ y tiras_despues/)",
                               "mal": "Mal: hay que arreglarlas", "mejorable": "Mejorables"}[g])
        for e in [x for x in salida if x["veredicto"] == g]:
            if g == "arreglada":
                m.write("- **%s · %s** (%s). Qué pasaba: %s Qué se ha hecho: %s\n" % (e["id"], e["clip"], ", ".join(e["roles"]) or "sin rol", e["problema"], e["hecho"]))
                continue
            m.write("- **%s · %s** (%s; peor instante %.2f s). %s Arreglo: %s%s\n" % (e["id"], e["clip"], ", ".join(e["roles"]) or "sin rol", e["instante"], e["problema"], e["arreglo"],
                    (" Pablo: «%s» (%s)." % (e["pablo_comentario"].strip(), e["pablo_estado"])) if e["pablo_comentario"].strip() else ""))
        m.write("\n")
    m.write("## Fuera del catálogo\n\n")
    for e in fuera:
        m.write("- %s · %s: %s\n" % (e["id"], e["clip"], ("Pablo: " + e["pablo_estado"]) if e["pablo_estado"] in ("Validada", "Descartada") else (e["motivo"] or "se ve bien")))
print(len(salida), "en el catálogo,", len(fuera), "fuera;", sum(1 for e in salida if e["veredicto"] == "mal"), "mal,", sum(1 for e in salida if e["veredicto"] == "arreglada"), "arregladas")
