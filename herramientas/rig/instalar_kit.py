#!/usr/bin/env python3
"""Instala de una vez las piezas de un KIT (un lote de Meshy ya partido) sobre jugadora_intermedia: coloca, encaja, monta y da de alta.

    python3 herramientas/rig/instalar_kit.py <kit.json> <carpeta de piezas .glb> <carpeta de trabajo> <pieza> [<pieza> ...]
    python3 herramientas/rig/instalar_kit.py <kit.json> --alta

2/1/2027, el vestuario de las mouras (78 piezas): hacerlo a mano son tres órdenes y dos archivos por pieza. Por cada pieza del kit:
  1. `colocar_kit.py` la lleva a su sitio sobre el cuerpo (`<trabajo>/<pieza>.glb`);
  2. escribe `herramientas/rig/ropa_intermedia_<pieza>.json` (lo que pide `encajar_ropa.py`: llega ya colocada) con lo que diga `"encaje"`;
  3. `instalar_prenda.sh` la encaja y la monta: `arte/modelos/ropa_int_<pieza>.glb`.
Varias piezas a la vez: lanzar varias órdenes (cada una con sus piezas); NO tocan `ropa.json`.
`--alta` (una sola vez, al final): apunta en `arte/modelos/ropa.json` cada pieza del kit que ya tenga su .glb, como `<pieza>_int`.

Además de lo de `colocar_kit.py`, cada pieza del kit admite:
  "archivo": el .glb de la carpeta de piezas, sin extensión (por omisión, la pieza; un par suelto: "cantera_botas_a")
  "nombre", "capa" (medio), "oculta" ([]): lo que va a `ropa.json`
  "a_mano": {...}: la pieza no viene de Meshy; la hace `pano_sobre.py` (delantales y cintos) sobre otra ya instalada. Ver allí sus campos.
  "doble_cara": true: se dibujan las dos caras de la tela (una manga de campana, una capa: lo que deja ver su interior).
  "oculta_pierna": [z0, z1]: además, las zonas de piel de la pierna que caben enteras entre esas alturas (una bota: [0, alto de la caña]).
      Zonas: piel_planta (<0.045), piel_pie (0.045–0.11), piel_tobillo_1/_2 (0.11–0.165–0.22), piel_pantorrilla_1…_4 (0.22–0.28–0.34–0.40–0.46),
      piel_muslo (0.46–0.88). En "oculta", «piel_tobillo» y «piel_pantorrilla» valen por todas sus rebanadas.
  "rigido": hueso al que va entera (una peineta: mixamorig_Head)
  "encaje": lo que cambia de la config de `encajar_ropa.py` (p. ej. {"sobre": ["herrera_falda"], "sin_brazos": true})
  "tapada_por": ["<pieza de arriba>", ...] (2/1/2027): al acabar, a esta pieza se le quita lo que esas tapan (`recortar_tapado.sh`; con
            "tapada": {"fuera": 0.04, "dentro": 0.05, "anillos": 2} se afina;
            "caja": [x0, y0, z0, x1, y1, z1] (o lista de ellas; Z arriba, −Y delante) quita además todo lo que caiga dentro). Se rehace siempre que se instale ella o una de las de arriba.
  "brillo": 0.2 (2/1/2027): parte que se queda del brillo blanco del material de juguete (1 = el de la jugadora). Es tela: con más, lo
            oscuro sale gris y el bordado de lo crema se quema. Lo lee `Pj3D._preparar_prenda`.
`--alta` solo toca las piezas de ESE kit y lo hace con cerrojo: se puede lanzar con otros kits instalándose a la vez.
Variables: BLENDER_NUBE y GODOT, las de `instalar_prenda.sh`.
"""
import json
import os
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
ENCAJE = {"tris": 999999, "parte": "todo", "ya_colocada": True, "normal_suave": True, "pasadas_piel": 1, "margen": 0.006}


