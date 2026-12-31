"""Retoques sin créditos de la hoja «terrafina_casas» (Meshy, 31/12/2026). Se pasa UNA vez sobre el lote ya separado:

    python arte\\meshy\\retocar_terrafina_casas.py            los deja en output/meshy/terrafina_casas/retocadas/ (para mirarlos)
    python arte\\meshy\\retocar_terrafina_casas.py --lote     además los copia al lote, listos para `marcar` e `instalar`

- `rayas`: Meshy pintó torcidas y a trozos las rayas de encima de los toldos (es lo que ve la cámara del juego). Las del faldón están bien:
  se alargan hacia atrás a la misma x. Cada punto conserva la luz de su tejido.
- `cristales`: los vidrios encendidos de la lámina llegan como pintura; se les pone textura de emisión para que den luz de noche.
La geometría no se toca.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import binary_opening

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import recibir_assets as r  # noqa: E402
from retocar_mecanismos_bosque import LUZ, cara_de_texel, hsv  # noqa: E402

HOJA = "terrafina_casas"
LOTE = r.CARPETA_LOTES / HOJA
SALIDA = AQUI.parent.parent / "output" / "meshy" / HOJA / "retocadas"


def puntos_de_texel(h, quien, zona):
    """Posición 3D de cada texel de `zona` (baricéntricas dentro de su cara)."""
    al, an = quien.shape
    fy, fx = np.nonzero(zona)
    caras = h.F[quien[fy, fx]]
    uv = h.UV[caras] * [an, al] - 0.5
    p = np.stack([fx, fy], 1).astype(float)
    a, b, c = uv[:, 0], uv[:, 1], uv[:, 2]
    v0, v1, v2 = b - a, c - a, p - a
    det = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]
    det = np.where(np.abs(det) < 1e-9, 1e-9, det)
    s = np.clip((v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / det, 0, 1)
    t = np.clip((v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / det, 0, 1)
    tri = h.P[caras]
    return fy, fx, tri[:, 0] + (tri[:, 1] - tri[:, 0]) * s[:, None] + (tri[:, 2] - tri[:, 0]) * t[:, None]


def normales_cara(h):
    tri = h.P[h.F]
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    return tri.mean(1), cr / np.maximum(np.linalg.norm(cr, axis=1, keepdims=True), 1e-12)


def rayas(h, cortes, lona, borde=0.0015):
    """`cortes`: las x donde el faldón cambia de color (la primera raya es la oscura). `lona(centros, normales)`: caras de encima."""
    c, n = normales_cara(h)
    quien = cara_de_texel(h)
    zona = lona(c, n)[quien]
    tex = np.asarray(h.base).astype(float)
    fy, fx, p = puntos_de_texel(h, quien, zona)
    viejo = tex[fy, fx]
    clara = np.zeros(len(p))                                   # 0 = raya oscura, 1 = raya crema, con el corte suavizado
    for i, x in enumerate(cortes):
        paso = np.clip((p[:, 0] - x) / (2 * borde) + 0.5, 0, 1)
        clara += paso if i % 2 == 0 else -paso
    al, an = quien.shape                                       # solo cuentan para la paleta los puntos que caen dentro de su cara
    uv = h.UV[h.F[quien[fy, fx]]] * [an, al] - 0.5
    dentro = ((np.stack([fx, fy], 1) >= uv.min(1)) & (np.stack([fx, fy], 1) <= uv.max(1))).all(1)
    suave = np.asarray(h.base.filter(ImageFilter.GaussianBlur(5))).astype(float)[fy, fx]
    luz = suave @ LUZ
    corte = (np.percentile(luz[dentro], 10) + np.percentile(luz[dentro], 90)) / 2
    era = luz > corte
    media = [viejo[dentro & (era == k) & (np.abs(clara - k) < 0.01)].mean(0) for k in (0, 1)]
    limpio = np.linalg.norm(suave - np.where(era[:, None], media[1], media[0]), axis=1) < 18
    # la trama: cuánto se aparta cada punto de la luz de su propia raya; donde la pintura estaba corrida se toma prestada de lo limpio
    trama = (viejo @ LUZ) / np.where(era, media[1] @ LUZ, media[0] @ LUZ)
    buenas = trama[limpio & dentro]
    trama = np.where(limpio, np.clip(trama, 0.6, 1.35), np.random.default_rng(1).choice(buenas, len(trama)) * 0.5 + 0.5)
    trama = np.where(limpio & (np.abs(era - clara) > 0.5), 1 + (trama - 1) * 0.45, trama)       # al pasar de oscuro a crema la trama canta más
    nuevo = (media[0] + clara[:, None] * (media[1] - media[0])) * trama[:, None]
    igual = limpio & (np.abs(era - clara) < 0.01)              # lo que ya estaba bien se queda como estaba
    tex[fy, fx] = np.where(igual[:, None], viejo, nuevo)
    h.base = Image.fromarray(np.clip(tex + 0.5, 0, 255).astype(np.uint8))
    print(f"   oscuro {media[0].astype(int)}, crema {media[1].astype(int)}; repintado el {100 * (~igual).mean():.0f} % de la tela de encima")


def cristales(h, dentro):
    """Textura de emisión con solo los vidrios. `dentro(centros)`: caja que los contiene."""
    c, n = normales_cara(h)
    quien = cara_de_texel(h)
    tex = np.asarray(h.base).astype(float)
    t, s, v = hsv(np.asarray(h.base.filter(ImageFilter.GaussianBlur(3))))
    vidrio = (dentro(c) & (np.abs(n[:, 2]) > 0.6))[quien] & (t > 26) & (t < 60) & (v > 0.68)
    vidrio = binary_opening(vidrio, iterations=max(tex.shape) // 220)      # fuera los filos dorados: solo manchas anchas
    m = Image.fromarray((vidrio * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))
    luz = np.clip((tex @ LUZ) / 200, 0.7, 1.15)
    m = np.asarray(m)[..., None] / 255.0 * luz[..., None] * np.array([255, 176, 72])
    print(f"   vidrio: {100 * vidrio.mean():.1f} % de la textura")
    return Image.fromarray(np.clip(m, 0, 255).astype(np.uint8))


RETOQUES = {
    "toldo_rayas_verde": lambda h: rayas(h, [-0.146, -0.087, -0.032, 0.027, 0.086, 0.144],
                                         lambda c, n: (n[:, 1] > 0.35) & (c[:, 1] > 0.085)),
    "toldo_rayas_rojo": lambda h: rayas(h, [-0.084, -0.021, 0.048, 0.117],
                                        lambda c, n: (n[:, 1] > 0.35) & (c[:, 1] > 0.172) & (c[:, 0] > -0.122) & (c[:, 0] < 0.124)),
    "puerta_arco_ventanuco": lambda h: cristales(h, lambda c: c[:, 1] > 0.62 * h.P[:, 1].max()),
    "ventana_contras_verdes": lambda h: cristales(h, lambda c: np.abs(c[:, 0]) < 0.3 * np.ptp(h.P[:, 0])),
}


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    solo = [a for a in sys.argv[1:] if not a.startswith("--")] or list(RETOQUES)
    for ident in solo:
        origen = SALIDA / f"{ident}.original.glb"
        if not origen.exists():
            shutil.copy2(LOTE / f"{ident}.glb", origen)
        print(ident)
        h = r.Hoja(origen)
        emisiva = RETOQUES[ident](h)
        assert r.escribir_pieza(SALIDA / f"{ident}.glb", ident, h.P, h.N, h.UV, h.F, h.base, h.normal, calidad=95, emisiva=emisiva) == len(h.F)
    if "--lote" in sys.argv:
        estado = json.loads((LOTE / "lote.json").read_text(encoding="utf-8"))
        for ident in solo:
            shutil.copy2(SALIDA / f"{ident}.glb", LOTE / f"{ident}.glb")
            for nivel in estado[ident]["niveles"].values():
                nivel["kb"] = (LOTE / f"{ident}.glb").stat().st_size // 1024
            estado[ident]["nota"] = "retocada: retocar_terrafina_casas.py"
        (LOTE / "lote.json").write_text(json.dumps(estado, indent=1, ensure_ascii=False), encoding="utf-8")
        print("Copiadas al lote.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
