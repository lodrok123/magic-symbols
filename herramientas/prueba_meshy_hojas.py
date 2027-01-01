#!/usr/bin/env python3
"""Prueba de arte/meshy/meshy_hojas.py contra un servidor falso en 127.0.0.1. No habla con Meshy ni gasta nada.

  python herramientas/prueba_meshy_hojas.py
"""
from __future__ import annotations

import base64
import contextlib
import importlib.util
import io
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[1]
GUION = RAIZ / "arte" / "meshy" / "meshy_hojas.py"
CLAVE = "msy_clave_de_prueba_1234567890"
GLB = b"glTF" + struct.pack("<II", 2, 12 + 64) + b"x" * 64
FIRMA = "firma-secreta-de-la-url"

hechas = 0
fallos: list[str] = []


def comprobar(condicion: bool, que: str, detalle: str = "") -> None:
    global hechas
    hechas += 1
    if not condicion:
        fallos.append(que)
        print(f"FALLO: {que}\n{detalle[-1500:]}")


class Servidor:
    """Guarda lo que recibe y responde según `post`, `get`, `estados`, `saldo`, `glb`."""

    def __init__(self):
        yo = self

        class Manejador(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def responder(self, estado, cuerpo, cabeceras=(), declarado=None):
                datos = cuerpo if isinstance(cuerpo, bytes) else json.dumps(cuerpo).encode()
                self.send_response(estado)
                self.send_header("Content-Length", str(len(datos) if declarado is None else declarado))
                self.send_header("Retry-After", "0")
                for k, v in cabeceras:
                    self.send_header(k, v)
                self.end_headers()
                self.wfile.write(datos)

            def do_POST(self):
                cuerpo = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                yo.pedidos.append(("POST", self.path, self.headers.get("Authorization"), cuerpo))
                que = yo.post.pop(0) if yo.post else 202
                if que == "corte":
                    self.close_connection = True
                elif que == 202:
                    yo.creadas += 1
                    self.responder(202, {"id": f"tarea-{yo.creadas}", "status": "PENDING"})
                else:
                    estado, codigo = que
                    self.responder(estado, {"type": "x", "code": codigo, "message": f"mensaje de {codigo}"})

            def do_GET(self):
                yo.pedidos.append(("GET", self.path, self.headers.get("Authorization"), None))
                base = f"http://127.0.0.1:{yo.puerto}"
                if self.path.startswith("/descarga/"):
                    if "png" in self.path:
                        self.responder(200, b"\x89PNG miniatura")
                    elif yo.glb == "corto":  # anuncia más de lo que manda
                        self.close_connection = True
                        self.responder(200, GLB[:30], declarado=len(GLB))
                    else:
                        self.responder(200, GLB[:30] if yo.glb == "cortado" else GLB)
                    return
                if yo.get:
                    que = yo.get.pop(0)
                    if que == "redirige":
                        self.responder(302, b"", [("Location", f"http://localhost:{yo.puerto}/ajeno")])
                    else:
                        estado, codigo = que
                        self.responder(estado, {"code": codigo, "message": f"mensaje de {codigo}"})
                    return
                if self.path == "/openapi/v2/balance":
                    self.responder(200, {"balance": yo.saldo, "monthly_credits": yo.saldo, "permanent_credits": 0,
                                         "monthly_resets_at": None})
                    return
                estado = yo.estados.pop(0) if len(yo.estados) > 1 else yo.estados[0]
                bien, mal = estado == "SUCCEEDED", estado == "FAILED"
                self.responder(200, {
                    "id": self.path.rsplit("/", 1)[1], "status": estado, "progress": 100 if bien else 40,
                    "preceding_tasks": 1 if estado == "PENDING" else 0,
                    "consumed_credits": 0 if mal else 35,
                    "task_error": {"code": "invalid_input", "message": "no hay objetos"} if mal else None,
                    "output": {"model_urls": {"glb": f"{base}/descarga/m.glb?firma={FIRMA}"},
                               "thumbnail_url": f"{base}/descarga/m.png?firma={FIRMA}"} if bien else None,
                })

        self.http = ThreadingHTTPServer(("127.0.0.1", 0), Manejador)
        self.puerto = self.http.server_address[1]
        self.reiniciar()
        threading.Thread(target=self.http.serve_forever, kwargs={"poll_interval": 0.05}, daemon=True).start()

    def reiniciar(self):
        self.pedidos, self.post, self.get, self.estados = [], [], [], ["SUCCEEDED"]
        self.saldo, self.glb, self.creadas = 1000, "bien", 0

    def cuantos(self, metodo, trozo=""):
        return sum(1 for m, ruta, _, _ in self.pedidos if m == metodo and trozo in ruta)


class Caso:
    """Carpetas propias y el servidor limpio; todo lo que sale por pantalla se acumula."""

    todas_las_salidas: list[str] = []
    todas_las_carpetas: list[Path] = []

    def __init__(self, servidor: Servidor, raiz: Path, nombre: str):
        servidor.reiniciar()
        self.servidor = servidor
        self.dir = raiz / nombre
        self.dir.mkdir()
        self.salida = self.dir / "salida"
        self.imagen = self.dir / "hoja.png"
        Image.new("RGB", (200, 100), (10, 20, 30)).save(self.imagen)
        (self.dir / "hoja.txt").write_text("# piezas\nroca\nseta  # la roja\n\ntronco\n", encoding="utf-8")
        separador = self.dir / "separador.py"
        separador.write_text(
            "import json, os, sys\nfrom pathlib import Path\n"
            f"Path({str(self.dir / 'separado.json')!r}).write_text(json.dumps("
            "{'args': sys.argv[1:], 'clave': os.environ.get('MESHY_API_KEY')}))\n"
            "sys.exit(int(os.environ.get('SEPARADOR_FALLA', '0')))\n", encoding="utf-8")
        self.entorno = {**os.environ, "MESHY_API_BASE": f"http://127.0.0.1:{servidor.puerto}", "MESHY_API_KEY": CLAVE,
                        "MESHY_HOJAS_SALIDA": str(self.salida), "MESHY_HOJAS_CLAVE": str(self.dir / "clave.txt"),
                        "MESHY_HOJAS_SEPARADOR": str(separador), "MESHY_HOJAS_ESPERA": "0.001",
                        "NO_PROXY": "*", "PYTHONIOENCODING": "utf-8", "PYTHONDONTWRITEBYTECODE": "1"}
        Caso.todas_las_carpetas.append(self.salida)

    def correr(self, *args, **entorno) -> tuple[int, str]:
        r = subprocess.run([sys.executable, str(GUION), *map(str, args)], env={**self.entorno, **entorno},
                           capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=60)
        texto = r.stdout + r.stderr
        Caso.todas_las_salidas.append(texto)
        comprobar("Traceback" not in texto, f"sin traceback en {args[0]} ({self.dir.name})", texto)
        return r.returncode, texto

    def enviar(self, *extra, **entorno):
        return self.correr("enviar", self.imagen, *extra, **entorno)

    def tarea(self, hoja="hoja") -> dict:
        ruta = self.salida / hoja / "tarea.json"
        return json.loads(ruta.read_text(encoding="utf-8")) if ruta.is_file() else {}


def pruebas(s: Servidor, raiz: Path) -> None:
    c = Caso(s, raiz, "ensayo")
    codigo, texto = c.enviar()
    comprobar(codigo == 0 and "ENSAYO" in texto and "--gastar" in texto, "el ensayo acaba bien y dice cómo enviar", texto)
    comprobar("35 créditos (11.7 por pieza)" in texto, "coste 8k: 35 créditos", texto)
    comprobar(not s.pedidos, "el ensayo no hace ninguna petición")
    comprobar(not c.salida.exists(), "el ensayo no escribe nada")
    codigo, texto = c.enviar("--textura", "2k", "--geometria", "4k")
    comprobar("35 créditos" in texto, "coste 2k + geometría 4k: 35", texto)
    codigo, texto = c.enviar("--piezas", "a,a")
    comprobar(codigo == 1 and "repetidos" in texto, "rechaza ids repetidos", texto)
    codigo, texto = c.enviar("--piezas", "Roca")
    comprobar(codigo == 1 and "no válidos" in texto, "rechaza ids con mayúsculas", texto)
    codigo, texto = c.correr("enviar", c.dir, "--piezas", "a")
    comprobar(codigo == 1 and "carpeta" in texto, "con carpeta no vale --piezas", texto)

    c = Caso(s, raiz, "normal")
    s.estados = ["PENDING", "IN_PROGRESS", "SUCCEEDED"]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 0, "envío normal acaba bien", texto)
    posts = [p for p in s.pedidos if p[0] == "POST"]
    esperado = {
        "image_url": "data:image/png;base64," + base64.b64encode(c.imagen.read_bytes()).decode(),
        "ai_model": "latest", "geometry_resolution": "standard", "should_texture": True, "texture_model": "meshy-7",
        "texture_resolution": "8k", "enable_pbr": True, "should_remesh": False, "image_enhancement": True,
        "target_formats": ["glb"],
    }
    comprobar(len(posts) == 1 and posts[0][1] == "/openapi/v2/image-to-3d" and posts[0][3] == esperado,
              "el POST lleva exactamente el cuerpo esperado", str([p[:2] for p in posts]))
    comprobar(bool(posts) and posts[0][2] == f"Bearer {CLAVE}", "el POST va autorizado")
    descargas = [p for p in s.pedidos if p[1].startswith("/descarga/")]
    comprobar(len(descargas) == 2 and all(p[2] is None for p in descargas), "las URL firmadas van sin Authorization",
              str([(p[1], p[2] is not None) for p in descargas]))
    comprobar("PENDING" in texto and "IN_PROGRESS" in texto and "SUCCEEDED" in texto, "muestra el progreso", texto)
    glb = c.salida / "hoja" / "hoja.glb"
    comprobar(glb.is_file() and glb.read_bytes() == GLB, "el GLB queda descargado entero")
    comprobar((c.salida / "hoja" / "hoja_meshy.png").is_file(), "guarda la miniatura")
    comprobar((c.salida / ".gdignore").is_file(), "crea .gdignore")
    t = c.tarea()
    comprobar(t.get("id") == "tarea-1" and t.get("estado") == "SUCCEEDED" and t.get("consumed_credits") == 35, "tarea.json",
              str(t))
    registro = (c.salida / "registro.csv").read_text(encoding="utf-8-sig").splitlines()
    comprobar(len(registro) == 2 and "tarea-1" in registro[1], "una línea en registro.csv", str(registro))
    separado = json.loads((c.dir / "separado.json").read_text()) if (c.dir / "separado.json").is_file() else {}
    comprobar(separado.get("args") == ["ver", str(glb), "--nombres", "roca,seta,tronco"], "llama al separador", str(separado))
    comprobar(separado.get("clave") is None, "el separador no recibe la clave")
    comprobar("--entero" in texto and "hoja_ver.png" in texto, "dice los pasos que quedan", texto)
    codigo, texto = c.correr("estado")
    comprobar("SUCCEEDED" in texto and "35" in texto, "estado enseña la tabla", texto)

    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 1 and s.cuantos("POST") == 1, "no reenvía dos veces la misma hoja", texto)
    codigo, texto = c.enviar("--gastar", "--otra")
    comprobar(codigo == 0 and s.cuantos("POST") == 2, "--otra sí reenvía", texto)
    comprobar(c.tarea().get("id") == "tarea-1" and c.tarea("hoja_2").get("id") == "tarea-2", "--otra conserva la anterior")
    comprobar((c.salida / "hoja_2" / "hoja_2.glb").is_file(), "la segunda usa el sufijo en sus archivos")

    c = Caso(s, raiz, "recoger")
    codigo, texto = c.enviar("--gastar", "--sin-esperar")
    comprobar(codigo == 0 and s.cuantos("GET", "/tasks/") == 0 and c.tarea().get("estado") == "PENDING",
              "--sin-esperar no espera", texto)
    codigo, texto = c.correr("recoger")
    comprobar(codigo == 0 and (c.salida / "hoja" / "hoja.glb").is_file() and s.cuantos("POST") == 1, "recoger retoma", texto)
    codigo, texto = c.correr("recoger", "hoja")
    comprobar("nada pendiente" in texto, "recoger no repite lo ya bajado", texto)

    c = Caso(s, raiz, "saldo")
    s.saldo = 34
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 1 and s.cuantos("POST") == 0 and "No llega" in texto, "saldo insuficiente no hace POST", texto)
    codigo, texto = c.correr("saldo")
    comprobar(codigo == 0 and "34" in texto and "sin fecha" in texto, "orden saldo", texto)

    c = Caso(s, raiz, "402")
    s.post = [(402, "insufficient_credits")]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 1 and s.cuantos("POST") == 1 and "insufficient_credits" in texto
              and "mensaje de insufficient_credits" in texto, "402 con code y message", texto)
    comprobar(c.tarea().get("estado") == "RECHAZADA", "402 queda como rechazada", str(c.tarea()))
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 0 and s.cuantos("POST") == 2, "tras un 402 se puede reenviar", texto)

    c = Caso(s, raiz, "401")
    s.get = [(401, "api_key_invalid")]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 1 and s.cuantos("POST") == 0 and "api_key_invalid" in texto and s.cuantos("GET") == 1,
              "401 se explica y no se reintenta", texto)

    c = Caso(s, raiz, "failed")
    s.estados = ["FAILED"]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 1 and c.tarea().get("estado") == "FAILED" and "no hay objetos" in c.tarea().get("error", ""),
              "FAILED queda anotada", texto)
    s.estados = ["SUCCEEDED"]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 0 and s.cuantos("POST") == 2 and c.tarea("hoja_2").get("estado") == "SUCCEEDED",
              "tras FAILED se puede reenviar", texto)

    for nombre, que in (("500", (500, "internal_error")), ("corte", "corte")):
        c = Caso(s, raiz, "dudoso_" + nombre)
        s.post = [que]
        codigo, texto = c.enviar("--gastar")
        comprobar(codigo == 1 and s.cuantos("POST") == 1 and c.tarea().get("estado") == "DUDOSO" and "web de Meshy" in texto,
                  f"{nombre} en el POST: dudoso y un solo POST", texto)
        codigo, texto = c.enviar("--gastar")
        comprobar(codigo == 1 and s.cuantos("POST") == 1, f"una dudosa ({nombre}) no se reenvía sin --otra", texto)

    c = Caso(s, raiz, "429")
    s.post = [(429, "rate_limit_exceeded"), (429, "account_busy")]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 0 and s.cuantos("POST") == 3, "429 de ritmo sí reintenta", texto)

    c = Caso(s, raiz, "get500")
    s.get = [(500, "internal_error"), (503, "service_unavailable")]
    codigo, texto = c.enviar("--gastar")
    comprobar(codigo == 0 and s.cuantos("GET", "balance") == 3, "GET con 5xx reintenta", texto)

    for modo in ("cortado", "corto"):
        c = Caso(s, raiz, "glb_" + modo)
        s.glb = modo
        codigo, texto = c.enviar("--gastar")
        carpeta = c.salida / "hoja"
        comprobar(codigo == 1 and not (carpeta / "hoja.glb").exists() and not list(carpeta.glob("*.part")),
                  f"GLB {modo} se rechaza", texto)
        s.glb = "bien"
        codigo, texto = c.correr("recoger")
        comprobar(codigo == 0 and (carpeta / "hoja.glb").is_file() and s.cuantos("POST") == 1,
                  f"tras el GLB {modo}, recoger lo baja sin pagar", texto)

    c = Caso(s, raiz, "separador_falla")
    codigo, texto = c.enviar("--gastar", SEPARADOR_FALLA="1")
    comprobar(codigo == 0 and "a salvo" in texto and (c.salida / "hoja" / "hoja.glb").is_file()
              and c.tarea().get("estado") == "SUCCEEDED", "si falla el separador no se pierde nada", texto)

    c = Caso(s, raiz, "otro_host")
    codigo, texto = c.enviar("--gastar", MESHY_API_BASE="http://example.invalid")
    comprobar(codigo == 1 and "solo puede apuntar a 127.0.0.1" in texto and not s.pedidos, "otro host se rechaza", texto)
    codigo, texto = c.correr("saldo", MESHY_API_BASE=f"http://127.0.0.1:{s.puerto}@example.invalid")
    comprobar(codigo == 1 and "solo puede apuntar" in texto, "host disfrazado se rechaza", texto)

    c = Caso(s, raiz, "redireccion")
    s.get = ["redirige"]
    codigo, texto = c.correr("saldo")
    comprobar(codigo == 1 and s.cuantos("GET", "ajeno") == 0, "la API no sigue redirecciones con la clave", texto)

    c = Caso(s, raiz, "caja")
    im = Image.new("RGB", (200, 100), (0, 0, 0))
    im.paste((255, 0, 0), (50, 20, 110, 80))
    im.save(c.imagen)
    codigo, texto = c.enviar("--gastar", "--caja", "50,20,110,80")
    cuerpos = [p[3] for p in s.pedidos if p[0] == "POST"]
    if cuerpos:
        enviada = Image.open(io.BytesIO(base64.b64decode(cuerpos[0]["image_url"].split(",", 1)[1])))
        comprobar(enviada.size == (60, 60) and enviada.getcolors() == [(3600, (255, 0, 0))], "--caja recorta bien")
    else:
        comprobar(False, "--caja envía", texto)
    codigo, texto = c.enviar("--caja", "0,0,300,50")
    comprobar(codigo == 1 and "se sale" in texto, "caja fuera de la imagen", texto)


