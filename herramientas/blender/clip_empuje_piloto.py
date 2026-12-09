#!/usr/bin/env python3
"""CLIP «EMPUJE» DE LA JUGADORA, HECHO POR SCRIPT EN BLENDER (9/12, piloto: ¿vale una animación por poses clave, IK y solapes para sustituir los clips de Meshy/Mixamo del cast?).

Qué hace: importa el esqueleto de la jugadora (jugadora_intermedia.glb por defecto: el que se juega, en metros; con --modelo arte/modelos/jugadora_base.glb sirve igual, el retarget copia el
MOVIMIENTO y no depende del reposo), parte del primer fotograma del idle del juego (output/clip_empuje_piloto/idle_<id>.json, lo escribe herramientas/exportar_idle_jugadora.gd) y construye el
gesto Empuje a 30 fps: Preparar (f0) → Arrancar (f3) → aceleración (f6) → SOLTAR / DISPARO (f8) → rebasar (f10) → mantener (f12) → recuperar (f20).
Hornea TODO a claves FK en cada fotograma, exporta un GLB (esqueleto + animaciones «Blender_Empuje» y «Reposo») y le quita la malla con arte/meshy/solo_clips.py.

Cómo se pone una pose (TODO son datos aquí abajo: CLAVES; se afinan sin tocar el código):
  · Los ejes son los del PERSONAJE, no los del hueso: (d, i, a) = (delante, izquierda, arriba) y los ángulos van en grados.
  · {"rot": (cabeceo, guiñada, alabeo)}   giro EXTRA sobre el idle, en ejes del cuerpo y con pivote en la articulación (cabeceo + = inclinarse hacia delante; guiñada + = girar hacia la
                                          IZQUIERDA del personaje, o sea el hombro derecho va hacia delante; alabeo + = inclinarse hacia la DERECHA).
  · {"aim": (d, i, a), "roll": grados}    la dirección ABSOLUTA a la que apunta el tramo del hueso (del hombro al codo, del codo a la muñeca…); sin torsión de más (giro mínimo) y «roll» es
                                          el giro sobre su propio eje (palma). Para brazos y manos: es más fácil que pensar en cadenas de ángulos.
  · Hips: {"mov": (d, i, a) en METROS, "rot": …}. Los pies: IK analítico de pierna; cada tobillo va donde lo deja el idle más lo que digan las claves «RightFoot»/«LeftFoot» (pasada 3: los dos pies dan paso).
  · Dedos: {"curl": grados de cierre EXTRA sobre la mano relajada del juego (Pj3D.MANO_RELAJADA), "spread": grados de apertura lateral}.
Entre claves se interpola con cúbicas monótonas (PCHIP): sin rebasar de más y con tangente CERO en los extremos (la anticipación frena y se queda), pero pasando a toda velocidad por las
claves de en medio: de ahí que el disparo entre de golpe y siga hasta el rebase (f10) en vez de frenar en f8. SOLAPE (LEAD): cada hueso lee la curva con un adelanto en fotogramas
(cadera y columna van por delante, la mano y los dedos detrás).

Uso (Blender 5.2):
  blender -b --python herramientas/blender/clip_empuje_piloto.py -- [--modelo RUTA.glb] [--idle RUTA.json] [--salida RUTA.glb] [--tira DIR] [--fotogramas 0,3,6,8,10,14,20]
  --tira DIR  además renderiza las vistas (tres cuartos y perfil) de esos fotogramas en DIR (después: herramientas/blender/tira_poses_empuje.py las junta)
"""
import bpy, sys, os, json, math, subprocess
from mathutils import Vector, Quaternion, Matrix

# ------------------------------------------------------------------------------------------------ DATOS
FPS = 30
ULTIMO = 20                       # fotograma final (21 fotogramas, 0,67 s)
NOMBRE_CLIP = "Blender_Empuje"
NOMBRE_REF = "Reposo"             # un fotograma del idle: es la «referencia» del retarget (altura de los pies)

## 9/12 (pasada 2, Pablo: «el pipeline está bien, las poses son demasiado tímidas»): torsión de 35–45°, paso con el pie derecho, estocada en f8, brazo del libro de contrapeso.
## 9/12 (pasada 3, Pablo: «f8 parece una sentadilla, no la estocada ancha de la lámina»): las PIERNAS. Pie derecho 32 cm adelante, pie izquierdo da un paso atrás de 10 cm (puntas hacia fuera), cadera 14 cm adelante y solo 5 cm abajo, torso más erguido (6°).
# Adelanto (en fotogramas) con que cada hueso lee su curva: + = va por delante, − = arrastra (solape). Los huesos que no salen no tienen adelanto.
LEAD = {
    "Hips": 1.0, "Spine": 1.5, "Spine1": 1.0, "Spine2": 0.5, "Neck": 0.5, "Head": 0.0,
    "RightShoulder": 1.0, "RightArm": 1.0, "RightForeArm": 0.5, "RightHand": 0.0,
    "LeftShoulder": 1.0, "LeftArm": 1.0, "LeftForeArm": 0.5, "LeftHand": 0.0,
}
LEAD_DEDOS = -1.5                 # los dedos de cada mano van 1,5 fotogramas detrás de la muñeca

