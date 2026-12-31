"""Retoques sin créditos de la hoja «cueva_piezas» (Meshy, 31/12/2026). Solo geometría RÍGIDA: girar, mover y copiar.

    python arte\\meshy\\retocar_cueva_piezas.py            las deja en output/meshy/cueva_piezas/retocadas/ (para mirarlas)
    python arte\\meshy\\retocar_cueva_piezas.py --lote     además las copia al lote, listas para `marcar` e `instalar`

- Cuatro piedras: giro sobre Y para que casen con la cuadrícula. El largo queda en X y la cara de la lámina sigue mirando a +Z.
- Vagoneta: Meshy la entregó inclinada y con dos ruedas solo en un costado, a distinta altura. Se nivela la caja, se separan las
  ruedas, se ponen sus ejes en Z, se SUBE la que colgaba más (subirla no destapa agujero en el costado; bajar la otra sí) y se copian
  al otro costado con un giro de 180° (no es un espejo: normales, orden de las caras y UV siguen bien).
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import recibir_assets as r  # noqa: E402

HOJA = "cueva_piezas"
LOTE = r.CARPETA_LOTES / HOJA
SALIDA = AQUI.parent.parent / "output" / "meshy" / HOJA / "retocadas"
NOTA = "retocada: retocar_cueva_piezas.py"
GIROS = {"cv_pared_recta": 18, "cv_pared_remate": -18, "cv_pilar_trisquel": -23, "cv_rincon": 35}      # grados en planta (x, z)
VAGONETA = "cv_vagoneta"
# Caras principales de la caja tal como llega (se afinan con las normales de la malla)
ARRIBA, FRENTE, CORTO = (-0.03, 0.966, 0.26), (0.34, -0.25, 0.91), (0.94, 0.08, -0.33)
# Dos ruedas en el costado +Z, ya nivelada: centro aproximado (x, y) y radio
RUEDAS = ((-0.066, 0.065), (0.087, 0.053))
RADIO = 0.0535
HUNDIR = 0.0045             # el costado de detrás se mete hasta esto por arriba: las copias entran lo mismo y no queda rendija
BAJO_CAJA = 0.0832          # por debajo de esto no hay caja en la zona de las ruedas
CUERPO_RAIL = 0.0795        # el larguero de hierro baja hasta aquí entre rueda y rueda


def normales(P, F):
    tri = P[F]
    cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    a = np.linalg.norm(cr, axis=1)
    return cr / np.maximum(a[:, None], 1e-30), a


def direccion(n, a, d, grados=8, con_signo=False):
    """Media (por área) de las normales que caen en un cono alrededor de `d`."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    for _ in range(4):
        c = n @ d
        m = (c if con_signo else np.abs(c)) > np.cos(np.radians(grados))
        v = (n[m] * np.sign(c[m])[:, None] * a[m, None]).sum(0)
        d = v / np.linalg.norm(v)
    return d


def giro_entre(a, b):
    """Giro más corto que lleva el vector unitario `a` al `b`."""
    v, c = np.cross(a, b), float(a @ b)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def nivelar(h):
    n, a = normales(h.P, h.F)
    up = direccion(n, a, ARRIBA)
    z = direccion(n, a, FRENTE)
    z -= up * (up @ z)
    z /= np.linalg.norm(z)
    R = np.array([np.cross(up, z), up, z])
    h.P, h.N = h.P @ R.T, h.N @ R.T
    lo, hi = h.P.min(0), h.P.max(0)
    h.P = h.P - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]
    antes = np.degrees(np.arccos(up[1]))
    print(f"   la caja estaba inclinada {antes:.1f}° respecto a la vertical")


def mayor_trozo(F, sel):
    """De las caras elegidas, solo el trozo conectado más grande (fuera las migas)."""
    f = F[sel]
    n = int(F.max()) + 1
    g = coo_matrix((np.ones(len(f) * 3), (f.ravel(), np.roll(f, -1, 1).ravel())), shape=(n, n))
    _, comp = connected_components(g, directed=False)
    por_cara = comp[f[:, 0]]
    res = np.zeros(len(F), bool)
    res[np.where(sel)[0][por_cara == np.bincount(por_cara).argmax()]] = True
    return res


def separar_ruedas(h):
    """Una máscara de caras por rueda (con su eje y soporte)."""
    P, F = h.P, h.F
    c = P[F].mean(1)
    n, a = normales(P, F)
    # plano del costado de la caja (la llanta de hierro que queda detrás de las ruedas)
    m = (n[:, 2] > 0.97) & (c[:, 1] > 0.086) & (c[:, 1] < 0.102) & (c[:, 2] > 0.102) & (c[:, 2] < 0.114)
    m &= np.min([np.hypot(c[:, 0] - x, c[:, 1] - y) for x, y in RUEDAS], 0) > RADIO + 0.004
    coef = np.linalg.lstsq(np.c_[c[m, 0], c[m, 1], np.ones(m.sum())] * a[m, None], c[m, 2] * a[m], rcond=None)[0]
    fuera = c[:, 2] - (c[:, 0] * coef[0] + c[:, 1] * coef[1] + coef[2]) > 0.0008
    _, soldado = np.unique(np.round(P * 1e5).astype(np.int64), axis=0, return_inverse=True)
    Fs = soldado.reshape(-1)[F]
    ruedas = []
    for x, y in RUEDAS:
        d = np.hypot(c[:, 0] - x, c[:, 1] - y)
        debajo = (c[:, 2] > 0.055) & (((c[:, 1] < CUERPO_RAIL) & (d < RADIO + 0.006)) | ((c[:, 1] < BAJO_CAJA) & (d < RADIO)))
        ruedas.append(mayor_trozo(Fs, debajo | (fuera & (d < RADIO + 0.002))))
    return ruedas


