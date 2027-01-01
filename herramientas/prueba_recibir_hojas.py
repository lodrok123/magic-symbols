#!/usr/bin/env python3
"""Prueba de arte/meshy/recibir_assets.py con hojas sintéticas, todo en una carpeta temporal (no escribe en el repo).

    python herramientas/prueba_recibir_hojas.py

Comprueba `ver --nombres`, `lote --entero` (triángulos, posiciones, color, textura reempaquetada) y que sin las opciones
nuevas sale lo mismo que con la versión confirmada en git.
"""
from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
RAIZ = Path(__file__).resolve().parent.parent
MESHY = RAIZ / "arte" / "meshy"
sys.path.insert(0, str(MESHY))
import recibir_assets as ra  # noqa: E402

LADO = 1024
FALLOS = []


def comprobar(nombre, cond, detalle=""):
    print(f"  {'bien ' if cond else 'FALLA'} {nombre}{'  (' + str(detalle) + ')' if detalle else ''}")
    if not cond:
        FALLOS.append(nombre)


# ================================================================================================ hojas sintéticas
def bola(centro, radio, celdas, rng):
    """Esfera partida en 6x6 parches, cada uno una isla de UV (vértices duplicados en las costuras) en su celda del atlas."""
    P, UV, F, base = [], [], [], 0
    for pi in range(6):
        for pj in range(6):
            a = (pi + np.linspace(0, 1, 5)) / 6 * (np.pi - 0.1) + 0.05
            b = (pj + np.linspace(0, 1, 5)) / 6 * 2 * np.pi
            aa, bb = np.meshgrid(a, b, indexing="ij")
            P.append(np.c_[(np.sin(aa) * np.cos(bb)).ravel(), np.cos(aa).ravel(), (np.sin(aa) * np.sin(bb)).ravel()] * radio + centro)
            x0, y0 = celdas.pop()
            tam = rng.uniform(20, 40, 2)
            u, v = np.meshgrid(np.linspace(0, tam[0], 5), np.linspace(0, tam[1], 5), indexing="ij")
            UV.append(np.c_[x0 + u.ravel(), y0 + v.ravel()] / LADO)
            for i in range(4):
                for j in range(4):
                    q = base + i * 5 + j
                    F += [[q, q + 5, q + 1], [q + 1, q + 5, q + 6]]
            base += 25
    return np.vstack(P), np.vstack(UV), np.array(F)


def hoja_sintetica(de_pie=False, miga=False, semilla=3):
    """Cuatro objetos en dos filas: a b arriba, c d abajo. Van en el archivo en otro orden."""
    rng = np.random.default_rng(semilla)
    celdas = [(64 * i + (0 if i == 0 else 9), 64 * j + 7) for i in range(16) for j in range(16)]
    rng.shuffle(celdas)
    sitios = {"c": (-2.0, -1.8, 0.7), "b": (2.0, 2.1, 0.55), "d": (2.1, -2.0, 0.9), "a": (-2.1, 1.9, 0.8)}   # x, fila, radio
    objetos = {}
    for n, (x, fila, r) in sitios.items():
        centro = (x, fila, 0.0) if de_pie else (x, r, -fila)       # tumbada: la fila de arriba es la del fondo (Z menor)
        objetos[n] = bola(np.array(centro), r, celdas, rng)
    if miga:
        centro = np.array((3.1, 2.1, 0.0) if de_pie else (3.1, 0.1, -2.1))
        P = centro + np.array([[0, 0, 0], [0.1, 0, 0], [0, 0.1, 0], [0, 0, 0.1]])
        x0, y0 = celdas.pop()
        objetos["miga"] = (P, np.c_[[x0, x0 + 10, x0, x0 + 10], [y0, y0, y0 + 10, y0 + 10]] / LADO,
                           np.array([[0, 2, 1], [0, 1, 3], [0, 3, 2], [1, 2, 3]]))
    P, UV, F, base = [], [], [], 0
    for p, u, f in objetos.values():
        P.append(p)
        UV.append(u)
        F.append(f + base)
        base += len(p)
    return np.vstack(P), np.vstack(UV), np.vstack(F), objetos