# Las poses: fotograma → hueso (sin «mixamorig_») → especificación (ver arriba). Entre claves, PCHIP. Un hueso solo conserva lo que se dice.
# Antes del primer fotograma dado y después del último, el hueso se queda en su valor. «rot», «mov», «curl», «spread» sin clave en f0 y en ULTIMO valen 0; «aim» DEBE ir en f0 y ULTIMO.
# «palma»: hacia dónde mira la palma (d, i, a); el script calcula el giro de la mano y reparte la mitad en el antebrazo (sin «caramelo»).
# «RightFoot» / «LeftFoot»: objetivo del TOBILLO respecto al idle, «mov» en metros (d, i, a) y «rot» = (cabeceo, 0, 0) del pie (+ = puntas hacia abajo). Sin claves = clavado donde el idle.
F0_ZURDA = {"LeftArm": {"aim": (0.25, 0.10, -0.96)}, "LeftForeArm": {"aim": (0.92, -0.38, 0.0)}, "LeftHand": {"aim": (0.93, -0.36, 0.05), "palma": (0, 0, 1)}}
F0_DERECHA = {"RightArm": {"aim": (0.22, -0.10, -0.96)}, "RightForeArm": {"aim": (0.72, 0.52, -0.40)}, "RightHand": {"aim": (0.70, 0.55, -0.45), "palma": (0, 0, -1)}}
CLAVES = {
    0: dict({   # PREPARAR: libro (invisible) en la izquierda delante del estómago, antebrazo horizontal, palma ARRIBA; la derecha sobre la página en pinza
        "Hips": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
        "Spine": {"rot": (2, 0, 0)}, "Spine1": {"rot": (2, 0, 0)}, "Spine2": {"rot": (1, 0, 0)},
        "Neck": {"rot": (4, 0, 0)}, "Head": {"rot": (12, 0, 0)},
        "RightFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)}, "LeftFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
    }, **F0_ZURDA, **F0_DERECHA),
    3: {        # ARRANCAR (enroscarse): hombro derecho ATRÁS, peso en la pierna izquierda, la mano derecha junto a la oreja izquierda con el codo hacia el objetivo, la cabeza ya mira al objetivo
        "Hips": {"mov": (0, 0.04, 0.01), "rot": (0, -15, 0)},
        "Spine": {"rot": (-2, -12, 0)}, "Spine1": {"rot": (-2, -12, 0)}, "Spine2": {"rot": (-1, -12, 0)},
        "RightShoulder": {"rot": (0, -4, 0)}, "LeftShoulder": {"rot": (0, 0, 0)},
        "Neck": {"rot": (0, 15, 0)}, "Head": {"rot": (0, 35, 0)},
        "LeftArm": {"aim": (0.30, 0.20, -0.93)}, "LeftForeArm": {"aim": (0.90, -0.35, 0.02)}, "LeftHand": {"aim": (0.92, -0.33, 0.05), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.80, 0.30, 0.50)}, "RightForeArm": {"aim": (-0.35, 0.75, 0.55)}, "RightHand": {"aim": (-0.30, 0.70, 0.65), "palma": (-0.5, -0.7, 0.2)},
        "RightFoot": {"mov": (0, 0, 0.02), "rot": (20, 0, 0)},
    },
    4: {        # el pie izquierdo sigue clavado hasta aquí
        "LeftFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
    },
    5: {        # el pie derecho en el aire
        "RightFoot": {"mov": (0.17, -0.05, 0.08), "rot": (-5, 0, 0)},
        "LeftFoot": {"mov": (-0.07, 0.022, 0.015), "rot": (8, 16, 0)},   # paso corto atrás: la bola del pie va delante, el talón apenas despega
    },
    6: {        # ACELERACIÓN: el torso se desenrosca de golpe, el codo va por delante y la mano detrás; el talón derecho toca
        "Hips": {"mov": (0.07, 0.0, -0.045), "rot": (0, -2, 0)},
        "Spine": {"rot": (2, 4, 0)}, "Spine1": {"rot": (2, 4, 0)}, "Spine2": {"rot": (2, 4, 0)},
        "RightShoulder": {"rot": (0, 2, 0)}, "LeftShoulder": {"rot": (0, 0, 0)},
        "Neck": {"rot": (0, 0, 0)}, "Head": {"rot": (0, 0, 0)},
        "LeftArm": {"aim": (-0.10, 0.45, -0.88)}, "LeftForeArm": {"aim": (0.72, 0.30, 0.02)}, "LeftHand": {"aim": (0.78, 0.28, 0.05), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.90, -0.30, 0.30)}, "RightForeArm": {"aim": (0.30, 0.35, 0.88)}, "RightHand": {"aim": (0.10, 0.20, 0.97), "palma": (0.9, 0, 0.2)},
        "RightFoot": {"mov": (0.30, -0.075, 0.025), "rot": (-15, 0, 0)},
        "LeftFoot": {"mov": (-0.17, 0.035, 0.0), "rot": (0, 28, 0)},
    },
    7: {        # el pie derecho plantado
        "RightFoot": {"mov": (0.32, -0.08, 0.0), "rot": (0, 0, 0)},
    },
    8: {        # SOLTAR (DISPARO): estocada; el brazo derecho recto al frente, palma al objetivo, dedos abiertos; el izquierdo atrás y afuera de contrapeso, libro a nivel
        "Hips": {"mov": (0.23, -0.01, -0.070), "rot": (0, 10, 0)},
        "Spine": {"rot": (2, 15, 0)}, "Spine1": {"rot": (2, 15, 0)}, "Spine2": {"rot": (2, 15, 0)},
        "RightShoulder": {"rot": (0, 6, 0)}, "LeftShoulder": {"rot": (0, 6, 0)},
        "Neck": {"rot": (-1, -22, 0)}, "Head": {"rot": (0, -33, 0)},
        "LeftArm": {"aim": (-0.47, 0.67, -0.57)}, "LeftForeArm": {"aim": (0.77, 0.64, 0.0)}, "LeftHand": {"aim": (0.78, 0.62, 0.06), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.99, -0.04, 0.07)}, "RightForeArm": {"aim": (0.995, -0.04, 0.09)}, "RightHand": {"aim": (0.35, -0.03, 0.94), "palma": (1, 0, 0)},
    },
    9: {        # rebase del torso y los hombros (1–2 fotogramas más allá que el brazo)
        "Spine2": {"rot": (2, 19, 0)}, "RightShoulder": {"rot": (0, 11, 0)}, "LeftShoulder": {"rot": (0, 9, 0)},
    },
    10: {       # REBASE: el brazo 4° más allá, los dedos al máximo, la cadera 1 cm más baja
        "Hips": {"mov": (0.23, -0.01, -0.080), "rot": (0, 11, 0)},
        "Spine": {"rot": (2, 16, 0)}, "Spine1": {"rot": (2, 17, 0)}, "Spine2": {"rot": (2, 20, 0)},
        "RightShoulder": {"rot": (0, 12, 0)}, "LeftShoulder": {"rot": (0, 10, 0)},
        "Neck": {"rot": (-1, -23, 0)}, "Head": {"rot": (0, -36, 0)},
        "LeftArm": {"aim": (-0.52, 0.68, -0.50)}, "LeftForeArm": {"aim": (0.77, 0.64, 0.0)}, "LeftHand": {"aim": (0.78, 0.62, 0.06), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.99, -0.10, 0.14)}, "RightForeArm": {"aim": (0.99, -0.10, 0.17)}, "RightHand": {"aim": (0.25, -0.05, 0.97), "palma": (1, 0, 0)},
        "RightFoot": {"mov": (0.32, -0.08, 0.0), "rot": (0, 0, 0)},
        "LeftFoot": {"mov": (-0.17, 0.035, 0.0), "rot": (0, 28, 0)},
    },
    11: {       # la cabeza asienta un fotograma después del torso
        "Head": {"rot": (0, -37, 0)},
    },
    12: {       # MANTENER: asienta un poco
        "Hips": {"mov": (0.23, -0.01, -0.075), "rot": (0, 10, 0)},
        "Spine": {"rot": (2, 15, 0)}, "Spine1": {"rot": (2, 15, 0)}, "Spine2": {"rot": (2, 16, 0)},
        "RightShoulder": {"rot": (0, 8, 0)}, "LeftShoulder": {"rot": (0, 8, 0)},
        "Neck": {"rot": (-1, -22, 0)}, "Head": {"rot": (0, -34, 0)},
        "LeftArm": {"aim": (-0.50, 0.68, -0.52)}, "LeftForeArm": {"aim": (0.77, 0.64, 0.0)}, "LeftHand": {"aim": (0.78, 0.62, 0.06), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.99, -0.05, 0.08)}, "RightForeArm": {"aim": (0.995, -0.05, 0.10)}, "RightHand": {"aim": (0.32, -0.04, 0.95), "palma": (1, 0, 0)},
    },
    14: {       # el pie derecho sigue plantado; el brazo empieza a plegarse
        "RightFoot": {"mov": (0.32, -0.08, 0.0), "rot": (0, 0, 0)},
        "LeftFoot": {"mov": (-0.17, 0.035, 0.0), "rot": (0, 28, 0)},
        "RightArm": {"aim": (0.85, -0.10, 0.05)}, "RightForeArm": {"aim": (0.85, 0.20, 0.45)}, "RightHand": {"aim": (0.50, 0.25, 0.80), "palma": (0.8, 0.3, 0.2)},
    },
    16: {       # RECUPERAR: la cadera sube hacia el centro, el torso se desenrosca, el pie derecho va hacia atrás (a 3 cm del suelo)
        "Hips": {"mov": (0.05, 0.0, -0.025), "rot": (0, 3, 0)},
        "Spine": {"rot": (3, 6, 0)}, "Spine1": {"rot": (3, 6, 0)}, "Spine2": {"rot": (2, 6, 0)},
        "RightShoulder": {"rot": (0, 2, 0)}, "LeftShoulder": {"rot": (0, 2, 0)},
        "Neck": {"rot": (3, -6, 0)}, "Head": {"rot": (8, -10, 0)},
        "LeftArm": {"aim": (0.15, 0.22, -0.96)}, "LeftForeArm": {"aim": (0.90, -0.25, 0.0)}, "LeftHand": {"aim": (0.92, -0.25, 0.05), "palma": (0, 0, 1)},
        "RightArm": {"aim": (0.40, -0.10, -0.90)}, "RightForeArm": {"aim": (0.70, 0.50, 0.10)}, "RightHand": {"aim": (0.65, 0.55, -0.15), "palma": (0, 0, -1)},
        "RightFoot": {"mov": (0.16, -0.04, 0.03), "rot": (-5, 0, 0)},
        "LeftFoot": {"mov": (-0.045, 0.012, 0.015), "rot": (5, 10, 0)},   # el pie izquierdo vuelve antes que el derecho
    },
    17: {
        "LeftFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
    },
    18: {       # el pie derecho vuelve a su sitio
        "RightFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
    },
    20: dict({  # FINAL = PREPARAR
        "Hips": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
        "Spine": {"rot": (2, 0, 0)}, "Spine1": {"rot": (2, 0, 0)}, "Spine2": {"rot": (1, 0, 0)},
        "RightShoulder": {"rot": (0, 0, 0)}, "LeftShoulder": {"rot": (0, 0, 0)},
        "Neck": {"rot": (4, 0, 0)}, "Head": {"rot": (12, 0, 0)},
        "RightFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)}, "LeftFoot": {"mov": (0, 0, 0), "rot": (0, 0, 0)},
    }, **F0_ZURDA, **F0_DERECHA),
}