# Las zonas de piel de las piernas del cuerpo de ella, por alturas (metros, de pie). LA MISMA TABLA que ZONAS_PIERNA de jugador/cabeza_aparte.gd.
ZONAS_PIERNA = [("piel_planta", -1.0, 0.045), ("piel_pie", 0.045, 0.11), ("piel_tobillo_1", 0.11, 0.165), ("piel_tobillo_2", 0.165, 0.22),
                ("piel_pantorrilla_1", 0.22, 0.28), ("piel_pantorrilla_2", 0.28, 0.34), ("piel_pantorrilla_3", 0.34, 0.40),
                ("piel_pantorrilla_4", 0.40, 0.46), ("piel_muslo", 0.46, 0.88)]


def zonas_ocultas(c: dict) -> list:
    """Lo que la pieza apaga: su "oculta" (con «piel_tobillo» y «piel_pantorrilla» como atajos de todas sus rebanadas) más las zonas de pierna
    que caben ENTERAS en "oculta_pierna": [z0, z1] (una bota con la caña hasta 0.41: [0, 0.41] apaga hasta la tercera rebanada de pantorrilla)."""
    res = []
    for z in c.get("oculta", []):
        res += [n for n, _a, _b in ZONAS_PIERNA if n.startswith(z + "_")] if z in ("piel_tobillo", "piel_pantorrilla") else [z]
    if c.get("oculta_pierna"):
        z0, z1 = c["oculta_pierna"]
        res += [n for n, a, b in ZONAS_PIERNA if max(a, 0.0) >= z0 - 0.012 and b <= z1 + 0.012]
    return [z for i, z in enumerate(res) if z not in res[:i]]


