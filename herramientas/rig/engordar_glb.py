"""ENGORDA un .glb ya riggeado (un cuerpo o una prenda suya) sin tocar nada más: mismos huesos, mismos pesos, mismas UV y materiales.

    python3 herramientas/rig/engordar_glb.py <entrada.glb> <salida.glb> [fuerza]

1/1/2027. Pablo: «Crea también un modelo de personaje más obeso para la cara gorda» y «¿Podemos crear la variante gorda por Blender?».
Un cuerpo nuevo de Meshy obligaría a riggearlo y a encajarle otra vez todo el armario. Esto mueve solo los vértices, con una regla que
depende del SITIO y de los pesos de cada vértice, no de la malla: la misma regla sirve para el cuerpo y para cada prenda encajada sobre
él (una prenda que iba a 5 mm de la piel sigue fuera de ella). Por eso el cuerpo grueso hereda el armario del varón sin volver a encajar.

EL JUEGO NO USA LOS .glb QUE SALEN DE AQUÍ: hace esta misma cuenta al cargar (jugador/forma_gruesa.gd, `Pj3D.FORMA_DE`). Este guion es su
gemelo fuera del juego, para abrir el cuerpo grueso en Blender, mirar una prenda o sacar un .glb fijo. LAS CONSTANTES DE LOS DOS ARCHIVOS
TIENEN QUE SER LAS MISMAS: quien toque unas toca las otras.

Cómo engorda (todo en el espacio de reposo del .glb: metros, Y arriba, +Z delante):
- Tronco (cadera, columna, hombros, cuello): se ensancha desde el eje del cuerpo, más hacia delante que hacia los lados, con el máximo
  en la barriga; algo en el pecho y en las nalgas. Se desvanece hasta NADA en el anillo del cuello, para que las cabezas de recambio
  sigan casando.
- Muslos, pantorrillas, brazos y antebrazos: se hinchan alrededor de su hueso, más arriba que abajo. Manos, pies y cabeza no cambian
  (guantes, botas y cabezas valen tal cual).
- Un vértice repartido entre varios huesos hace la media de lo que le pide cada uno: las uniones quedan suaves.
- Las normales y tangentes se giran con la deformación (derivada numérica), así que los cantos vivos y los suaves se conservan.

`fuerza`: 1 = obeso (por defecto); 0,5 = corpulento; 0 = igual que la entrada.
Edita los datos del .glb en su sitio (posiciones, normales, tangentes) y recalcula la caja: no pasa por Blender ni reexporta materiales.
Necesita numpy y pygltflib.
"""
import sys

import numpy as np
import pygltflib

ANILLO_CUELLO = 1.36      # altura del anillo del cuello de habitante_varon: de ahí arriba no se toca nada
EJE_Z = 0.0               # centro del tronco de delante atrás
BARRIGA, ANCHO_BARRIGA = 0.98, 0.16
PECHO, ANCHO_PECHO = 1.20, 0.10
NALGAS, ANCHO_NALGAS = 0.90, 0.12

TRONCO = ("Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Neck")
# hueso -> (cuánto se hincha en su arranque, cuánto en su final), como fracción añadida al radio
MIEMBROS = {"UpLeg": (0.36, 0.18), "Leg": (0.18, 0.05), "Arm": (0.22, 0.20), "ForeArm": (0.20, 0.05)}