# Dedos: por mano y fotograma, (cierre de índice, corazón, anular, meñique; cierre del pulgar; apertura lateral de los cuatro). Sobre la mano relajada del juego.
_PINZA = (20, 12, 12, 12, 36, 0)      # ## 9/12 pasada 3: índice menos cerrado y pulgar más: las yemas se tocan
_LIBRO = (-6, -2, 2, 4, -12, 0)          # dedos casi planos, un poco doblados bajo el libro; el pulgar estirado por encima del borde
DEDOS = {
    "Left":  {0: _LIBRO, 3: _LIBRO, 8: _LIBRO, 20: _LIBRO},
    "Right": {0: _PINZA, 3: _PINZA, 5: (0, 0, 0, 0, 0, 0), 7: (-22, -22, -22, -22, -22, 16), 10: (-28, -28, -28, -28, -28, 26), 12: (-24, -24, -24, -24, -24, 20),
              16: (10, 10, 10, 10, 8, 0), 20: _PINZA},
}

## 9/12 pasada 3: separación lateral del pulgar (grados, solo falange 1) por mano y fotograma; ~45° del índice cuando la mano se abre.
POLGAR = {"Right": {0: 0, 3: 0, 5: 0, 7: 40, 10: 46, 12: 40, 16: 0, 20: 0}}
POLGAR_SIGNO = 1.0

PREFIJO = "mixamorig_"
MANO_RELAJADA = (22.0, 8.0)       # Pj3D.MANO_RELAJADA["jugadora_*"]: grados por falange de los dedos y del pulgar (2–3). Solo para ver bien en Blender; no se exporta
VISTAS = {  # nombre → (posición de la cámara respecto al punto que mira (m), altura del objetivo)
    "tres_cuartos": (Vector((2.5, -1.9, 0.35)), 0.88),      # delante y a la IZQUIERDA del personaje (como la lámina: se ve el lado del libro y el brazo que lanza hacia la izquierda de la imagen)
    "perfil": (Vector((-3.0, 0.0, 0.35)), 0.88),            # desde su derecha: se ve el brazo que lanza
}

