# El MOLDE del agua en los surcos (7/12/2026). Pablo: «haz pruebas combinando geometrías para testear que el agua se comporta dentro del
# molde del asset». La prueba (`herramientas/prueba_agua_en_molde.gd`) vio que un agua recta al ancho del canal medido en el centro rozaba la
# pared del recto de ruinas (su canal, de Meshy, serpentea ±3 mm y no mide igual en toda la pieza) y que en los codos, curvos, la esquina
# cuadrada del agua asomaba por fuera. Aquí se mide, sobre los GLB ya exportados de `piezas/`:
#   · recto: el canal ÚTIL a la altura del agua, lo que queda libre en TODA la pieza (intersección de los cortes): `agua_z` (su centro) y
#     `agua_ancho`;
#   · recto y codo: `rejilla`, el fondo del canal en una rejilla (ejes de Godot, unidades del GLB; 9 = fuera del canal: se rellena desde el
#     centro del canal sin pasar por encima de los labios) y `rebose`, el nivel más alto al que el agua no se sale por ningún lado que no sea
#     la boca de un brazo (por donde sigue la pieza de al lado). El juego saca de ahí la lámina del agua a su nivel, sin pasar del rebose
#     (marching squares), como el embudo con su perfil; y `paso_agua`, el nivel al que el agua llega de una boca a la otra (si el canal
#     tiene un escalón, el agua se embalsa hasta pasarlo: el juego no la deja por debajo).
#
#   blender --background --factory-startup --python medir_agua.py
import os, sys, glob, json, bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import medir_aa as MA  # noqa: E402

PIEZAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "piezas")
NIVEL_RECTO = 0.5        # el canal útil se mide un poco por encima del agua (corre al 45 % del hondo)


def cargar(ruta):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=ruta)
    bm = bmesh.new()
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        m = o.evaluated_get(dg).to_mesh()
        tmp = bmesh.new()
        tmp.from_mesh(m)
        tmp.transform(o.matrix_world)
        mm = bpy.data.meshes.new("t")
        tmp.to_mesh(mm)
        bm.from_mesh(mm)
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    return BVHTree.FromBMesh(bm), Vector((min(xs), min(ys), 0)), Vector((max(xs), max(ys), 0))


def suelo(t, x, y):
    h = t.ray_cast(Vector((x, y, 5.0)), Vector((0, 0, -1)))
    return h[0].z if h[0] is not None else None