def ruido_suave(semilla, lado=LADO):
    a = np.random.default_rng(semilla).integers(30, 225, (lado // 16, lado // 16, 3), dtype=np.uint8)
    return Image.fromarray(a).resize((lado, lado), Image.BICUBIC)


def escribir_hoja(ruta, P, UV, F, base, normal=None, webp=False, roto=False):
    """GLB con las texturas en PNG (o en webp por la extensión, o ilegibles)."""
    cr = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    N = np.zeros_like(P)
    for k in range(3):
        np.add.at(N, F[:, k], cr)
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-30)[:, None]
    ra.escribir_pieza(ruta, "hoja", P, N, UV, F, None, None, centrar=False)
    j, b = ra.leer_glb(ruta)
    j["images"], j["textures"] = [], []
    for clave, im in (("base", base), ("normal", normal)):
        if im is None:
            continue
        datos = io.BytesIO()
        im.save(datos, "WEBP" if webp else "PNG", **({"lossless": True} if webp else {}))
        datos = b"esto no es una imagen" if roto else datos.getvalue()
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": len(datos)})
        b += datos + b"\0" * (-len(datos) % 4)
        j["images"].append({"bufferView": len(j["bufferViews"]) - 1, "mimeType": "image/webp" if webp else "image/png"})
        n = len(j["images"]) - 1
        j["textures"].append({"extensions": {"EXT_texture_webp": {"source": n}}} if webp else {"source": n})
        if clave == "base":
            j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": n}
        else:
            j["materials"][0]["normalTexture"] = {"index": n}
    j["buffers"] = [{"byteLength": len(b)}]
    js = json.dumps(j).encode()
    js += b" " * (-len(js) % 4)
    ruta.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(b)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                     + struct.pack("<II", len(b), 0x004E4942) + b)


# ================================================================================================ utilidades
def muestrear(im, uv):
    """Color bilineal en cada UV (centros de píxel, borde repetido)."""
    a = np.asarray(im).astype(np.float64)
    x, y = uv[:, 0] * a.shape[1] - 0.5, uv[:, 1] * a.shape[0] - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    X0, X1 = np.clip(x0, 0, a.shape[1] - 1), np.clip(x0 + 1, 0, a.shape[1] - 1)
    Y0, Y1 = np.clip(y0, 0, a.shape[0] - 1), np.clip(y0 + 1, 0, a.shape[0] - 1)
    return (a[Y0, X0] * (1 - fx) + a[Y0, X1] * fx) * (1 - fy) + (a[Y1, X0] * (1 - fx) + a[Y1, X1] * fx) * fy


def puntos_uv(UV, F):
    """Centros de cara, vértices y miles de puntos al azar dentro de los triángulos."""
    rng = np.random.default_rng(7)
    s = rng.integers(0, len(F), 5000)
    w = rng.dirichlet((1, 1, 1), 5000)
    return np.vstack([UV[F].mean(1), UV, (UV[F[s]] * w[:, :, None]).sum(1)])


def orden(modulo, *args):
    """Lanza una orden como desde la consola; devuelve (código, texto)."""
    antes, sys.argv = sys.argv, ["recibir_assets.py", *map(str, args)]
    salida = io.StringIO()
    try:
        with contextlib.redirect_stdout(salida):
            codigo = modulo.main()
    finally:
        sys.argv = antes
    return codigo, salida.getvalue()


def leer_json(ruta):
    return json.loads(Path(ruta).read_text(encoding="utf-8"))


def objeto_de(h, trozos, grupo, objetos, de_pie):
    """Qué objetos sintéticos hay en esos trozos (por la posición)."""
    pts = h.P[h.F[ra.unir(trozos, grupo)].reshape(-1)]
    return "".join(sorted(n for n, (p, _, _) in objetos.items()
                          if np.all(p.mean(0) >= pts.min(0) - 1e-3) and np.all(p.mean(0) <= pts.max(0) + 1e-3)))