# ------------------------------------------------------------------------------------------------ UTIL
def args():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    raiz = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    r = {"modelo": os.path.join(raiz, "arte/modelos/jugadora_intermedia.glb"), "idle": None,
         "salida": os.path.join(raiz, "arte/animaciones/jugadora_empuje_blender.glb"), "tira": None, "fotogramas": "0,3,6,8,10,14,20", "raiz": raiz}
    i = 0
    while i < len(a):
        if a[i].startswith("--") and i + 1 < len(a) and not a[i + 1].startswith("--"):
            r[a[i][2:]] = a[i + 1]
            i += 2
        elif a[i].startswith("--"):
            r[a[i][2:]] = True
            i += 1
        else:
            i += 1
    for k in ("modelo", "idle", "salida", "tira"):
        if r.get(k) and not os.path.isabs(r[k]):
            r[k] = os.path.join(raiz, r[k])          # las rutas relativas lo son a la raíz del proyecto (Blender corre desde su carpeta)
    if not r["idle"]:
        r["idle"] = os.path.join(raiz, "output/clip_empuje_piloto/idle_%s.json" % os.path.splitext(os.path.basename(r["modelo"]))[0])
    return r


def v_pers(d, i, a):
    """(delante, izquierda, arriba) del personaje → vector del espacio del esqueleto de Blender (X = izquierda, −Y = delante, Z = arriba)."""
    return Vector((i, -d, a))


def v_godot(v):
    """Vector del esqueleto de Godot (Y arriba, +Z delante, +X izquierda) → Blender."""
    return Vector((v[0], -v[2], v[1]))


C_Q = Quaternion((1, 0, 0), math.radians(90))        # Godot → Blender (X +90°: Y→Z, Z→−Y)


def q_godot(q):
    """Quaternion [x,y,z,w] de Godot → rotación equivalente en el espacio de Blender."""
    g = Quaternion((q[3], q[0], q[1], q[2]))
    return C_Q @ g @ C_Q.inverted()


def rot_cuerpo(cabeceo, guinada, alabeo):
    """Rotación en ejes del cuerpo: guiñada (arriba, + = izquierda) · cabeceo (eje izquierda, + = hacia delante) · alabeo (eje delante, + = hacia la derecha)."""
    qy = Quaternion((0, 0, 1), math.radians(guinada))
    qp = Quaternion((1, 0, 0), math.radians(cabeceo))        # +X = izquierda: el punto de arriba va hacia −Y = delante
    qr = Quaternion((0, -1, 0), math.radians(alabeo))        # eje = delante
    return qy @ qp @ qr


def pchip(xs, ys, x):
    """Cúbica monótona (Fritsch–Carlson) por los puntos (xs, ys); x fuera de rango = el extremo."""
    n = len(xs)
    if n == 1 or x <= xs[0]:
        return ys[0]
    if x >= xs[-1]:
        return ys[-1]
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    s = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [0.0] * n
    for i in range(1, n - 1):
        if s[i - 1] * s[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / s[i - 1] + w2 / s[i])
    m[0] = 0.0
    m[-1] = 0.0
    k = max(i for i in range(n - 1) if xs[i] <= x)
    t = (x - xs[k]) / h[k]
    h00, h10, h01, h11 = 2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2
    return h00 * ys[k] + h10 * h[k] * m[k] + h01 * ys[k + 1] + h11 * h[k] * m[k + 1]


# ------------------------------------------------------------------------------------------------ ESQUELETO Y FK
class Rig:
    def __init__(self, arm, idle):
        self.arm = arm
        self.escala = arm.matrix_world.to_scale().x             # 1 con jugadora_intermedia (metros); 100 con jugadora_base (la unidad del esqueleto es el cm)
        bones = arm.data.bones
        self.nombres = []
        pend = list(bones)
        visto = set()
        while pend:                                              # padres antes que hijos
            for b in list(pend):
                if b.parent is None or b.parent.name in visto:
                    self.nombres.append(b.name)
                    visto.add(b.name)
                    pend.remove(b)
        self.idx = {n: i for i, n in enumerate(self.nombres)}
        self.padre = [self.idx[bones[n].parent.name] if bones[n].parent else -1 for n in self.nombres]
        self.hijos = [[] for _ in self.nombres]
        for i, p in enumerate(self.padre):
            if p >= 0:
                self.hijos[p].append(i)
        self.cabeza = [bones[n].head_local.copy() for n in self.nombres]
        self.grest = [bones[n].matrix_local.to_quaternion() for n in self.nombres]     # rotación de reposo global (espacio del esqueleto)
        self.eje = []
        for i, n in enumerate(self.nombres):
            if self.hijos[i]:
                m = sum((self.cabeza[h] for h in self.hijos[i]), Vector()) / len(self.hijos[i])
                v = m - self.cabeza[i]
            else:
                v = self.grest[i] @ Vector((0, 1, 0))
            self.eje.append(v.normalized())
        # idle (Godot → Blender): delta global de cada hueso y desplazamiento de la cadera
        self.d_idle = []
        h = idle["huesos"]
        for n in self.nombres:
            e = h[n]
            self.d_idle.append(q_godot(e["q_idle"]) @ q_godot(e["q_reposo"]).inverted())
        cad = h[PREFIJO + "Hips"]
        self.mov_idle = v_godot(Vector(cad["o_idle"]) - Vector(cad["o_reposo"]))
        self.dloc_idle = [self.d_idle[self.padre[i]].inverted() @ self.d_idle[i] if self.padre[i] >= 0 else self.d_idle[i] for i in range(len(self.nombres))]
        self.eje_curl = {}                                       # eje de cierre de cada falange: el +X local de Godot (Pj3D.EJE_CIERRE_DEDO) en el espacio del esqueleto
        for n in self.nombres:
            if "Hand" in n and n[-1] in "1234":
                self.eje_curl[n] = v_godot(q_godot_raw(h[n]["q_reposo"]) @ Vector((1, 0, 0)))
        self.n_palma = {}                                        # normal de la palma de cada mano en el reposo (A-pose de Mixamo: la palma mira abajo y adentro)
        for lado in ("Left", "Right"):
            i = self.B(lado + "Hand")
            lat = self.cabeza[self.B(lado + "HandIndex1")] - self.cabeza[self.B(lado + "HandPinky1")]
            n = self.eje[i].cross(lat).normalized()
            self.n_palma[i] = n if n.dot(Vector((0, 0, -1))) > 0 else -n
        self.giro_mano = {}                                      # (de fk) giro sobre su eje que ha hecho falta para orientar la palma, grados
        self.pose_idle = self.fk({})

    def B(self, corto):
        return self.idx[PREFIJO + corto]

    def fk(self, esp, con_relajado=False):
        """esp: {índice de hueso: {"rot":(…)|"aim":(…),"roll","curl","spread"} y "mov" de la cadera}. Devuelve (deltas globales, cabezas)."""
        n = len(self.nombres)
        dl = [None] * n
        pos = [None] * n
        pos_cad = self.cabeza[0] + self.mov_idle + esp.get("mov", Vector())
        for i in range(n):
            p = self.padre[i]
            dp = dl[p] if p >= 0 else Quaternion()
            base = dp @ self.dloc_idle[i]
            e = esp.get(i)
            d = base
            if e is not None and "rot" in e:
                d = e["rot"] @ base
            elif e is not None and "aim" in e:
                actual = base @ self.eje[i]
                rr = actual.rotation_difference(e["aim"])
                d = rr @ base
                if e.get("roll"):
                    d = Quaternion(e["aim"], math.radians(e["roll"])) @ d
                if e.get("roll_extra"):
                    d = Quaternion(e["aim"], math.radians(e["roll_extra"])) @ d
                if "palma" in e and i in self.n_palma:           # giro sobre el eje que lleva la normal de la palma lo más cerca posible de la pedida
                    eje = e["aim"]
                    n1 = d @ self.n_palma[i]
                    n1 = (n1 - eje * n1.dot(eje)).normalized()
                    n2 = e["palma"] - eje * e["palma"].dot(eje)
                    if n2.length > 1e-6:
                        n2.normalize()
                        ang = math.atan2(eje.dot(n1.cross(n2)), n1.dot(n2))
                        d = Quaternion(eje, ang) @ d
                        self.giro_mano[i] = math.degrees(ang)
            if e is not None and "dedo" in e:                    # falange: giros sobre su eje de cierre y su eje lateral
                curl, spread = e["dedo"]
                ax = d @ self.eje_curl[self.nombres[i]]
                d = Quaternion(ax, math.radians(curl)) @ d
                if abs(spread) > 1e-6:
                    lat = ax.cross(d @ self.eje[i]).normalized()
                    d = Quaternion(lat, math.radians(spread * e.get("signo", 1.0))) @ d
            if e is not None and "abs" in e:                     # orientación absoluta (los pies)
                d = e["abs"]
            dl[i] = d
            pos[i] = pos_cad.copy() if p < 0 else pos[p] + dl[p] @ (self.cabeza[i] - self.cabeza[p])
        return dl, pos


