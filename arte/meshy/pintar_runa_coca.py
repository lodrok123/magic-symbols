"""PINTA LA RUNA ᛃ EN LA TEXTURA DE LA CABEZA DE LA COCA (28/11/2026; Pablo: «lo mejor es que la runa la metas en textura; ahora mismo parece una cosa flotante.
Créalo con un color creíble y con un color parecido a una runa que se ha dibujado»).

Lee arte/meshy/coca_cabeza.glb (malla + textura de Meshy, sin tocarlo) y escribe dos PNG del mismo tamaño que su textura:
  · coca_cabeza_runa.png      la textura de siempre con la runa PINTADA en la coronilla (pigmento almagre, con el borde irregular de un trazo a mano);
  · coca_cabeza_runa_luz.png  la máscara de esa misma pintura (blanco sobre negro): Godot la usa de emisión, así la runa se enciende en ámbar SIN ninguna pieza encima.

Cómo: recorre los triángulos de la coronilla (los que miran hacia arriba en el escudo de la cabeza), los rasteriza en el espacio de la textura y, para cada téxel, calcula su punto en el
modelo; si ese punto cae sobre el dibujo de la runa (dos ganchos, en el plano del escudo), lo pinta. La runa se lee derecha vista desde delante de la serpiente (como la ve la jugadora).

Uso:   python arte/meshy/pintar_runa_coca.py            (desde la raíz del repo; necesita numpy y Pillow)
Los números de abajo (centro, tamaño, grosor, color) son los que hay que tocar para moverla o cambiarla; `enemigos/coca_3d.gd` solo carga los dos PNG.
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
GLB = os.path.join(AQUI, "coca_cabeza.glb")
SALIDA = os.path.join(AQUI, "coca_cabeza_runa.png")
SALIDA_LUZ = os.path.join(AQUI, "coca_cabeza_runa_luz.png")

# En coordenadas del modelo (alto 1, de y −0,5 a 0,5; +Z = el hocico; +X = la izquierda de la serpiente = la derecha de quien la mira de frente).
CENTRO = np.array([0.0, 0.437, -0.012])      # el centro del escudo de la coronilla
INCLINA = 0.38                               # lo que cae el escudo hacia el hocico (rad)
ALTO_RUNA = 0.128                            # alto de la runa
GROSOR = 0.018                               # ancho del trazo
COLOR = np.array([112, 38, 26], float)       # almagre oscuro: el rojo pardo de una runa pintada con pigmento sobre piedra
FUERZA = 0.88                                # cuánto tapa el pigmento la piedra de debajo
# La ᛃ (Jera) en su cuadro de −0,5..0,5 (x a la derecha de quien mira, y hacia la nuca): un gancho «‹» arriba a la izquierda y otro «›» abajo a la derecha.
GANCHOS = [
    [(0.02, 0.50), (-0.36, 0.14), (0.02, -0.22)],
    [(-0.02, 0.22), (0.36, -0.14), (-0.02, -0.50)],
]


def cargar():
    b = open(GLB, "rb").read()
    ln = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + ln])
    bin0 = b[20 + ln + 8:]

    def acc(i, comp, dt):
        a = j["accessors"][i]
        bv = j["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        st = bv.get("byteStride", 0)
        n = a["count"]
        tam = np.dtype(dt).itemsize * comp
        if st and st != tam:
            crudo = np.frombuffer(bin0, dtype=np.uint8, count=st * n, offset=off).reshape(n, st)[:, :tam].copy()
            return crudo.view(dt).reshape(n, comp)
        return np.frombuffer(bin0, dtype=dt, count=n * comp, offset=off).reshape(n, comp)

    p = j["meshes"][0]["primitives"][0]
    pos = acc(p["attributes"]["POSITION"], 3, np.float32).astype(float)
    uv = acc(p["attributes"]["TEXCOORD_0"], 2, np.float32).astype(float)
    ia = j["accessors"][p["indices"]]
    idx = acc(p["indices"], 1, {5123: np.uint16, 5125: np.uint32}[ia["componentType"]]).reshape(-1, 3)
    im = j["images"][0]
    bv = j["bufferViews"][im["bufferView"]]
    tex = Image.open(io.BytesIO(bin0[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB")
    return pos, uv, idx, tex


def distancia_a_runa(u, v):
    """Distancia (en unidades del cuadro de la runa) de cada punto (u, v) al trazo más cercano."""
    d = np.full(u.shape, 9.0)
    for gancho in GANCHOS:
        for (ax, ay), (bx, by) in zip(gancho[:-1], gancho[1:]):
            abx, aby = bx - ax, by - ay
            t = np.clip(((u - ax) * abx + (v - ay) * aby) / (abx * abx + aby * aby), 0.0, 1.0)
            d = np.minimum(d, np.hypot(u - (ax + abx * t), v - (ay + aby * t)))
    return d


def ruido(x, y):
    """Un ruido barato y repetible (para que el borde del trazo no sea una regla)."""
    return 0.5 + 0.5 * np.sin(x * 91.7 + np.sin(y * 57.3) * 3.1) * np.sin(y * 73.1 + np.sin(x * 41.9) * 2.7)


def main():
    pos, uv, idx, tex = cargar()
    w, h = tex.size
    img = np.asarray(tex).astype(float)
    luz = np.zeros((h, w), float)
    cubre = np.zeros((h, w), float)
    a, b, c = pos[idx[:, 0]], pos[idx[:, 1]], pos[idx[:, 2]]
    normal = np.cross(b - a, c - a)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-12)
    centro_t = (a + b + c) / 3.0
    medio = ALTO_RUNA * 0.75
    elegidos = np.where((normal[:, 1] > 0.3) & (np.abs(centro_t[:, 0]) < medio) & (np.abs(centro_t[:, 2] - CENTRO[2]) < medio) & (centro_t[:, 1] > CENTRO[1] - 0.09))[0]
    pintados = 0
    for k in elegidos:
        tri = idx[k]
        P = pos[tri]
        T = uv[tri] * np.array([w, h])
        x0, x1 = int(np.floor(T[:, 0].min())) - 1, int(np.ceil(T[:, 0].max())) + 1
        y0, y1 = int(np.floor(T[:, 1].min())) - 1, int(np.ceil(T[:, 1].max())) + 1
        if x1 - x0 > 600 or y1 - y0 > 600:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        den = (T[1, 1] - T[2, 1]) * (T[0, 0] - T[2, 0]) + (T[2, 0] - T[1, 0]) * (T[0, 1] - T[2, 1])
        if abs(den) < 1e-9:
            continue
        l0 = ((T[1, 1] - T[2, 1]) * (xs - T[2, 0]) + (T[2, 0] - T[1, 0]) * (ys - T[2, 1])) / den
        l1 = ((T[2, 1] - T[0, 1]) * (xs - T[2, 0]) + (T[0, 0] - T[2, 0]) * (ys - T[2, 1])) / den
        l2 = 1.0 - l0 - l1
        margen = 0.6 / max(np.sqrt(abs(den)), 1.0)                     # medio téxel de más: que no queden rendijas entre triángulos
        dentro = (l0 >= -margen) & (l1 >= -margen) & (l2 >= -margen)
        if not dentro.any():
            continue
        px = l0 * P[0, 0] + l1 * P[1, 0] + l2 * P[2, 0]
        py = l0 * P[0, 1] + l1 * P[1, 1] + l2 * P[2, 1]
        pz = l0 * P[0, 2] + l1 * P[1, 2] + l2 * P[2, 2]
        u = px / ALTO_RUNA
        v = -(pz - CENTRO[2]) / (np.cos(INCLINA) * ALTO_RUNA)
        y_escudo = CENTRO[1] - np.tan(INCLINA) * (pz - CENTRO[2])
        d = distancia_a_runa(u, v)
        medio_trazo = (GROSOR / ALTO_RUNA) * 0.5 * (0.82 + 0.36 * ruido(px * 60.0, pz * 60.0))      # el grosor baila un poco: trazo a mano
        blando = (GROSOR / ALTO_RUNA) * 0.22
        alfa = np.clip((medio_trazo - d) / blando + 0.5, 0.0, 1.0)
        alfa = alfa * dentro * (np.abs(py - y_escudo) < 0.035) * (np.abs(v) < 0.56) * (np.abs(u) < 0.45)
        if alfa.max() <= 0.0:
            continue
        yy = np.clip(np.arange(y0, y1 + 1), 0, h - 1)
        xx = np.clip(np.arange(x0, x1 + 1), 0, w - 1)
        zona = np.ix_(yy, xx)
        cubre[zona] = np.maximum(cubre[zona], alfa)
        pintados += 1
    # El pigmento: tapa la piedra con FUERZA, algo más ralo a ratos (como pintado con el dedo o un pincel basto).
    ys_, xs_ = np.mgrid[0:h, 0:w]
    ralo = 0.85 + 0.15 * ruido(xs_ * 0.37, ys_ * 0.41)
    a_final = (cubre * FUERZA * ralo)[..., None]
    img = img * (1.0 - a_final) + COLOR[None, None, :] * a_final
    luz = cubre
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(SALIDA)
    Image.fromarray(np.clip(luz * 255.0, 0, 255).astype(np.uint8)).convert("RGB").save(SALIDA_LUZ)
    ys_p, xs_p = np.nonzero(cubre > 0.5)
    print("textura %dx%d · triángulos de la coronilla %d (pintados %d) · téxeles con runa %d" % (w, h, len(elegidos), pintados, len(xs_p)))
    if len(xs_p):
        print("zona pintada en la textura: x %d..%d  y %d..%d" % (xs_p.min(), xs_p.max(), ys_p.min(), ys_p.max()))
    if len(sys.argv) > 1:
        # Vista de comprobación desde arriba (el hocico hacia abajo, como la ve la jugadora): puntos de la malla con la textura nueva.
        nueva = np.clip(img, 0, 255).astype(np.uint8)
        rng = np.random.default_rng(1)
        cerca = np.where((centro_t[:, 1] > 0.30))[0]
        n = 260
        A, B, C = pos[idx[cerca, 0]], pos[idx[cerca, 1]], pos[idx[cerca, 2]]
        UA, UB, UC = uv[idx[cerca, 0]], uv[idx[cerca, 1]], uv[idx[cerca, 2]]
        r1 = np.sqrt(rng.random((len(cerca), n, 1)))
        r2 = rng.random((len(cerca), n, 1))
        w0, w1, w2 = 1 - r1, r1 * (1 - r2), r1 * r2
        Q = (A[:, None] * w0 + B[:, None] * w1 + C[:, None] * w2).reshape(-1, 3)
        U = (UA[:, None] * w0 + UB[:, None] * w1 + UC[:, None] * w2).reshape(-1, 2)
        col = nueva[np.clip((U[:, 1] % 1.0) * h, 0, h - 1).astype(int), np.clip((U[:, 0] % 1.0) * w, 0, w - 1).astype(int)]
        lado = 900
        esc = lado / 0.6
        X = ((Q[:, 0] + 0.3) * esc).astype(int)
        Y = ((Q[:, 2] + 0.33) * esc).astype(int)                 # +Z (el hocico) hacia abajo
        orden = np.argsort(Q[:, 1])
        vista = np.full((lado, lado, 3), 230, np.uint8)
        ok = (X >= 0) & (X < lado) & (Y >= 0) & (Y < lado)
        o = orden[ok[orden]]
        vista[Y[o], X[o]] = col[o]
        Image.fromarray(vista).save(sys.argv[1])
        print("vista de comprobación:", sys.argv[1])


if __name__ == "__main__":
    main()