# ================================================================================================ pruebas
def prueba_empaquetado():
    print("empaquetar_textura (en memoria, ruido puro)")
    _, UV, F, _ = hoja_sintetica()
    rng = np.random.default_rng(11)
    ruido = lambda n: Image.fromarray(rng.integers(0, 256, (n, n, 3), dtype=np.uint8))
    base, normal = ruido(LADO), ruido(LADO)
    # solo el primer objeto, con sus vértices compactados
    usados, f1 = np.unique(F[:36 * 32], return_inverse=True)
    f1, uv1 = f1.reshape(-1, 3), UV[usados]
    pts = puntos_uv(uv1, f1)
    for nombre, nor in (("normal del mismo tamaño", normal), ("normal de base/4", ruido(LADO // 4))):
        b2, n2, uv2 = ra.empaquetar_textura(base, nor, uv1, f1)
        pts2 = puntos_uv(uv2, f1)
        comprobar(f"{nombre}: color de la base idéntico en {len(pts)} puntos", np.abs(muestrear(base, pts) - muestrear(b2, pts2)).max() < 1e-6)
        comprobar(f"{nombre}: normal idéntica", np.abs(muestrear(nor, pts) - muestrear(n2, pts2)).max() < 1e-6)
        comprobar(f"{nombre}: textura más pequeña", b2.width * b2.height < 0.85 * LADO * LADO, f"{b2.size} de {base.size}")
        comprobar(f"{nombre}: lados múltiplos de 4", all(v % 4 == 0 for v in b2.size + n2.size), f"{b2.size} {n2.size}")
        comprobar(f"{nombre}: proporción base/normal", b2.width * nor.width == n2.width * LADO and b2.height * nor.height == n2.height * LADO)
    raro = ruido(300)
    b2, n2, uv2 = ra.empaquetar_textura(base, raro, uv1, f1)
    comprobar("normal de tamaño no entero: redimensionada a la base",
              n2.size == b2.size and np.abs(muestrear(raro.resize(base.size, Image.LANCZOS), pts) - muestrear(n2, puntos_uv(uv2, f1))).max() < 1e-6)
    fuera = uv1 * 1.5
    r = ra.empaquetar_textura(base, normal, fuera, f1)
    comprobar("UV fuera de [0,1]: no se toca nada", r[0] is base and r[1] is normal and r[2] is fuera)
    llena = np.array([[0, 0], [1, 0], [0, 1], [1, 1.0]])
    r = ra.empaquetar_textura(base, None, llena, np.array([[0, 1, 2], [1, 3, 2]]))
    comprobar("sin ahorro: devuelve el atlas entero", r[0] is base and r[2] is llena)


def prueba_sin_normales():
    print("pieza_entera sin normales en el archivo")
    P, UV, F, _ = hoja_sintetica()
    h = type("H", (), {"P": P, "N": np.zeros_like(P), "UV": UV, "F": F})()
    p, n, _, f = ra.pieza_entera(h, np.arange(1152))           # la primera esfera
    radial = p - (p.min(0) + p.max(0)) / 2
    radial /= np.linalg.norm(radial, axis=1)[:, None]
    comprobar("normales calculadas: unitarias y hacia fuera (o todas hacia dentro)",
              np.allclose(np.linalg.norm(n, axis=1), 1) and np.abs((n * radial).sum(1)).min() > 0.8, np.abs((n * radial).sum(1)).min())


def prueba_ver_y_lote(tmp):
    for de_pie in (False, True):
        caso = "de pie (filas en Y)" if de_pie else "tumbada (filas en Z)"
        print("ver --nombres y lote --entero, hoja", caso)
        P, UV, F, objetos = hoja_sintetica(de_pie)
        glb = tmp / f"hoja_{int(de_pie)}.glb"
        base = ruido_suave(1)
        escribir_hoja(glb, P, UV, F, base, ruido_suave(2, LADO // 4))
        cod, texto = orden(ra, "ver", glb, "--nombres", "uno,dos,tres,cuatro")
        datos = leer_json(ra.ruta_json(glb))
        h = ra.Hoja(glb)
        trozos = ra.trozos_de(h)
        comprobar("ver: código 0 y avisa de que es una propuesta", cod == 0 and "PROPUESTA" in texto, cod)
        visto = [(d["id"], objeto_de(h, trozos, d["trozos"], objetos, de_pie)) for d in datos.values()]
        comprobar("nombres en orden de lectura", visto == [("uno", "a"), ("dos", "b"), ("tres", "c"), ("cuatro", "d")], visto)
        antes = ra.ruta_json(glb).read_bytes()
        orden(ra, "ver", glb, "--nombres", "x,y,z,w")
        comprobar("el .piezas.json no se sobrescribe", ra.ruta_json(glb).read_bytes() == antes)

        if de_pie:                     # en la hoja de pie solo cambia el orden de los nombres
            continue
        cod, texto = orden(ra, "lote", glb, "--entero")
        lote = ra.CARPETA_LOTES / ra.nombre_lote(glb)
        estado = leer_json(lote / "lote.json")
        comprobar("lote: código 0, 4 piezas con un solo nivel", cod == 0 and len(estado) == 4 and all(len(e["niveles"]) == 1 for e in estado.values()))
        for d, letra in zip(datos.values(), "abcd"):
            ident = d["id"]
            p = ra.Hoja(lote / f"{ident}.glb")
            f0 = h.F[ra.unir(trozos, d["trozos"])]
            o = h.P[f0.reshape(-1)]
            centro = np.array([(o[:, 0].min() + o[:, 0].max()) / 2, o[:, 1].min(), (o[:, 2].min() + o[:, 2].max()) / 2])
            igual = len(p.F) == len(f0) == len(objetos[letra][2]) == estado[ident]["objetivo"]
            comprobar(f"{ident}: mismos triángulos", igual, len(p.F))
            comprobar(f"{ident}: mismas posiciones, centrado en la base", igual and np.abs(p.P[p.F.reshape(-1)] - (o - centro)).max() < 1e-5)
            col0 = muestrear(h.base, puntos_uv(h.UV[f0].reshape(-1, 2), np.arange(f0.size).reshape(-1, 3)))
            col1 = muestrear(p.base, puntos_uv(p.UV[p.F].reshape(-1, 2), np.arange(f0.size).reshape(-1, 3)))
            err = np.abs(col0 - col1)
            comprobar(f"{ident}: mismo color tras el JPEG", err.mean() < 2 and np.percentile(err, 99.9) < 12,
                      f"media {err.mean():.2f}, p99,9 {np.percentile(err, 99.9):.1f}")
            comprobar(f"{ident}: textura reempaquetada", p.base.width * p.base.height < 0.85 * LADO * LADO
                      and p.base.width % 4 == 0 and p.base.height % 4 == 0 and p.normal is not None, p.base.size)
        comprobar("escalera.png escrita", (lote / "escalera.png").exists())
        comprobar("hoja: rehace la escalera", orden(ra, "hoja", lote.name)[0] == 0)
        orden(ra, "marcar", lote.name, "aprobado", "uno")
        cod, _ = orden(ra, "instalar", lote.name)
        comprobar("marcar + instalar", cod == 0 and (ra.PIEZAS / "uno.glb").read_bytes() == (lote / "uno.glb").read_bytes()
                  and not (ra.PIEZAS / "dos.glb").exists())


def prueba_trozos_y_nombres(tmp):
    print("más y menos trozos que nombres")
    for de_pie in (False, True):
        P, UV, F, objetos = hoja_sintetica(de_pie, miga=True)
        glb = tmp / f"miga_{int(de_pie)}.glb"
        escribir_hoja(glb, P, UV, F, ruido_suave(1))
        cod, _ = orden(ra, "ver", glb, "--nombres", "uno,dos,tres,cuatro")
        h = ra.Hoja(glb)
        trozos = ra.trozos_de(h)
        visto = [(d["id"], objeto_de(h, trozos, d["trozos"], objetos, de_pie), len(d["trozos"])) for d in leer_json(ra.ruta_json(glb)).values()]
        comprobar(f"5 trozos, 4 nombres: la miga se une a b ({'Y' if de_pie else 'Z'})",
                  cod == 0 and len(trozos) == 5 and visto == [("uno", "a", 1), ("dos", "bmiga", 2), ("tres", "c", 1), ("cuatro", "d", 1)], visto)
    ra.ruta_json(glb).unlink()
    cod, texto = orden(ra, "ver", glb, "--nombres", "a,b,c,d,e,f,g")
    ids = [d["id"] for d in leer_json(ra.ruta_json(glb)).values()]
    comprobar("5 trozos, 7 nombres: aviso, ids vacíos y código 2", cod == 2 and "AVISO" in texto and ids == [""] * 5, (cod, ids))
    comprobar("lote --entero sin ids: código 1", orden(ra, "lote", glb, "--entero")[0] == 1)

    print("rejilla girada, como la deja Meshy")
    # centros (x, z) medidos en una hoja real de 3x3, en orden de lectura
    sitios = [(-.35, -.72), (.17, -.60), (.69, -.49), (-.59, -.10), (-.11, .05), (.31, .27), (-.75, .40), (-.32, .55), (.09, .75)]
    for de_pie in (False, True):
        mezcla = [4, 8, 0, 6, 2, 7, 1, 5, 3]
        trozos_g = []
        for i in mezcla:
            x, z = sitios[i]
            c = np.array((x, -z, 0.0) if de_pie else (x, 0.2, z))
            trozos_g.append({"caras": np.arange(100), "lo": c - 0.2, "hi": c + 0.2})
        visto = [mezcla[g[0]] for g in ra.piezas_en_orden(trozos_g, 9)]
        comprobar(f"3x3 girada unos 17° ({'Y' if de_pie else 'Z'}): orden de lectura", visto == list(range(9)), visto)

    print("orden por consola con MESHY_LOTES")
    ra.ruta_json(glb).unlink()
    entorno = dict(os.environ, MESHY_LOTES=str(tmp / "lotes_env"), PYTHONIOENCODING="utf-8", PYTHONDONTWRITEBYTECODE="1")
    r = subprocess.run([sys.executable, str(MESHY / "recibir_assets.py"), "ver", str(glb), "--nombres", "a,b,c,d"], capture_output=True, env=entorno)
    comprobar("ver --nombres: código 0", r.returncode == 0, r.stderr.decode("utf-8", "replace")[-300:])
    r = subprocess.run([sys.executable, str(MESHY / "recibir_assets.py"), "lote", str(glb), "--entero", "--solo", "a"], capture_output=True, env=entorno)
    comprobar("los lotes van a la carpeta de MESHY_LOTES", r.returncode == 0 and (tmp / "lotes_env" / ra.nombre_lote(glb) / "a.glb").exists())


def prueba_texturas(tmp):
    print("textura webp e ilegible")
    P, UV, F, _ = hoja_sintetica()
    base = ruido_suave(1)
    escribir_hoja(tmp / "webp.glb", P, UV, F, base, webp=True)
    h = ra.Hoja(tmp / "webp.glb")
    comprobar("EXT_texture_webp se lee", h.base is not None and np.array_equal(np.asarray(h.base), np.asarray(base)) and not h.aviso, h.aviso)
    escribir_hoja(tmp / "roto.glb", P, UV, F, base, roto=True)
    cod, texto = orden(ra, "ver", tmp / "roto.glb")
    comprobar("textura ilegible: aviso visible", cod == 0 and "SIN TEXTURA BASE LEGIBLE" in texto)


def prueba_modo_antiguo(tmp):
    print("sin --entero ni --nombres: igual que la versión de git")
    viejo_py = tmp / "viejo" / "recibir_viejo.py"
    viejo_py.parent.mkdir()
    viejo_py.write_bytes(subprocess.run(["git", "-C", str(RAIZ), "show", "HEAD:arte/meshy/recibir_assets.py"], capture_output=True, check=True).stdout)
    spec = importlib.util.spec_from_file_location("recibir_viejo", viejo_py)
    viejo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(viejo)
    viejo.dibujar_pieza.__defaults__ = ra.dibujar_pieza.__defaults__
    P, UV, F, _ = hoja_sintetica()
    res = []
    for nombre, mod in (("antes", viejo), ("ahora", ra)):
        carpeta = tmp / nombre
        carpeta.mkdir()
        glb = carpeta / "hoja.glb"
        escribir_hoja(glb, P, UV, F, ruido_suave(1), ruido_suave(2))
        guardado = mod.CARPETA_LOTES
        mod.CARPETA_LOTES = carpeta / "lotes"
        orden(mod, "ver", glb)
        piezas = leer_json(mod.ruta_json(glb))
        for k, d in list(piezas.items())[:2]:
            d["id"], d["tris"] = "pieza_" + k, 400
        mod.ruta_json(glb).write_text(json.dumps(piezas), encoding="utf-8")
        orden(mod, "lote", glb, "--escalera", "300,600")
        mod.CARPETA_LOTES = guardado
        lote = carpeta / "lotes" / mod.nombre_lote(glb)
        archivos = {f.name: f.read_bytes() for f in [*lote.glob("*.glb"), lote / "escalera.png", carpeta / "hoja_ver.png"]}
        estado = leer_json(lote / "lote.json")
        for e in estado.values():
            e.pop("seg")
        res.append((archivos, estado, piezas))
    (a0, e0, p0), (a1, e1, p1) = res
    distintos = [k for k in set(a0) | set(a1) if a0.get(k) != a1.get(k)]
    comprobar(f"mismos {len(a0)} archivos byte a byte, mismo lote.json y mismo piezas.json", not distintos and e0 == e1 and p0 == p1, distintos)


def main():
    t = time.time()
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d)
        ra.CARPETA_LOTES, ra.PIEZAS, ra.AQUI = tmp / "lotes", tmp / "piezas", tmp      # nada se escribe en el repo
        ra.dibujar_pieza.__defaults__ = (220, 35.0, 25.0, 30000)      # hojas de contacto con menos puntos: aquí no se miran
        prueba_empaquetado()
        prueba_sin_normales()
        prueba_ver_y_lote(tmp)
        prueba_trozos_y_nombres(tmp)
        prueba_texturas(tmp)
        prueba_modo_antiguo(tmp)
    print(f"{'TODO BIEN' if not FALLOS else f'{len(FALLOS)} FALLOS'} en {time.time() - t:.1f} s")
    return 1 if FALLOS else 0


if __name__ == "__main__":
    sys.exit(main())