def rejilla(t, mn, mx, med, semillas, bocas):
    """Fondo del canal en una rejilla (ejes de Godot) y su nivel de REBOSE: el más alto al que el agua, rellenando desde `semillas`, no
    toca el borde de lo medido ni casillas sin pieza salvo por las `bocas` (funciones (x, z) -> bool: por donde el canal sigue en otra
    pieza). Lo que no alcanza el relleno a ese nivel queda a 9."""
    fondo, labio = float(med["fondo"]), float(med["labio"])
    paso = float(med["ancho_int"]) / 14.0
    x0, z0 = mn.x, -mx.y                     # z de Godot = -y de Blender
    nx = int((mx.x - mn.x) / paso) + 3
    nz = int((mx.y - mn.y) / paso) + 3
    x0 -= paso
    z0 -= paso
    h = [[suelo(t, x0 + ix * paso, -(z0 + iz * paso)) for ix in range(nx)] for iz in range(nz)]

    fugas = []

    def rellenar(nivel):
        dentro, pila, fuga = set(), [], False
        for sx, sz in semillas:
            ix, iz = round((sx - x0) / paso), round((sz - z0) / paso)
            if 0 <= ix < nx and 0 <= iz < nz and h[iz][ix] is not None and h[iz][ix] < nivel:
                pila.append((ix, iz))
        while pila:
            ix, iz = pila.pop()
            if (ix, iz) in dentro:
                continue
            dentro.add((ix, iz))
            for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                jx, jz = ix + dx, iz + dz
                fuera = not (0 <= jx < nx and 0 <= jz < nz) or h[jz][jx] is None
                if fuera:
                    x, z = x0 + ix * paso, z0 + iz * paso
                    if not any(b(x, z) for b in bocas):
                        if not fuga:
                            fugas.append((round(x, 4), round(z, 4), round(h[iz][ix], 4)))
                        fuga = True
                    continue
                if (jx, jz) not in dentro and h[jz][jx] < nivel:
                    pila.append((jx, jz))
        return dentro, fuga

    lo, hi = fondo, labio + 0.5 * (labio - fondo)
    for _ in range(22):
        mid = (lo + hi) * 0.5
        if rellenar(mid)[1]:
            hi = mid
        else:
            lo = mid
    rebose = lo

    # `paso`: el nivel más bajo al que el agua que entra por una boca llega a la otra (el canal de Meshy no baja parejo: si tiene un
    # escalón, el agua se embalsa hasta pasarlo, y por debajo de eso la otra punta se queda seca)
    def conecta(nivel):
        vistos, pila = set(), []
        for iz in range(nz):
            for ix in range(nx):
                if h[iz][ix] is not None and h[iz][ix] < nivel and bocas[0](x0 + ix * paso, z0 + iz * paso):
                    pila.append((ix, iz))
        while pila:
            ix, iz = pila.pop()
            if (ix, iz) in vistos:
                continue
            vistos.add((ix, iz))
            if bocas[1](x0 + ix * paso, z0 + iz * paso):
                return True
            for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                jx, jz = ix + dx, iz + dz
                if 0 <= jx < nx and 0 <= jz < nz and h[jz][jx] is not None and h[jz][jx] < nivel and (jx, jz) not in vistos:
                    pila.append((jx, jz))
        return False

    lo2, hi2 = fondo, rebose
    for _ in range(22):
        mid = (lo2 + hi2) * 0.5
        if conecta(mid):
            hi2 = mid
        else:
            lo2 = mid
    paso_agua = hi2
    print("  paso de boca a boca a %.4f (%.0f %% del hondo)" % (paso_agua, 100 * (paso_agua - fondo) / (labio - fondo)))
    fugas.clear()
    rellenar(rebose + 0.0005)
    print("  por donde rebosa (x, z, fondo):", fugas[:3])
    dentro, _ = rellenar(rebose)
    # por las bocas el canal sigue en la pieza de al lado: se alarga una casilla FUERA de la caja de la pieza (con el fondo de la de
    # dentro), para que la lámina, recortada luego justo a la caja, llegue hasta el borde sin rendija
    for ix, iz in list(dentro):
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            jx, jz = ix + dx, iz + dz
            if not (0 <= jx < nx and 0 <= jz < nz) or (jx, jz) in dentro:
                continue
            x, z = x0 + jx * paso, z0 + jz * paso
            if (x < mn.x or x > mx.x or z < -mx.y or z > -mn.y) and any(bb(x, z) for bb in bocas):
                h[jz][jx] = h[iz][ix]
                dentro.add((jx, jz))
    plano = [MA.r4(h[iz][ix]) if (ix, iz) in dentro else 9 for iz in range(nz) for ix in range(nx)]
    print("  rejilla %d×%d, %d casillas de canal, rebosa a %.4f (fondo %.4f, labio %.4f: %.0f %% del hondo)"
          % (nx, nz, len(dentro), rebose, fondo, labio, 100 * (rebose - fondo) / (labio - fondo)))
    # `caja`: lo que ocupa la pieza en planta (x0, z0, x1, z1); la lámina se recorta a ella (las casillas del borde quedan a caballo)
    caja = [MA.r4(mn.x), MA.r4(-mx.y), MA.r4(mx.x), MA.r4(-mn.y)]
    return {"x0": MA.r4(x0), "z0": MA.r4(z0), "paso": MA.r4(paso), "nx": nx, "nz": nz, "caja": caja, "h": plano}, MA.r4(rebose), MA.r4(paso_agua)


