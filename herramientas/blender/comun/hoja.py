# -*- coding: utf-8 -*-
"""Hoja comparada de un modelo contra la lámina.

  hoja.py <tema> <archivo .blend o .glb> [--vistas a,b] [--salida nombre] [--muestras N] [--cycles] [--libre]

  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\comun\\hoja.py -Argumentos "<tema> <archivo> --salida r1"

Salidas en output/<tema>/hojas/:
  <nombre>.png           una fila por vista [lámina | modelo | contorno de la lámina en rojo sobre el modelo] y al
                         final la cámara del juego, grande y a tamaño real de pantalla
  <nombre>_<vista>.png   cada fila suelta, más grande
  <nombre>_juego.png     las filas del juego sueltas
  <nombre>_libre.png     con --libre: cuatro ángulos sin lámina (35, 90, 145 y 215 grados, elevación 15)
En consola y en cada fila suelta, el color de cada zona [x0,y0,x1,y1] de «colores» que caiga dentro de la vista:
mediana en la lámina y en el modelo y cuánto más claro u oscuro sale (luma sRGB).
Imprime por vista la diferencia de caja, el IoU de silueta y la diferencia media de color. Los números dicen hacia
dónde mover, no aprueban nada: mira las imágenes.
"""
import os
import sys
import time

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import taller as T  # noqa: E402

USO = "Uso: hoja.py <tema> <.blend|.glb> [--vistas a,b] [--salida nombre] [--muestras N] [--cycles] [--libre]"


def cargar_modelo(ruta):
    """Abre un .blend o importa un .glb/.gltf en una escena limpia, sin luces ni cámaras propias y en reposo."""
    ext = os.path.splitext(ruta)[1].lower()
    if not os.path.isfile(ruta):
        raise T.ErrorFicha("No existe el archivo %s" % ruta)
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=ruta)
        T._BVH.clear()
    elif ext in (".glb", ".gltf"):
        T.nueva()
        bpy.ops.import_scene.gltf(filepath=ruta)
    else:
        raise T.ErrorFicha("Solo .blend, .glb o .gltf, y es %s" % ruta)
    for o in bpy.context.scene.objects:
        if o.type in ("LIGHT", "CAMERA") and not o.name.startswith("_"):
            o.hide_render = True
    # los huesos de glTF traen mallas de adorno (formas de hueso) que no son el modelo
    formas = {pb.custom_shape for a in bpy.context.scene.objects if a.type == "ARMATURE" for pb in a.pose.bones
              if pb.custom_shape}
    for o in formas:
        o.hide_render = True
    T.limpiar_animacion()
    comprobar_mallas()


def comprobar_mallas():
    """Antes de renderizar: un vértice con NaN o infinito cierra Blender de golpe (EXCEPTION_ACCESS_VIOLATION)."""
    dg = bpy.context.evaluated_depsgraph_get()
    mal = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or o.hide_render:
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        malos = int((~np.isfinite(T._coords(me)).all(axis=1)).sum())
        if not np.isfinite(np.array(ev.matrix_world)).all():
            malos = len(me.vertices)
        if malos:
            mal.append("«%s»: %d de %d vértices" % (o.name, malos, len(me.vertices)))
        ev.to_mesh_clear()
    if mal:
        raise T.ErrorMalla("no se renderiza, hay piezas con NaN o infinito: " + "; ".join(mal))


def zonas(r):
    """Color por zonas de «colores» dentro de una vista. Devuelve las líneas de texto."""
    v = T.vista(r["vista"])
    if v["_lamina"] != T.FICHA["_lamina"]:
        return []
    x0, y0, x1, y1 = [int(c) for c in v["caja"]]
    k = r["escala"]
    out = []
    for nombre, z in T.FICHA.get("colores", {}).items():
        if isinstance(z, str) or not (z[0] >= x0 and z[1] >= y0 and z[2] <= x1 and z[3] <= y1):
            continue
        corte = (slice(int((z[1] - y0) * k), int(np.ceil((z[3] - y0) * k))),
                 slice(int((z[0] - x0) * k), int(np.ceil((z[2] - x0) * k))))
        m = r["comun"][corte]
        if not m.size or m.mean() < 0.25:
            out.append("zona %s: el modelo apenas la cubre, sin comparar" % nombre)
            continue
        a, b = [np.median(r[c][corte][m], axis=0) for c in ("ref", "modelo")]
        luz = [float(np.dot(c, (0.2126, 0.7152, 0.0722))) for c in (a, b)]
        razon = max(luz[1], 1 / 255) / max(luz[0], 1 / 255)
        if abs(razon - 1) < 0.05:
            dice = "igual de claro"
        else:
            dice = "modelo %s× más %s" % (("%.2f" % max(razon, 1 / razon)).replace(".", ","),
                                          "claro" if razon > 1 else "oscuro")
        out.append("zona %s: lámina %s, modelo %s | %s" % (nombre, T.rgb_hex(a), T.rgb_hex(b), dice))
    return out


def _en_fila(ims, titulo):
    piezas = []
    for i in ims:
        piezas += [i, np.full((i.shape[0], 8, 3), 0.25, np.float32)]
    a = np.concatenate(piezas[:-1], axis=1)
    an = max(a.shape[1], 620)
    b = np.ones((a.shape[0], an, 3), np.float32)
    b[:, :a.shape[1]] = a
    return np.concatenate([T._rotulo([titulo], an), b], axis=0).astype(np.float32)


