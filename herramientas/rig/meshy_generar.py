"""GENERA un modelo 3D en Meshy a partir de una o varias imágenes, por su API, y baja el .glb.

    python3 herramientas/rig/meshy_generar.py <salida.glb> <imagen> [<imagen> ...] [--caras N] [--inteligente N] [--pose a-pose] [--textura 4k] [--sin-textura]

Una imagen: «image to 3D». De dos a cuatro (frente, lado, espalda): «multi-image to 3D», todas del mismo objeto.
`--caras N`: Meshy rehace la malla a unos N triángulos (una prenda: 20000). Sin ello baja la malla densa, que es lo que quiere
`decimar_por_zonas.py` para un cuerpo. `--pose a-pose` solo para personajes.
`--inteligente N` (1/1/2027): «Smart Topology», el modelo con el que Pablo sacó las doce cabezas de una lámina en la web de Meshy
(«por smart topology y 25k»). Es OTRO modelo de generación, no un rehacer de la malla densa: `meshy-t3`, de caras cuadradas, de 100 a
25 000 (el .glb las trae partidas en triángulos: el doble). Cuesta 20 créditos con textura en vez de 30. Solo con UNA imagen.
OJO: su hermano barato `meshy-t2.5` (triángulos, 15 créditos) NO vale para una lámina de caras: las separa, pero planas, como un
relieve de 4 cm (probado el 1/1/2027 con las doce de mujer; 15 créditos tirados). Con `meshy-t3`, PROBADO el 1/1/2027 con esa misma
lámina: doce cabezas separadas y con volumen (24 cm de fondo), como las de la web (`arte/meshy/entrada/cabezas_mujer/LEEME.md`).

La clave: en una sesión de la nube la pone el entorno (un «network secret» para api.meshy.ai; el guion no la ve). En un ordenador,
en la variable MESHY_API_KEY. Cada modelo con textura cuesta 30 créditos de la cuenta (1/1/2027, modelo «latest»).

`--textura 2k|4k|8k` (1/1/2027): el lado de la textura. Sin ello, 2k (2048). **4k cuesta lo mismo que 2k** (30 créditos) y 8k, 35
(docs.meshy.ai, precios del 1/1/2027). Para un LOTE de muchas piezas es lo que manda: la textura es UNA para todo el lote, y con trece
piezas a 2k tocan a unos 570 px cada una; a 4k, al doble.
Imprime el id de la tarea nada más lanzarla: si el guion se corta, `--seguir <id> [--varias]` la retoma sin volver a pagar.
"""
import base64
import json
import mimetypes
import os
import subprocess
import sys
import tempfile
import time

API = "https://api.meshy.ai/openapi/v1/"


def llamar(ruta: str, cuerpo: dict | None = None) -> dict:
    orden = ["curl", "-sS", "-m", "120", API + ruta]
    if os.environ.get("MESHY_API_KEY"):
        orden += ["-H", "Authorization: Bearer " + os.environ["MESHY_API_KEY"]]
    temporal = None
    if cuerpo is not None:
        # Por archivo y no por argumento: tres imágenes en base64 no caben en una línea de órdenes.
        temporal = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
        json.dump(cuerpo, temporal)
        temporal.close()
        orden += ["-H", "Content-Type: application/json", "--data-binary", "@" + temporal.name]
    try:
        salida = subprocess.run(orden, capture_output=True, text=True, check=True).stdout
    finally:
        if temporal is not None:
            os.unlink(temporal.name)
    try:
        return json.loads(salida)
    except json.JSONDecodeError:
        sys.exit("Meshy no contestó json: " + salida[:400])


def como_dato(ruta: str) -> str:
    tipo = mimetypes.guess_type(ruta)[0] or "image/png"
    with open(ruta, "rb") as f:
        return "data:%s;base64,%s" % (tipo, base64.b64encode(f.read()).decode())


def main() -> None:
    a = sys.argv[1:]
    opciones = {"caras": 0, "inteligente": 0, "pose": "", "textura": True, "seguir": "", "varias": False, "lado_textura": ""}
    resto = []
    i = 0
    while i < len(a):
        if a[i] == "--caras":
            opciones["caras"] = int(a[i + 1]); i += 2
        elif a[i] == "--inteligente":
            opciones["inteligente"] = int(a[i + 1]); i += 2
        elif a[i] == "--pose":
            opciones["pose"] = a[i + 1]; i += 2
        elif a[i] == "--seguir":
            opciones["seguir"] = a[i + 1]; i += 2
        elif a[i] == "--textura":
            opciones["lado_textura"] = a[i + 1]; i += 2
        elif a[i] == "--sin-textura":
            opciones["textura"] = False; i += 1
        elif a[i] == "--varias":
            opciones["varias"] = True; i += 1
        else:
            resto.append(a[i]); i += 1
    if not resto or (len(resto) < 2 and not opciones["seguir"]):
        sys.exit(__doc__)
    salida, imagenes = resto[0], resto[1:]
    varias = len(imagenes) > 1 or opciones["varias"]
    extremo = "multi-image-to-3d" if varias else "image-to-3d"
    if opciones["inteligente"] > 0 and (varias or opciones["caras"] > 0):
        sys.exit("--inteligente es para UNA imagen y no va con --caras (no rehace una malla densa: la genera ya a esas caras).")
    tarea = opciones["seguir"]
    if not tarea:
        cuerpo = {"ai_model": "latest", "should_texture": opciones["textura"], "enable_pbr": True, "topology": "triangle",
                  "should_remesh": opciones["caras"] > 0}
        if opciones["caras"] > 0:
            cuerpo["target_polycount"] = opciones["caras"]
        if opciones["inteligente"] > 0:
            cuerpo.update({"ai_model": "meshy-t3", "model_type": "smart-topology", "topology": "quad",
                           "target_polycount": opciones["inteligente"], "should_remesh": False})
        if opciones["pose"]:
            cuerpo["pose_mode"] = opciones["pose"]
        if opciones["lado_textura"] and opciones["textura"]:
            cuerpo["texture_resolution"] = opciones["lado_textura"]
        if varias:
            cuerpo["image_urls"] = [como_dato(r) for r in imagenes]
        else:
            cuerpo["image_url"] = como_dato(imagenes[0])
        r = llamar(extremo, cuerpo)
        tarea = r.get("result", "")
        if not tarea:
            sys.exit("Meshy no aceptó la tarea: " + json.dumps(r)[:600])
        print("TAREA %s %s" % (extremo, tarea), flush=True)
    ultimo = -1
    while True:
        r = llamar(extremo + "/" + tarea)
        estado = r.get("status", "?")
        if r.get("progress", 0) != ultimo:
            ultimo = r.get("progress", 0)
            print("  %s %s%%" % (estado, ultimo), flush=True)
        if estado == "SUCCEEDED":
            break
        if estado in ("FAILED", "CANCELED", "EXPIRED", "?"):
            sys.exit("Meshy: %s %s" % (estado, json.dumps(r.get("task_error", r))[:400]))
        time.sleep(10)
    os.makedirs(os.path.dirname(os.path.abspath(salida)), exist_ok=True)
    subprocess.run(["curl", "-sS", "-L", "-m", "600", "-o", salida, r["model_urls"]["glb"]], check=True)
    print("HECHO %s (%d KB)" % (salida, os.path.getsize(salida) // 1024))


if __name__ == "__main__":
    main()