def eje_de(h, sel):
    """Dirección del eje (normales de los discos) y punto por donde pasa (las normales radiales lo cortan)."""
    n, a = normales(h.P, h.F)
    c = h.P[h.F].mean(1)
    delante = sel & (c[:, 2] > 0.112)
    eje = direccion(n[delante], a[delante], (0, 0, 1), grados=20, con_signo=True)
    m = delante & (np.abs(n @ eje) < 0.3)
    A = np.c_[n[m, 1], -n[m, 0]]
    b = n[m, 1] * c[m, 0] - n[m, 0] * c[m, 1]
    w = a[m] / np.maximum(np.linalg.norm(A, axis=1), 1e-9)
    for _ in range(5):                                       # mínimos cuadrados que ignoran los resaltes
        o = np.linalg.lstsq(A * w[:, None], b * w, rcond=None)[0]
        err = np.abs(A @ o - b)
        w = a[m] / np.maximum(err, 0.002)
    z = (c[sel, 2] * a[sel]).sum() / a[sel].sum()
    return eje, np.array([o[0], o[1], z])


def despegar(h, sel):
    """Duplica los vértices que la rueda comparte con la caja, para moverla sin estirar nada."""
    propios = np.unique(h.F[sel])
    comunes = np.intersect1d(propios, np.unique(h.F[~sel]))
    nuevo = np.arange(len(h.P))
    nuevo[comunes] = len(h.P) + np.arange(len(comunes))
    h.F[sel] = nuevo[h.F[sel]]
    h.P, h.N, h.UV = (np.vstack([m, m[comunes]]) for m in (h.P, h.N, h.UV))
    return np.unique(h.F[sel])


def vagoneta(h, informe):
    nivelar(h)
    nivelada = (h.P.copy(), h.N.copy())
    ruedas = separar_ruedas(h)
    informe["mascaras"] = ruedas
    ejes = [eje_de(h, s) for s in ruedas]
    verts = [despegar(h, s) for s in ruedas]
    for (eje, o), v in zip(ejes, verts):
        R = giro_entre(eje, np.array([0.0, 0, 1]))
        h.P[v] = (h.P[v] - o) @ R.T + o
        h.N[v] = h.N[v] @ R.T
        print(f"   rueda en x={o[0]:+.3f}, y={o[1]:.4f}: eje a {np.degrees(np.arccos(min(1, eje[2]))):.1f}° de Z, "
              f"diámetro {np.ptp(h.P[v, 1]):.3f}, apoyo en {h.P[v, 1].min():.4f}")
    # las dos al mismo apoyo: sube la que colgaba más
    apoyos = [h.P[v, 1].min() for v in verts]
    for v, y in zip(verts, apoyos):
        h.P[v, 1] += max(apoyos) - y
    print(f"   se sube {1000 * (max(apoyos) - min(apoyos)):.1f} milésimas la rueda que colgaba más")

    # copia al otro costado: 180° sobre el eje vertical del centro de la caja; en X, el punto medio de las dos ruedas
    c = h.P[h.F].mean(1)
    n, _ = normales(h.P, h.F)
    franja = (c[:, 1] > 0.087) & (c[:, 1] < 0.101) & (np.abs(c[:, 0]) < 0.02)
    z_del = np.median(c[franja & (n[:, 2] > 0.95) & (c[:, 2] > 0.09), 2])
    z_det = np.median(c[franja & (n[:, 2] < -0.95) & (c[:, 2] < -0.09), 2])
    cz = (z_del + z_det) / 2
    cx = np.mean([(h.P[v, 0].min() + h.P[v, 0].max()) / 2 for v in verts])
    caras = len(h.F)
    atras = []
    for s, v in zip(ruedas, verts):
        nuevo = np.zeros(len(h.P), np.int64)
        nuevo[v] = len(h.P) + np.arange(len(v))
        P2, N2 = h.P[v].copy(), h.N[v] * [-1, 1, -1]
        P2[:, 0], P2[:, 2] = 2 * cx - P2[:, 0], 2 * cz - P2[:, 2] + HUNDIR
        h.F = np.vstack([h.F, nuevo[h.F[:caras][s]]])
        atras.append(np.arange(len(h.P), len(h.P) + len(v)))
        h.P, h.N, h.UV = np.vstack([h.P, P2]), np.vstack([h.N, N2]), np.vstack([h.UV, h.UV[v]])
    y0 = h.P[:, 1].min()
    h.P[:, 1] -= y0
    copiadas = int(sum(s.sum() for s in ruedas))
    assert len(h.F) == caras + copiadas
    informe.update(caras=caras, copiadas=copiadas, nivelada=nivelada, centro=(cx, cz), costados=(z_det, z_del),
                   apoyos={nom: float(h.P[v, 1].min()) for nom, v in
                           zip(("delante izq.", "delante der.", "detrás der.", "detrás izq."), verts + atras)})
    for nom, y in informe["apoyos"].items():
        print(f"   rueda {nom}: altura mínima {y:.5f}")
    print(f"   copiadas {copiadas} caras; centro de la caja z={cz:+.4f}, pareja de ruedas en x={cx:+.4f}")


