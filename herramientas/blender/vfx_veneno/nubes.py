# El surtidor de gas de la seta. El humo ya no son mallas: sus hojas de fotogramas salen de `humo_sim.py`.
import math
import random
from mathutils import Vector
import comun as c


def chorro(semilla=12):
    """Surtidor de 1 u: nace fino en el origen y va hacia -Y (+Z en el juego) abriéndose en un cono retorcido de boca deshecha."""
    rng = random.Random(semilla)
    n = 40
    pts, radios = [], []
    for i in range(n + 1):
        u = i / n
        pts.append(Vector((0.030 * math.sin(u * 7.0) * u, -u, 0.022 * math.sin(u * 9.0 + 1.0) * u)))
        radios.append(0.014 + 0.125 * u ** 1.15)
    ob = c.tubo('chorro', pts, radios, 28, lambda i, a: 1.0 + 0.30 * (i / n) * math.cos(4 * a + i * 0.33) + 0.14 * (i / n) * math.cos(7 * a - i * 0.21))
    oc = c.ao(ob, 0.10, 12)

    def fn(i, co, nn):
        u = min(max(-co.y, 0.0), 1.0)
        return (1.0 - u, oc[i], rng.random(), 1.0)
    c.colorea(ob, fn)
    return [ob]


PIEZAS = {
    'chorro': (chorro, True),
}