def q_godot_raw(q):
    return Quaternion((q[3], q[0], q[1], q[2]))


# ------------------------------------------------------------------------------------------------ CONSTRUCCIÓN DE LA POSE
def curvas():
    """CLAVES → por hueso y canal, listas (fotograma, valor)."""
    ch = {}
    for f, huesos in sorted(CLAVES.items()):
        for h, sp in huesos.items():
            for k, v in sp.items():
                if k == "roll":
                    continue
                ch.setdefault((h, k), []).append((f, v, sp.get("roll", 0) if k == "aim" else None))
    return ch


def valor(lista, f, defecto):
    xs = [t[0] for t in lista]
    t = f
    v0 = lista[0][1]
    if isinstance(v0, (tuple, list)):
        n = len(v0)
        r = [pchip(xs, [x[1][j] for x in lista], t) for j in range(n)]
        return tuple(r)
    return pchip(xs, [x[1] for x in lista], t)


def especificacion(rig, f, preview):
    """Especificación de pose para el fotograma `f` (decimal): rotaciones, objetivos de apuntado y dedos por hueso."""
    esp = {}
    ch = CURVAS
    for (h, k), lista in ch.items():
        lead = LEAD.get(h, 0.0) * min(1.0, f / 3.0, (ULTIMO - f) / 3.0)      # el adelanto se apaga en f0 y en el último fotograma: empalman exactos con el idle y entre sí
        t = min(max(f + lead, 0.0), ULTIMO)
        if h in ("RightFoot", "LeftFoot"):                  # objetivo del tobillo (IK) y giro del pie
            m = valor(lista, t, (0, 0, 0))
            esp.setdefault("pies", {}).setdefault(h, {})[k] = (v_pers(m[0], m[1], m[2]) / rig.escala) if k == "mov" else rot_cuerpo(*m)
        elif k == "mov":
            m = valor(lista, t, (0, 0, 0))
            esp["mov"] = v_pers(m[0], m[1], m[2]) / rig.escala
        elif k == "palma":
            esp.setdefault(rig.B(h), {})["palma"] = v_pers(*valor(lista, t, None)).normalized()
        elif k == "rot":
            r = valor(lista, t, (0, 0, 0))
            esp.setdefault(rig.B(h), {})["rot"] = rot_cuerpo(*r)
        elif k == "aim":
            a = valor(lista, t, None)
            roll = pchip([x[0] for x in lista], [x[2] for x in lista], t)
            esp.setdefault(rig.B(h), {}).update({"aim": v_pers(*a).normalized(), "roll": roll})
    # dedos
    for lado, tabla in DEDOS.items():
        xs = sorted(tabla)
        t = min(max(f + LEAD_DEDOS, 0.0), ULTIMO)
        v = [pchip(xs, [tabla[x][j] for x in xs], t) for j in range(6)]
        for j, dedo in enumerate(["Index", "Middle", "Ring", "Pinky"]):
            for fa in (1, 2, 3):
                nom = "%sHand%s%d" % (lado, dedo, fa)
                curl = v[j] + (MANO_RELAJADA[0] if preview else 0.0)
                esp[rig.B(nom)] = {"dedo": (curl, v[5] if fa == 1 else 0.0), "signo": SIGNO_ABRIR.get((lado, dedo), 1.0)}
        tp = POLGAR.get(lado)
        sp = pchip(sorted(tp), [tp[x] for x in sorted(tp)], t) if tp else 0.0
        for fa in (1, 2, 3):
            nom = "%sHandThumb%d" % (lado, fa)
            curl = v[4] + (MANO_RELAJADA[1] if preview and fa >= 2 else 0.0)
            esp[rig.B(nom)] = {"dedo": (curl, sp if fa == 1 else 0.0), "signo": POLGAR_SIGNO}
    return esp