def vistas(h, lista, lado=460):
    return [r.dibujar_pieza(h, np.arange(len(h.F)), lado, az, el, 900000) for az, el in lista]


def antes_despues(filas, ruta, lado=460):
    """Cada fila: (rótulo, hoja antes, hoja después, vistas)."""
    ancho = max(len(f[3]) for f in filas)
    hoja = Image.new("RGB", (80 + ancho * lado, len(filas) * 2 * (lado + 24)), (30, 30, 36))
    d = ImageDraw.Draw(hoja)
    letra = ImageFont.truetype("arial.ttf", 18)
    y = 0
    for rotulo, antes, despues, lista in filas:
        for cuando, h, color in (("ANTES", antes, (200, 200, 200)), ("DESPUÉS", despues, (255, 235, 120))):
            for i, (im, (az, el)) in enumerate(zip(vistas(h, lista, lado), lista)):
                nombre = "arriba" if el > 80 else "debajo" if el < 0 else {0: "delante", 90: "lado +", -90: "lado -", 180: "detrás"}.get(az, f"az {az}")
                hoja.paste(im, (80 + i * lado, y + 24))
                d.text((86 + i * lado, y + 2), f"{rotulo} · {cuando} · {nombre}", fill=color, font=letra)
            d.text((6, y + lado // 2), cuando, fill=color, font=letra)
            y += lado + 24
    hoja.save(ruta)


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    piezas = list(GIROS) + [VAGONETA]
    filas, hechas = [], {}
    for ident in piezas:
        origen = SALIDA / f"{ident}.original.glb"
        if not origen.exists():
            shutil.copy2(LOTE / f"{ident}.glb", origen)
        print(ident)
        antes, h = r.Hoja(origen), r.Hoja(origen)
        d0 = np.ptp(h.P, 0)
        if ident in GIROS:
            a = np.radians(GIROS[ident])
            c, s = np.cos(a), np.sin(a)
            R = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
            h.P, h.N = h.P @ R.T, h.N @ R.T
            assert len(h.F) == len(antes.F) and np.array_equal(h.F, antes.F) and np.array_equal(h.UV, antes.UV)
            i, j = np.random.default_rng(1).integers(0, len(h.P), (2, 20000))
            assert np.allclose(np.linalg.norm(h.P[i] - h.P[j], axis=1), np.linalg.norm(antes.P[i] - antes.P[j], axis=1), atol=1e-9)
            assert np.allclose(np.linalg.norm(h.P[h.F] - h.P[np.roll(h.F, 1, 1)], axis=2),
                               np.linalg.norm(antes.P[h.F] - antes.P[np.roll(h.F, 1, 1)], axis=2), atol=1e-9)
            filas.append((ident, antes, h, [(0, 0), (0, 89)]))
        else:
            informe = {}
            vagoneta(h, informe)
            filas.append((ident, antes, h, [(0, 0), (90, 0), (-90, 0), (180, 0), (0, 89), (0, -35), (35, 25)]))
        salida = SALIDA / f"{ident}.glb"
        assert r.escribir_pieza(salida, ident, h.P, h.N, h.UV, h.F, h.base, h.normal, calidad=95) == len(h.F)
        leida = r.Hoja(salida)
        assert len(leida.F) == len(h.F)
        if ident in GIROS:
            assert np.array_equal(leida.UV.astype(np.float32), antes.UV.astype(np.float32))
        d1 = np.ptp(h.P, 0)
        print(f"   {len(antes.F)} -> {len(h.F)} triángulos; {d0[0]:.3f} x {d0[1]:.3f} x {d0[2]:.3f} -> {d1[0]:.3f} x {d1[1]:.3f} x {d1[2]:.3f}")
        hechas[ident] = (len(h.F), salida)
    antes_despues(filas, SALIDA / "antes_despues.png")
    if "--lote" in sys.argv:
        estado = json.loads((LOTE / "lote.json").read_text(encoding="utf-8"))
        for ident, (tris, salida) in hechas.items():
            e = estado[ident]
            for nivel in e["niveles"].values():
                shutil.copy2(salida, LOTE / nivel["archivo"])
                nivel["tris"] = tris
                nivel["kb"] = (LOTE / nivel["archivo"]).stat().st_size // 1024
            e["nota"] = NOTA
        (LOTE / "lote.json").write_text(json.dumps(estado, indent=1, ensure_ascii=False), encoding="utf-8")
        print("Copiadas al lote.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
