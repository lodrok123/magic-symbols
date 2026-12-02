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


tocados = {"costado": 0, "hombro": 0}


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
    return w


def partir_en_zonas(obj, rig):
    """El cuerpo en TRES materiales (= tres superficies con nombre al importarlo en Godot) para que la ropa apague lo que tapa (Ropa3D, `oculta` en ropa.json):
      piel         lo que se ve siempre: cara, flequillo y mechones de delante, orejas, cuello, escote y manos;
      piel_cuerpo  tronco, brazos hasta la muñeca, piernas y pies: lo tapa el conjunto base (camisa, pantalón y botas);
      pelo_atras   la mitad de atrás y la coronilla de la cabeza (pelo incluido): lo tapan las capuchas.
    Por la posición del centro de cada cara, a alto 1,0 (se llama antes de escalar)."""
    me = obj.data
    base = me.materials[0]
    base.name = "piel"
    for nombre in ("piel_cuerpo", "pelo_atras"):
        copia = base.copy()
        copia.name = nombre
        me.materials.append(copia)
    cuenta = [0, 0, 0]
    for p in me.polygons:
        c = p.center
        x = abs(c.x)
        zona = 0
        if c.z >= 0.775:
            oreja = x > 0.100 and 0.83 < c.z < 0.90
            # de lado (x > 0,06) el corte va más adelante: los mechones laterales atravesaban la capucha ceñida; los de junto a la cara se quedan
            # 3.ª pasada (Pablo señaló un mechón atravesando el lateral de la capucha): todo lo que queda por fuera de x 0,085 (mechones laterales y orejas,
            # que con la capucha puesta ya no se veían de frente) se apaga también.
            if x > 0.085 or (x > 0.070 and c.y > -0.020 and 0.82 < c.z < 0.91) or (not oreja and (c.y > -0.010 or c.z > 0.928 or (x > 0.060 and c.y > -0.035))):
                zona = 2
        elif c.z < 0.745:
            # (Pablo: «las manos cortadas») la piel visible empieza 3 cm antes de la muñeca (0,196), bajo el puño: con 0,185 quedaba un hueco entre puño y mano
            # (4.ª pasada: con 0,165 asomaba medio antebrazo rosa alrededor de la manga, que es más fina que el brazo. A 0,180, y la manga se saca fuera de la
            # piel en el encaje: `margen_zonas` de ropa_intermedia_conjunto.json.)
            mano = x > 0.178 and 0.44 < c.z < 0.63
            escote = x < 0.040 and c.y < 0.0 and c.z > 0.700
            if not mano and not escote:
                zona = 1
        p.material_index = zona
        cuenta[zona] += 1
    print("zonas: piel %d caras, piel_cuerpo %d, pelo_atras %d" % tuple(cuenta))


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


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    destino, salida = a[0], a[1]
    riggear(destino, salida, "JugadoraIntermedia", TRONCO, EXTREMIDADES, UMBRAL_CABEZA, ajustar, clips_base=(),
            donante_glb="arte/modelos/jugadora_base.glb", corte_donante=None, alto_destino=1.0, encajar_fn=encajar, textura_max=2048,
            escala_final=None if len(a) > 2 else ALTO_GLB, antes_de_exportar=partir_en_zonas)
    print("ajustes: costado %d vertices; hombro %d vertices" % (tocados["costado"], tocados["hombro"]))
    if len(a) > 2:
        capturas(a[2])


if __name__ == "__main__":
    main()