def escalon(a: float, b: float, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def campana(x, centro: float, ancho: float):
    return np.exp(-((x - centro) / ancho) ** 2)


class Glb:
    """Lectura y escritura de los datos de un .glb en su sitio."""
    TIPOS = {5126: "<f4", 5123: "<u2", 5121: "u1", 5125: "<u4", 5122: "<i2", 5120: "i1"}
    CUANTOS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def __init__(self, ruta: str):
        self.g = pygltflib.GLTF2().load(ruta)
        self.datos = bytearray(self.g.binary_blob())

    def _sitio(self, i: int):
        a = self.g.accessors[i]
        v = self.g.bufferViews[a.bufferView]
        tipo = np.dtype(self.TIPOS[a.componentType])
        n = self.CUANTOS[a.type]
        paso = v.byteStride or tipo.itemsize * n
        return a, (v.byteOffset or 0) + (a.byteOffset or 0), tipo, n, paso

    def leer(self, i: int):
        a, desde, tipo, n, paso = self._sitio(i)
        bruto = np.frombuffer(self.datos, np.uint8, (a.count - 1) * paso + tipo.itemsize * n, desde)
        filas = np.lib.stride_tricks.as_strided(bruto, (a.count, tipo.itemsize * n), (paso, 1))
        return np.ascontiguousarray(filas).view(tipo).reshape(a.count, n).copy()

    def escribir(self, i: int, valores):
        a, desde, tipo, n, paso = self._sitio(i)
        bruto = np.ascontiguousarray(valores.astype(tipo)).view(np.uint8).reshape(a.count, tipo.itemsize * n)
        for k in range(a.count):      # con paso propio puede haber otros datos intercalados: fila a fila
            self.datos[desde + k * paso: desde + k * paso + tipo.itemsize * n] = bruto[k].tobytes()

    def guardar(self, ruta: str):
        self.g.set_binary_blob(bytes(self.datos))
        self.g.buffers[0].byteLength = len(self.datos)
        self.g.save(ruta)


def huesos(glb: Glb):
    """De la piel del .glb: por hueso, su nombre corto, dónde empieza y dónde acaba (el arranque de su primer hijo) en reposo."""
    g = glb.g
    piel = g.skins[0]
    inv = glb.leer(piel.inverseBindMatrices).reshape(-1, 4, 4).transpose(0, 2, 1)
    cabeza = np.array([np.linalg.inv(m)[:3, 3] for m in inv])
    indice = {nodo: j for j, nodo in enumerate(piel.joints)}
    lista = []
    for j, nodo in enumerate(piel.joints):
        nombre = (g.nodes[nodo].name or "").replace("mixamorig_", "").replace("mixamorig:", "")
        hijos = [indice[h] for h in (g.nodes[nodo].children or []) if h in indice]
        fin = cabeza[hijos[0]] if hijos else cabeza[j]
        lista.append((nombre, cabeza[j], fin))
    return lista


def como_tronco(p, fuerza: float):
    y, z = p[:, 1], p[:, 2] - EJE_Z
    sube = 1.0 - escalon(1.27, ANILLO_CUELLO - 0.015, y)      # 1 en el tronco, 0 en el anillo del cuello
    barriga = campana(y, BARRIGA, ANCHO_BARRIGA)
    pecho = campana(y, PECHO, ANCHO_PECHO)
    ancho = 1.0 + fuerza * sube * (0.07 + 0.50 * barriga + 0.05 * pecho)
    delante = 1.0 + fuerza * sube * (0.16 + 1.40 * barriga + 0.34 * pecho)
    detras = 1.0 + fuerza * sube * (0.10 + 0.40 * campana(y, NALGAS, ANCHO_NALGAS) + 0.08 * pecho)
    fondo = detras + (delante - detras) * escalon(-0.03, 0.03, z)
    q = p.copy()
    q[:, 0] = p[:, 0] * ancho
    q[:, 2] = EJE_Z + z * fondo
    q[:, 1] = y - fuerza * sube * 0.018 * barriga * escalon(0.0, 0.08, z)      # la barriga cuelga un poco
    return q


def como_miembro(p, a, b, arranque: float, final: float, fuerza: float):
    eje = b - a
    largo2 = float(eje @ eje)
    u = ((p - a) @ eje) / largo2
    # El pie de la perpendicular, sobre la recta ENTERA del hueso: lo que queda más allá de sus extremos (el talón, la muñeca) solo se
    # aparta del eje, no se alarga a lo largo de él (el talón bajaba del suelo).
    pie = a[None, :] + u[:, None] * eje[None, :]
    crece = 1.0 + fuerza * (arranque + (final - arranque) * np.clip(u, 0.0, 1.0))
    return pie + (p - pie) * crece[:, None]


def deformar(p, articulaciones, pesos, lista, fuerza: float):
    """La posición nueva de cada punto: la media, con sus pesos, de lo que le pide cada hueso."""
    q = np.zeros_like(p)
    tronco = como_tronco(p, fuerza)
    hechos = {}
    for k in range(articulaciones.shape[1]):
        for j in np.unique(articulaciones[:, k]):
            cuales = (articulaciones[:, k] == j) & (pesos[:, k] > 0.0)
            if not cuales.any():
                continue
            nombre, a, b = lista[int(j)]
            corto = nombre.replace("Left", "").replace("Right", "")
            if nombre in TRONCO:
                destino = tronco
            elif corto in MIEMBROS:
                if int(j) not in hechos:
                    hechos[int(j)] = como_miembro(p, a, b, MIEMBROS[corto][0], MIEMBROS[corto][1], fuerza)
                destino = hechos[int(j)]
            else:
                destino = p      # manos, pies, cabeza: como están
            q[cuales] += pesos[cuales, k][:, None] * destino[cuales]
    # Los muslos hinchados no pueden cruzarse: cada pierna se queda en su lado.
    for k in range(articulaciones.shape[1]):
        for j in np.unique(articulaciones[:, k]):
            nombre = lista[int(j)][0]
            if nombre in ("LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"):
                lado = 1.0 if nombre.startswith("Left") else -1.0
                cuales = (articulaciones[:, k] == j) & (pesos[:, k] > 0.5) & (p[:, 0] * lado > 0.0)
                q[cuales, 0] = lado * np.maximum(q[cuales, 0] * lado, np.minimum(p[cuales, 0] * lado, 0.004))
    return q


def main() -> None:
    entrada, salida = sys.argv[1], sys.argv[2]
    fuerza = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
    glb = Glb(entrada)
    lista = huesos(glb)
    vistos = set()
    total = 0
    for malla in glb.g.meshes:
        for pr in malla.primitives:
            at = pr.attributes
            if at.POSITION in vistos or at.JOINTS_0 is None:
                continue
            vistos.add(at.POSITION)
            p = glb.leer(at.POSITION).astype(np.float64)
            art = glb.leer(at.JOINTS_0).astype(np.int64)
            pesos = glb.leer(at.WEIGHTS_0).astype(np.float64)
            if glb.g.accessors[at.WEIGHTS_0].componentType == 5121:
                pesos /= 255.0
            elif glb.g.accessors[at.WEIGHTS_0].componentType == 5123:
                pesos /= 65535.0
            pesos /= np.maximum(pesos.sum(axis=1, keepdims=True), 1e-9)
            q = deformar(p, art, pesos, lista, fuerza)
            # Derivada de la deformación en cada punto, para girar normales y tangentes.
            h = 1e-4
            jac = np.zeros((len(p), 3, 3))
            for e in range(3):
                d = np.zeros(3)
                d[e] = h
                jac[:, :, e] = (deformar(p + d, art, pesos, lista, fuerza) - deformar(p - d, art, pesos, lista, fuerza)) / (2.0 * h)
            if at.NORMAL is not None:
                n = glb.leer(at.NORMAL).astype(np.float64)
                bien = np.abs(np.linalg.det(jac)) > 1e-6      # donde los muslos se tocan la deformación aplasta: ahí la normal se queda
                n2 = n.copy()
                n2[bien] = np.einsum("nij,nj->ni", np.linalg.inv(jac[bien]).transpose(0, 2, 1), n[bien])
                n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
                glb.escribir(at.NORMAL, n2)
            if getattr(at, "TANGENT", None) is not None:
                t = glb.leer(at.TANGENT).astype(np.float64)
                t3 = np.einsum("nij,nj->ni", jac, t[:, :3])
                t3 /= np.maximum(np.linalg.norm(t3, axis=1, keepdims=True), 1e-9)
                t[:, :3] = t3
                glb.escribir(at.TANGENT, t)
            glb.escribir(at.POSITION, q)
            acc = glb.g.accessors[at.POSITION]
            acc.min = [float(x) for x in q.astype(np.float32).min(axis=0)]
            acc.max = [float(x) for x in q.astype(np.float32).max(axis=0)]
            total += len(p)
    glb.guardar(salida)
    print("ENGORDADO %s -> %s (fuerza %.2f, %d vértices)" % (entrada, salida, fuerza, total))


main()