SIGNO_ABRIR = {}


def resolver(rig, f, preview=False):
    """Pose completa del fotograma f: aplica la especificación y resuelve las piernas con IK (cada tobillo en su objetivo: el idle más lo que digan las claves de «RightFoot» / «LeftFoot»).
    Devuelve (deltas globales, cabezas)."""
    esp = especificacion(rig, f, preview)
    pies = esp.pop("pies", {})
    # el giro de la palma se reparte entre brazo, antebrazo y mano (un tercio cada uno, en 3 iteraciones): ninguna articulación concentra la torsión («caramelo»)
    for lado in ("Left", "Right"):
        mano, ante, brazo = rig.B(lado + "Hand"), rig.B(lado + "ForeArm"), rig.B(lado + "Arm")
        if mano in esp and ante in esp and brazo in esp:
            esp[ante]["roll_extra"] = 0.0
            esp[brazo]["roll_extra"] = 0.0
            for _ in range(3):
                rig.giro_mano.clear()
                rig.fk(esp)
                r = rig.giro_mano.get(mano, 0.0)
                esp[ante]["roll_extra"] += 0.35 * r
                esp[brazo]["roll_extra"] += 0.30 * r
    dl, pos = rig.fk(esp)
    pose0_pos = rig.pose_idle[1]
    for lado in ("Left", "Right"):
        up, pierna, pie, dedo, fin = [rig.B(lado + n) for n in ("UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")]
        pk = pies.get(lado + "Foot", {})
        P = pos[up]
        A = pose0_pos[pie] + pk.get("mov", Vector())              # tobillo: donde lo deja el idle (más el paso)
        K0 = pose0_pos[pierna]
        L1 = (rig.cabeza[pierna] - rig.cabeza[up]).length
        L2 = (rig.cabeza[pie] - rig.cabeza[pierna]).length
        u = A - P
        d = min(u.length, (L1 + L2) * 0.9995)
        u = u.normalized()
        polo = (K0 - pose0_pos[up])
        polo = (polo - u * polo.dot(u)).normalized()
        cosa = (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d)
        sina = math.sqrt(max(0.0, 1.0 - cosa * cosa))
        K = P + u * (L1 * cosa) + polo * (L1 * sina)
        esp[up] = {"aim": (K - P).normalized(), "roll": 0}
        esp[pierna] = {"aim": (A - K).normalized(), "roll": 0}
        giro = pk.get("rot", Quaternion())
        # nada bajo el suelo: con el pie girado (talón levantado) el tobillo sube lo justo para que la suela más baja no baje de donde la deja el idle
        def suela_min(A_, g_):
            dp_, dt_ = g_ @ rig.pose_idle[0][pie], g_ @ rig.pose_idle[0][dedo]
            pt = A_ + dp_ @ (rig.cabeza[dedo] - rig.cabeza[pie])
            pf = pt + dt_ @ (rig.cabeza[fin] - rig.cabeza[dedo])
            return min(A_.z, pt.z, pf.z)
        ref = min(pose0_pos[pie].z, pose0_pos[dedo].z, pose0_pos[fin].z)
        falta = ref - suela_min(A, giro)
        if falta > 0.0:
            A = A + Vector((0, 0, falta))
            u = A - P
            d = min(u.length, (L1 + L2) * 0.9995)
            u = u.normalized()
            polo = (polo - u * polo.dot(u)).normalized()
            cosa = (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d)
            sina = math.sqrt(max(0.0, 1.0 - cosa * cosa))
            K = P + u * (L1 * cosa) + polo * (L1 * sina)
            esp[up] = {"aim": (K - P).normalized(), "roll": 0}
            esp[pierna] = {"aim": (A - K).normalized(), "roll": 0}
        esp[pie] = {"abs": giro @ rig.pose_idle[0][pie]}
        esp[dedo] = {"abs": giro @ rig.pose_idle[0][dedo]}
        esp[fin] = {"abs": giro @ rig.pose_idle[0][fin]}
        dl, pos = rig.fk(esp)
    return dl, pos


# ------------------------------------------------------------------------------------------------ BLENDER
def poner_pose(rig, dl, pos):
    """Escribe en los huesos de pose lo que resuelve `resolver` (q_hueso = Grep⁻¹ · Δpadre⁻¹ · Δ · Grep) y la traslación de la cadera."""
    arm = rig.arm
    for i, n in enumerate(rig.nombres):
        pb = arm.pose.bones[n]
        p = rig.padre[i]
        dp = dl[p] if p >= 0 else Quaternion()
        g = rig.grest[i]
        q = g.inverted() @ dp.inverted() @ dl[i] @ g
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = q
        if p < 0:
            off = pos[i] - rig.cabeza[i]
            pb.location = g.inverted() @ off


def claves(rig, accion, frames_dec, preview=False):
    arm = rig.arm
    arm.animation_data_create()
    arm.animation_data.action = accion
    for f in frames_dec:
        dl, pos = resolver(rig, f, preview)
        poner_pose(rig, dl, pos)
        for n in rig.nombres:
            pb = arm.pose.bones[n]
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if pb.parent is None:
                pb.keyframe_insert("location", frame=f)


def preparar_signos(rig):
    """Signo de la apertura lateral de cada dedo: positivo si el giro lleva la punta del dedo hacia FUERA del corazón (índice hacia el pulgar, meñique hacia el otro lado)."""
    for lado in ("Left", "Right"):
        med = rig.cabeza[rig.B(lado + "HandMiddle1")]
        for dedo in ("Index", "Middle", "Ring", "Pinky"):
            SIGNO_ABRIR[(lado, dedo)] = 1.0
        # prueba numérica con el reposo: gira +10° el dedo y mira si la punta se aleja del corazón
        for dedo in ("Index", "Ring", "Pinky"):
            i = rig.B("%sHand%s1" % (lado, dedo))
            base = rig.cabeza[i]
            hij = rig.hijos[i][0]
            punta = rig.cabeza[hij]
            ax = rig.eje_curl[rig.nombres[i]]
            lat = ax.cross(rig.eje[i]).normalized()
            r = Quaternion(lat, math.radians(10)) @ (punta - base)
            nuevo = base + r
            SIGNO_ABRIR[(lado, dedo)] = 1.0 if (nuevo - med).length > (punta - med).length else -1.0
        SIGNO_ABRIR[(lado, "Middle")] = 1.0


