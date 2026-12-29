# -*- coding: utf-8 -*-
"""Prueba del taller común, sin láminas reales.

  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\comun\\prueba_comun.py
  (-Argumentos "conservar" deja la carpeta temporal e imprime su ruta)

Fabrica una lámina renderizando un objeto conocido desde 2 vistas rectas y 1 de tres cuartos, escribe la ficha y
comprueba que el taller lo reconoce. La lámina se hace con cámaras puestas a mano (no con las del taller) y los
píxeles de la ficha se sacan con la proyección de Blender, para que la prueba no se corrija a sí misma.
"""
import contextlib
import io
import json
import os
import shutil
import sys
import tempfile
import time
import traceback

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _AQUI)

TMP = tempfile.mkdtemp(prefix="taller_prueba_")
os.environ["TALLER_CONCEPTOS"] = os.path.join(TMP, "conceptos")
os.environ["TALLER_SALIDA"] = os.path.join(TMP, "salida")
os.environ["TALLER_HERRAMIENTAS"] = os.path.join(TMP, "herramientas")
os.environ["TALLER_COMUN"] = _AQUI

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from mathutils import Vector  # noqa: E402
import taller as T  # noqa: E402
import ficha as F  # noqa: E402
import firmas  # noqa: E402
import hoja  # noqa: E402
import nuevo  # noqa: E402
import recortes  # noqa: E402

FONDO = "#fdf1e0"
FALLOS = []


def comprueba(nombre, bien, detalle=""):
    print("%s  %s%s" % ("OK   " if bien else "FALLO", nombre, ("  [%s]" % detalle) if detalle else ""), flush=True)
    if not bien:
        FALLOS.append(nombre)


def objeto(ancho=1.0, color_cuerpo="#8a3b32"):
    """Figura asimétrica: cuerpo, cabeza, nariz hacia -Y, brazo en +X y sombrero. `ancho` escala X e Y."""
    T.nueva()
    T.coleccion("figura")

    def cuerpo(p):
        return T.union_s(T.capsula(p, (0, 0, 0.14), (0, 0, 0.55), 0.14, 0.18),
                         T.capsula(p, (0.12, 0, 0.55), (0.40, -0.05, 0.32), 0.06, 0.05), 0.04)

    piezas = [("cuerpo", cuerpo, color_cuerpo),
              ("cabeza", lambda p: T.esfera(p, (0, 0, 0.82), 0.17), "#6f8f3a"),
              ("nariz", lambda p: T.capsula(p, (0, -0.12, 0.81), (0.03, -0.34, 0.76), 0.055, 0.025), "#d9774a"),
              ("gorro", lambda p: T.capsula(p, (-0.02, 0, 0.96), (-0.22, 0.08, 1.14), 0.11, 0.03), "#2f4a6a")]
    obs = []
    for n, f, c in piezas:
        o = T.malla_sdf(n, f, (-0.55, -0.45, 0.0), (0.55, 0.3, 1.22), voxel=0.008)
        T.pintar(o, c)
        T.poner(o, T.material("liso", None, vetas=0.0, ao=0.0))
        o.scale = (ancho, ancho, 1.0)
        obs.append(o)
    bpy.context.view_layer.update()
    return obs


def camara_a_mano(desde, objetivo, w, h, orto=None, lente=None):
    """Render y cámara puestos sin usar las funciones de cámara del taller."""
    T._preparar()
    d = Vector(desde) - Vector(objetivo)
    az = np.degrees(np.arctan2(d.x, -d.y))
    T._luces(float(az))
    sc = bpy.context.scene
    cam = bpy.data.objects.new("_cam_prueba", bpy.data.cameras.new("_cam_prueba"))
    sc.collection.objects.link(cam)
    cam.location = Vector(desde)
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.sensor_width = 36
    if orto:
        cam.data.type, cam.data.ortho_scale = "ORTHO", orto
    else:
        cam.data.lens = lente
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = w, h
    ruta = os.path.join(TMP, "_lam.png")
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    a = T.cargar(ruta).copy()
    bpy.context.view_layer.update()

    def px(p):
        q = world_to_camera_view(sc, cam, Vector(p))
        return q.x * w, (1 - q.y) * h

    return a, px, cam