def prueba_clave(raiz: Path) -> None:
    """La orden `clave` se prueba importando: getpass lee de la consola y no se le puede meter por una tubería."""
    archivo = raiz / "perfil" / ".meshy" / "clave.txt"
    os.environ["MESHY_HOJAS_CLAVE"] = str(archivo)
    os.environ.pop("MESHY_API_KEY", None)
    sys.dont_write_bytecode = True
    spec = importlib.util.spec_from_file_location("meshy_hojas", GUION)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    salida = io.StringIO()
    with contextlib.redirect_stdout(salida):
        m.getpass.getpass = lambda _: f"  {CLAVE}\n"
        codigo = m.cmd_clave(None)
    Caso.todas_las_salidas.append(salida.getvalue())
    comprobar(codigo == 0 and archivo.read_text(encoding="utf-8") == CLAVE and m.leer_clave() == CLAVE, "clave guarda y lee")
    os.environ["MESHY_API_KEY"] = "otra"
    comprobar(m.leer_clave() == "otra", "la variable de entorno manda sobre el archivo")
    m.getpass.getpass = lambda _: "   "
    try:
        m.cmd_clave(None)
        comprobar(False, "clave vacía no se guarda")
    except m.Fallo:
        comprobar(archivo.read_text(encoding="utf-8") == CLAVE, "clave vacía no se guarda")


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    raiz = Path(tempfile.mkdtemp(prefix="meshy_prueba_"))
    servidor = Servidor()
    try:
        pruebas(servidor, raiz)
        prueba_clave(raiz)
        comprobar(not any(CLAVE in t for t in Caso.todas_las_salidas), "la clave no sale por pantalla")
        archivos = [p for d in Caso.todas_las_carpetas if d.is_dir() for p in d.rglob("*") if p.is_file()]
        comprobar(bool(archivos) and not any(CLAVE.encode() in p.read_bytes() for p in archivos),
                  "la clave no queda en la carpeta de trabajo")
        comprobar(not any(FIRMA in t for t in Caso.todas_las_salidas)
                  and not any(FIRMA.encode() in p.read_bytes() for p in archivos), "las URL firmadas ni se imprimen ni se guardan")
    finally:
        servidor.http.shutdown()
        shutil.rmtree(raiz, ignore_errors=True)
    if fallos:
        print(f"FALLAN {len(fallos)} de {hechas} comprobaciones")
        return 1
    print(f"OK {hechas} comprobaciones")
    return 0


if __name__ == "__main__":
    sys.exit(main())