def exportar(a, rig, obj_malla):
    tmp = os.path.join(os.path.dirname(a["salida"]), "_tmp_empuje_completo.glb")
    os.makedirs(os.path.dirname(a["salida"]), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.arm.select_set(True)
    for m in obj_malla:
        m.select_set(True)
    bpy.context.view_layer.objects.active = rig.arm
    kw = dict(filepath=tmp, export_format="GLB", use_selection=True, export_image_format="NONE", export_animations=True, export_animation_mode="ACTIONS",
              export_force_sampling=True, export_frame_step=1, export_optimize_animation_size=False, export_apply=False)
    try:
        bpy.ops.export_scene.gltf(**kw)
    except TypeError as e:
        print("AVISO export:", e)
        for k in ("export_animation_mode", "export_optimize_animation_size", "export_force_sampling", "export_frame_step"):
            kw.pop(k, None)
        bpy.ops.export_scene.gltf(**kw)
    solo = os.path.join(a["raiz"], "arte", "meshy", "solo_clips.py")
    subprocess.check_call([sys.executable if sys.executable and "blender" not in os.path.basename(sys.executable).lower() else "python", solo, tmp, a["salida"]])
    os.remove(tmp)
    print("GLB:", a["salida"], os.path.getsize(a["salida"]) // 1024, "KB")


def render_tira(a, rig, malla):
    carpeta = a["tira"]
    os.makedirs(carpeta, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = 420, 640
    sc.render.film_transparent = False
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_shadows = "STUDIO", "TEXTURE", False
    sc.world = bpy.data.worlds.new("w") if sc.world is None else sc.world
    sc.world.color = (0.86, 0.84, 0.80)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.data.lens = 55
    sc.camera = cam
    for f in [int(x) for x in a["fotogramas"].split(",")]:
        sc.frame_set(f)
        dl, pos = resolver(rig, float(f), True)             # con la mano relajada del juego
        poner_pose(rig, dl, pos)
        bpy.context.view_layer.update()
        for nombre, (off, alto) in VISTAS.items():
            cam.location = Vector((0.0, 0.0, alto)) + off
            d = Vector((0, 0, alto)) - cam.location
            cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(carpeta, "%s_f%02d.png" % (nombre, f))
            bpy.ops.render.render(write_still=True)
        if a.get("manos"):                                    # ## 9/12 pasada 3: primeros planos de la mano derecha (pinza y apertura de dedos)
            sc.render.resolution_x, sc.render.resolution_y = 480, 480
            for nombre, off in (("mano_a", Vector((0.55, -0.45, 0.25))), ("mano_b", Vector((-0.6, 0.0, 0.2)))):
                c = pos[rig.B("RightHand")]
                cam.location = c + off
                cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
                sc.render.filepath = os.path.join(carpeta, "%s_f%02d.png" % (nombre, f))
                bpy.ops.render.render(write_still=True)
            sc.render.resolution_x, sc.render.resolution_y = 420, 640


def diagnostico(rig):
    """Mide la pose (FK propia, metros): pies, suelo, rodillas, codos, torsión de antebrazo y cruces (mano/codo con cabeza y torso). Todo se imprime."""
    B = rig.B
    datos = {}
    for f in range(ULTIMO + 1):
        datos[f] = resolver(rig, float(f), False)
    idle_pos = rig.pose_idle[1]
    def seg_dist(p, a, b):
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.dot(ab)))
        return (p - (a + ab * t)).length
    suelo0 = min(idle_pos[B(l + n)].z for l in ("Left", "Right") for n in ("Foot", "ToeBase", "Toe_End"))
    # pies
    for lado, rangos in (("Left", [(0, 4), (6, 14), (17, 20)]), ("Right", [(7, 14), (18, 20)])):
        for (a, b) in rangos:
            deriva = 0.0
            for hueso in ("Foot", "ToeBase"):
                p0 = datos[a][1][B(lado + hueso)]
                for f in range(a, b + 1):
                    p = datos[f][1][B(lado + hueso)]
                    deriva = max(deriva, math.hypot(p.x - p0.x, p.y - p0.y), abs(p.z - p0.z))
            print("DIAG pie %s f%d–f%d plantado: deriva máx. %.3f cm" % (lado, a, b, deriva * 100 / 1.0))
    hund = max(suelo0 - min(datos[f][1][B(l + n)].z for l in ("Left", "Right") for n in ("Foot", "ToeBase", "Toe_End")) for f in datos)
    print("DIAG suela más baja respecto al idle: hundimiento máx. %.2f cm" % (hund * 100))
    for f in (0, 3, 5, 6, 7, 8):
        z = {l: min(datos[f][1][B(l + n)].z for n in ("Foot", "ToeBase", "Toe_End")) - suelo0 for l in ("Left", "Right")}
        print("DIAG f%d suela izq %+.1f cm der %+.1f cm" % (f, z["Left"] * 100, z["Right"] * 100))
    # rodillas y codos
    for lado in ("Left", "Right"):
        angs = []
        for f in datos:
            pos = datos[f][1]
            a_, b_, c_ = pos[B(lado + "UpLeg")], pos[B(lado + "Leg")], pos[B(lado + "Foot")]
            angs.append(math.degrees((a_ - b_).angle((c_ - b_))))
        print("DIAG rodilla %s por fotograma: %s" % (lado, " ".join("%.0f" % x for x in angs)))
        print("DIAG rodilla %s: %.0f–%.0f° (f8: %.0f°; máx. salto %.1f°/fotograma)" % (lado, min(angs), max(angs), angs[8], max(abs(angs[i + 1] - angs[i]) for i in range(len(angs) - 1))))
    for lado in ("Left", "Right"):
        for f in (0, 3, 8, 10):
            pos = datos[f][1]
            a_, b_, c_ = pos[B(lado + "Arm")], pos[B(lado + "ForeArm")], pos[B(lado + "Hand")]
            print("DIAG codo %s f%d: %.0f°" % (lado, f, math.degrees((a_ - b_).angle((c_ - b_)))))
    # torsión del antebrazo y de la mano (swing–twist sobre su eje)
    def torsion(dl, i_padre, i):
        r = dl[i_padre].inverted() @ dl[i]
        a = rig.eje[i]
        ang = 2.0 * math.atan2(Vector((r.x, r.y, r.z)).dot(a), r.w)
        return math.degrees((ang + math.pi) % (2 * math.pi) - math.pi)
    for lado in ("Left", "Right"):
        mx_f = max(abs(torsion(datos[f][0], B(lado + "Arm"), B(lado + "ForeArm"))) for f in datos)
        mx_h = max(abs(torsion(datos[f][0], B(lado + "ForeArm"), B(lado + "Hand"))) for f in datos)
        print("DIAG torsión %s: antebrazo f8 %+.0f° (máx. %.0f°) · mano contra antebrazo f8 %+.0f° (máx. %.0f°)" % (lado,
              torsion(datos[8][0], B(lado + "Arm"), B(lado + "ForeArm")), mx_f, torsion(datos[8][0], B(lado + "ForeArm"), B(lado + "Hand")), mx_h))
    # cruces
    m_cab = m_tor = m_codo = 9.0
    f_cab = f_tor = f_codo = 0
    for f in datos:
        pos = datos[f][1]
        for lado in ("Right",):
            mano = pos[B(lado + "Hand")]
            dc = (mano - pos[B("Head")]).length
            dt = seg_dist(mano, pos[B("Spine")], pos[B("Spine2")])
            if dc < m_cab: m_cab, f_cab = dc, f
            if dt < m_tor: m_tor, f_tor = dt, f
        codo = seg_dist(pos[B("RightForeArm")], pos[B("Spine")], pos[B("Spine2")])
        if codo < m_codo: m_codo, f_codo = codo, f
    print("DIAG mano derecha: mínimo a la cabeza %.1f cm (f%d) · al eje del torso %.1f cm (f%d) · codo derecho al eje del torso %.1f cm (f%d)" % (m_cab * 100, f_cab, m_tor * 100, f_tor, m_codo * 100, f_codo))
    mi = min(((seg_dist(datos[f][1][B("LeftHand")], datos[f][1][B("Spine")], datos[f][1][B("Spine2")]), f) for f in datos))
    mc = min(((seg_dist(datos[f][1][B("LeftForeArm")], datos[f][1][B("Spine")], datos[f][1][B("Spine2")]), f) for f in datos))
    print("DIAG brazo del libro: mano izquierda al eje del torso mínimo %.1f cm (f%d) · codo izquierdo %.1f cm (f%d)" % (mi[0] * 100, mi[1], mc[0] * 100, mc[1]))
    h0, h20 = datos[0][1][0], datos[ULTIMO][1][0]
    print("DIAG cadera: desplazamiento neto f0→f%d: d %.2f i %.2f a %.2f cm · máx. en d %.1f cm · mínimo en a %.1f cm" % (ULTIMO, -(h20.y - h0.y) * 100, (h20.x - h0.x) * 100, (h20.z - h0.z) * 100,
          max(-(datos[f][1][0].y - h0.y) for f in datos) * 100, min(datos[f][1][0].z - h0.z for f in datos) * 100))
    for f in (0, 3, 6, 8, 10, 12, 20):
        pos = datos[f][1]
        mano = pos[B("RightHand")] - pos[0]
        print("DIAG f%d mano derecha respecto a la cadera: d %.2f i %.2f a %.2f" % (f, -mano.y, mano.x, mano.z))


def principal():
    a = args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a["modelo"])
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    malla = [o for o in bpy.data.objects if o.type == "MESH" and o.parent in arms and o.name != "Icosphere"]
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o not in malla:
            bpy.data.objects.remove(o)
    arm = arms[0]
    with open(a["idle"], "r", encoding="utf-8") as fh:
        idle = json.load(fh)
    global CURVAS
    CURVAS = curvas()
    rig = Rig(arm, idle)
    preparar_signos(rig)
    # comprobación de la FK propia contra el idle de Godot (posiciones de las cabezas, m): si no casa, el resto no vale
    err = 0.0
    for i, n in enumerate(rig.nombres):
        if "Hand" in n and n[-1] in "1234":
            continue
        go = v_godot(Vector(idle["huesos"][n]["o_idle"]))
        err = max(err, (rig.pose_idle[1][i] - go).length)
    print("FK del idle contra Godot: error máx. %.5f (sin contar los dedos: el juego los cierra con MANO_RELAJADA)" % err)
    sc = bpy.context.scene
    sc.render.fps = FPS
    sc.frame_start, sc.frame_end = 0, ULTIMO
    # 1) clip principal, un fotograma a fotograma, sin dedos relajados (el juego ya los trae)
    acc = bpy.data.actions.new(NOMBRE_CLIP)
    claves(rig, acc, [float(f) for f in range(ULTIMO + 1)], False)
    # 2) «Reposo»: el idle puro (referencia del retarget para la altura de los pies)
    ref = bpy.data.actions.new(NOMBRE_REF)
    rig.arm.animation_data.action = ref
    dl, pos = rig.pose_idle
    poner_pose(rig, dl, pos)
    for f in (0, 1):
        for n in rig.nombres:
            pb = rig.arm.pose.bones[n]
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if pb.parent is None:
                pb.keyframe_insert("location", frame=f)
    # verificación: la pose de Blender (evaluada) contra la FK propia en un fotograma de la animación
    rig.arm.animation_data.action = acc
    for f in (0, 5, 8, 20):
        sc.frame_set(f)
        bpy.context.view_layer.update()
        dl, pos = resolver(rig, float(f), False)
        dmax = max((rig.arm.matrix_world @ rig.arm.pose.bones[n].head - rig.arm.matrix_world @ pos[i]).length for i, n in enumerate(rig.nombres))
        print("f%d: cabezas de Blender contra FK propia, error máx. %.5f m" % (f, dmax))
    diagnostico(rig)
    if a["tira"]:
        rig.arm.animation_data.action = None          # sin acción: la pose se pone a mano (con la mano relajada del juego) y nada la pisa
        render_tira(a, rig, malla)
    for ac in (acc, ref):
        ac.use_fake_user = True
    rig.arm.animation_data.action = acc
    if not a.get("sin_export"):
        exportar(a, rig, malla)


if __name__ == "__main__":
    principal()
