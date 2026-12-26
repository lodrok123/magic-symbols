# -*- coding: utf-8 -*-
"""Compara el modelo con la lámina.

  blender --background output/vibora_modelo/vibora.blend --python herramientas/blender/vibora/comparar.py
        -- [lateral cenital cabeza principal primeros tres_cuartos s ampliaciones]   (sin argumentos: todo)
  Opciones para cabeza/principal: --az N --el N --dist N --focal N --boca N
        --objetivo x,y,z   (útil cuando ya haya posturas)
Salidas en output/vibora_modelo/cmp_*.png y medidas.txt
"""
import math
import os
import sys
import bpy
import mathutils
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import luces
import forma

# Encuadre de cada recorte: fila/columna de referencia (px del recorte).
CENITAL_U0, CENITAL_U1, CENITAL_EJE = 9.0, 518.0, 45.5
ESCALA = 4   # ancho de salida = ancho del recorte * ESCALA (~2120 px)

# Vistas en perspectiva: objetivo (px u, v, h), azimut, elevación, distancia, focal, boca (grados)
PERSP = {
    "cabeza": dict(obj=(60, 0, 27), az=58, el=-3, dist=3.3, focal=120, boca=40, cabeceo=12),
    "principal": dict(obj=(250, 0, 30), az=38, el=14, dist=7.5, focal=80, boca=0),
}


def abrir_boca(grados):
    """Gira la mandíbula y despliega los colmillos (boca=0 los deja plegados)."""
    bpy.data.objects["Mandibula"].rotation_euler = (math.radians(grados), 0, 0)
    pliegue = forma.PLIEGUE * (1 - min(grados / 25.0, 1.0))
    for n in ("Colmillo_D", "Colmillo_I"):
        bpy.data.objects[n].rotation_euler = (math.radians(pliegue), 0, 0)
    mover_membranas(grados)
    bpy.context.view_layer.update()


def mover_membranas(grados):
    """Las membranas de la comisura se doblan como lo hará el esqueleto: mezcla lineal por peso_mand."""
    m = bpy.data.objects["Mandibula"]
    eje = m.location.copy()
    giro = mathutils.Matrix.Rotation(math.radians(grados), 3, "X")
    for ob in bpy.data.objects:
        if ob.type != "MESH" or "peso_mand" not in ob.data.attributes:
            continue
        me = ob.data
        w = me.attributes["peso_mand"].data
        r = me.attributes["reposo"].data
        for i, v in enumerate(me.vertices):
            p = mathutils.Vector(r[i].vector)
            v.co = p.lerp(giro @ (p - eje) + eje, w[i].value)
        me.update()


def render_orto(vista):
    ref = util.cargar(os.path.join(util.REF, vista + ".png"))[:, :, :3]
    hp, wp = ref.shape[:2]
    w, h = wp * ESCALA, hp * ESCALA
    cx, cy = wp / 2, hp / 2
    if vista == "lateral":
        k = forma.K
        centro = (0, -forma.LARGO / 2 + (cx - forma.U0) * k, (forma.SUELO_Y - cy) * k)
        rgb, a = luces.orto(centro, (0, 1, 0), (0, 0, 1), wp * k, w, h)
    else:
        k = forma.LARGO / (CENITAL_U1 - CENITAL_U0)
        centro = ((cy - CENITAL_EJE) * k, -forma.LARGO / 2 + (cx - CENITAL_U0) * k, 0)
        rgb, a = luces.orto(centro, (0, 1, 0), (-1, 0, 0), wp * k, w, h)
    return util.escalar(ref, w, h), rgb, a


def mascara_ref(vista, w, h):
    m = util.cargar(os.path.join(util.REF, vista + "_mask.png"))[:, :, :3]
    return util.escalar(m, w, h)[:, :, 0] > 0.5


def perfiles(m):
    hay = m.any(axis=0)
    top = np.argmax(m, axis=0)
    bot = m.shape[0] - np.argmax(m[::-1], axis=0)
    return hay, top, bot


