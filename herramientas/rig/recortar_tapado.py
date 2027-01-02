"""RECORTA de una prenda lo que otra prenda TAPA (2/1/2027, ronda de pulido de las mouras).

    blender -b -P herramientas/rig/recortar_tapado.py -- <abajo.json> <arriba.json> [<arriba.json> ...] [fuera=0.04] [dentro=0.05] [anillos=2] [caja=[...]]

Dos prendas encajadas una sobre otra (blusa y corpiño, falda y delantal, vestido y capa) se atraviesan: las dos copian los pesos del
cuerpo, pero cada una se mueve con los suyos y los pliegues de la de debajo asoman. Empujar más la de arriba la hincha. Lo que hacen los
juegos: a la de debajo se le quitan los triángulos que la de arriba tapa.

Los .json son los de `encajar_ropa.py` (`arte/meshy/entrada/<cuerpo>/ropa/<pieza>/<pieza>.json`: pos, nor, idx... en el espacio de Godot).
Un vértice de la de debajo está TAPADO si, saliendo por su normal, encuentra la de arriba a menos de `fuera` metros y mirando hacia el
mismo lado (no la pared de enfrente: la manga frente al costado del corpiño); o ASOMA si la encuentra hacia dentro a menos de `dentro`
(la de debajo ha quedado por fuera). A los tapados se les quitan `anillos` vueltas del borde, para que bajo el canto de la prenda de arriba
siga habiendo tela. Esa zona se alisa y se corta por su línea.

La pieza entera se guarda la primera vez en `<pieza>.entera.json` y siempre se recorta desde ella: se puede repetir con otra prenda encima.
`caja=[[x0, y0, z0, x1, y1, z1], ...]` (metros, en los ejes del kit: Z arriba, −Y delante) quita ADEMÁS todo lo que caiga en
alguna de esas cajas (cortando los triángulos por el canto), lo tape quien lo tape: una blusa bajo un corpiño cerrado no necesita torso. `fuera=0` deja solo las cajas.
Quien vuelva a encajar la pieza debe borrar ese archivo (`instalar_kit.py` lo hace). Después hay que volver a montar
el .glb (`recortar_tapado.sh`). La prenda recortada solo vale con la que la tapa: es para conjuntos que van siempre juntos.
Blender 5.x, modo fondo (por su BVH).
"""
import json
import os
import shutil
import sys

from mathutils import Vector
from mathutils.bvhtree import BVHTree


