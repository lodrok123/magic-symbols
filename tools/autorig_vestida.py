"""Rig de un habitante generado YA VESTIDO (Meshy, tres vistas de la lámina de Pablo): cuerpo, cabeza y ropa en una sola malla (2/1/2027, mouras).

Mismo camino que tools/autorig_habitante_varon.py (esqueleto y pesos de jugadora_base: 65 huesos `mixamorig_*` + `headfront`; le valen los clips de la
jugadora). Lo propio es la FALDA: no hay piernas que medir debajo y los pesos del donante, que va en pantalón, la partirían en dos perneras.

blender -b --factory-startup --python tools/autorig_vestida.py -- <decimada.glb> <salida.glb> <rig.json> [<carpeta de capturas de prueba>]

rig.json (todo a alto 1,0 con los pies en z = 0; x > 0 es su izquierda, −y delante):
  "tronco", "extremidades", "mano_a_corazon", "umbral_cabeza": como las tablas de los otros autorig;
  "axila": [x, z] donde la manga se separa del costado, y "abre": cuánto se aleja de ahí hacia fuera el centro del hueco por unidad de alto;
  "falda": {"cintura", "bajo": alturas; "pierna": parte del peso del bajo que sigue a los muslos; "espinilla": parte que sigue a las espinillas;
            "reparto": media anchura de la mezcla izquierda/derecha; "bota": radio alrededor del eje de la pierna dentro del cual es bota y no falda,
            y "bota_alto": hasta qué altura sube la caña};
  "rigidas": [{"caja": [x0,y0,z0,x1,y1,z1], "hueso"}]: lo que cuelga del cinto y no se dobla (un martillo): toda la caja, con los pesos de su centro.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import autorig_jugadora_intermedia as ella  # noqa: E402
from autorig_tendera import rampa, riggear  # noqa: E402

C = {}
cuenta = {"brazo": 0, "falda": 0, "bota": 0, "rigida": 0}


def _brazo(n):
    return any(t in n for t in ("Arm", "Hand"))


def _pierna(n):
    return any(t in n for t in ("Leg", "Foot", "Toe"))


def _de_falda(x, z, pre):
    """Pesos de la falda: la cadera arriba y, hacia el bajo, cada vez más los muslos y las espinillas; el centro, a medias entre las dos piernas."""
    f = C["falda"]
    t = rampa(f["cintura"] - z, 0.0, f["cintura"] - f["bajo"])
    izq = rampa(x, -f["reparto"], f["reparto"])
    rodilla = C["extremidades"]["Leg"][2]
    e = f["espinilla"] * rampa(rodilla + 0.05 - z, 0.0, rodilla + 0.05 - f["bajo"])
    m = f["pierna"] * t
    w = {pre + "Hips": 1.0 - m - e}
    for lado, k in (("Left", izq), ("Right", 1.0 - izq)):
        w[pre + lado + "UpLeg"] = m * k
        w[pre + lado + "Leg"] = e * k
    return {n: v for n, v in w.items() if v > 1e-4}


def ajustar(p, color, w, pre):
    ext, f = C["extremidades"], C["falda"]
    x, lado = abs(p.x), "Left" if p.x > 0 else "Right"
    hombro, mano, axila = ext["Arm"], ext["Hand"], C["axila"]
    for r in C.get("rigidas", []):
        b = r["caja"]
        if b[0] <= p.x <= b[3] and b[1] <= p.y <= b[4] and b[2] <= p.z <= b[5]:
            cuenta["rigida"] += 1
            return {pre + r["hueso"]: 1.0} if "hueso" in r else _de_falda((b[0] + b[3]) / 2, (b[2] + b[5]) / 2, pre)
    # BRAZO: por debajo de la axila, lo de fuera del centro del hueco. Por encima, entra poco a poco a lo largo del eje del brazo.
    largo = ((mano[0] - hombro[0]) ** 2 + (mano[2] - hombro[2]) ** 2) ** 0.5
    eje = ((mano[0] - hombro[0]) / largo, (mano[2] - hombro[2]) / largo)
    s = (x - hombro[0]) * eje[0] + (p.z - hombro[2]) * eje[1]
    s_ax = (axila[0] - hombro[0]) * eje[0] + (axila[1] - hombro[2]) * eje[1]
    if p.z < C["tronco"]["Neck"][2]:
        es_tronco = p.z < axila[1] and x < axila[0] + (axila[1] - p.z) * C["abre"]
        t = 0.0 if es_tronco else rampa(s, s_ax - 0.015, s_ax + 0.06)
        if t > 0.0 or any(_brazo(n) for n in w):
            cuenta["brazo"] += 1
            tr = ella._quitar(w, _brazo, pre + ("Hips" if p.z < 0.56 else ("Spine1" if p.z < axila[1] else lado + "Shoulder")))
            br = ella._quitar(w, lambda n: not _brazo(n), pre + lado + ("Arm" if s < 0.5 * largo else ("ForeArm" if s < largo else "Hand")))
            w = {}
            for pesos, k in ((tr, 1.0 - t), (br, t)):
                for n, v in pesos.items():
                    if k * v > 1e-4:
                        w[n] = w.get(n, 0.0) + k * v
        if t > 0.5:
            return w
        # Nada del tronco sigue a la cabeza (el cuello de la camisa es ropa, no nuca).
        if p.z < C["umbral_cabeza"][0] - 0.005:
            w = ella._quitar(w, lambda n: n == pre + "Head" or n == "headfront", pre + "Spine2")
    # BOTA: la caña y el pie siguen a la espinilla y al pie, aunque estén dentro de la falda.
    pierna = ext["Leg"]
    pie = ext["Foot"]
    k = rampa(p.z, pie[2], pierna[2])
    cx, cy = pie[0] + (pierna[0] - pie[0]) * k, pie[1] + (pierna[1] - pie[1]) * k
    # Cerca del bajo manda la distancia al eje: el volante más caído queda por debajo de «bajo» y, tomado por bota, salía en púa al dar el paso.
    if p.z < f["bajo"] - 0.035 or (p.z < f["bota_alto"] and ((x - cx) ** 2 + (p.y - cy) ** 2) ** 0.5 < f["bota"]):
        cuenta["bota"] += 1
        w = ella._quitar(w, lambda n: not _pierna(n) or lado not in n or n == pre + lado + "UpLeg", pre + lado + ("Leg" if p.z > 0.06 else "Foot"))
        if p.z > pie[2] + 0.03:
            return {pre + lado + "Leg": 1.0}
        return w
    if p.z < f["cintura"]:
        cuenta["falda"] += 1
        return _de_falda(p.x, p.z, pre)
    if p.z < f["cintura"] + 0.08:      # el cinto: nada sigue a las piernas
        w = ella._quitar(w, _pierna, pre + "Hips")
        t = rampa(p.z, f["cintura"], f["cintura"] + 0.08)
        res = {n: v * t for n, v in w.items()}
        res[pre + "Hips"] = res.get(pre + "Hips", 0.0) + 1.0 - t
        return res
    return ella._quitar(w, _pierna, pre + "Spine")


def antes_de_exportar(obj, rig):
    for m in obj.data.materials:
        m.name = C["material"]


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    C.update(json.load(open(a[2], encoding="utf-8")))
    ella.TRONCO = {n: tuple(v) for n, v in C["tronco"].items()}
    ella.EXTREMIDADES = {n: tuple(v) for n, v in C["extremidades"].items()}
    ella.MANO_A_CORAZON = tuple(C["mano_a_corazon"])
    riggear(a[0], a[1], C["nombre"], ella.TRONCO, ella.EXTREMIDADES, tuple(C["umbral_cabeza"]), ajustar, clips_base=(),
            donante_glb="arte/modelos/jugadora_base.glb", corte_donante=None, alto_destino=1.0, encajar_fn=ella.encajar,
            textura_max=int(C.get("textura", 4096)), escala_final=None if len(a) > 3 else ella.ALTO_GLB, antes_de_exportar=antes_de_exportar)
    print("vértices: " + ", ".join("%s %d" % kv for kv in cuenta.items()))
    if len(a) > 3:
        ella.capturas(a[3])


if __name__ == "__main__":
    main()
