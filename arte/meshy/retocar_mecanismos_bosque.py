"""Retoques sin créditos de la hoja «mecanismos_bosque» (Meshy, 31/12/2026). Se pasa UNA vez sobre el lote ya separado:

    python arte\\meshy\\retocar_mecanismos_bosque.py            los deja en output/meshy/mecanismos_bosque/retocadas/ (para mirarlos)
    python arte\\meshy\\retocar_mecanismos_bosque.py --lote     además los copia al lote, listos para `marcar` e `instalar`

Meshy pinta la trasera de cada pieza sin haberla visto, y en una hoja de varias a veces le pone la textura de la vecina.
- `repintar`: las caras mal pintadas se reconocen por su color y por el de sus vecinas EN 3D (no por la textura, donde quedan
  salteadas). Conservan su dibujo (la luz de cada punto) y toman los colores de la parte buena de la misma pieza.
- `tumbar`: giro rígido; la pieza no se deforma.
OJO con los nombres: `objetos/puente_raices_3d.gd` carga solo `zarcillos_arranque`, `zarcillos_tramo` y `zarcillos_anclaje` si existen. El puente
del juego ya tiene su tejido animado, así que el tramo sale como `zarcillos_tejido` para no cambiarlo sin que Pablo lo decida.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import recibir_assets as r  # noqa: E402

HOJA = "mecanismos_bosque"
LOTE = r.CARPETA_LOTES / HOJA
SALIDA = AQUI.parent.parent / "output" / "meshy" / HOJA / "retocadas"
LUZ = np.array([0.299, 0.587, 0.114])


def hsv(c):
    """Tono (0-360), saturación y valor (0-1) de colores 0-255."""
    c = np.asarray(c, float) / 255
    v, m = c.max(-1), c.min(-1)
    d = np.maximum(v - m, 1e-9)
    R, G, B = c[..., 0], c[..., 1], c[..., 2]
    t = np.where(v == R, ((G - B) / d) % 6, np.where(v == G, (B - R) / d + 2, (R - G) / d + 4)) * 60
    return t, (v - m) / np.maximum(v, 1e-9), v


def cara_de_texel(h):
    """Para cada texel, la cara que lo pinta; los huecos entre islas toman la más cercana."""
    an, al = h.base.size
    ids = Image.new("I", (an, al), -1)
    d = ImageDraw.Draw(ids)
    uv = h.UV[h.F] * [an, al] - 0.5
    for i, t in enumerate(uv.reshape(-1, 6).tolist()):
        d.polygon(t, fill=i)
    ids = np.asarray(ids)
    cerca = distance_transform_edt(ids < 0, return_distances=False, return_indices=True)
    return ids[cerca[0], cerca[1]]


def repintar(h, mala, buena, sin_tocar, vecinas=160, desde=0.25, hasta=0.55):
    """`mala`, `buena` y `sin_tocar`: funciones (tono, saturación, valor, centros, normales) -> máscara."""
    tri = h.P[h.F]
    cen = tri.mean(1)
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    nor = cr / np.maximum(np.linalg.norm(cr, axis=1, keepdims=True), 1e-12)
    tex = np.asarray(h.base).astype(float)
    quien = cara_de_texel(h)
    n = np.bincount(quien.ravel(), minlength=len(h.F)).astype(float)
    color = np.stack([np.bincount(quien.ravel(), tex[..., k].ravel(), len(h.F)) for k in range(3)], 1) / np.maximum(n, 1)[:, None]
    t, s, v = hsv(color)
    m = mala(t, s, v, cen, nor).astype(float)
    arbol = cKDTree(cen)
    _, k = arbol.query(cen, vecinas, workers=4)
    lado = np.einsum("ijk,ik->ij", nor[k], nor) > 0.0          # solo cuentan las vecinas que miran hacia el mismo lado
    parte = (m[k] * lado).sum(1) / np.maximum(lado.sum(1), 1)
    peso = np.clip((parte - desde) / (hasta - desde), 0, 1)
    peso = peso * peso * (3 - 2 * peso)
    peso = peso[k].mean(1)
    fijo = sin_tocar(t, s, v, cen, nor)
    W = peso[quien]
    tt, ts, tv = hsv(tex)
    # la paleta: texels de caras buenas lejos de lo malo, ordenados por su luz
    don = (buena(t, s, v, cen, nor) & (parte < 0.03))[quien]
    don &= ~((tt > 58) & (tt < 160) & (ts > 0.35))             # sin el musgo
    muestra = tex[don]
    muestra = muestra[np.random.default_rng(1).choice(len(muestra), min(len(muestra), 400000), replace=False)]
    muestra = muestra[np.argsort(muestra @ LUZ)]
    paleta = np.array([g.mean(0) for g in np.array_split(muestra, 256)])
    musgo = np.clip((ts - 0.42) / 0.16, 0, 1) * ((tt > 52) & (tt < 160))
    verde = ((t > 50) & (t < 160) & (s > 0.5)).astype(float)[k[:, :24]].mean(1)
    musgo = np.maximum(musgo, np.clip((verde - 0.2) / 0.4, 0, 1)[quien])       # la mata entera, no texel a texel
    W = W * (1 - musgo) * ~fijo[quien]
    zona = W > 0.02
    luz = tex @ LUZ
    orden = np.sort(luz[W > 0.5])
    q = np.searchsorted(orden, luz[zona]) / max(len(orden), 1)
    nuevo = np.stack([np.interp(q * 255, np.arange(256), paleta[:, c]) for c in range(3)], 1)
    tex[zona] = tex[zona] * (1 - W[zona][:, None]) + nuevo * W[zona][:, None]
    h.base = Image.fromarray(np.clip(tex + 0.5, 0, 255).astype(np.uint8))
    print(f"   repintado el {100 * (W > 0.5).mean():.0f} % de la textura; paleta de {int(don.sum())} texels")


def girar(h, R):
    h.P, h.N = h.P @ R.T, h.N @ R.T


def tumbar(h):
    """La deja plana en el suelo: su plano medio pasa a XZ, lo que miraba a la cámara (+Z) queda arriba y el largo en X."""
    tri = h.P[h.F]
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    a = np.linalg.norm(cr, axis=1)
    c = tri.mean(1)
    c0 = (c * a[:, None]).sum(0) / a.sum()
    _, ejes = np.linalg.eigh(((c - c0) * a[:, None]).T @ (c - c0))
    n = ejes[:, 0] * np.sign(ejes[2, 0])                       # el eje más corto, hacia la cámara
    x = np.array([1.0, 0, 0])
    x -= n * (n @ x)
    x /= np.linalg.norm(x)
    girar(h, np.array([x, n, np.cross(x, n)]))
    print(f"   inclinación que tenía respecto a la vertical: {np.degrees(np.arccos(min(1, abs(n[2])))):.1f}°")


def tronco(h):
    corte = lambda t, s, v, c, n: (np.abs(n[:, 0]) > 0.45) & (v > 0.6) & (c[:, 2] > -0.004) & (np.abs(c[:, 0]) > 0.15)
    brote = lambda t, s, v, c, n: c[:, 1] > 0.205             # los dos brotes amarillos y su tallo
    repintar(h, mala=lambda t, s, v, c, n: ((s < 0.45) | ((t > 27) & (c[:, 2] < -0.01))) & (c[:, 2] < 0.03) & ~corte(t, s, v, c, n),
             buena=lambda t, s, v, c, n: (s > 0.45) & (t < 32) & (v < 0.6) & (c[:, 2] > 0.0) & (np.abs(n[:, 0]) < 0.6),
             sin_tocar=lambda *a: corte(*a) | brote(*a), desde=0.2, hasta=0.45)


def concha(h):
    azul = lambda t, s: (t > 165) & (t < 240) & (s > 0.13)
    repintar(h, mala=lambda t, s, v, c, n: (n[:, 2] < 0.35) & (((t < 42) & (s > 0.42)) | azul(t, s)) & (c[:, 2] < 0.03),
             buena=lambda t, s, v, c, n: (s < 0.24) & (n[:, 2] < 0.6), sin_tocar=lambda t, s, v, c, n: np.zeros(len(t), bool),
             desde=0.02, hasta=0.12)


RETOQUES = {"tronco_trenzado": (tronco, "tronco_trenzado"), "fuente_concha": (concha, "fuente_concha"), "zarcillos_tramo": (tumbar, "zarcillos_tejido"),
            "zarcillos_extremo": (tumbar, "zarcillos_extremo")}


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    solo = [a for a in sys.argv[1:] if not a.startswith("--")] or list(RETOQUES)
    for ident in solo:
        f, nombre = RETOQUES[ident]
        origen = SALIDA / f"{ident}.original.glb"
        if not origen.exists():
            shutil.copy2(LOTE / f"{ident}.glb", origen)
        print(ident, "->", nombre)
        h = r.Hoja(origen)
        caras = len(h.F)
        f(h)
        assert r.escribir_pieza(SALIDA / f"{nombre}.glb", nombre, h.P, h.N, h.UV, h.F, h.base, h.normal, calidad=95) == caras
        d = np.ptp(h.P, 0)
        print(f"   {caras} triángulos, {d[0]:.3f} x {d[1]:.3f} x {d[2]:.3f}")
    if "--lote" in sys.argv:
        estado = json.loads((LOTE / "lote.json").read_text(encoding="utf-8"))
        nuevo = {}
        for ident, e in estado.items():
            if ident in RETOQUES and ident in solo:
                nombre = RETOQUES[ident][1]
                shutil.copy2(SALIDA / f"{nombre}.glb", LOTE / f"{nombre}.glb")
                for nivel in e["niveles"].values():
                    nivel["archivo"] = f"{nombre}.glb"
                    nivel["kb"] = (LOTE / f"{nombre}.glb").stat().st_size // 1024
                e["nota"] = "retocada: retocar_mecanismos_bosque.py"
                if nombre != ident:
                    (LOTE / f"{ident}.glb").unlink()
                ident = nombre
            nuevo[ident] = e
        (LOTE / "lote.json").write_text(json.dumps(nuevo, indent=1, ensure_ascii=False), encoding="utf-8")
        print("Copiadas al lote.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