def cortar(d: dict, idx: list, campo: list) -> list:
    """Quita de la malla la parte donde `campo` (un valor por vértice) es positivo, PARTIENDO los triángulos que cruzan el cero. Añade a `d`
    los vértices nuevos (posición, normal, UV y pesos mezclados) y devuelve los índices que quedan."""
    hechos = {}

    def medio(a: int, b: int) -> int:
        k = (min(a, b), max(a, b))
        if k in hechos:
            return hechos[k]
        a, b = k
        t = min(max(campo[a] / (campo[a] - campo[b]), 0.0), 1.0)
        for que in ("pos", "nor", "uv"):
            d[que].append([x + (y - x) * t for x, y in zip(d[que][a], d[que][b])])
        pesos = {}
        for v, f in ((a, 1.0 - t), (b, t)):
            for h, w in zip(d["joints"][v], d["weights"][v]):
                pesos[h] = pesos.get(h, 0.0) + w * f
        mejores = sorted(pesos.items(), key=lambda q: -q[1])[:4]
        total = sum(w for _h, w in mejores) or 1.0
        mejores += [(0, 0.0)] * (4 - len(mejores))
        d["joints"].append([h for h, _w in mejores])
        d["weights"].append([w / total for _h, w in mejores])
        campo.append(0.0)
        hechos[k] = len(d["pos"]) - 1
        return hechos[k]

    queda = []
    for k in range(0, len(idx) - 2, 3):
        t = idx[k:k + 3]
        if max(campo[v] for v in t) <= 0.0:
            queda += t
            continue
        poli = []      # el trozo de fuera, recorriendo el triángulo en su orden
        for n in range(3):
            a, b = t[n], t[(n + 1) % 3]
            if campo[a] <= 0.0:
                poli.append(a)
            if (campo[a] < 0.0 < campo[b]) or (campo[b] < 0.0 < campo[a]):
                poli.append(medio(a, b))
        for n in range(1, len(poli) - 1):
            queda += [poli[0], poli[n], poli[n + 1]]
    return queda


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    rutas = [x for x in a if "=" not in x]
    op = {"fuera": 0.04, "dentro": 0.05, "anillos": 2}
    cajas = []
    for x in a:
        if x.startswith("caja="):
            cajas = json.loads(x[5:])
            cajas = cajas if cajas and isinstance(cajas[0], list) else [cajas]
        elif "=" in x:
            op[x.split("=")[0]] = float(x.split("=")[1])
    abajo = rutas[0]
    entera = abajo[:-5] + ".entera.json"
    if not os.path.exists(entera):
        shutil.copyfile(abajo, entera)
    d = json.load(open(entera))
    pos = [Vector(p) for p in d["pos"]]
    nor = [Vector(n) for n in d["nor"]]
    idx = d["idx"]
    vs, ts, ns = [], [], []
    for r in rutas[1:]:
        u = json.load(open(r[:-5] + ".entera.json" if os.path.exists(r[:-5] + ".entera.json") else r))
        base = len(vs)
        vs += [Vector(p) for p in u["pos"]]
        ns += [Vector(n) for n in u["nor"]]
        ts += [(base + u["idx"][k], base + u["idx"][k + 1], base + u["idx"][k + 2]) for k in range(0, len(u["idx"]) - 2, 3)]
    arbol = BVHTree.FromPolygons(vs, ts)

    def mira_igual(cara: int, n: Vector) -> bool:
        t = ts[cara]
        return (ns[t[0]] + ns[t[1]] + ns[t[2]]).normalized().dot(n) > 0.3

    tapado = [False] * len(pos)
    asoma = [False] * len(pos)
    for i, p in enumerate(pos):
        n = nor[i]
        if n.length < 0.5 or op["fuera"] <= 0.0:
            continue
        loc, _n, cara, _dist = arbol.ray_cast(p + n * 0.001, n, op["fuera"])
        if loc is not None and mira_igual(cara, n):
            tapado[i] = True
            continue
        loc, _n, cara, _dist = arbol.ray_cast(p - n * 0.001, -n, op["dentro"])
        if loc is not None and mira_igual(cara, n):
            asoma[i] = True
    # Los vértices vienen partidos por las costuras de UV: la vecindad se mira por posición.
    clave = {}
    grupo = []
    for p in pos:
        grupo.append(clave.setdefault((round(p.x, 5), round(p.y, 5), round(p.z, 5)), len(clave)))
    vecinos = [set() for _ in range(len(clave))]
    for k in range(0, len(idx) - 2, 3):
        g = [grupo[idx[k]], grupo[idx[k + 1]], grupo[idx[k + 2]]]
        for x in g:
            vecinos[x].update(g)
    tap_g = [False] * len(clave)
    aso_g = [False] * len(clave)
    for i in range(len(pos)):
        tap_g[grupo[i]] = tap_g[grupo[i]] or tapado[i]
        aso_g[grupo[i]] = aso_g[grupo[i]] or asoma[i]
    for _ in range(int(op["anillos"])):     # el borde de lo tapado se conserva: tela bajo el canto de la prenda de arriba
        tap_g = [tap_g[g] and all(tap_g[v] or aso_g[v] for v in vecinos[g]) for g in range(len(clave))]
    fuera_g = [tap_g[g] or aso_g[g] for g in range(len(clave))]
    # Lo tapado se alisa y se corta por su línea media: borde seguido, no a dientes de sierra (2/1/2027, tras la segunda revisión).
    tapa = [1.0 if f else 0.0 for f in fuera_g]
    for _ in range(4):
        tapa = [0.5 * tapa[g] + 0.5 * sum(tapa[v] for v in vecinos[g]) / max(len(vecinos[g]), 1) for g in range(len(clave))]
    nuevo = cortar(d, idx, [tapa[g] - 0.5 for g in grupo])
    for c in cajas:      # de Godot (Y arriba, +Z delante) a los ejes del kit (Z arriba, −Y delante); positivo = dentro de la caja
        nuevo = cortar(d, nuevo, [min(p[0] - c[0], c[3] - p[0], -p[2] - c[1], c[4] + p[2], p[1] - c[2], c[5] - p[1]) for p in d["pos"]])
    d["idx"] = nuevo
    json.dump(d, open(abajo, "w"))
    print("RECORTADA %s: %d de %d triángulos quitados (tapados por %s)" % (os.path.basename(abajo)[:-5], (len(idx) - len(nuevo)) // 3, len(idx) // 3,
                                                                           ", ".join(os.path.basename(r)[:-5] for r in rutas[1:])))


main()