def comparar_orto(vista):
    ref, rgb, a = render_orto(vista)
    h, w = a.shape
    mr = mascara_ref(vista, w, h)
    mm = a > 0.5
    iou = (mr & mm).sum() / (mr | mm).sum()
    hr, tr, br = perfiles(mr)
    hm, tm, bm = perfiles(mm)
    ambos = hr & hm
    largo = np.nonzero(hr)[0]
    largo = largo[-1] - largo[0] + 1
    d_alto = np.abs((br - tr)[ambos] - (bm - tm)[ambos]).mean() / largo * 100
    d_top = np.abs(tr[ambos] - tm[ambos]).mean() / largo * 100
    d_bot = np.abs(br[ambos] - bm[ambos]).mean() / largo * 100
    nombre = "alto" if vista == "lateral" else "ancho"
    texto = ("%s: IoU=%.4f  dif. media de %s=%.2f%% del largo  (borde sup %.2f%%, inf %.2f%%)"
             % (vista, iou, nombre, d_alto, d_top, d_bot))
    # por tramos a lo largo
    cols = np.nonzero(ambos)[0]
    tramos = np.array_split(cols, 12)
    det = []
    for t in tramos:
        det.append("%+.1f/%+.1f" % (((tr - tm)[t]).mean() / largo * 100, ((bm - br)[t]).mean() / largo * 100))
    texto += "\n  por tramos (morro->cola) exceso modelo sup/inf en %: " + " ".join(det)
    sil = np.empty((h, w, 3), np.float32)
    sil[:] = luces.FONDO
    sil[mr & mm] = (0.45, 0.45, 0.45)
    sil[mr & ~mm] = (0.90, 0.10, 0.10)   # rojo: falta en el modelo
    sil[mm & ~mr] = (0.10, 0.30, 0.95)   # azul: sobra en el modelo
    sep = np.zeros((6, w, 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_%s.png" % vista), np.vstack([ref, sep, rgb, sep, sil]))
    return texto + "\n" + comparar_piel(vista, ref, rgb, mr)


CLASES = ("teja", "marron", "vientre", "calaveras")


def clases_concepto(ref, mr, x0):
    """Máscaras de teja, marrón, vientre y calaveras del recorte, por color (solo cuerpo)."""
    r, g = ref[:, :, 0], ref[:, :, 1]
    m = mr.copy()
    m[:, :x0] = False
    cal = m & (r > 0.745) & (g > 0.52)
    vie = m & ~cal & (g > 0.665 * r) & (r > 0.45)
    mar = m & ~cal & ~vie & ((r - g) < 0.205) & (r < 0.55)
    tej = m & ~cal & ~vie & ~mar & ((r - g) >= 0.205)
    return tej, mar, vie, cal


def render_etiquetas(vista):
    """Render plano de mapas/etiquetas.png: qué es cada píxel del modelo."""
    mat = bpy.data.materials.new("Etiquetas")
    mat.use_nodes = True
    nt = mat.node_tree
    tx = nt.nodes.new("ShaderNodeTexImage")
    tx.image = bpy.data.images.load(os.path.join(util.SALIDA, "mapas", "etiquetas.png"), check_existing=False)
    tx.interpolation = "Closest"
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(tx.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], nt.nodes["Material Output"].inputs["Surface"])
    obs = [bpy.data.objects[n] for n in ("Cuerpo", "Mandibula")]
    antes = [o.data.materials[0] for o in obs]
    for o in obs:
        o.data.materials[0] = mat
    _, rgb, alfa = render_orto(vista)
    for o, m in zip(obs, antes):
        o.data.materials[0] = m
    img = tx.image
    bpy.data.materials.remove(mat)
    bpy.data.images.remove(img)
    hi = (rgb > 0.75) & (alfa > 0.9)[..., None]
    lo = (rgb < 0.3) & (alfa > 0.9)[..., None]
    r, g, b = 0, 1, 2
    return (hi[..., r] & lo[..., g] & lo[..., b], lo[..., r] & hi[..., g] & lo[..., b],
            lo[..., r] & lo[..., g] & hi[..., b], hi[..., r] & hi[..., g] & hi[..., b])


def comparar_piel(vista, ref, rgb, mr):
    x0 = 105 * ESCALA                       # la cabeza no se mide
    # el borde de la silueta mezcla con el fondo y engaña a la clasificación por color: se quita
    dentro = mr.copy()
    for _ in range(ESCALA):
        dentro[1:] &= dentro[:-1].copy()
        dentro[:-1] &= dentro[1:].copy()
    c = clases_concepto(ref, dentro, x0)
    m = [k & dentro for k in render_etiquetas(vista)]
    for k in m:
        k[:, :x0] = False
    partes = []
    for nom, a, b in zip(CLASES, c, m):
        iou = (a & b).sum() / max((a | b).sum(), 1)
        ca, cb = ref[a].mean(axis=0) * 255, rgb[b].mean(axis=0) * 255
        d = cb - ca
        partes.append("  %-9s IoU=%.3f  lámina=(%3.0f,%3.0f,%3.0f)  modelo-lámina=(%+4.0f,%+4.0f,%+4.0f)  área mod/lám=%.2f"
                      % (nom, iou, *ca, *d, b.sum() / max(a.sum(), 1)))
    # dónde discrepan las clases
    mapa = np.empty(ref.shape, np.float32)
    mapa[:] = luces.FONDO
    tonos = ((0.75, 0.30, 0.15), (0.35, 0.20, 0.15), (0.85, 0.65, 0.35), (1.0, 0.95, 0.75))
    for k, t in zip(c, tonos):
        mapa[k] = t
    mapa2 = np.empty_like(mapa)
    mapa2[:] = luces.FONDO
    for k, t in zip(m, tonos):
        mapa2[k] = t
    dif = mapa2.copy()
    dif[c[3] & ~m[3]] = (0.9, 0.0, 0.0)
    dif[m[3] & ~c[3]] = (0.0, 0.2, 0.95)
    sep = np.zeros((6, ref.shape[1], 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_%s_clases.png" % vista), np.vstack([mapa, sep, dif]))
    return "\n".join(partes)


def comparar_persp(vista, extra):
    ref = util.cargar(os.path.join(util.REF, vista + ".png"))[:, :, :3]
    hp, wp = ref.shape[:2]
    w = 1200
    h = int(round(hp * w / wp))
    p = dict(PERSP[vista])
    p.update(extra)
    abrir_boca(p["boca"])
    objetivo = forma.mundo(*p["obj"]) if "objetivo" not in p else mathutils.Vector(p["objetivo"])
    cabecear(p.get("cabeceo", 0), objetivo)
    rgb, _ = luces.perspectiva(objetivo, p["az"], p["el"], p["dist"], p["focal"], w, h)
    cabecear(0, objetivo)
    abrir_boca(0)
    sep = np.zeros((h, 8, 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_%s.png" % vista), np.hstack([util.escalar(ref, w, h), sep, rgb]))


def cabecear(grados, eje):
    """Levanta el morro (para igualar la pose del dibujo) girando la raíz alrededor de 'eje'."""
    raiz = bpy.data.objects["ViboraRaiz"]
    giro = mathutils.Matrix.Rotation(math.radians(-grados), 3, "X")
    raiz.rotation_euler = (math.radians(-grados), 0, 0)
    raiz.location = eje - giro @ eje
    bpy.context.view_layer.update()


def cabeza_lat():
    """La cabeza cerrada de la lateral de la lámina junto a la del modelo, ampliada."""
    ref = util.cargar(os.path.join(util.REF, "lateral_grande.png"))[:, :, :3]
    f = ref.shape[1] / util.cargar(os.path.join(util.REF, "lateral.png")).shape[1]
    w, h = 1320, 960                                     # 120 x 87 px del recorte, x11
    ref = util.escalar(ref[: int(85 * f), : int(120 * f)], w, int(85 * 11))
    fondo = np.zeros((h, w, 3), np.float32) + luces.FONDO
    fondo[: ref.shape[0]] = ref
    k = forma.K
    centro = (0, -forma.LARGO / 2 + (60 - forma.U0) * k, (forma.SUELO_Y - h / 22) * k)
    rgb, _ = luces.orto(centro, (0, 1, 0), (0, 0, 1), 120 * k, w, h)
    sep = np.zeros((h, 8, 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_cabeza_lat.png"), np.hstack([fondo, sep, rgb]))


def primeros_planos():
    """Cabeza de cerca: perfil, frente, 3/4, arriba y boca abierta."""
    obj = forma.mundo(55, 0, 38)
    celdas = []
    for az, el, boca in ((90, 0, 0), (0, 4, 0), (45, 18, 0), (90, 89.0, 0), (78, 4, 34), (25, 8, 34)):
        abrir_boca(boca)
        rgb, _ = luces.perspectiva(obj, az, el, 3.3 if el < 80 else 3.6, 120, 700, 620)
        celdas.append(rgb)
    abrir_boca(0)
    util.guardar(os.path.join(util.SALIDA, "cmp_primeros_planos.png"),
                 np.vstack([np.hstack(celdas[:3]), np.hstack(celdas[3:])]))


def tres_cuartos():
    """3/4 desde arriba (parecido a la cámara del juego) por los dos lados, de cerca y el vientre."""
    for nom, az, el, obj, dist in (("tres_cuartos_izq", 52, 38, (280, 0, 25), 8.6),
                                   ("tres_cuartos_der", -52, 38, (280, 0, 25), 8.6),
                                   ("tres_cuartos_cerca", 50, 32, (185, 0, 35), 4.2),
                                   ("vientre_desde_abajo", 90, -78, (260, 0, 20), 8.6)):
        rgb, _ = luces.perspectiva(forma.mundo(*obj), az, el, dist, 85, 1600, 1000)
        util.guardar(os.path.join(util.SALIDA, nom + ".png"), rgb)


def doblada():
    """Prueba de la S: onda lateral sobre la malla, se renderiza y se deja como estaba."""
    antes = []
    for n in ("Cuerpo", "Mandibula"):
        ob = bpy.data.objects[n]
        for v in ob.data.vertices:
            antes.append((v, v.co.x))
            y = v.co.y + ob.location.y
            t = max(0.0, (y + forma.LARGO / 2 - 0.6) / (forma.LARGO - 0.6))
            v.co.x += 0.38 * math.sin(t * 2 * math.pi) * min(1.0, t * 3)
        ob.data.update()
    rgb, _ = luces.perspectiva(forma.mundo(270, 0, 20), 60, 55, 8.6, 80, 1600, 1000)
    util.guardar(os.path.join(util.SALIDA, "doblada_en_s.png"), rgb)
    for v, x in antes:
        v.co.x = x
    for n in ("Cuerpo", "Mandibula"):
        bpy.data.objects[n].data.update()
    bpy.context.view_layer.update()


def ampliaciones():
    """Lámina arriba y modelo abajo, por tramos y al doble (necesita cmp_lateral y cmp_cenital)."""
    for vista in ("lateral", "cenital"):
        ruta = os.path.join(util.SALIDA, "cmp_%s.png" % vista)
        if not os.path.exists(ruta):
            continue
        a = util.cargar(ruta)[:, :, :3]
        h = (a.shape[0] - 12) // 3
        for n, (x0, x1) in enumerate(((340, 1000), (1000, 1660), (1500, 2120))):
            r, m = a[:h, x0:x1], a[h + 6:2 * h + 6, x0:x1]
            sep = np.zeros((4, r.shape[1], 3), np.float32)
            c = np.vstack([r, sep, m])
            util.guardar(os.path.join(util.SALIDA, "ampl_%s_%d.png" % (vista, n + 1)),
                         util.escalar(c, c.shape[1] * 2, c.shape[0] * 2))


def ejecutar(args):
    extra = {}
    vistas = []
    i = 0
    while i < len(args):
        a = args[i]
        if a.startswith("--"):
            nom = a[2:]
            if nom == "objetivo":
                extra[nom] = tuple(float(x) for x in args[i + 1].split(","))
            else:
                extra[nom] = float(args[i + 1])
            i += 2
        else:
            vistas.append(a)
            i += 1
    vistas = vistas or ["lateral", "cenital", "cabeza_lat", "cabeza", "principal", "primeros",
                        "tres_cuartos", "s", "ampliaciones"]
    luces.preparar()
    lineas = []
    for v in vistas:
        if v in ("lateral", "cenital"):
            lineas.append(comparar_orto(v))
        elif v == "cabeza_lat":
            cabeza_lat()
        elif v == "primeros":
            primeros_planos()
        elif v == "tres_cuartos":
            tres_cuartos()
        elif v == "s":
            doblada()
        elif v == "ampliaciones":
            ampliaciones()
        else:
            comparar_persp(v, extra)
    if lineas:
        with open(os.path.join(util.SALIDA, "medidas.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(lineas) + "\n")
        for t in lineas:
            print("MEDIDA", t)


if __name__ == "__main__":
    ejecutar(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