def fabricar():
    """Lámina de 1500 x 800 con tres paneles de 500 px y su ficha."""
    obs = objeto()
    lamina = np.zeros((800, 1500, 3), np.float32)
    lamina[:] = T.hex_rgb(FONDO)

    def pegar(a, x0):
        al = a[:, :, 3:4]
        lamina[:, x0:x0 + 500] = a[:, :, :3] * al + lamina[:, x0:x0 + 500] * (1 - al)

    vistas = {}
    # frente (cámara en -Y) y lado (cámara en +X): orto, 1 unidad de alto visible = 800/1.4 px
    for i, (nombre, desde, az, caja) in enumerate((("frente", (0, -10, 0.6), 0, [60, 30, 470, 770]),
                                                   ("lado", (10, -0.05, 0.6), 90, [540, 40, 960, 760]))):
        objetivo = (0, -0.05 if nombre == "lado" else 0, 0.6)
        a, px, cam = camara_a_mano(desde, objetivo, 500, 800, orto=500 * 1.7 / 800)
        pegar(a, i * 500)
        ancla = (0.0, 0.0, 0.0)
        u, v = px(ancla)
        u2, v2 = px((0, 0, 1))
        vistas[nombre] = {"caja": caja, "tipo": "orto", "azimut": az, "elevacion": 0, "px_por_unidad": round(v - v2, 4),
                          "ancla_px": [round(u + i * 500, 3), round(v, 3)], "ancla_3d": list(ancla)}
        bpy.data.objects.remove(cam)
    # tres cuartos en perspectiva
    from math import radians, sin, cos
    az, el, dist = radians(38), radians(18), 4.0
    obj = (0.0, 0.0, 0.58)
    desde = (dist * sin(az) * cos(el), -dist * cos(az) * cos(el), obj[2] + dist * sin(el))
    a, px, cam = camara_a_mano(desde, obj, 500, 800, lente=36 * dist * (800 / 1.8) / 500)
    pegar(a, 1000)
    puntos = {}
    for n, p in (("pie", (0, 0, 0.0)), ("punta_gorro", (-0.22, 0.08, 1.17)), ("punta_nariz", (0.03, -0.36, 0.755)),
                 ("mano", (0.45, -0.055, 0.30)), ("coronilla", (0.0, 0.0, 0.99)), ("oreja_i", (0.17, 0.0, 0.82)),
                 ("pecho", (0.0, -0.17, 0.45)), ("espalda", (0.0, 0.17, 0.45))):
        u, v = px(p)
        puntos[n] = [round(u + 1000, 2), round(v, 2)] + list(p)
    vistas["tres"] = {"caja": [1040, 40, 1490, 760], "tipo": "puntos", "puntos": puntos, "manda": "la nariz"}
    bpy.data.objects.remove(cam)

    carpeta = os.path.join(os.environ["TALLER_CONCEPTOS"], "figura")
    os.makedirs(carpeta)
    T.guardar(os.path.join(carpeta, "lamina.png"), lamina)
    ficha = {"tema": "figura", "lamina": "lamina.png", "fondo": FONDO,
             "colores": {"cuero": "#8a3b32", "verde_zona": [240, 300, 260, 320], "tripa": [235, 505, 265, 530]},
             "vistas": vistas}
    with open(os.path.join(carpeta, "ficha.json"), "w", encoding="utf-8") as f:
        json.dump(ficha, f, indent=2)
    return carpeta


def modelo(nombre, **kw):
    """Guarda la figura como .blend y .glb y devuelve las rutas."""
    objeto(**kw)
    for o in bpy.context.scene.objects:
        o.select_set(True)
    blend = os.path.join(TMP, nombre + ".blend")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend, copy=True)
    return blend


def para_con(pieza, hacer):
    """¿`hacer` se para con ErrorMalla nombrando la pieza y cuántos vértices o puntos?"""
    try:
        hacer()
    except T.ErrorMalla as x:
        m = str(x)
        return "«%s»" % pieza in m and any(c.isdigit() for c in m.replace(pieza, "")), m[:90]
    return False, "no se ha parado"


