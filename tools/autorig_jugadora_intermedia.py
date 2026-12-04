"""Rig de la jugadora de proporción intermedia (Meshy «Coral Sprite», 2/12/2026) con el esqueleto y los pesos de jugadora_base.

Mismo esqueleto Mixamo con dedos que la jugadora de hoy (65 huesos `mixamorig_*` + `headfront`), así que le valen sus clips por
ClipsFamilia y la ropa por piezas. El GLB sale SIN clips. Los pesos se copian de jugadora_base (ya afinados) deformándola al cuerpo nuevo.

Entrada: la malla ya decimada por herramientas/rig/decimar_por_zonas.py (pose A, mirando a −Y). Se escala a 1,0 de alto, pies en z = 0.

blender -b --factory-startup --python tools/autorig_jugadora_intermedia.py -- <decimada.glb> arte/modelos/jugadora_intermedia.glb [<carpeta de capturas de prueba>]

Con la carpeta, deja además capturas de la malla YA RIGGEADA en poses de prueba (brazos arriba, codos y rodillas a 90°, puño cerrado) para ver
los pesos sin abrir Godot.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from autorig_tendera import riggear  # noqa: E402
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "herramientas" / "rig"))
import espinilla_intermedia  # noqa: E402
import muslos_intermedia  # noqa: E402


# Articulaciones medidas sobre la malla decimada (centro de cada sección por alturas y a lo largo del brazo), alto 1,0 y pies en z = 0.
TRONCO = {
    "Hips": (0, -0.010, 0.560),
    "Spine": (0, -0.014, 0.600),
    "Spine1": (0, -0.022, 0.640),
    "Spine2": (0, -0.022, 0.680),
    "Neck": (0, -0.005, 0.745),
    "Head": (0, 0.012, 0.785),
    "HeadTop_End": (0, 0.005, 1.000),
}
EXTREMIDADES = {
    "Shoulder": (0.030, -0.005, 0.715),
    "Arm": (0.088, 0.004, 0.695),
    "ForeArm": (0.142, 0.002, 0.626),
    "Hand": (0.196, -0.008, 0.556),
    "UpLeg": (0.052, -0.011, 0.525),
    "Leg": (0.068, 0.004, 0.320),
    "Foot": (0.088, 0.014, 0.060),
    "ToeBase": (0.090, -0.070, 0.015),
    "Toe_End": (0.090, -0.108, 0.012),
}
# De la muñeca a la última articulación del dedo corazón (Middle4), lado izquierdo (x > 0): la mano cuelga casi en la línea del brazo.
MANO_A_CORAZON = (0.059, 0.000, -0.070)
# Alto del GLB que se exporta: el de jugadora_base. La cadena de ropa (herramientas/rig/encajar_ropa.py: márgenes, alturas de las configs) trabaja a esa
# escala; el juego le da su alto con Pj3D.set_alto. Con carpeta de capturas (3.er argumento) el GLB sale a 1,0, que es como están puestas las cámaras.
ALTO_GLB = 1.7
# Por encima de esto todo es de Head (pelo, orejas); rampa desde el cuello. La barbilla queda a 0,78.
UMBRAL_CABEZA = (0.762, 0.790)


def encajar(huesos, pre):
    """Tronco y extremidades de las tablas; los dedos, los del donante girados a la dirección de la mano nueva y escalados a su largo;
    cualquier otro hueso (headfront) cuelga de su padre a la escala de la cabeza."""
    pos = {pre + n: Vector(p) for n, p in TRONCO.items()}
    for lado, signo in (("Left", 1), ("Right", -1)):
        for n, (x, y, z) in EXTREMIDADES.items():
            pos[pre + lado + n] = Vector((x * signo, y, z))
        mano = pre + lado + "Hand"
        d_don = huesos[pre + lado + "HandMiddle4"]["cabeza"] - huesos[mano]["cabeza"]
        d_new = Vector((MANO_A_CORAZON[0] * signo, MANO_A_CORAZON[1], MANO_A_CORAZON[2]))
        giro = d_don.rotation_difference(d_new)
        k = d_new.length / d_don.length
        for n, h in huesos.items():
            if n.startswith(mano) and n != mano:
                pos[n] = pos[mano] + giro @ (h["cabeza"] - huesos[mano]["cabeza"]) * k
    k_cabeza = (pos[pre + "HeadTop_End"] - pos[pre + "Head"]).length / (huesos[pre + "HeadTop_End"]["cabeza"] - huesos[pre + "Head"]["cabeza"]).length
    pendientes = [n for n in huesos if n not in pos]
    for n in pendientes:
        padre = huesos[n]["padre"]
        pos[n] = pos[padre] + (huesos[n]["cabeza"] - huesos[padre]["cabeza"]) * k_cabeza
    print("encaje: %d huesos; extra: %s" % (len(pos), pendientes))
    return pos


tocados = {"costado": 0, "hombro": 0, "rodilla": 0}
# Media banda (en alto 1,0) de la mezcla muslo/espinilla alrededor del hueso de la rodilla. Probado el 3/12 en Blender: ±0,03 dejaba una arruga marcada sobre la
# rodilla a 50° vista de frente; ±0,04 la suaviza y la pierna sigue partiendo por la rodilla.
RODILLA_BANDA = 0.04


def _quitar(w, fuera, repuesto):
    """Quita de `w` los huesos para los que `fuera(nombre)` es cierto y renormaliza; si se queda vacío, todo a `repuesto`."""
    resto = {n: x for n, x in w.items() if not fuera(n)}
    total = sum(resto.values())
    if total < 1e-4:
        return {repuesto: 1.0}
    return {n: x / total for n, x in resto.items()}


def ajustar(p, color, w, pre):
    """El donante es chibi (brazos cortos pegados al cuerpo, cabeza y pelo grandes): al deformarlo al cuerpo nuevo, su brazo queda junto al costado
    y su pelo junto al hombro, y la transferencia por cercanía les daba esos pesos al costado del tronco y al trapecio. Dos reglas de posición:"""
    x = abs(p.x)
    brazo = lambda n: any(t in n for t in ("Arm", "Hand"))          # Arm, ForeArm, Hand y dedos (Shoulder no)
    # a) COSTADO: lo que queda por dentro de la línea del brazo (su eje menos su radio) es tronco o cadera y no sigue al brazo.
    eje_brazo = 0.088 + (0.695 - p.z) * 0.777
    if p.z < 0.700 and x < min(eje_brazo - 0.035, 0.135) and any(brazo(n) for n in w):
        tocados["costado"] += 1
        w = _quitar(w, brazo, pre + ("Spine1" if p.z > 0.60 else "Hips"))
    # b) HOMBRO Y TRAPECIO: por debajo del cuello y fuera de él, nada sigue a la cabeza.
    if (p.z < 0.735 or (p.z < 0.750 and x > 0.045)) and (pre + "Head") in w:
        tocados["hombro"] += 1
        w = _quitar(w, lambda n: n == pre + "Head" or n == "headfront", pre + "Spine2")
    # c) RODILLA (3/12, Pablo: «el ángulo de inclinación de la rodilla es poco natural ya que gira la pierna en U»): los pesos del donante chibi, deformados a
    # estas piernas largas, mezclaban muslo y espinilla del 20 % al 34 % del alto (24 cm a 1,7) con el punto medio 1,5 cm bajo el hueso: al doblar, media
    # espinilla seguía al muslo y la pierna se curvaba entera. Se reparte lo que tienen entre los dos en una banda de ±RODILLA_BANDA centrada en el hueso.
    if 0.12 < p.z < 0.45:
        lado = "Left" if p.x > 0 else "Right"
        muslo, espinilla = pre + lado + "UpLeg", pre + lado + "Leg"
        tot = w.get(muslo, 0.0) + w.get(espinilla, 0.0)
        if tot > 0.02:
            tocados["rodilla"] += 1
            t = min(1.0, max(0.0, (EXTREMIDADES["Leg"][2] + RODILLA_BANDA - p.z) / (2 * RODILLA_BANDA)))
            t = t * t * (3 - 2 * t)
            w = dict(w)
            w[muslo], w[espinilla] = tot * (1 - t), tot * t
            w = {n: x for n, x in w.items() if x > 1e-4}
    return w


# Capuchas encajadas para este cuerpo: carpeta de herramientas/rig/encajar_ropa.py (arte/meshy/entrada/jugadora_intermedia/ropa/<carpeta>/<carpeta>.json)
# -> id de la prenda en arte/modelos/ropa.json. Con ellas se calcula qué pelo sobresale de CADA capucha (ver partir_en_zonas).
CAPUCHAS = {"capelina_campana": "capelina_campana_int", "capa_larga": "capa_larga_int", "capa_roja_v2": "capa_roja_v2_int","capucha_verde": "capucha_verde_int", "capa": "capucha_int"}
CARPETA_ROPA = Path(__file__).resolve().parents[1] / "arte/meshy/entrada/jugadora_intermedia/ropa"
RUTA_ZONAS_PELO = Path(__file__).resolve().parents[1] / "arte/modelos/jugadora_intermedia_zonas.json"


def _capuchas():
    """[(id de prenda, árbol BVH de la capucha a alto 1,0)] de las capuchas que estén encajadas en esta máquina."""
    import json
    from mathutils.bvhtree import BVHTree
    res = []
    for carpeta, prenda in CAPUCHAS.items():
        ruta = CARPETA_ROPA / carpeta / (carpeta + ".json")
        if not ruta.exists():
            continue
        d = json.loads(ruta.read_text(encoding="utf-8"))
        vs = [Vector((q[0], -q[2], q[1])) / ALTO_GLB for q in d["pos"]]        # espacio de la malla (Y arriba, 1,7) -> Blender a alto 1,0 (sin acortar la espinilla)
        tris = [tuple(d["idx"][k:k + 3]) for k in range(0, len(d["idx"]), 3)]
        res.append((prenda, BVHTree.FromPolygons(vs, tris, all_triangles=True)))
    return res


def partir_en_zonas(obj, rig):
    """El cuerpo en varios materiales (= superficies con nombre al importarlo en Godot) para que la ropa apague lo que tapa (Ropa3D, `oculta` en ropa.json):
      piel          lo que se ve siempre: cara, pelo, orejas, cuello, escote y manos;
      piel_cuerpo   tronco, brazos hasta la muñeca, piernas y pies: lo tapa el conjunto base (camisa, pantalón y botas);
      pelo_fuera_…  el pelo y las orejas que SOBRESALEN de una capucha (una zona por combinación de capuchas): los apaga esa capucha.
    3/12 (Pablo, con la capa roja nueva: «lo peor es el hueco en la cabeza»): antes el pelo de la capucha se apagaba con un corte fijo por alturas, el mismo
    para todas; con una capucha más alta o más ancha que el corte, el flequillo quedaba mordido y se veía el hueco. Ahora se calcula CON CADA CAPUCHA: una
    cara de la cabeza se apaga bajo una capucha solo si está fuera de ella (un rayo hacia el centro de la cabeza choca con la capucha) o pegada por dentro a
    menos de 4 mm. Lo que queda dentro de la capucha o en su abertura se ve entero. Escribe arte/modelos/jugadora_intermedia_zonas.json (zona -> prendas).
    Sin capuchas encajadas en esta máquina (la carpeta de entrada no va en git), vale el corte fijo de antes como `pelo_atras`.
    Por la posición del centro de cada cara, a alto 1,0 (se llama antes de escalar)."""
    import json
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
    for p in me.polygons:
        c = p.center
        x = abs(c.x)
        zona = 0
        if c.z >= 0.775:
            if capuchas:
                centro = Vector((0.0, 0.012, min(0.94, max(0.86, c.z))))
                d = centro - c
                fuera = []
                for prenda, arbol in capuchas:
                    choca = d.length > 1e-4 and arbol.ray_cast(c + d.normalized() * 0.002, d.normalized(), d.length)[0] is not None
                    cerca = arbol.find_nearest(c, 0.004)[0] is not None
                    if choca or cerca:
                        fuera.append(prenda)
                if fuera:
                    nombre = "pelo_fuera_" + "+".join(sorted(x_.replace("_int", "") for x_ in fuera))
                    prendas_de[nombre] = sorted(fuera)
                    zona = zona_de(nombre)
            else:
                oreja = x > 0.100 and 0.83 < c.z < 0.90
                if x > 0.085 or (not oreja and (c.y > -0.010 or c.z > 0.955 or (x > 0.060 and c.y > -0.035))):
                    zona = zona_de("pelo_atras")
        elif c.z < 0.745:
            # (Pablo: «las manos cortadas») la piel visible empieza 3 cm antes de la muñeca (0,196), bajo el puño; la manga va centrada en el brazo y
            # ensanchada en el encaje (ropa_intermedia_conjunto.json).
            mano = x > 0.178 and 0.44 < c.z < 0.63
            escote = x < 0.040 and c.y < 0.0 and c.z > 0.700
            if not mano and not escote:
                zona = zona_de("piel_cuerpo")
        p.material_index = zona
    cuenta = {n: 0 for n in indice}
    nombres = {v: k for k, v in indice.items()}
    for p in me.polygons:
        cuenta[nombres[p.material_index]] += 1
    print("zonas: " + ", ".join("%s %d" % (n, k) for n, k in cuenta.items()))
    if capuchas:
        RUTA_ZONAS_PELO.write_text(json.dumps(prendas_de, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")


# ---------- capturas de prueba (malla ya riggeada, en poses) ----------

def _camara(nombre, pos, mira, tam):
    cd = bpy.data.cameras.new(nombre)
    cd.type = "ORTHO"
    cd.ortho_scale = tam
    c = bpy.data.objects.new(nombre, cd)
    bpy.context.scene.collection.objects.link(c)
    c.location = pos
    c.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return c


def _foto(ruta, cam):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 900
    sc.render.resolution_y = 900
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)


def _girar_mundo(rig, hueso, eje, grados):
    """Gira el hueso `grados` alrededor de un eje del MUNDO (da igual cómo vayan sus ejes locales)."""
    pb = rig.pose.bones[hueso]
    bpy.context.view_layer.update()
    m = (rig.matrix_world @ pb.matrix).to_3x3().normalized()
    eje_local = m.inverted() @ Vector(eje)
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(eje_local, math.radians(grados))


def capturas(carpeta):
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    pre = "mixamorig_" if "mixamorig_Hips" in rig.pose.bones else "mixamorig:"
    Path(carpeta).mkdir(parents=True, exist_ok=True)
    frente = _camara("frente", (0, -5, 0.52), (0, 0, 0.52), 1.25)
    tres = _camara("tres", (-3, -4, 0.75), (0, 0, 0.52), 1.25)
    lado = _camara("lado", (5, 0, 0.52), (0, 0, 0.52), 1.25)
    mano = _camara("mano", (0.9, -4.5, 0.75), (0.26, 0, 0.60), 0.32)

    def reposo():
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = Quaternion()
            pb.location = (0, 0, 0)

    _foto(str(Path(carpeta) / "rig_reposo.png"), frente)
    # 1) brazos en cruz y arriba (axila y hombro)
    for lado_n, s in (("Left", 1), ("Right", -1)):
        _girar_mundo(rig, pre + lado_n + "Arm", (0, 1, 0), -95 * s)
    _foto(str(Path(carpeta) / "rig_brazos_arriba.png"), frente)
    reposo()
    # 2) codos a 90° hacia delante y rodilla izquierda levantada (codo, rodilla, cadera)
    for lado_n, s in (("Left", 1), ("Right", -1)):
        _girar_mundo(rig, pre + lado_n + "ForeArm", (1, 0, 0), 90)
    _girar_mundo(rig, pre + "LeftUpLeg", (1, 0, 0), 80)
    _girar_mundo(rig, pre + "LeftLeg", (1, 0, 0), -90)
    _foto(str(Path(carpeta) / "rig_codos_rodilla_tres_cuartos.png"), tres)
    _foto(str(Path(carpeta) / "rig_codos_rodilla_lado.png"), lado)
    reposo()
    # 3) puño: cada falange de la mano izquierda 55° sobre su eje de flexión (el mismo eje local +X que cierra Pj3D.MANO_RELAJADA)
    for dedo in ("Index", "Middle", "Ring", "Pinky"):
        for f in (1, 2, 3):
            pb = rig.pose.bones[pre + "LeftHand" + dedo + str(f)]
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = Quaternion((1, 0, 0), math.radians(55))
    _girar_mundo(rig, pre + "LeftArm", (0, 1, 0), -40)
    _foto(str(Path(carpeta) / "rig_puno.png"), mano)
    reposo()
    _girar_mundo(rig, pre + "LeftArm", (0, 1, 0), -40)
    _foto(str(Path(carpeta) / "rig_mano_abierta.png"), mano)
    reposo()
    # 4) cabeza girada (cuello y pelo)
    _girar_mundo(rig, pre + "Head", (0, 0, 1), 50)
    _foto(str(Path(carpeta) / "rig_cabeza_girada.png"), frente)
    reposo()


def _mover_alturas(obj, rig, fn):
    """Aplica `fn(z)` a la altura de cada vértice y de cada cabeza y cola de hueso (datos, sin tocar transformaciones ni pesos)."""
    for v in obj.data.vertices:
        v.co.z = fn(v.co.z)
    obj.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for h in rig.data.edit_bones:
        h.head.z = fn(h.head.z)
        h.tail.z = fn(h.tail.z)
    bpy.ops.object.mode_set(mode="OBJECT")


def _ensanchar(obj, rig):
    """Muslos ×1,20 y cadera ×1,06 (herramientas/rig/muslos_intermedia.py), a alto 1,0 y sin acortar. Los brazos y las manos no se mueven (por sus pesos);
    de los huesos solo cambia la cadera (las cabezas de UpLeg se abren con ella; los ejes de las piernas no se desplazan)."""
    nombres = {g.index: g.name for g in obj.vertex_groups}
    for v in obj.data.vertices:
        brazo = sum(g.weight for g in v.groups if g.group in nombres and any(k in nombres[g.group] for k in ("Arm", "Hand")))
        v.co.x, v.co.y = muslos_intermedia.ensanchar(v.co.x, v.co.y, v.co.z, brazo)
    obj.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for h in rig.data.edit_bones:
        if any(k in h.name for k in ("Arm", "Hand", "Shoulder")):
            continue
        for p in (h.head, h.tail):
            p.x, p.y = muslos_intermedia.ensanchar(p.x, p.y, p.z)
    bpy.ops.object.mode_set(mode="OBJECT")


def antes_de_exportar(obj, rig):
    """Zonas (a alto 1,0, sin ensanchar ni acortar, donde están medidas); el cuerpo de ENCAJE (así, tal cual); los muslos y la cadera más anchos
    (herramientas/rig/muslos_intermedia.py); y la espinilla corta (herramientas/rig/espinilla_intermedia.py)."""
    partir_en_zonas(obj, rig)
    if RUTA_ENCAJE:
        exportar_encaje(obj, rig, RUTA_ENCAJE)
    _ensanchar(obj, rig)
    _mover_alturas(obj, rig, espinilla_intermedia.acortar)


RUTA_ENCAJE = ""      # la pone main(): jugadora_intermedia_encaje.glb junto a la salida (sin carpeta de capturas)


def exportar_encaje(obj, rig, ruta):
    """jugadora_intermedia_encaje.glb: el cuerpo SIN ensanchar ni acortar, a 1,7 de alto, con los mismos pesos y huesos. Sobre él se encaja la ropa (las
    alturas y anchos de las configs ropa_intermedia_*.json están medidos en este cuerpo); montar_ropa_glb.gd la ensancha y la acorta como el del juego."""
    copia_rig = rig.copy()
    copia_rig.data = rig.data.copy()
    copia = obj.copy()
    copia.data = obj.data.copy()
    for o in (copia_rig, copia):
        bpy.context.scene.collection.objects.link(o)
    copia.parent = copia_rig
    for m in copia.modifiers:
        if m.type == "ARMATURE":
            m.object = copia_rig
    for v in copia.data.vertices:
        v.co *= ALTO_GLB
    copia.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = copia_rig
    copia_rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for h in copia_rig.data.edit_bones:
        h.head = h.head * ALTO_GLB
        h.tail = h.tail * ALTO_GLB
    bpy.ops.object.mode_set(mode="OBJECT")
    copia.select_set(True)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_animations=False, export_skins=True,
                              export_image_format="JPEG")
    bpy.data.objects.remove(copia, do_unlink=True)
    bpy.data.objects.remove(copia_rig, do_unlink=True)
    print("encaje: " + ruta)


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    destino, salida = a[0], a[1]
    global RUTA_ENCAJE
    if len(a) <= 2:
        RUTA_ENCAJE = str(Path(salida).with_name(Path(salida).stem + "_encaje.glb"))
    riggear(destino, salida, "JugadoraIntermedia", TRONCO, EXTREMIDADES, UMBRAL_CABEZA, ajustar, clips_base=(),
            donante_glb="arte/modelos/jugadora_base.glb", corte_donante=None, alto_destino=1.0, encajar_fn=encajar, textura_max=2048,
            escala_final=None if len(a) > 2 else ALTO_GLB, antes_de_exportar=antes_de_exportar)
    print("ajustes: costado %d vertices; hombro %d vertices; rodilla %d vertices" % (tocados["costado"], tocados["hombro"], tocados["rodilla"]))
    if len(a) > 2:
        capturas(a[2])


if __name__ == "__main__":
    main()