def recto(t, mn, mx, med):
    fondo, labio = float(med["fondo"]), float(med["labio"])
    nivel = fondo + NIVEL_RECTO * (labio - fondo)
    izq, dcha = -1e9, 1e9
    n = 300
    for i in range(25):
        x = mn.x + (mx.x - mn.x) * (0.04 + 0.92 * i / 24)
        ys = [mn.y + (mx.y - mn.y) * k / n for k in range(n + 1)]
        zs = [suelo(t, x, y) for y in ys]
        medio = range(n // 4, 3 * n // 4)
        k0 = min((k for k in medio if zs[k] is not None), key=lambda k: zs[k])
        i0 = k0
        while i0 > 0 and zs[i0 - 1] is not None and zs[i0 - 1] < nivel:
            i0 -= 1
        i1 = k0
        while i1 < n and zs[i1 + 1] is not None and zs[i1 + 1] < nivel:
            i1 += 1
        izq = max(izq, ys[i0])
        dcha = min(dcha, ys[i1])
    paso_b = float(med["ancho_int"]) * 0.6           # la boca: lo último de la pieza (las puntas de Meshy no son cortes limpios)
    cz = float(med.get("centro_z", 0.0))
    semillas = [(mn.x + (mx.x - mn.x) * f, cz) for f in (0.25, 0.5, 0.75)]
    bocas = [lambda x, z: x < mn.x + paso_b, lambda x, z: x > mx.x - paso_b]
    rj, rebose, paso_agua = rejilla(t, mn, mx, med, semillas, bocas)
    # ejes de Godot: z = -y de Blender
    return {"agua_z": MA.r4(-(izq + dcha) * 0.5), "agua_ancho": MA.r4(dcha - izq), "rejilla": rj, "rebose": rebose, "paso_agua": paso_agua}


def codo(t, mn, mx, med):
    esq = med["esquina"]
    semillas = [(esq[0] + float(med["brazo_x"]) * 0.6, esq[2]), (esq[0], esq[2] - float(med["brazo_z"]) * 0.6)]
    paso_b = float(med["ancho_int"]) * 0.6           # la boca: lo último de la pieza (las puntas de Meshy no son cortes limpios)
    ai = float(med["ancho_int"])
    # bocas: la punta del brazo +X y la del brazo -Z (por ahí sigue el recto)
    bocas = [lambda x, z: x > mx.x - paso_b and abs(z - esq[2]) < ai, lambda x, z: z < -mx.y + paso_b and abs(x - esq[0]) < ai]
    rj, rebose, paso_agua = rejilla(t, mn, mx, med, semillas, bocas)
    # `entra_x` / `entra_z`: cuánto le falta al agua del codo, en el eje del canal, para llegar a la punta de cada brazo (la punta de Meshy
    # es irregular: el recto de al lado pone ahí su agua; sin esto quedaba una rendija seca o dos capas)
    def mojada(x, z):
        ix, iz = round((x - rj["x0"]) / rj["paso"]), round((z - rj["z0"]) / rj["paso"])
        return 0 <= ix < rj["nx"] and 0 <= iz < rj["nz"] and rj["h"][iz * rj["nx"] + ix] != 9
    p = rj["paso"]
    entra_x = next((i * p for i in range(200) if mojada(mx.x - i * p, esq[2])), 0.0)
    entra_z = next((i * p for i in range(200) if mojada(esq[0], -mx.y + i * p)), 0.0)
    print("  el agua del codo empieza a %.4f de la punta +X y a %.4f de la -Z" % (entra_x, entra_z))
    return {"rejilla": rj, "rebose": rebose, "paso_agua": paso_agua, "entra_x": MA.r4(entra_x), "entra_z": MA.r4(entra_z)}


def en_t(t, mn, mx, med):
    """7/12 · Surco en T: el paso de lado a lado por X (a la altura de `cruce`) y el pie hacia -Z. Tres bocas."""
    cr = med["cruce"]
    ai = float(med["ancho_int"])
    paso_b = ai * 0.6
    semillas = [(cr[0], cr[2]), (cr[0] + 0.1, cr[2]), (cr[0] - 0.1, cr[2]), (cr[0], cr[2] - 0.15)]
    bocas = [lambda x, z: x < mn.x + paso_b and abs(z - cr[2]) < ai, lambda x, z: x > mx.x - paso_b and abs(z - cr[2]) < ai,
             lambda x, z: z < -mx.y + paso_b and abs(x - cr[0]) < ai]
    rj, rebose, paso_agua = rejilla(t, mn, mx, med, semillas, bocas)
    return {"rejilla": rj, "rebose": rebose, "paso_agua": paso_agua}


def puente(t, mn, mx, med):
    """7/12 · Puente: el canal va por encima de un arco (sube y baja), así que no hay UN nivel de agua: la rejilla guarda el fondo de lo
    que es canal (a menos de medio ancho útil del eje) y el juego pone el agua a un hondo fijo sobre ese fondo."""
    ai = float(med["ancho_int"])
    cz = float(med.get("centro_z", 0.0))
    paso = ai / 14.0
    x0, z0 = mn.x, -mx.y
    nx = int((mx.x - mn.x) / paso) + 1
    nz = int((mx.y - mn.y) / paso) + 1
    h = []
    for iz in range(nz):
        for ix in range(nx):
            x, z = x0 + ix * paso, z0 + iz * paso
            f = suelo(t, x, -z)
            h.append(MA.r4(f) if f is not None and abs(z - cz) < ai * 0.45 else 9)
    caja = [MA.r4(mn.x), MA.r4(-mx.y), MA.r4(mx.x), MA.r4(-mn.y)]
    print("  rejilla del puente %d×%d" % (nx, nz))
    return {"rejilla": {"x0": MA.r4(x0), "z0": MA.r4(z0), "paso": MA.r4(paso), "nx": nx, "nz": nz, "caja": caja, "h": h},
            "sigue_fondo": True}


with open(MA.MEDIDAS, encoding="utf-8") as f:
    M = json.load(f)
nuevas = {}
for clave, med in M.items():
    if not clave.startswith(("surco_recto", "surco_codo", "surco_t", "surco_puente")):
        continue
    ruta = os.path.join(PIEZAS, med["glb"])
    if not os.path.exists(ruta):
        continue
    t, mn, mx = cargar(ruta)
    if clave.startswith("surco_t"):
        extra = en_t(t, mn, mx, med)
    elif clave.startswith("surco_puente"):
        extra = puente(t, mn, mx, med)
    else:
        extra = recto(t, mn, mx, med) if clave.startswith("surco_recto") else codo(t, mn, mx, med)
    print(clave, {k: v for k, v in extra.items() if k != "rejilla"}, "(centro_z %s, ancho_int %s)" % (med.get("centro_z"), med.get("ancho_int")))
    d = dict(med)
    d.update(extra)
    nuevas[clave] = d
MA.guardar(nuevas)
print("MEDIR_AGUA OK")
