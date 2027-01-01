"""Retoques sin créditos de la hoja «materiales_botin» (Meshy, 31/12/2026). Se pasa UNA vez sobre el lote ya separado:

    python arte\\meshy\\retocar_materiales_botin.py            los deja en output/meshy/materiales_botin/retocadas/ (para mirarlos)
    python arte\\meshy\\retocar_materiales_botin.py --lote     además los copia al lote, listos para `marcar` e `instalar`
    python arte\\meshy\\retocar_materiales_botin.py bejin resina      solo esas piezas
    python arte\\meshy\\retocar_materiales_botin.py --hoja     solo rehace la hoja antes_despues.png

En la espalda Meshy dejó cortes planos pintados como un disco con reborde claro, y en varias piezas manchas con el color de la vecina.
`heredar`: cada cara mal pintada toma el color de las caras buenas más cercanas EN 3D y cada texel conserva su trama. En los discos la
trama propia es la del disco, así que se toma prestada del lado de delante (misma x, y). Solo cambia la textura: ni geometría ni UV.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import recibir_assets as r  # noqa: E402
from retocar_mecanismos_bosque import LUZ, cara_de_texel, hsv  # noqa: E402
from retocar_terrafina_casas import normales_cara, puntos_de_texel  # noqa: E402

HOJA = "materiales_botin"
LOTE = r.CARPETA_LOTES / HOJA
SALIDA = AQUI.parent.parent / "output" / "meshy" / HOJA / "retocadas"
VISTAS = [(0, 0), (90, 0), (180, 0), (270, 0), (0, 80)]


class Datos:
    """Lo que las máscaras miran de cada cara: color medio, tono, saturación, valor, centro y normal."""

    def __init__(self, h):
        self.c, self.n = normales_cara(h)
        self.tex = np.asarray(h.base).astype(float)
        self.quien = cara_de_texel(h)
        q = self.quien.ravel()
        cuantos = np.bincount(q, minlength=len(h.F)).astype(float)
        self.color = np.stack([np.bincount(q, self.tex[..., k].ravel(), len(h.F)) for k in range(3)], 1) / np.maximum(cuantos, 1)[:, None]
        sin = cuantos == 0                                     # caras sin un solo texel: el color de su centro
        if sin.any():
            al, an = self.quien.shape
            uv = (h.UV[h.F[sin]].mean(1) * [an, al]).astype(int)
            self.color[sin] = self.tex[uv[:, 1] % al, uv[:, 0] % an]
        self.t, self.s, self.v = hsv(self.color)
        self.arbol = cKDTree(self.c)
        lo, hi = h.P.min(0), h.P.max(0)
        self.lo, self.hi = lo, hi
        self.tam = float((hi - lo).max())
        self.u = (self.c - lo) / np.maximum(hi - lo, 1e-9)     # posición 0-1 dentro de la caja de la pieza

    def cerca(self, mascara, radio):
        """Caras a menos de `radio` (fracción del tamaño) de las de `mascara`."""
        if not mascara.any():
            return mascara.copy()
        d, _ = cKDTree(self.c[mascara]).query(self.c, distance_upper_bound=radio * self.tam, workers=4)
        return np.isfinite(d)

    def disco(self, radio=0.022):
        """El corte plano de la espalda, ensanchado para llevarse el reborde claro. El plano sale algo inclinado respecto a XY
        (unos 4°), así que se busca su normal entre las caras que miran atrás pegadas al z mínimo."""
        atras = (self.n[:, 2] < -0.97) & (self.c[:, 2] < self.lo[2] + 0.08 * self.tam)
        eje = np.median(self.n[atras], 0)
        eje /= np.linalg.norm(eje)
        liso = atras & (self.n @ eje > 0.996)
        alto = self.c @ eje
        cuantos, bordes = np.histogram(alto[liso], bins=200)
        k = int(cuantos.argmax())
        plano = liso & (np.abs(alto - (bordes[k] + bordes[k + 1]) / 2) < 0.006 * self.tam)
        return self.cerca(plano, radio) & (self.n[:, 2] < -0.2) & (self.c[:, 2] < self.lo[2] + 0.11 * self.tam)

    def limpiar(self, mala, desde=0.3, vecinas=40):
        """Quita las caras sueltas y rellena los huecos según la mayoría de las vecinas."""
        _, k = self.arbol.query(self.c, vecinas, workers=4)
        return mala.astype(float)[k].mean(1) > desde


def heredar(h, d, mala, sin_tocar=None, donantes=None, espejo=None, ensanche=0.008, vecinas=200, grano=1.0, sin_dibujo=None, planos=None, margen=(0.75, 1.3)):
    """`mala`, `sin_tocar`, `donantes`, `espejo`: máscaras por cara. `donantes`: de dónde sale el color (por defecto, todo lo no malo).
    `espejo`: caras malas cuya trama se copia de la cara de delante (misma x, y) en vez de conservar la suya.
    `sin_dibujo`: caras de delante de las que no se copia la trama. `grano`: cuánto de la trama propia se conserva.
    `planos`: cortes cuya trama (arena y reborde) no vale: llevan un grano fino. `margen`: límites de la trama."""
    fijo = np.zeros(len(mala), bool) if sin_tocar is None else sin_tocar
    mala = mala & ~fijo
    grande = d.cerca(mala, ensanche) & ~fijo
    _, k = d.arbol.query(d.c, 24, workers=4)
    w = grande.astype(float)[k].mean(1)                        # borde suavizado
    w = np.where(mala, 1.0, np.clip(w * 1.6, 0, 1))
    w[fijo] = 0
    buena = ~grande & ~mala
    if donantes is not None:
        buena &= donantes
    ib = np.nonzero(buena)[0]
    iz = np.nonzero(w > 0.01)[0]
    dist, j = cKDTree(d.c[ib]).query(d.c[iz], min(vecinas, len(ib)), workers=4)
    j = ib[j]
    peso = 1.0 / (dist + 0.01 * d.tam) ** 2
    peso *= 0.08 + np.clip(np.einsum("ik,ijk->ij", d.n[iz], d.n[j]), 0, 1)       # mejor las que miran parecido
    color = np.zeros((len(mala), 3))
    color[iz] = np.einsum("ij,ijk->ik", peso, d.color[j]) / peso.sum(1)[:, None]
    # trama: la luz de cada texel entre la luz media de su zona (sin mezclar lo malo con lo bueno)
    luz_cara = d.color @ LUZ
    _, kk = d.arbol.query(d.c, 48, workers=4)
    mismo = (mala[kk] == mala[:, None]).astype(float) + 1e-6
    local = (luz_cara[kk] * mismo).sum(1) / mismo.sum(1)
    zona = w[d.quien] > 0.01
    q = d.quien[zona]
    viejo = d.tex[zona]
    trama = 1 + ((viejo @ LUZ) / np.maximum(local[q], 8) - 1) * grano
    if espejo is not None and (espejo & mala).any():
        trama = copiar_trama(h, d, zona, trama, espejo & (w > 0.01), buena if sin_dibujo is None else buena & ~sin_dibujo)
    if planos is not None:
        liso = planos.astype(float)[d.arbol.query(d.c, 24, workers=4)[1]].mean(1)
        liso = np.where(planos, 1.0, np.clip(liso * 1.6, 0, 1))[q]
        ruido = gaussian_filter(np.random.default_rng(5).standard_normal(d.quien.shape).astype(np.float32), 1.5)[zona]
        trama = trama * (1 - liso) + (1 + 0.025 * ruido / ruido.std()) * liso
    trama = np.clip(trama, *margen)
    nuevo = color[q] * trama[:, None]
    tex = d.tex.copy()
    a = w[q][:, None]
    tex[zona] = viejo * (1 - a) + nuevo * a
    h.base = Image.fromarray(np.clip(tex + 0.5, 0, 255).astype(np.uint8))
    d.tex = np.asarray(h.base).astype(float)
    d.color = d.color * (1 - w[:, None]) + color * w[:, None]
    d.t, d.s, d.v = hsv(d.color)


def copiar_trama(h, d, zona, trama, disco, buena):
    """En los cortes de la espalda, el dibujo (vetas, motas, facetas) es el de la cara de delante en la misma x, y."""
    fy, fx, p = puntos_de_texel(h, d.quien, zona)
    en_disco = disco[d.quien[fy, fx]]
    delante = buena & (d.n[:, 2] > 0.35)
    zd = delante[d.quien]
    dy, dx, pd = puntos_de_texel(h, d.quien, zd)
    elegidos = np.random.default_rng(1).permutation(len(pd))[:600000]
    dy, dx, pd = dy[elegidos], dx[elegidos], pd[elegidos]
    _, k = d.arbol.query(d.c, 48, workers=4)
    bien = delante[k].astype(float) + 1e-6
    local = ((d.color @ LUZ)[k] * bien).sum(1) / bien.sum(1)
    suya = (d.tex[dy, dx] @ LUZ) / np.maximum(local[d.quien[dy, dx]], 8)
    _, j = cKDTree(pd[:, :2]).query(p[en_disco][:, :2], workers=4)
    trama = trama.copy()
    trama[en_disco] = suya[j]
    return trama


# ================================================================================================================ piezas
def colmillo(h, d):
    raiz = (d.v < 0.6) & (d.s > 0.55) & (d.t < 30) & (d.u[:, 0] < 0.4)
    disco = d.disco(0.03)
    cerco = d.cerca(disco, 0.09)
    heredar(h, d, disco, sin_tocar=raiz, donantes=(d.v > 0.6) & (d.n[:, 2] > -0.9) & cerco, planos=disco)
    veta(h, d, disco, rumbo=(0.78, 0.62), fuerza=0.05)


def bejin(h, d):
    disco = d.disco(0.028)
    hueco = d.cerca(d.v < 0.6, 0.035)                          # las estrellas y su cerco no se copian
    heredar(h, d, disco, donantes=~hueco, espejo=disco)


def garra(h, d):
    disco = d.disco(0.028)
    pelo = (d.v > 0.3) & (d.t < 40)
    cerco = d.cerca(disco, 0.1)
    heredar(h, d, disco, donantes=pelo & (d.v > 0.48) & (d.n[:, 2] > -0.9) & cerco, planos=disco)
    veta(h, d, disco, rumbo=(0.6, -0.8), fuerza=0.24)


def jiron(h, d):
    tablas = (d.t < 28) & (d.s > 0.55) & (d.v > 0.35) & (d.n[:, 2] > 0.5)
    madera = d.disco(0.012) | tablas                           # el disco gris de la espalda y las tablas se quedan
    ocre = (d.t > 20) & (d.t < 70) & (d.s > 0.12) & (d.v > 0.18) & (d.u[:, 1] < 0.4) & (d.u[:, 0] > 0.74) & ~madera
    ocre = d.limpiar(ocre, 0.2)
    aro = (d.s < 0.22) & (d.v < 0.6) & (d.u[:, 0] > 0.6) & (d.u[:, 1] < 0.55) & (d.n[:, 2] > -0.9) | (d.t > 200) & (d.s < 0.4) & (d.u[:, 0] > 0.6)
    heredar(h, d, ocre, sin_tocar=madera, donantes=aro, ensanche=0.015)


def baba(h, d):
    disco = d.disco(0.03)
    ajena = d.limpiar((d.t < 63) & (d.s > 0.25), 0.3)
    base = (d.u[:, 1] < 0.2) & ((d.t < 70) | (d.v < 0.35))
    verde = (d.t > 66) & (d.t < 100) & (d.s > 0.6)
    heredar(h, d, disco | d.cerca(ajena | base, 0.015), donantes=verde & (d.n[:, 2] > -0.9) & (d.cerca(disco, 0.09) | ~d.cerca(disco, 0.2)) & (d.v > 0.55), ensanche=0.015, grano=0.3, planos=disco)


def resina(h, d):
    disco = d.disco(0.04)
    delante = d.n[:, 2] > 0.2
    ramita = delante & (d.u[:, 0] > 0.2) & (d.u[:, 0] < 0.8) & (d.u[:, 1] > 0.2) & (d.u[:, 1] < 0.65) & (d.t < 27) & (d.s > 0.7)
    ramita = d.cerca(ramita, 0.012) & delante
    ambar = (d.t > 26) & (d.t < 46) & (d.s > 0.72) & (d.v > 0.6)
    espalda = (d.c[:, 2] < d.lo[2] + 0.42 * (d.hi[2] - d.lo[2])) | ((d.n[:, 2] < -0.25) & (d.u[:, 2] < 0.65))
    gris = d.limpiar((d.s < 0.42) & (d.v < 0.75) | (d.t > 90) & (d.t < 300), 0.2)
    base = (d.u[:, 1] < 0.22) & ((d.v < 0.62) | (d.t < 27))
    parda = (d.u[:, 2] < 0.6) & ((d.v < 0.68) | (d.s < 0.6))
    mala = disco | espalda | d.cerca(gris | base | parda, 0.02)
    donantes = ambar & delante & ~ramita
    heredar(h, d, mala, sin_tocar=ramita, donantes=donantes, ensanche=0.02, vecinas=600, grano=0.6, planos=disco)
    facetas(h, d, mala, donantes, ramita)


def facetas(h, d, mala, donantes, sin_tocar, cuantas=48):
    """El ámbar de delante es tallado: caras de tonos distintos con la arista clara. En lo heredado se vuelven a poner (Voronoi en 3D)."""
    rng = np.random.default_rng(7)
    ib = np.nonzero(mala)[0]
    semillas = [d.c[ib[0]]]
    lejos = np.linalg.norm(d.c[ib] - semillas[0], axis=1)
    for _ in range(cuantas - 1):                               # semillas bien repartidas
        k = int((lejos * rng.uniform(0.35, 1.0, len(lejos))).argmax())
        semillas.append(d.c[ib[k]])
        lejos = np.minimum(lejos, np.linalg.norm(d.c[ib] - d.c[ib[k]], axis=1))
    semillas = cKDTree(np.array(semillas))
    cambia = d.cerca(mala, 0.015) & ~sin_tocar
    zona = cambia[d.quien]
    fy, fx, p = puntos_de_texel(h, d.quien, zona)
    p = p + 0.012 * d.tam * np.sin(p[:, [1, 2, 0]] * (23 / d.tam))      # aristas algo torcidas
    dist, k = semillas.query(p, 2, workers=4)
    cuales = d.color[donantes]
    cuales = cuales[np.argsort(cuales @ LUZ)]
    tonos = cuales[(rng.uniform(0.08, 0.93, cuantas) * (len(cuales) - 1)).astype(int)]
    suave = np.clip((dist[:, 1] - dist[:, 0]) / (0.008 * d.tam), 0, 1)
    viejo = d.tex[fy, fx]
    trama = np.clip((viejo @ LUZ) / np.maximum((d.color @ LUZ)[d.quien[fy, fx]], 8), 0.85, 1.15)
    nuevo = viejo * 0.35 + 0.65 * tonos[k[:, 0]] * trama[:, None]
    arista = np.array([250.0, 190.0, 70.0])
    nuevo = nuevo + (arista - nuevo) * (0.4 * (1 - suave))[:, None]
    _, kk = d.arbol.query(d.c, 24, workers=4)
    w = np.where(mala, 1.0, cambia.astype(float)[kk].mean(1) * 0.6)
    a = w[d.quien[fy, fx]][:, None]
    tex = d.tex.copy()
    tex[fy, fx] = viejo * (1 - a) + nuevo * a
    h.base = Image.fromarray(np.clip(tex + 0.5, 0, 255).astype(np.uint8))


def veta(h, d, caras, rumbo=(0.65, 0.76), fuerza=0.2):
    """Veta de madera (rayas a lo largo de `rumbo`) donde la trama heredada no era de corteza."""
    _, kk = d.arbol.query(d.c, 48, workers=4)
    w = caras.astype(float)[kk].mean(1)
    zona = w[d.quien] > 0.01
    fy, fx, p = puntos_de_texel(h, d.quien, zona)
    cruz = (p @ np.array([rumbo[1], -rumbo[0], 0.45])) / d.tam
    cruz += 0.012 * np.sin((p @ np.array([rumbo[0], rumbo[1], 0])) / d.tam * 17)
    rng = np.random.default_rng(3)
    onda = sum(np.interp(cruz * f, np.arange(-400, 401), rng.uniform(-1, 1, 801)) * a for f, a in ((45, 0.55), (110, 0.45), (260, 0.3)))
    tex = d.tex.copy()
    tex[fy, fx] *= (1 + fuerza * onda * w[d.quien[fy, fx]])[:, None]
    h.base = Image.fromarray(np.clip(tex + 0.5, 0, 255).astype(np.uint8))


def corteza(h, d):
    azul = (d.t > 180) & (d.t < 320)
    negra = (d.v < 0.24) & ((d.s < 0.42) | azul | (d.t > 330))
    negra = d.limpiar(negra | azul & (d.v < 0.45), 0.3)
    buena = (d.t > 10) & (d.t < 45) & (d.s > 0.35) & (d.v > 0.27)
    heredar(h, d, negra, donantes=buena, ensanche=0.02, grano=0.35)
    veta(h, d, negra)


def carbon(h, d):
    calida = ((d.t < 75) | (d.t > 320)) & (d.s > 0.1)
    calida = d.limpiar(calida, 0.15) | calida & (d.s > 0.3)
    gris = (d.t > 190) & (d.t < 280) & (d.s > 0.12) & (d.v < 0.45)
    heredar(h, d, calida, donantes=gris, ensanche=0.014, vecinas=400)


RETOQUES = {"colmillo_goblin": colmillo, "bejin": bejin, "garra_canouro": garra, "jiron_escudo": jiron, "baba_limo": baba,
            "resina": resina, "corteza": corteza, "carbon": carbon}
del_lote = list(RETOQUES)


def hacer(ident):
    origen = SALIDA / f"{ident}.original.glb"
    if not origen.exists():
        shutil.copy2(LOTE / f"{ident}.glb", origen)
    h = r.Hoja(origen)
    antes = np.asarray(h.base).astype(float)
    caras = len(h.F)
    d = Datos(h)
    RETOQUES[ident](h, d)
    destino = SALIDA / f"{ident}.glb"
    assert r.escribir_pieza(destino, ident, h.P, h.N, h.UV, h.F, h.base, h.normal, centrar=False, calidad=95) == caras
    o, n = r.Hoja(origen), r.Hoja(destino)
    assert len(n.F) == len(o.F) and np.array_equal(n.F, o.F), "cambió la malla"
    assert np.allclose(n.P, o.P, atol=1e-6) and np.allclose(n.UV, o.UV, atol=1e-6), "cambiaron posiciones o UV"
    # cuánto cambió, contado solo sobre los texels que la malla usa (sin el ruido del jpeg)
    cambio = np.abs(np.asarray(h.base).astype(float) - antes).max(-1) > 12
    usado = np.zeros(antes.shape[:2], bool)
    al, an = usado.shape
    uv = h.UV[h.F]
    rng = np.random.default_rng(1)
    for _ in range(12):
        b = rng.dirichlet((1, 1, 1), len(h.F))
        p = (uv * b[:, :, None]).sum(1)
        usado[(p[:, 1] * al).astype(int) % al, (p[:, 0] * an).astype(int) % an] = True
    print(f"{ident}: {caras} triángulos; cambia el {100 * cambio[usado].mean():.1f} % de la textura usada")


def vistas(ruta, lado):
    h = r.Hoja(ruta)
    caras = np.arange(len(h.F))
    return [r.dibujar_pieza(h, caras, lado, az, el, muestras=600000) for az, el in VISTAS]


def hoja_comparada(idents, destino, lado=200):
    """Una fila por pieza: cinco vistas antes y cinco después."""
    nombres = ("delante", "lado 90", "detrás", "lado 270", "arriba")
    imagenes, rotulos = [], []
    for ident in idents:
        for cuando, ruta in (("ANTES", SALIDA / f"{ident}.original.glb"), ("DESPUÉS", SALIDA / f"{ident}.glb")):
            imagenes += vistas(ruta, lado)
            rotulos += [f"{ident} {cuando} {v}" for v in nombres]
    r.hoja_contacto(imagenes, rotulos, destino, cols=10, lado=lado)


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    solo = [a for a in sys.argv[1:] if not a.startswith("--")] or del_lote
    if "--hoja" not in sys.argv:
        for ident in solo:
            hacer(ident)
    if "--lote" in sys.argv:
        estado = json.loads((LOTE / "lote.json").read_text(encoding="utf-8"))
        for ident in solo:
            shutil.copy2(SALIDA / f"{ident}.glb", LOTE / f"{ident}.glb")
            for nivel in estado[ident]["niveles"].values():
                nivel["kb"] = (LOTE / f"{ident}.glb").stat().st_size // 1024
            estado[ident]["nota"] = "retocada: retocar_materiales_botin.py"
        (LOTE / "lote.json").write_text(json.dumps(estado, indent=1, ensure_ascii=False), encoding="utf-8")
        print("Copiadas al lote.")
    if "--sin-hoja" not in sys.argv:
        hechas = [i for i in del_lote if (SALIDA / f"{i}.glb").exists()]
        hoja_comparada(hechas, SALIDA / "antes_despues.png")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
