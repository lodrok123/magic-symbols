"""Rig del habitante varón de Terra Fina (Meshy, 1/1/2027, lámina de Pablo) con el esqueleto y los pesos de jugadora_base.

Mismo camino que tools/autorig_jugadora_intermedia.py, del que toma el encaje de los dedos, las capturas de prueba y el cuerpo de encaje. Mismo
esqueleto Mixamo con dedos (65 huesos `mixamorig_*` + `headfront`): le valen los clips de la jugadora por ClipsFamilia y la ropa por piezas.
Lo que cambia es lo que depende del cuerpo: las articulaciones (medidas en SU malla con herramientas/rig/medir_articulaciones.py, que las saca de las
de ella y de los puntos de referencia de las dos mallas), los umbrales de los pesos y las zonas. A él no se le ensanchan los muslos ni se le acorta
la espinilla: el cuerpo de encaje y el del juego son el mismo.

Entrada: la malla decimada por herramientas/rig/decimar_por_zonas.py (pose A, mirando a −Y).

blender -b --factory-startup --python tools/autorig_habitante_varon.py -- <decimada.glb> arte/modelos/habitante_varon.glb [<carpeta de capturas de prueba>]
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import autorig_jugadora_intermedia as ella  # noqa: E402
from autorig_tendera import riggear  # noqa: E402

# Salida de medir_articulaciones.py sobre arte/meshy/entrada/habitante_varon/decimada/habitante_varon.glb (alto 1,0, pies en z = 0).
# A mano solo la cabeza: la medida daba el hueso bajo la barbilla (y = −0,022; su cuello es más corto y el corte cogía mandíbula) y va en el centro del
# cuello (0,010), como en ella; y el cuello 7 mm más adelante, que quedaba en la nuca.
TRONCO = {
    "Hips": (0, 0.004, 0.536),
    "Spine": (0, -0.002, 0.587),
    "Spine1": (0, 0.001, 0.638),
    "Spine2": (0, 0.001, 0.689),
    "Neck": (0, 0.012, 0.772),
    "Head": (0, 0.010, 0.818),
    "HeadTop_End": (0, 0.005, 1.000),
}
EXTREMIDADES = {
    "Shoulder": (0.042, 0.018, 0.701),
    "Arm": (0.123, 0.009, 0.680),
    "ForeArm": (0.172, 0.004, 0.604),
    "Hand": (0.221, -0.010, 0.527),
    "UpLeg": (0.049, 0.000, 0.473),
    "Leg": (0.065, 0.014, 0.284),
    "Foot": (0.069, 0.011, 0.053),
    "ToeBase": (0.071, -0.061, 0.015),
    "Toe_End": (0.071, -0.098, 0.012),
}
MANO_A_CORAZON = (0.054, -0.004, -0.077)
UMBRAL_CABEZA = (0.793, 0.823)          # la barbilla queda a 0,814
ALTO_GLB = ella.ALTO_GLB
RODILLA_BANDA = ella.RODILLA_BANDA

# La AXILA (x, z): donde el brazo se separa del tronco, y de ahí hacia abajo el centro del hueco entre los dos se abre 0,25 por unidad de alto
# (medido por bandas: a 0,67 tronco hasta 0,082 y brazo desde 0,092; a 0,61, 0,069 y 0,135; a 0,55, 0,078 y 0,191).
AXILA = (0.087, 0.675)
_largo = ((EXTREMIDADES["Hand"][0] - EXTREMIDADES["Arm"][0]) ** 2 + (EXTREMIDADES["Hand"][2] - EXTREMIDADES["Arm"][2]) ** 2) ** 0.5
EJE_BRAZO = ((EXTREMIDADES["Hand"][0] - EXTREMIDADES["Arm"][0]) / _largo, (EXTREMIDADES["Hand"][2] - EXTREMIDADES["Arm"][2]) / _largo)      # (x, z), hacia la mano
S_AXILA = (AXILA[0] - EXTREMIDADES["Arm"][0]) * EJE_BRAZO[0] + (AXILA[1] - EXTREMIDADES["Arm"][2]) * EJE_BRAZO[1]      # la axila, a lo largo del eje desde el hombro

tocados = {"costado": 0, "hombro": 0, "rodilla": 0}


def ajustar(p, color, w, pre):
    """Las tres reglas de posición de la jugadora intermedia (ver su `ajustar`), con las medidas de este cuerpo."""
    x = abs(p.x)
    brazo = lambda n: any(t in n for t in ("Arm", "Hand"))
    hombro, cuello = EXTREMIDADES["Arm"], TRONCO["Neck"][2]
    # a) COSTADO, AXILA Y HOMBRO. En ella bastaba una regla dura (lo de dentro de la línea del brazo es tronco); él tiene el brazo más grueso y el
    # hombro más ancho que el donante chibi deformado, y al levantar el brazo 95° el costado del traje se rasgaba en picos (capturas del 1/1/2027).
    #  · Por debajo de la axila, tronco y brazo son dos superficies separadas por un hueco: la frontera es la línea medida por el centro de ese hueco.
    #  · El brazo entra en el tronco de forma gradual a lo largo de SU EJE: nada en el plano de la axila (perpendicular al eje, sube hasta lo alto del
    #    hombro), todo 5 cm más allá. Así la piel de la axila y del deltoides se reparte entre los dos en vez de partirse.
    #  · Y cada lado se queda solo con sus huesos: en el tronco nada sigue al brazo, y del plano de la axila + 5 cm en adelante nada sigue al tronco
    #    (el donante tiene el brazo pegado al cuerpo y la transferencia por cercanía dejaba vértices del codo colgados de la columna: una grieta).
    lado = "Left" if p.x > 0 else "Right"
    if p.z < cuello + 0.033:
        tronco_lado = x <= 0.045 or (p.z < AXILA[1] and x < min(AXILA[0] + (AXILA[1] - p.z) * 0.25, 0.14))
        s_eje = (x - hombro[0]) * EJE_BRAZO[0] + (p.z - hombro[2]) * EJE_BRAZO[1]
        t = 0.0 if tronco_lado else min(1.0, max(0.0, (s_eje - S_AXILA) / 0.05))
        t = t * t * (3 - 2 * t)
        if any(brazo(n) for n in w) or t > 0.0:
            tocados["costado"] += 1
            del_tronco = ella._quitar(w, brazo, pre + ("Hips" if p.z < 0.60 else ("Spine1" if p.z < AXILA[1] else lado + "Shoulder")))
            del_brazo = ella._quitar(w, lambda n: not brazo(n), pre + lado + ("Arm" if s_eje < 0.085 else ("ForeArm" if s_eje < 0.18 else "Hand")))
            w = {}
            for pesos, k in ((del_tronco, 1.0 - t), (del_brazo, t)):
                for n, v in pesos.items():
                    if k * v > 1e-4:
                        w[n] = w.get(n, 0.0) + k * v
    # b) HOMBRO Y TRAPECIO: por debajo del cuello y fuera de él, nada sigue a la cabeza. Su trapecio sube hasta 0,79 junto al cuello (medio ancho del
    # cuello 0,029): con los márgenes de ella, al girar la cabeza se llevaba un pico de la clavícula.
    fuera_del_cuello = (p.x ** 2 + (p.y - TRONCO["Neck"][1]) ** 2) ** 0.5 > 0.040        # el cuello mide 0,029 de radio
    if (p.z < cuello - 0.010 or (p.z < cuello + 0.033 and fuera_del_cuello)) and ((pre + "Head") in w or "headfront" in w):
        tocados["hombro"] += 1
        w = ella._quitar(w, lambda n: n == pre + "Head" or n == "headfront", pre + "Spine2")
    # c) RODILLA: muslo y espinilla se reparten en una banda centrada en el hueso.
    if 0.10 < p.z < 0.42:
        lado = "Left" if p.x > 0 else "Right"
        muslo, espinilla = pre + lado + "UpLeg", pre + lado + "Leg"
        tot = w.get(muslo, 0.0) + w.get(espinilla, 0.0)
        if tot > 0.02:
            tocados["rodilla"] += 1
            t = min(1.0, max(0.0, (EXTREMIDADES["Leg"][2] + RODILLA_BANDA - p.z) / (2 * RODILLA_BANDA)))
            t = t * t * (3 - 2 * t)
            w = dict(w)
            w[muslo], w[espinilla] = tot * (1 - t), tot * t
            w = {n: v for n, v in w.items() if v > 1e-4}
    return w


# Capuchas de SU armario: prendas de arte/modelos/ropa.json encajadas a este cuerpo (las saca herramientas/pasar_ropa_a_cuerpo.gd de las de ella).
# Con ellas se calcula qué pelo sobresale de cada una. Orden de trabajo: rig -> pasar la ropa -> rig otra vez (las zonas no cambian la malla ni los pesos).
CAPUCHAS = ["capelina_campana_var", "capa_larga_var", "capa_roja_v2_var", "capucha_verde_var"]
RAIZ = Path(__file__).resolve().parents[1]
RUTA_ROPA = RAIZ / "arte/modelos/ropa.json"
RUTA_ZONAS_PELO = RAIZ / "arte/modelos/habitante_varon_zonas.json"


def _capuchas():
    """[(id de prenda, árbol BVH de la capucha a alto 1,0)] de las capuchas de CAPUCHAS que tengan .glb instalado."""
    import json
    import bpy
    from mathutils.bvhtree import BVHTree
    ropa = json.loads(RUTA_ROPA.read_text(encoding="utf-8"))
    res = []
    for prenda in CAPUCHAS:
        ruta = RAIZ / "arte/modelos" / (str(ropa.get(prenda, {}).get("glb", "")) + ".glb")
        if prenda not in ropa or not ruta.exists():
            continue
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ruta))
        nuevos = [o for o in bpy.data.objects if o not in antes]
        vs, tris = [], []
        for o in nuevos:
            if o.type != "MESH":
                continue
            base = len(vs)
            vs.extend((o.matrix_world @ v.co) / ALTO_GLB for v in o.data.vertices)
            o.data.calc_loop_triangles()
            tris.extend(tuple(base + i for i in t.vertices) for t in o.data.loop_triangles)
        for o in nuevos:
            bpy.data.objects.remove(o, do_unlink=True)
        res.append((prenda, BVHTree.FromPolygons(vs, tris, all_triangles=True)))
    return res


# Altura (a escala 1) del anillo del cuello por el que se cose una cabeza de recambio (herramientas/rig/colocar_kit.py, modo "cabeza"): ahí el
# cuello es una sección limpia de 11 cm, sin pelo ni ropa. De ahí para arriba, la cabeza del cuerpo es `piel_cabeza` + las zonas `pelo_fuera_…`.
ANILLO_CUELLO = 0.800
SUBZONAS = ["piel_brazo", "piel_codo", "piel_pies", "piel_muslos", "piel_torso"]


def _subzona(c):
    """1/1/2027 (kits por oficio): `piel_cuerpo` en trozos, para que cada pieza de un kit apague solo lo que tapa. El cantero enseña el antebrazo, el
    cuello y la rodilla: su túnica apaga `piel_torso`, `piel_brazo` (del hombro a tres cuartos del brazo) y `piel_codo` (de ahí al codo: una manga
    corta lo dejaría a la vista), su bombacho `piel_muslos` (cadera y
    muslo, hasta debajo de la rodilla) y sus botas `piel_pies` (pie y media espinilla). Lo demás (antebrazo, espinilla bajo la rodilla, hombro junto
    al cuello) sigue siendo `piel_cuerpo`. El conjunto base los apaga todos."""
    from mathutils import Vector
    x, z = abs(c.x), c.z
    if x > (AXILA[0] + (AXILA[1] - z) * 0.25 if z < AXILA[1] else 0.105):
        hombro, codo = Vector(EXTREMIDADES["Arm"]), Vector(EXTREMIDADES["ForeArm"])
        s = (Vector((x, c.y, z)) - hombro).dot(codo - hombro) / (codo - hombro).length_squared
        return "piel_brazo" if s < 0.72 else ("piel_codo" if s < 0.98 else "piel_cuerpo")
    if z < 0.19:
        return "piel_pies"
    if z < 0.265:
        return "piel_cuerpo"
    if z < 0.575:
        return "piel_muslos"
    if z < 0.718:
        return "piel_torso"
    return "piel_cuerpo"


def partir_en_zonas(obj, rig):
    """El cuerpo en materiales con nombre para que la ropa apague lo que tapa (Ropa3D, `oculta` en ropa.json), como en ella:
      piel          lo que se ve siempre: cara, pelo, orejas, cuello, escote y manos;
      piel_cuerpo   tronco, brazos hasta la muñeca, piernas y pies: lo tapa el conjunto base (y lleva el traje interior gris con que lo hizo Meshy);
      pelo_fuera_…  el pelo y las orejas que SOBRESALEN de una capucha (una zona por combinación de capuchas): los apaga esa capucha. Misma prueba que en
                    ella: una cara de la cabeza se apaga bajo una capucha si está fuera de ella (un rayo hacia el centro de la cabeza choca con la capucha)
                    o pegada por dentro a menos de 4 mm. Escribe arte/modelos/habitante_varon_zonas.json y apunta las zonas en ropa.json."""
    import json
    from mathutils import Vector
    me = obj.data
    base = me.materials[0]
    base.name = "piel"
    indice = {"piel": 0}

    def zona_de(nombre):
        if nombre not in indice:
            copia = base.copy()
            copia.name = nombre
            me.materials.append(copia)
            indice[nombre] = len(indice)
        return indice[nombre]

    capuchas = _capuchas()
    prendas_de = {}
    muneca = EXTREMIDADES["Hand"]
    cabeza = TRONCO["Head"]
    for p in me.polygons:
        c = p.center
        x = abs(c.x)
        zona = 0
        if c.z >= cabeza[2] - 0.010:
            centro = Vector((0.0, cabeza[1], min(0.95, max(0.87, c.z))))
            d = centro - c
            fuera = []
            for prenda, arbol in capuchas:
                choca = d.length > 1e-4 and arbol.ray_cast(c + d.normalized() * 0.002, d.normalized(), d.length)[0] is not None
                cerca = arbol.find_nearest(c, 0.004)[0] is not None
                if choca or cerca:
                    fuera.append(prenda)
            if fuera:
                nombre = "pelo_fuera_" + "+".join(sorted(f.replace("_var", "") for f in fuera))
                prendas_de[nombre] = sorted(fuera)
                zona = zona_de(nombre)
        elif c.z < TRONCO["Neck"][2]:
            mano = x > muneca[0] - 0.018 and muneca[2] - 0.13 < c.z < muneca[2] + 0.075
            escote = x < 0.040 and c.y < 0.0 and c.z > TRONCO["Neck"][2] - 0.040
            if not mano and not escote:
                zona = zona_de(_subzona(c))
        if zona == 0 and c.z >= ANILLO_CUELLO:
            zona = zona_de("piel_cabeza")      # la cabeza del cuerpo sin el pelo que apagan las capuchas: la apaga una cabeza de recambio
        p.material_index = zona
    cuenta = {n: 0 for n in indice}
    nombres = {v: k for k, v in indice.items()}
    for p in me.polygons:
        cuenta[nombres[p.material_index]] += 1
    print("zonas: " + ", ".join("%s %d" % (n, k) for n, k in cuenta.items()))
    # Lo que apagaba `piel_cuerpo` entero (el conjunto base) apaga también sus trozos.
    ropa = json.loads(RUTA_ROPA.read_text(encoding="utf-8"))
    for prenda, d in ropa.items():
        if d.get("cuerpo") == "habitante_varon" and "piel_cuerpo" in d.get("oculta", []):
            d["oculta"] = [z for z in d["oculta"] if z not in SUBZONAS] + SUBZONAS
    RUTA_ROPA.write_text(json.dumps(ropa, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
    if capuchas:
        RUTA_ZONAS_PELO.write_text(json.dumps(prendas_de, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
        # Cada capucha apaga, además de lo que apaga la de ella, las zonas de pelo de ESTE cuerpo en las que figura.
        ropa = json.loads(RUTA_ROPA.read_text(encoding="utf-8"))
        for prenda, _ in capuchas:
            resto = [z for z in ropa[prenda].get("oculta", []) if not str(z).startswith("pelo_fuera_")]
            ropa[prenda]["oculta"] = resto + sorted(z for z, ps in prendas_de.items() if prenda in ps)
        RUTA_ROPA.write_text(json.dumps(ropa, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")


RUTA_ENCAJE = ""


def antes_de_exportar(obj, rig):
    partir_en_zonas(obj, rig)
    if RUTA_ENCAJE:
        ella.exportar_encaje(obj, rig, RUTA_ENCAJE)


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    destino, salida = a[0], a[1]
    global RUTA_ENCAJE
    if len(a) <= 2:
        RUTA_ENCAJE = str(Path(salida).with_name(Path(salida).stem + "_encaje.glb"))
    # `encajar` de ella lee sus tablas del módulo: se le dan las de este cuerpo.
    ella.TRONCO, ella.EXTREMIDADES, ella.MANO_A_CORAZON = TRONCO, EXTREMIDADES, MANO_A_CORAZON
    riggear(destino, salida, "HabitanteVaron", TRONCO, EXTREMIDADES, UMBRAL_CABEZA, ajustar, clips_base=(),
            donante_glb="arte/modelos/jugadora_base.glb", corte_donante=None, alto_destino=1.0, encajar_fn=ella.encajar, textura_max=2048,
            escala_final=None if len(a) > 2 else ALTO_GLB, antes_de_exportar=antes_de_exportar)
    print("ajustes: costado %d vertices; hombro %d vertices; rodilla %d vertices" % (tocados["costado"], tocados["hombro"], tocados["rodilla"]))
    if len(a) > 2:
        ella.capturas(a[2])


if __name__ == "__main__":
    main()
