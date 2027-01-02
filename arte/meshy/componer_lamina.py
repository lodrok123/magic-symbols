#!/usr/bin/env python3
"""Compone LÁMINAS DE PIEZAS SUELTAS para Meshy a partir de recortes de una pieza cada uno.

    python3 arte/meshy/componer_lamina.py <laminas.json> [nombre de lámina ...]

1/1/2027. Pablo: «te he preparado conceptos para vestuario de cada profesión. Yo los agruparía en láminas de 6 para ahorrar créditos
(agrupemos lo máximo posible)». Una generación de Meshy cuesta lo mismo con una pieza que con trece: lo que se paga es la lámina.

El json (ver arte/meshy/entrada/mouras/laminas.json):
    {"origen": "piezas", "salida": "laminas", "columnas": 4, "celda": 360, "aumento": 2, "fondo": [254, 244, 236], "tolerancia": 12,
     "laminas": {"1_vestidos": ["cantera/vestido", ...], ...}}
Las rutas son relativas a la carpeta del json; cada pieza es `<origen>/<id>.png`.

Qué hace con cada recorte: busca su fondo (el color de sus esquinas), lo separa de la pieza rellenando DESDE LOS BORDES (una blusa
clara no se confunde con el fondo porque su contorno la cierra), y pega la pieza centrada en su celda sobre un fondo liso. Las piezas
van en orden de lectura, que es el orden de `--ids` que pide después `separar_lamina.py`.

Escribe, por lámina:  <salida>/<nombre>.png          la que se manda a Meshy (fondo liso del color del concepto)
                      <salida>/<nombre>_blanco.png   la misma sobre blanco puro, para `separar_lamina.py --lamina`
                      <salida>/<nombre>.ids.txt      los ids en orden, separados por comas (sin la barra: cantera_vestido), contados
                                                     como los cuenta `separar_lamina.py`: un par suelto son dos (cantera_botas_a, _b)
Necesita numpy, scipy y Pillow.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from separar_lamina import cajas_en_orden  # noqa: E402


def recortar(ruta: Path, tolerancia: int):
    """La pieza de un recorte y su máscara (1 = pieza), ceñidas a la pieza."""
    im = np.asarray(Image.open(ruta).convert("RGB")).astype(np.int16)
    esquinas = np.concatenate([im[:6, :6].reshape(-1, 3), im[:6, -6:].reshape(-1, 3), im[-6:, :6].reshape(-1, 3), im[-6:, -6:].reshape(-1, 3)])
    fondo = np.median(esquinas, axis=0)
    parecido = np.abs(im - fondo).max(axis=2) <= tolerancia
    # Fondo = lo parecido al fondo que toca el borde del recorte.
    zonas, _ = ndimage.label(parecido)
    del_borde = np.unique(np.concatenate([zonas[0], zonas[-1], zonas[:, 0], zonas[:, -1]]))
    es_fondo = np.isin(zonas, del_borde[del_borde > 0])
    pieza = ~es_fondo
    # Motas sueltas (ruido del recorte, un trozo de la pieza vecina): fuera lo que no llegue al 2 % de la mayor.
    islas, n = ndimage.label(pieza)
    if n > 1:
        tam = ndimage.sum(pieza, islas, range(1, n + 1))
        pieza = np.isin(islas, 1 + np.where(tam >= 0.02 * tam.max())[0])
    ys, xs = np.where(pieza)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return im[y0:y1, x0:x1].astype(np.uint8), pieza[y0:y1, x0:x1]


def componer(carpeta: Path, conf: dict, nombre: str, piezas: list) -> None:
    columnas, celda, aumento = int(conf.get("columnas", 4)), int(conf.get("celda", 360)), int(conf.get("aumento", 2))
    filas = (len(piezas) + columnas - 1) // columnas
    lado = celda * aumento
    salida = carpeta / conf.get("salida", "laminas")
    salida.mkdir(parents=True, exist_ok=True)
    for sufijo, color in (("", tuple(conf.get("fondo", [255, 255, 255]))), ("_blanco", (255, 255, 255))):
        hoja = Image.new("RGB", (columnas * lado, filas * lado), color)
        for n, pieza in enumerate(piezas):
            rgb, mascara = recortar(carpeta / conf.get("origen", "piezas") / (pieza + ".png"), int(conf.get("tolerancia", 12)))
            if max(rgb.shape[:2]) > celda - 16:
                sys.exit("%s no cabe en una celda de %d (mide %dx%d)" % (pieza, celda, rgb.shape[1], rgb.shape[0]))
            tam = (rgb.shape[1] * aumento, rgb.shape[0] * aumento)
            im = Image.fromarray(rgb).resize(tam, Image.LANCZOS)
            # El borde de la máscara, suavizado un píxel: sin halo del fondo viejo y sin dientes.
            m = Image.fromarray((mascara * 255).astype(np.uint8)).resize(tam, Image.LANCZOS)
            x = (n % columnas) * lado + (lado - tam[0]) // 2
            y = (n // columnas) * lado + (lado - tam[1]) // 2
            hoja.paste(im, (x, y), m)
        hoja.save(salida / (nombre + sufijo + ".png"), optimize=True)
    # Los ids, como los va a contar separar_lamina.py: una caja por mancha. Un par (botas, brazales) son dos: _a y _b.
    por_celda = {}
    orden = []
    for (x0, y0, x1, y1) in cajas_en_orden(salida / (nombre + "_blanco.png")):
        celda_n = int((y0 + y1) / 2 // lado) * columnas + int((x0 + x1) / 2 // lado)
        por_celda.setdefault(celda_n, []).append(len(orden))
        orden.append(celda_n)
    ids = [""] * len(orden)
    for celda_n, sitios in por_celda.items():
        base = piezas[celda_n].replace("/", "_")
        for k, sitio in enumerate(sitios):
            ids[sitio] = base if len(sitios) == 1 else "%s_%s" % (base, "abcdefgh"[k])
    sin_caja = [p for n, p in enumerate(piezas) if n not in por_celda]
    if sin_caja:
        sys.exit("sin caja en la lámina %s: %s" % (nombre, sin_caja))
    (salida / (nombre + ".ids.txt")).write_text(",".join(ids) + "\n", encoding="utf-8")
    partidas = sorted(piezas[c] for c, s_ in por_celda.items() if len(s_) > 1)
    print("LÁMINA %s: %d piezas en %d cajas, %dx%d px. En varias cajas: %s" % (nombre, len(piezas), len(ids), columnas * lado, filas * lado,
                                                                            ", ".join(partidas) or "ninguna"))


def main() -> None:
    ruta = Path(sys.argv[1])
    conf = json.loads(ruta.read_text(encoding="utf-8"))
    for nombre, piezas in conf["laminas"].items():
        if len(sys.argv) > 2 and nombre not in sys.argv[2:]:
            continue
        componer(ruta.parent, conf, nombre, piezas)


if __name__ == "__main__":
    main()