def segunda_tanda(lam):
    T.abrir("figura")
    T.nueva()
    nan = float("nan")

    def rota(p):
        d = T.esfera(p, (0, 0, 0), 0.1)
        d[p[:, 0] > 0.05] = nan
        return d

    def hoja_nan(u, v):
        p = np.stack([u, v, 0 * u], -1)
        p[3] = nan
        return p

    for nombre, pieza, hacer in (
            ("malla_sdf", "s", lambda: T.malla_sdf("s", rota, (-.2, -.2, -.2), (.2, .2, .2), voxel=0.01)),
            ("superficie", "h", lambda: T.superficie("h", hoja_nan, 8, 8)),
            ("tubo", "t", lambda: T.tubo("t", [(0, 0, 0), (0, 0, nan)], 0.02))):
        bien, m = para_con(pieza, hacer)
        comprueba("NaN: %s se para y dice pieza y cuántos" % nombre, bien, m)

    def estropeada():
        T.nueva()
        T.coleccion("x")
        o = T.tubo("mala", [(0, 0, 0), (0, 0, 0.5)], 0.05)
        o.data.vertices[0].co.x = nan
        return o

    estropeada()
    bien, m = para_con("mala", lambda: T.guardar_parte("x"))
    comprueba("NaN: guardar_parte se para", bien, m)
    estropeada()
    ruta = os.path.join(TMP, "nan.blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta, copy=True)
    try:
        hoja.hacer("figura", ruta, vistas=["frente"], salida="nan")
        m = "ha renderizado"
    except T.ErrorMalla as x:
        m = str(x)
    comprueba("NaN: hoja.py se para antes de renderizar", "«mala»: 1 de" in m, m[:90])

    # superficie cerrada en u
    T.nueva()

    def tubo_uv(sentido, punta):
        def f(u, v):
            a = sentido * u * 2 * np.pi
            r = 0.1 * (np.sin(np.pi * v) if punta else 1.0)
            return np.stack([r * np.cos(a), r * np.sin(a), v], -1)
        return f

    salida = io.StringIO()
    with contextlib.redirect_stdout(salida):
        res = {}
        for s in (1, -1):
            for punta in (False, True):
                o = T.superficie("s", tubo_uv(s, punta), 24, 9, cerrada_u=True, tapas=True)
                res[(s, punta)] = T.revisar(o)
        abierta = T.superficie("a", tubo_uv(-1, False), 24, 9, cerrada_u=True)
        fuera = T.superficie("f", tubo_uv(-1, False), 24, 9, cerrada_u=True, fuera=True)
        lamina_ = T.superficie("l", lambda u, v: np.stack([u, 0 * u, v], -1), 6, 6)
        vainas = T.tubo("v", [(0, 0, 0), (0, 0, 1)], 0.1, tapas=False)
        for o in (abierta, fuera, lamina_, vainas):
            T.revisar(o)
        T.revisar(T.juntar("j", [abierta, vainas]))
    comprueba("superficie con tapas: cerrada y hacia fuera, venga como venga",
              all(a == 0 and b == 0 and vol > 0 for a, b, vol in res.values()), str([r[:2] for r in res.values()]))
    n = np.array(fuera.data.polygons[0].normal)
    c = np.array(fuera.data.polygons[0].center)
    comprueba("superficie abierta con fuera=True: normales hacia fuera", float(n[:2] @ c[:2]) > 0)
    comprueba("revisar no avisa de bordes abiertos a propósito", "AVISO" not in salida.getvalue(),
              salida.getvalue().strip()[:90])

    # tubo_curva(seg=...)
    ctrl = [(0, 0, 0), (0.02, 0, 0.06), (0.08, 0, 0.08), (0.10, 0, 0.03)]
    eje = T.catmull(ctrl, 96)[0].astype(np.float32)[20:-20]
    error = [float(np.abs(T.tubo_curva(eje, ctrl, [0.006] * 4, seg=s) + 0.006).max()) for s in (6, 24)]
    comprueba("tubo_curva: con más seg se pega a la curva", error[1] < error[0] / 5, "%.5f -> %.5f" % tuple(error))

    # recortes --caja (con las comas tal cual y partidas, como las deja PowerShell)
    with contextlib.redirect_stdout(io.StringIO()):
        codigos = [recortes.main(["figura", "--caja", "200,500,260,540", "--zoom", "9"]),
                   recortes.main(["figura", "--caja", "200", "500", "260", "540"])]
    ref = os.path.join(os.environ["TALLER_SALIDA"], "figura", "ref")
    a = os.path.join(ref, "caja_200_500_260_540_x9.png")
    forma = T.cargar(a).shape[:2] if os.path.isfile(a) else None
    comprueba("recortes --caja --zoom: amplía el trozo con rejilla", codigos == [0, 0] and forma == (440, 652)
              and os.path.isfile(a.replace("_x9", "_x6")), str(forma))

    # punto() con arrays y TALLER_COMUN
    px, py = np.array([100.0, 200.0, 300.0]), np.array([400.0, 410.0, 420.0])
    varios = T.punto("frente", px, py, y=0.0)
    uno = np.array([T.punto("frente", a, b, y=0.0) for a, b in zip(px, py)])
    comprueba("punto() admite arrays", varios.shape == (3, 3) and np.abs(varios - uno).max() < 1e-6, str(varios.shape))
    comprueba("la ficha documenta TALLER_COMUN", "TALLER_COMUN" in F.__doc__)

    # tela.py y firmas.py
    T.nueva()
    eje_ = T.Mango((0, 0, 0.2), (0, 0, 0.6), [(0, 0.12, 0.10), (1, 0.10, 0.08)])
    ys = T.pixel("frente", (0, 0, 0.4))[1]
    xs = [T.pixel("frente", (x, 0, 0.4))[0] for x in (-0.11, 0.0, 0.11)]
    o = T.venda("v", "frente", eje_, [(x, ys) for x in xs], semiancho=0.02)
    a, b, vol = T.revisar(o, avisar=False)
    lo, hi = T.caja_escena()
    comprueba("tela: una vuelta sale cerrada y abraza el mango", a == 0 and b == 0 and vol > 0 and hi[1] > 0.07
              and lo[1] < -0.09, "%d, %d, y %.3f..%.3f" % (a, b, lo[1], hi[1]))
    sin = [f[2] for f in firmas.funciones() if not f[4]]
    comprueba("firmas.py: todas las funciones públicas tienen descripción", not sin, ", ".join(sin))


def prueba():
    t0 = time.time()
    carpeta = fabricar()
    bien = modelo("igual")
    T.abrir("figura")
    v = np.array([int(T.COLORES["verde_zona"][i:i + 2], 16) for i in (1, 3, 5)])
    comprueba("la ficha saca un color de una zona de la lámina", T.COLORES["cuero"] == "#8a3b32" and v[1] > v[2],
              T.COLORES["verde_zona"])
    p = T.punto("frente", *T.pixel("frente", (0.2, 0.0, 0.7)), y=0.0)
    comprueba("píxel -> 3D -> píxel en una vista recta", np.abs(p - (0.2, 0, 0.7)).max() < 1e-4, str(p))

    igual = hoja.hacer("figura", bien, salida="igual", libre=True)
    for n, r in igual.items():
        comprueba("objeto igual, vista %s: IoU > 0,97" % n, r["iou"] > 0.97, "IoU %.4f, color %.1f, ancho %+.1f%%, alto "
                  "%+.1f%%" % (r["iou"], r["color"], r["ancho_pc"], r["alto_pc"]))
    ruta = os.path.join(os.environ["TALLER_SALIDA"], "figura", "hojas", "igual.png")
    comprueba("la hoja y las filas sueltas se escriben", os.path.isfile(ruta)
              and all(os.path.isfile(ruta[:-4] + "_%s.png" % n) for n in list(igual) + ["juego", "libre"]))
    z = [x for x in igual["frente"]["zonas"] if x.startswith("zona tripa")]
    comprueba("color por zonas: la misma zona sale igual de clara", len(z) == 1 and "igual de claro" in z[0]
              and z[0].count("#") == 2, str(z))
    claro = hoja.hacer("figura", modelo("claro", color_cuerpo="#c46a5e"), vistas=["frente"], salida="claro")["frente"]
    z = [x for x in claro["zonas"] if x.startswith("zona tripa")]
    comprueba("color por zonas: un cuerpo más claro lo dice", len(z) == 1 and "× más claro" in z[0], str(z))

    ancho = hoja.hacer("figura", modelo("ancho", ancho=1.10), vistas=["frente", "lado"], salida="ancho")
    for n, r in ancho.items():
        comprueba("ensanchado un 10 %%, vista %s: la diferencia de ancho lo dice" % n,
                  8.0 < r["ancho_pc"] < 12.0 and abs(r["alto_pc"]) < 1.5,
                  "ancho %+.1f%%, alto %+.1f%%" % (r["ancho_pc"], r["alto_pc"]))

    color = hoja.hacer("figura", modelo("color", color_cuerpo="#3b5a9a"), vistas=["frente"], salida="color")
    a, b = igual["frente"]["color"], color["frente"]["color"]
    comprueba("un color cambiado sube la diferencia de color", b > a + 8, "%.1f -> %.1f" % (a, b))

    glb = os.path.join(TMP, "igual.glb")
    objeto()
    bpy.ops.export_scene.gltf(filepath=glb, export_vertex_color="ACTIVE", export_all_vertex_colors=True)
    r = hoja.hacer("figura", glb, vistas=["frente"], salida="glb")["frente"]
    comprueba("el mismo objeto como GLB encaja", r["iou"] > 0.97, "IoU %.4f, color %.1f" % (r["iou"], r["color"]))

    obs = objeto()
    for o in obs:
        ab, inv, vol = T.revisar(o, avisar=False)
        comprueba("malla cerrada: %s" % o.name, ab == 0 and inv == 0 and vol > 0, "%d, %d, %.4f" % (ab, inv, vol))
    pl = T.crear_pluma((0, -0.18, 0.5), (0, 0, -1), (0, -1, 0), 0.2, 0.06)
    ob = T.mechones("plumas", [pl], "base")
    comprueba("pelo.py: una pluma sale cerrada", T.revisar(ob, avisar=False)[0] == 0)

    # nuevo.py
    lam = os.path.join(carpeta, "lamina.png")
    creados, _ = nuevo.crear("tema_prueba", [lam])
    fj = os.path.join(os.environ["TALLER_CONCEPTOS"], "tema_prueba", "ficha.json")
    parte = os.path.join(os.environ["TALLER_HERRAMIENTAS"], "tema_prueba", "parte.py")
    comprueba("nuevo.py crea lámina, ficha, PLAN y parte", len(creados) == 4 and os.path.isfile(parte))
    F.leer("tema_prueba")
    with open(fj, "a", encoding="utf-8") as f:
        f.write("\n")
    antes = [open(x, "rb").read() for x in (fj, parte)]
    creados2, respetados = nuevo.crear("tema_prueba", [lam])
    comprueba("nuevo.py no sobrescribe", not creados2 and len(respetados) >= 4
              and antes == [open(x, "rb").read() for x in (fj, parte)])
    exec(compile(open(parte, encoding="utf-8").read(), parte, "exec"), {"__file__": parte, "__name__": "__main__"})
    comprueba("el parte.py de ejemplo funciona",
              os.path.isfile(os.path.join(os.environ["TALLER_SALIDA"], "tema_prueba", "capturas", "parte.png"))
              and os.path.isfile(os.path.join(os.environ["TALLER_SALIDA"], "tema_prueba", "partes", "parte.blend")))

    segunda_tanda(lam)

    # errores de la ficha
    def mensaje(tema, contenido):
        d = os.path.join(os.environ["TALLER_CONCEPTOS"], tema)
        os.makedirs(d, exist_ok=True)
        shutil.copyfile(lam, os.path.join(d, "lamina.png"))
        with open(os.path.join(d, "ficha.json"), "w", encoding="utf-8") as f:
            f.write(contenido)
        try:
            F.leer(tema)
        except F.ErrorFicha as x:
            return str(x)
        return ""

    m = mensaje("roto", '{"tema": "roto",\n "lamina": }')
    comprueba("JSON roto: dice la línea", "línea 2" in m, m.splitlines()[-1] if m else "sin error")
    m = mensaje("mala", json.dumps({"tema": "otro", "lamina": "lamina.png", "fondo": "crema", "colorse": {}, "vistas": {
        "a": {"caja": [0, 0, 9000, 10], "tipo": "orto", "azimut": 0},
        "b": {"caja": [0, 0, 10, 10], "tipo": "puntos", "puntos": {"x": [1, 2, 3, 4]}}}}))
    faltan = [t for t in ("colorse", "«tema» dice", "«fondo»", "se sale de la lámina", "px_por_unidad", "elevacion",
                          "6 como mínimo", "[px,py,x,y,z]") if t not in m]
    comprueba("ficha con errores: los dice todos y claros", not faltan, "faltan %s" % faltan if faltan else "")
    m = mensaje("sin_lamina", json.dumps({"tema": "sin_lamina", "lamina": "no.png", "fondo": "auto", "vistas": {}}))
    comprueba("lámina que no existe y sin vistas", "no existe la lámina" in m and "al menos una vista" in m)
    try:
        F.leer("nadie")
        m = ""
    except F.ErrorFicha as x:
        m = str(x)
    comprueba("tema sin ficha: dice cómo crearla", "nuevo.py" in m)
    print("TIEMPO prueba: %.1f s" % (time.time() - t0))


try:
    prueba()
except Exception:
    traceback.print_exc()
    FALLOS.append("excepción")
finally:
    if "conservar" in sys.argv:
        print("CARPETA", TMP)
    else:
        shutil.rmtree(TMP, ignore_errors=True)
print("RESULTADO: %s" % ("TODO OK" if not FALLOS else "%d FALLOS: %s" % (len(FALLOS), "; ".join(FALLOS))), flush=True)
if FALLOS:
    sys.exit(1)