def alta(kit: dict) -> None:
    import fcntl
    ruta = RAIZ / "arte/modelos/ropa.json"
    import tempfile
    cerrojo = open(os.path.join(tempfile.gettempdir(), "ropa_json.cerrojo"), "w")
    fcntl.flock(cerrojo, fcntl.LOCK_EX)
    ropa = json.loads(ruta.read_text(encoding="utf-8"))
    n = 0
    for pieza, c in kit.items():
        if pieza.startswith("_") or not (RAIZ / ("arte/modelos/ropa_int_%s.glb" % pieza)).exists():
            continue
        ropa[pieza + "_int"] = {"nombre": c.get("nombre", pieza) + " (jugadora_intermedia)", "glb": "ropa_int_" + pieza,
                                "capa": c.get("capa", "medio"), "oculta": zonas_ocultas(c), "cuerpo": "jugadora_intermedia", "brillo": c.get("brillo", 0.2)}
        n += 1
    ruta.write_text(json.dumps(ropa, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
    print("ALTA de %d piezas en arte/modelos/ropa.json" % n)


def main() -> None:
    kit_ruta = sys.argv[1]
    kit = json.loads(Path(kit_ruta).read_text(encoding="utf-8"))
    if sys.argv[2] == "--alta":
        alta(kit)
        return
    piezas_dir, trabajo = Path(sys.argv[2]), Path(sys.argv[3])
    trabajo.mkdir(parents=True, exist_ok=True)
    for pieza in sys.argv[4:]:
        c = kit[pieza]
        colocada = trabajo / (pieza + ".glb")
        entera = RAIZ / ("arte/meshy/entrada/jugadora_intermedia/ropa/%s/%s.entera.json" % (pieza, pieza))
        if entera.exists():
            entera.unlink()     # la copia sin recortar de `recortar_tapado.py`: la pieza se encaja de nuevo
        if c.get("a_mano"):      # no viene de Meshy: se hace sobre otra prenda ya encajada (pano_sobre.py)
            r = subprocess.run([str(RAIZ / "herramientas/rig/blender_nube.sh"), "-b", "--factory-startup", "--python-exit-code", "1", "--python",
                                str(RAIZ / "herramientas/rig/pano_sobre.py"), "--", kit_ruta, pieza], capture_output=True, text=True, cwd=RAIZ)
            if r.returncode or "HECHA" not in r.stdout:
                print("FALLO al hacer %s:\n%s" % (pieza, (r.stdout + r.stderr)[-1500:]))
                continue
            d = "arte/meshy/entrada/jugadora_intermedia/ropa/" + pieza
            r2 = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ".", "--script", "res://herramientas/montar_ropa_glb.gd", "--", d, pieza,
                                 "arte/modelos/ropa_int_%s.glb" % pieza, "".join(p.capitalize() for p in pieza.split("_")),
                                 "base=res://arte/modelos/jugadora_intermedia.glb", "muslos", "espinilla", "doble_cara"], capture_output=True, text=True, cwd=RAIZ)
            print("== %s\n  %s\n  %s" % (pieza, "\n  ".join(l for l in r.stdout.splitlines() if l.startswith(("PANO", "HECHA"))),
                                         "MONTADA" if "SCRIPT ERROR" not in r2.stdout + r2.stderr else (r2.stdout + r2.stderr)[-1500:]), flush=True)
            continue
        r = subprocess.run([str(RAIZ / "herramientas/rig/blender_nube.sh"), "-b", "--factory-startup", "--python",
                            str(RAIZ / "herramientas/rig/colocar_kit.py"), "--", str(piezas_dir / (c.get("archivo", pieza) + ".glb")),
                            str(RAIZ / "arte/modelos/jugadora_intermedia_encaje.glb"), str(colocada), kit_ruta, pieza],
                           capture_output=True, text=True, cwd=RAIZ)
        notas = [l for l in r.stdout.splitlines() if l.split(" ")[0] in ("CAJA", "MANGA", "COLOCADA", "SUBDIVIDIDA:", "COLORES", "PIE", "HUESO")]
        if not any(l.startswith("COLOCADA") for l in notas):
            print("FALLO al colocar %s:\n%s" % (pieza, (r.stdout + r.stderr)[-1500:]))
            continue
        conf = dict(ENCAJE)
        conf.update(c.get("encaje", {}))
        (RAIZ / ("herramientas/rig/ropa_intermedia_%s.json" % pieza)).write_text(json.dumps(
            {"_prendas": [pieza], "_notas": ["Escrita por herramientas/rig/instalar_kit.py desde %s: la pieza llega ya colocada de colocar_kit.py." % Path(kit_ruta).name],
             pieza: conf}, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
        orden = [str(RAIZ / "herramientas/rig/instalar_prenda.sh"), pieza, str(colocada)]
        if c.get("rigido"):
            orden.append("rigido=" + c["rigido"])
        if c.get("doble_cara"):
            orden.append("doble_cara")
        r2 = subprocess.run(orden, capture_output=True, text=True, cwd=RAIZ, env=dict(os.environ))
        hecho = [l for l in r2.stdout.splitlines() if l.startswith(("INFORME", "INSTALADA"))]
        print("== %s\n  %s\n  %s" % (pieza, "\n  ".join(notas), "\n  ".join(hecho) if len(hecho) == 2 else "FALLO al instalar:\n" + (r2.stdout + r2.stderr)[-1500:]), flush=True)
    hechas = set(sys.argv[4:])
    for pieza, c in kit.items():
        if pieza.startswith("_") or not c.get("tapada_por"):
            continue
        arriba = [q for q in c["tapada_por"] if (RAIZ / ("arte/meshy/entrada/jugadora_intermedia/ropa/%s/%s.json" % (q, q))).exists()]
        if not arriba or not (hechas & ({pieza} | set(arriba))) or not (RAIZ / ("arte/meshy/entrada/jugadora_intermedia/ropa/%s/%s.json" % (pieza, pieza))).exists():
            continue
        r3 = subprocess.run([str(RAIZ / "herramientas/rig/recortar_tapado.sh"), pieza, ",".join(arriba)] + ["%s=%s" % kv for kv in c.get("tapada", {}).items()] + (["doble_cara"] if c.get("doble_cara") else []),
                            capture_output=True, text=True, cwd=RAIZ, env=dict(os.environ))
        print("  " + (r3.stdout.strip() or "FALLO al recortar %s: %s" % (pieza, r3.stderr[-600:])), flush=True)


if __name__ == "__main__":
    main()