def fila_libre(motor, muestras, azimuts=(35, 90, 145, 215), elevacion=15, w=390, h=500):
    """Fila de ángulos sin lámina, para ver lo que el dibujo no enseña."""
    T.aplicar_pose(None)
    lo, hi = T.caja_escena()
    d = hi - lo
    llano = float(np.hypot(d[0], d[1]))
    alto = float(d[2]) * np.cos(np.radians(elevacion)) + llano * np.sin(np.radians(elevacion))
    ancho = 1.08 * max(llano, alto * w / h)
    ims = [T.render_libre(None, az, elevacion, ancho, w, h, motor=motor, muestras=muestras) for az in azimuts]
    return _en_fila(ims, "LIBRE, SIN LAMINA | azimut %s | elevacion %s" % (", ".join(str(a) for a in azimuts), elevacion))


def filas_juego(motor, muestras):
    """[fila grande, fila a tamaño real] con los azimuts de la ficha."""
    j = dict(T.JUEGO, **T.FICHA.get("juego", {}))
    T.aplicar_pose(None)
    reales = [T.render_juego(az, 1.0, motor=motor, muestras=muestras) for az in j["azimut"]]
    factor = float(np.clip(520.0 / reales[0].shape[0], 1.0, 8.0))
    grandes = [T.render_juego(az, factor, motor=motor, muestras=muestras) for az in j["azimut"]]

    az = ", ".join(str(a) for a in j["azimut"])
    return [_en_fila(grandes, "JUEGO AMPLIADO | azimut %s | elevacion %s" % (az, j["elevacion"])),
            _en_fila(reales, "TAMAÑO REAL | pantalla de %d px de alto" % j["pantalla_alto"])]


def hacer(tema, archivo, vistas=None, salida="hoja", muestras=None, motor=None, libre=False):
    """Genera la hoja. Devuelve {vista: medidas} (lo de taller.medir sin las imágenes, más «zonas»)."""
    t0 = time.time()
    T.abrir(tema)
    nombres = vistas or list(T.FICHA["vistas"])
    for n in nombres:
        T.vista(n)
    cargar_modelo(os.path.abspath(archivo))
    carpeta = os.path.join(T.SALIDA, "hojas")
    medidas, hechas = {}, []
    for n in nombres:
        r = T.medir(n, motor=motor, muestras=muestras)
        lineas = zonas(r)
        T.guardar(os.path.join(carpeta, "%s_%s.png" % (salida, n)), T.fila_de(r, extra=lineas))
        print("VISTA " + T.resumen(r), flush=True)
        for t in lineas:
            print("  %s (vista %s)" % (t.replace(" | ", ": "), n), flush=True)
        medidas[n] = {k: v for k, v in r.items() if k not in ("ref", "modelo", "contorno", "rgba", "comun")}
        medidas[n]["zonas"] = lineas
        hechas.append(r)
    extras = []
    if libre:
        f = fila_libre(motor, muestras)
        T.guardar(os.path.join(carpeta, salida + "_libre.png"), f)
        extras.append(f)
    juego = filas_juego(motor, muestras)
    T.guardar(os.path.join(carpeta, salida + "_juego.png"), T.apilar(juego))
    extras += juego
    # las vistas altas y estrechas crecen hasta llenar el ancho de la hoja
    col = (max([1500] + [f.shape[1] for f in extras]) - 16) // 3
    filas = []
    for r in hechas:
        h, w = r["ref"].shape[:2]
        filas.append(T.fila_de(r, alto=1300, ancho=col, ampliar=2.0) if h > 1.2 * w else T.fila_de(r, alto=800, ancho=640))
    ruta = os.path.join(carpeta, salida + ".png")
    T.guardar(ruta, T.apilar(filas + extras))
    print("HOJA -> %s (%.1f s)" % (ruta, time.time() - t0), flush=True)
    return medidas


def main(argv):
    pos, op, motor, libre = [], {}, None, False
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--cycles", "--usar-cycles"):   # lanzar.ps1 lo renombra (choca con Cycles)
            motor = "CYCLES"
        elif a == "--libre":
            libre = True
        elif a in ("--vistas", "--salida", "--muestras"):
            if i + 1 >= len(argv):
                print("ERROR: falta el valor de %s\n%s" % (a, USO))
                return 2
            op[a[2:]] = argv[i + 1]
            i += 1
        elif a.startswith("--"):
            print("ERROR: opción desconocida %s\n%s" % (a, USO))
            return 2
        else:
            pos.append(a)
        i += 1
    if len(pos) != 2:
        print("ERROR: se esperaban tema y archivo, y hay %r\n%s" % (pos, USO))
        return 2
    try:
        hacer(pos[0], pos[1], [v for v in op.get("vistas", "").split(",") if v] or None, op.get("salida", "hoja"),
              int(op["muestras"]) if "muestras" in op else None, motor, libre)
    except T.ErrorFicha as x:
        print("ERROR:", x)
        return 1
    return 0


if __name__ == "__main__":
    argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    codigo = main(argumentos)
    if codigo:
        sys.exit(codigo)
