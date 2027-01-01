#!/usr/bin/env python3
"""HOJAS A MESHY. Manda una lámina ENTERA (3-9 objetos separados) a Meshy, espera, baja el GLB y lo pasa a recibir_assets.py.

POR QUÉ LA HOJA ENTERA: una generación cuesta lo mismo con un objeto que con varios.

  MESHY_HOJA.cmd clave                        guarda la clave de la API (no se ve al escribirla)
  MESHY_HOJA.cmd saldo
  MESHY_HOJA.cmd enviar lamina.png            ENSAYO: valida y dice lo que costaría; no manda nada
  MESHY_HOJA.cmd enviar lamina.png --gastar   manda, espera, descarga y separa
  MESHY_HOJA.cmd recoger [hoja]               retoma lo pendiente (si se cerró la ventana)
  MESHY_HOJA.cmd estado

Las piezas salen de --piezas a,b,c o de `lamina.txt` al lado de la imagen (un id por línea; # comenta).
Todo queda en output/meshy/<hoja>/. La clave sale de MESHY_API_KEY o de %USERPROFILE%\\.meshy\\clave.txt.
"""
from __future__ import annotations

import argparse
import base64
import csv
import getpass
import http.client
import io
import json
import os
import re
import struct
import subprocess
import sys
import time
import unicodedata
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path
from urllib.parse import urlsplit

from PIL import Image

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
# Las variables MESHY_HOJAS_* existen para la prueba: así no escribe en el repo ni en el perfil, ni espera de verdad.
SALIDA = Path(os.environ.get("MESHY_HOJAS_SALIDA") or RAIZ / "output" / "meshy")
ARCHIVO_CLAVE = Path(os.environ.get("MESHY_HOJAS_CLAVE") or Path.home() / ".meshy" / "clave.txt")
SEPARADOR = Path(os.environ.get("MESHY_HOJAS_SEPARADOR") or AQUI / "recibir_assets.py")
FACTOR_ESPERA = float(os.environ.get("MESHY_HOJAS_ESPERA") or 1)
PIEZAS = AQUI / "piezas"

# precios de docs.meshy.ai/en/api/pricing, 31/12/2026
CREDITOS_MALLA = 20
CREDITOS_TEXTURA = {"2k": 10, "4k": 10, "8k": 15}
CREDITOS_GEOMETRIA = {"standard": 0, "2k": 5, "4k": 5}

MAX_BYTES = 20_000_000
MAX_PIXELES = 178_956_970
LADO_MINIMO = 32
TOPE_ESPERA = 30 * 60
INTENTOS = 6
FINALES = ("SUCCEEDED", "FAILED", "CANCELED")
# Con una tarea en cualquier otro estado, reenviar la hoja podría ser pagarla dos veces.
SE_PUEDE_REENVIAR = ("FAILED", "CANCELED", "RECHAZADA")
FORMATOS = {"PNG": "image/png", "JPEG": "image/jpeg", "MPO": "image/jpeg", "WEBP": "image/webp"}
EXTENSIONES = (".png", ".jpg", ".jpeg", ".webp")

Image.MAX_IMAGE_PIXELS = None  # el límite lo pone MAX_PIXELES, con un mensaje claro


class Fallo(Exception):
    pass


class ErrorApi(Fallo):
    def __init__(self, mensaje: str, estado: int, codigo: str):
        super().__init__(mensaje)
        self.estado = estado
        self.codigo = codigo


def esperar(segundos: float) -> None:
    time.sleep(max(0.0, segundos * FACTOR_ESPERA))


def ahora() -> str:
    return datetime.now().isoformat(timespec="seconds")


def corta(ruta: Path) -> str:
    try:
        return str(ruta.relative_to(RAIZ))
    except ValueError:
        return str(ruta)


# ================================================================================================================ clave y red
def limpiar_clave(texto: str) -> str:
    clave = texto.strip()
    # Con un salto de línea o un carácter raro, http.client metería la clave entera en el texto de su excepción.
    if clave and not re.fullmatch(r"[!-~]+", clave):
        raise Fallo("La clave tiene espacios o caracteres raros. Guárdala otra vez: MESHY_HOJA.cmd clave")
    return clave


def leer_clave() -> str:
    clave = limpiar_clave(os.environ.get("MESHY_API_KEY", ""))
    if not clave and ARCHIVO_CLAVE.is_file():
        clave = limpiar_clave(ARCHIVO_CLAVE.read_text(encoding="utf-8-sig"))
    if not clave:
        raise Fallo("Falta la clave de Meshy. Guárdala con: MESHY_HOJA.cmd clave")
    return clave


def base_api() -> str:
    base = os.environ.get("MESHY_API_BASE")
    if not base:
        return "https://api.meshy.ai"
    if not re.fullmatch(r"https?://127\.0\.0\.1(:\d+)?/?", base):
        raise Fallo("MESHY_API_BASE solo puede apuntar a 127.0.0.1 (es para las pruebas). Quítala.")
    return base.rstrip("/")


def url_segura(url: str) -> bool:
    partes = urlsplit(url)
    if partes.scheme == "https":
        return True
    return partes.scheme == "http" and re.fullmatch(r"127\.0\.0\.1(:\d+)?", partes.netloc) is not None


class SinRedirecciones(urllib.request.HTTPRedirectHandler):
    """Para la API: seguir una redirección llevaría la cabecera Authorization a donde diga el otro."""

    def redirect_request(self, *args):
        return None


class RedireccionSegura(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if not url_segura(newurl):
            return None
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def abridor(url: str, manejador) -> urllib.request.OpenerDirector:
    manejadores = [manejador]
    if urlsplit(url).hostname == "127.0.0.1":
        manejadores.append(urllib.request.ProxyHandler({}))
    return urllib.request.build_opener(*manejadores)


def sin_secretos(texto: str) -> str:
    try:
        texto = texto.replace(leer_clave(), "<clave>")
    except Fallo:
        pass
    return re.sub(r"https?://\S+", "<url>", texto)


def error_api(e: urllib.error.HTTPError) -> ErrorApi:
    try:
        cuerpo = json.loads(e.read().decode("utf-8"))
        codigo, mensaje = str(cuerpo.get("code") or ""), str(cuerpo.get("message") or "")
    except (OSError, ValueError, AttributeError, http.client.HTTPException):
        codigo, mensaje = "", ""
    explicacion = {
        400: "Meshy no acepta la petición",
        401: "La clave no vale o está revocada (guárdala otra vez: MESHY_HOJA.cmd clave)",
        402: "No hay créditos, se llegó a un límite o el plan no lo permite",
        403: "Meshy lo ha bloqueado (permisos de la clave o moderación)",
        404: "Meshy no encuentra eso",
        429: "Demasiadas peticiones o tareas a la vez",
    }.get(e.code, "Error de Meshy")
    detalle = f" [code: {codigo or '-'}] {mensaje}".rstrip()
    return ErrorApi(sin_secretos(f"{explicacion} (HTTP {e.code}).{detalle}"), e.code, codigo)


def pedir(ruta: str, clave: str, cuerpo: dict | None = None, plazo: float = 60):
    """Una sola petición a la API. Devuelve (json, cabeceras)."""
    url = base_api() + ruta
    cabeceras = {"Authorization": f"Bearer {clave}"}
    datos = None
    if cuerpo is not None:
        cabeceras["Content-Type"] = "application/json"
        datos = json.dumps(cuerpo).encode("utf-8")
    peticion = urllib.request.Request(url, data=datos, headers=cabeceras)
    with abridor(url, SinRedirecciones()).open(peticion, timeout=plazo) as r:
        return json.loads(r.read().decode("utf-8")), r.headers


def segundos_de(cabeceras, por_defecto: float) -> float:
    try:
        return float(cabeceras.get("Retry-After"))
    except (TypeError, ValueError):
        return por_defecto


def leer(ruta: str, clave: str):
    """GET: no gasta nada, así que se reintenta con calma."""
    for intento in range(INTENTOS):
        pausa = 2.0 ** (intento + 1)
        try:
            return pedir(ruta, clave)
        except urllib.error.HTTPError as e:
            if (e.code != 429 and e.code < 500) or intento == INTENTOS - 1:
                raise error_api(e) from None
            pausa = segundos_de(e.headers, pausa)
            motivo = f"HTTP {e.code}"
        except (OSError, ValueError, http.client.HTTPException) as e:
            if intento == INTENTOS - 1:
                raise Fallo(f"No hay forma de hablar con Meshy ({type(e).__name__}).") from None
            motivo = "se ha cortado la conexión"
        print(f"  ({motivo}; reintento en {pausa:.0f} s)")
        esperar(pausa)


def bajar(url: str, destino: Path, es_glb: bool) -> None:
    """URL firmada: sin Authorization, y nunca se imprime ni se guarda."""
    if not url_segura(url):
        raise Fallo("Meshy ha dado una descarga que no es https; no se baja.")
    parte = destino.with_name(destino.name + ".part")
    for intento in range(INTENTOS):
        try:
            with abridor(url, RedireccionSegura()).open(url, timeout=120) as r, open(parte, "wb") as f:
                declarado = r.headers.get("Content-Length")
                total = 0
                while trozo := r.read(1 << 20):
                    f.write(trozo)
                    total += len(trozo)
            if declarado is not None and int(declarado) != total:
                raise ValueError("cortado")
            if es_glb:
                with open(parte, "rb") as f:
                    cabecera = f.read(12)
                if len(cabecera) < 12 or cabecera[:4] != b"glTF" or struct.unpack("<I", cabecera[8:])[0] != total:
                    raise ValueError("no es un GLB entero")
            os.replace(parte, destino)
            return
        except (OSError, ValueError, http.client.HTTPException) as e:
            parte.unlink(missing_ok=True)
            motivo = f"HTTP {e.code}" if isinstance(e, urllib.error.HTTPError) else str(e) if type(e) is ValueError else type(e).__name__
            if intento == INTENTOS - 1:
                raise Fallo(f"No se ha podido bajar {destino.name} ({motivo}).") from None
            print(f"  (descarga de {destino.name} fallida: {motivo}; otra vez)")
            esperar(2.0 ** (intento + 1))


# ================================================================================================================ tareas
def guardar(carpeta: Path, tarea: dict) -> None:
    tarea["actualizada"] = ahora()
    tmp = carpeta / "tarea.json.tmp"
    tmp.write_text(json.dumps(tarea, ensure_ascii=False, indent=2), encoding="utf-8")
    os.replace(tmp, carpeta / "tarea.json")


def cargar(carpeta: Path) -> dict | None:
    ruta = carpeta / "tarea.json"
    if not ruta.is_file():
        return None
    try:
        return json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        raise Fallo(f"No se puede leer {corta(ruta)}. Míralo antes de enviar nada.") from None


def tareas() -> list[tuple[Path, dict]]:
    if not SALIDA.is_dir():
        return []
    return [(c, t) for c in sorted(SALIDA.iterdir()) if c.is_dir() and (t := cargar(c))]


def anotar_registro(tarea: dict) -> None:
    registro = SALIDA / "registro.csv"
    nuevo = not registro.exists()
    with open(registro, "a", encoding="utf-8-sig" if nuevo else "utf-8", newline="") as f:
        w = csv.writer(f, delimiter=";")
        if nuevo:
            w.writerow(["fecha", "hoja", "tarea", "estado", "creditos", "piezas", "textura", "geometria"])
        a = tarea["ajustes"]
        w.writerow([ahora(), tarea["hoja"], tarea["id"], tarea["estado"], tarea.get("consumed_credits"),
                    " ".join(tarea["piezas"]), a["textura"], a["geometria"]])


# ================================================================================================================ envío
def preparar(imagen: Path, args) -> dict:
    """Valida una hoja sin tocar nada: todo lo que puede fallar, falla antes de gastar."""
    if args.piezas is not None:
        piezas = [p.strip() for p in args.piezas.split(",") if p.strip()]
    else:
        lista = imagen.with_suffix(".txt")
        if not lista.is_file():
            raise Fallo(f"{imagen.name}: faltan las piezas. Usa --piezas a,b,c o crea {lista.name} (un id por línea).")
        lineas = lista.read_text(encoding="utf-8-sig").splitlines()
        piezas = [p for linea in lineas if (p := linea.split("#")[0].strip())]
    if not piezas:
        raise Fallo(f"{imagen.name}: no hay ninguna pieza.")
    malas = [p for p in piezas if not re.fullmatch(r"[a-z0-9_]+", p)]
    if malas:
        raise Fallo(f"{imagen.name}: ids no válidos (solo a-z, 0-9 y _): {', '.join(malas)}")
    repetidas = sorted({p for p in piezas if piezas.count(p) > 1})
    if repetidas:
        raise Fallo(f"{imagen.name}: ids repetidos: {', '.join(repetidas)}")

    try:
        with Image.open(imagen) as im:
            formato, (ancho, alto) = im.format, im.size
            if formato not in FORMATOS:
                raise Fallo(f"{imagen.name}: es {formato}; Meshy solo admite PNG, JPG o WebP.")
            caja = None
            if args.caja:
                try:
                    caja = tuple(int(v) for v in args.caja.split(","))
                    x0, y0, x1, y1 = caja
                except ValueError:
                    raise Fallo("--caja son cuatro números enteros: x0,y0,x1,y1") from None
                if not (0 <= x0 < x1 <= ancho and 0 <= y0 < y1 <= alto):
                    raise Fallo(f"{imagen.name}: la caja {args.caja} se sale de la imagen ({ancho}x{alto}).")
                ancho, alto = x1 - x0, y1 - y0
            if min(ancho, alto) < LADO_MINIMO:
                raise Fallo(f"{imagen.name}: {ancho}x{alto}; el lado mínimo son {LADO_MINIMO} px.")
            if ancho * alto > MAX_PIXELES:
                raise Fallo(f"{imagen.name}: {ancho}x{alto} pasa del máximo de {MAX_PIXELES} píxeles.")
            if caja:
                recorte = im.crop(caja)
                if recorte.mode == "CMYK":
                    recorte = recorte.convert("RGB")
                salida = io.BytesIO()
                recorte.save(salida, "PNG")
                datos, formato = salida.getvalue(), "PNG"
            else:
                datos = imagen.read_bytes()
    except (OSError, SyntaxError) as e:
        raise Fallo(f"{imagen.name}: no se puede leer como imagen ({type(e).__name__}).") from None
    if len(datos) > MAX_BYTES:
        raise Fallo(f"{imagen.name}: pesa {len(datos) / 1e6:.1f} MB y el máximo son {MAX_BYTES / 1e6:.0f} MB.")

    if args.nombre:
        base = args.nombre
        if not re.fullmatch(r"[A-Za-z0-9_-]+", base):
            raise Fallo("--nombre solo admite letras sin acentos, números, _ y -.")
    else:
        llano = unicodedata.normalize("NFKD", imagen.stem).encode("ascii", "ignore").decode()
        base = re.sub(r"[^A-Za-z0-9_-]+", "_", llano).strip("_-") or "hoja"
    # recibir_assets.nombre_lote cambia los guiones y corta a 40: con el mismo nombre valen los comandos que se imprimen al final.
    base = re.sub(r"_+", "_", base.lower().replace("-", "_")).replace("_3d_model", "")[:36].strip("_") or "hoja"
    ext = {"image/png": ".png", "image/jpeg": ".jpg", "image/webp": ".webp"}[FORMATOS[formato]]
    return {"imagen": imagen, "base": base, "piezas": piezas, "datos": datos, "mime": FORMATOS[formato],
            "ext": ext, "ancho": ancho, "alto": alto, "caja": args.caja}


def bloqueo(base: str) -> tuple[Path, dict] | None:
    for carpeta, tarea in tareas():
        if tarea["base"] == base and tarea["estado"] not in SE_PUEDE_REENVIAR:
            return carpeta, tarea
    return None


def carpeta_libre(base: str) -> Path:
    n = 1
    while True:
        carpeta = SALIDA / (base if n == 1 else f"{base}_{n}")
        tarea = cargar(carpeta)
        # Una rechazada no llegó a crear tarea: se reaprovecha su carpeta. Las demás se conservan.
        if not tarea or (tarea["base"] == base and tarea["estado"] == "RECHAZADA"):
            return carpeta
        n += 1


def cuerpo_peticion(hoja: dict, ajustes: dict) -> dict:
    return {
        "image_url": f"data:{hoja['mime']};base64,{base64.b64encode(hoja['datos']).decode('ascii')}",
        "ai_model": "latest",
        "geometry_resolution": ajustes["geometria"],
        "should_texture": True,
        "texture_model": "meshy-7",
        "texture_resolution": ajustes["textura"],
        "enable_pbr": ajustes["mapas"],
        "should_remesh": False,
        "image_enhancement": True,
        "target_formats": ["glb"],
    }


def mandar(hoja: dict, ajustes: dict, coste: int, clave: str) -> Path:
    SALIDA.mkdir(parents=True, exist_ok=True)
    (SALIDA / ".gdignore").touch()
    carpeta = carpeta_libre(hoja["base"])
    carpeta.mkdir(exist_ok=True)
    nombre = carpeta.name
    (carpeta / f"{nombre}_enviada{hoja['ext']}").write_bytes(hoja["datos"])
    # Se apunta como dudosa ANTES del POST: si se cierra la ventana a mitad, no se volverá a pagar sola.
    tarea = {"id": None, "hoja": nombre, "base": hoja["base"], "piezas": hoja["piezas"], "ajustes": ajustes,
             "origen": str(hoja["imagen"]), "caja": hoja["caja"], "coste_estimado": coste, "estado": "DUDOSO",
             "consumed_credits": None, "creada": ahora()}
    guardar(carpeta, tarea)
    dudosa = (f"{nombre}: NO se sabe si Meshy ha creado la tarea (puede haberse cobrado). Míralo en la web de Meshy antes de "
              "repetir. Para enviarla de todas formas: --otra")
    cuerpo = cuerpo_peticion(hoja, ajustes)
    for intento in range(INTENTOS):
        try:
            respuesta, _ = pedir("/openapi/v2/image-to-3d", clave, cuerpo, plazo=300)
            tarea["id"] = str(respuesta["id"])
            break
        except urllib.error.HTTPError as e:
            fallo = error_api(e)
            if e.code == 429 and fallo.codigo in ("rate_limit_exceeded", "account_busy") and intento < INTENTOS - 1:
                pausa = segundos_de(e.headers, 2.0 ** (intento + 1))
                print(f"  (Meshy está ocupado, no ha cobrado nada; reintento en {pausa:.0f} s)")
                esperar(pausa)
                continue
            if 400 <= e.code < 500:
                tarea.update(estado="RECHAZADA", error=str(fallo))
                guardar(carpeta, tarea)
                raise Fallo(f"{nombre}: {fallo} No se ha creado la tarea.") from None
            tarea["error"] = str(fallo)
            guardar(carpeta, tarea)
            raise Fallo(f"{fallo}\n{dudosa}") from None
        except (OSError, ValueError, KeyError, TypeError, http.client.HTTPException) as e:
            tarea["error"] = type(e).__name__
            guardar(carpeta, tarea)
            raise Fallo(f"Se ha cortado el envío ({type(e).__name__}).\n{dudosa}") from None
    tarea["estado"] = "PENDING"
    guardar(carpeta, tarea)
    print(f"Enviada {nombre}: tarea {tarea['id']}")
    return carpeta


def cmd_enviar(args) -> int:
    origen = Path(args.origen)
    if not origen.exists() and not origen.is_absolute():
        origen = RAIZ / origen  # el .cmd se sitúa en arte/meshy: se admiten también rutas desde la raíz del repo
    if origen.is_dir():
        if args.piezas is not None or args.caja or args.nombre:
            raise Fallo("Con una carpeta no valen --piezas, --caja ni --nombre: cada imagen lleva su .txt con las piezas.")
        imagenes = sorted(p for p in origen.iterdir() if p.is_file() and p.suffix.lower() in EXTENSIONES)
        if not imagenes:
            raise Fallo(f"No hay imágenes en {origen}.")
    elif origen.is_file():
        imagenes = [origen]
    else:
        raise Fallo(f"No existe: {args.origen}")

    hojas = [preparar(p.resolve(), args) for p in imagenes]
    bases = [h["base"] for h in hojas]
    if len(set(bases)) != len(bases):
        raise Fallo("Hay dos imágenes que darían el mismo nombre de hoja. Renombra una.")

    ajustes = {"textura": args.textura, "geometria": args.geometria, "mapas": not args.sin_mapas}
    coste = CREDITOS_MALLA + CREDITOS_TEXTURA[args.textura] + CREDITOS_GEOMETRIA[args.geometria]
    print(f"Ajustes: textura {args.textura}, geometría {args.geometria}, "
          f"{'sin mapas PBR' if args.sin_mapas else 'con mapas PBR'}, malla entera sin reducir.")

    a_enviar = []
    for h in hojas:
        print(f"\n{h['base']}  ({h['imagen'].name}, {h['ancho']}x{h['alto']}, {len(h['datos']) / 1e6:.1f} MB)")
        print(f"  piezas ({len(h['piezas'])}): {', '.join(h['piezas'])}")
        previa = None if args.otra else bloqueo(h["base"])
        if previa:
            print(f"  NO se envía: ya hay una tarea en {corta(previa[0])} ({previa[1]['estado']}). "
                  "Mira `estado` y `recoger`; para pagarla otra vez, --otra.")
            continue
        print(f"  coste: {coste} créditos ({coste / len(h['piezas']):.1f} por pieza)")
        if len(h["piezas"]) > 4:
            print("  Aviso: más de 4 piezas; la textura se reparte entre todas.")
        for p in h["piezas"]:
            if (PIEZAS / f"{p}.glb").exists():
                print(f"  Aviso: ya existe arte/meshy/piezas/{p}.glb; al instalar la sustituirá.")
        a_enviar.append(h)

    total = coste * len(a_enviar)
    print(f"\nTotal: {total} créditos en {len(a_enviar)} hoja(s).")
    if not a_enviar:
        return 0 if origen.is_dir() else 1
    if not args.gastar:
        print("ENSAYO: no se ha enviado nada ni se ha gastado nada. Para enviarlo, repite la orden añadiendo --gastar")
        return 0

    clave = leer_clave()
    saldo = leer("/openapi/v2/balance", clave)[0].get("balance", 0)
    if saldo < total:
        raise Fallo(f"No llega el saldo: hay {saldo} créditos y hacen falta {total}. No se ha enviado nada.")
    print(f"Saldo: {saldo} créditos.")

    enviadas, codigo = [], 0
    for h in a_enviar:
        try:
            enviadas.append(mandar(h, ajustes, coste, clave))
        except Fallo as e:
            print(f"ERROR: {e}")
            codigo = 1
            break  # si una falla, no se sigue gastando con las demás
    if args.sin_esperar:
        for c in enviadas:
            print(f"Para recogerla: arte\\meshy\\MESHY_HOJA.cmd recoger {c.name}")
        return codigo
    return recoger_carpetas(enviadas, clave) or codigo


# ================================================================================================================ recogida
def recoger_una(carpeta: Path, clave: str) -> bool:
    """Espera la tarea, baja el GLB y lo separa. True si el GLB queda en disco."""
    tarea = cargar(carpeta)
    nombre = carpeta.name
    seguir = f"arte\\meshy\\MESHY_HOJA.cmd recoger {nombre}"
    limite = time.monotonic() + TOPE_ESPERA
    visto = None
    while True:
        dato, cabeceras = leer(f"/openapi/v2/tasks/{tarea['id']}", clave)
        estado = dato.get("status")
        marca = (estado, dato.get("progress"), dato.get("preceding_tasks"))
        if marca != visto:
            visto = marca
            cola = f", puesto {marca[2]} en la cola" if estado == "PENDING" and marca[2] else ""
            print(f"  {nombre}: {estado} {marca[1] or 0} %{cola}")
            tarea.update(estado=estado, consumed_credits=dato.get("consumed_credits"))
            guardar(carpeta, tarea)
        if estado in FINALES:
            break
        if time.monotonic() > limite:
            raise Fallo(f"{nombre}: 30 minutos esperando. La tarea sigue en Meshy; retómala con: {seguir}")
        esperar(segundos_de(cabeceras, 5))

    error = dato.get("task_error") or {}
    if estado != "SUCCEEDED":
        tarea["error"] = sin_secretos(f"[code: {error.get('code') or '-'}] {error.get('message') or ''}")
    if not tarea.get("registrada"):
        anotar_registro(tarea)
        tarea["registrada"] = True
    guardar(carpeta, tarea)
    if estado != "SUCCEEDED":
        print(f"ERROR: {nombre}: la tarea acabó en {estado}. {tarea['error']} Se puede volver a enviar.")
        return False

    salida = dato.get("output") or {}
    url = (salida.get("model_urls") or {}).get("glb")
    if not url:
        raise Fallo(f"{nombre}: la tarea terminó sin GLB. Míralo en la web de Meshy.")
    glb = carpeta / f"{nombre}.glb"
    try:
        bajar(url, glb, es_glb=True)
    except Fallo as e:
        raise Fallo(f"{e} La tarea está hecha y pagada; reintenta con: {seguir}") from None
    tarea["descargado"] = ahora()
    guardar(carpeta, tarea)
    print(f"  {nombre}: GLB en {corta(glb)} ({glb.stat().st_size / 1e6:.1f} MB, {tarea['consumed_credits']} créditos)")
    if salida.get("thumbnail_url"):
        try:
            bajar(salida["thumbnail_url"], carpeta / f"{nombre}_meshy.png", es_glb=False)
        except Fallo as e:
            print(f"  (sin miniatura: {e})")
    separar(glb, tarea["piezas"])
    return True


def separar(glb: Path, piezas: list[str]) -> None:
    nombre, ruta = glb.stem, corta(glb)
    orden = [sys.executable, str(SEPARADOR), "ver", str(glb), "--nombres", ",".join(piezas)]
    entorno = {k: v for k, v in os.environ.items() if k != "MESHY_API_KEY"}
    entorno["PYTHONIOENCODING"] = "utf-8"
    sys.stdout.flush()
    try:
        codigo = subprocess.run(orden, env=entorno).returncode
    except OSError:
        codigo = 1
    if codigo == 2:  # la hoja se ha separado, pero salen menos trozos que nombres
        print(f"\nHay piezas pegadas entre sí o que Meshy no ha hecho: pon los ids a mano en el paso 2. El GLB está en {ruta}.")
    elif codigo:
        print(f"\nLa separación ha fallado, pero el GLB está a salvo en {ruta}. Cuando se arregle, repite (desde la carpeta del repo):")
        print(f"  python arte\\meshy\\recibir_assets.py ver {ruta} --nombres {','.join(piezas)}")
    print(f"\nQueda, desde la carpeta del repo:\n"
          f"  1. Mirar {corta(glb.with_name(nombre + '_ver.png'))}\n"
          f"  2. Corregir los ids, si hace falta, en {corta(glb.with_name(nombre + '.piezas.json'))}\n"
          f"  3. python arte\\meshy\\recibir_assets.py lote {ruta} --entero\n"
          f"  4. python arte\\meshy\\recibir_assets.py marcar {nombre} aprobado {' '.join(piezas)}\n"
          f"     python arte\\meshy\\recibir_assets.py instalar {nombre}")


def recoger_carpetas(carpetas: list[Path], clave: str) -> int:
    codigo = 0
    for carpeta in carpetas:
        try:
            if not recoger_una(carpeta, clave):
                codigo = 1
        except Fallo as e:
            print(f"ERROR: {e}")
            codigo = 1
    return codigo


def cmd_recoger(args) -> int:
    elegidas = [(c, t) for c, t in tareas() if not args.hoja or args.hoja.lower() in (c.name.lower(), t["base"])]
    if args.hoja and not elegidas:
        raise Fallo(f"No hay ninguna hoja «{args.hoja}». Mira `estado`.")
    pendientes = []
    for c, t in elegidas:
        if t["estado"] == "DUDOSO":
            print(f"{c.name}: envío dudoso, sin id de tarea. Míralo en la web de Meshy.")
        elif t["id"] and (t["estado"] not in FINALES or (t["estado"] == "SUCCEEDED" and not (c / f"{c.name}.glb").exists())):
            pendientes.append(c)
    if not pendientes:
        print("No hay nada pendiente de recoger.")
        return 0
    return recoger_carpetas(pendientes, leer_clave())


# ================================================================================================================ resto
def cmd_clave(args) -> int:
    clave = limpiar_clave(getpass.getpass("Clave de la API de Meshy (no se ve al escribirla): "))
    if not clave:
        raise Fallo("Clave vacía: no se guarda nada.")
    ARCHIVO_CLAVE.parent.mkdir(parents=True, exist_ok=True)
    ARCHIVO_CLAVE.write_text(clave, encoding="utf-8")
    print(f"Guardada en {ARCHIVO_CLAVE}")
    return 0


def cmd_saldo(args) -> int:
    dato = leer("/openapi/v2/balance", leer_clave())[0]
    ms = dato.get("monthly_resets_at")
    fecha = datetime.fromtimestamp(ms / 1000).strftime("%d/%m/%Y %H:%M") if ms else "sin fecha"
    print(f"Saldo (balance): {dato.get('balance')}")
    print(f"  del mes (monthly_credits): {dato.get('monthly_credits')}")
    print(f"  que no caducan (permanent_credits): {dato.get('permanent_credits')}")
    print(f"  se renuevan (monthly_resets_at): {fecha}")
    return 0


def cmd_estado(args) -> int:
    filas = tareas()
    if not filas:
        print("Todavía no hay ninguna hoja.")
        return 0
    ancho = max(len(c.name) for c, _ in filas)
    print(f"{'hoja':<{ancho}}  {'estado':<11}  créditos  carpeta")
    for c, t in filas:
        creditos = t.get("consumed_credits")
        print(f"{c.name:<{ancho}}  {t['estado']:<11}  {'?' if creditos is None else creditos:>8}  {corta(c)}")
    return 0


def main() -> int:
    for flujo in (sys.stdout, sys.stderr):
        flujo.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(prog="MESHY_HOJA", description="Manda láminas enteras a Meshy y recoge el GLB.")
    sp = ap.add_subparsers(dest="orden", required=True)
    sp.add_parser("clave", help="guardar la clave de la API").set_defaults(f=cmd_clave)
    sp.add_parser("saldo", help="créditos que quedan").set_defaults(f=cmd_saldo)
    a = sp.add_parser("enviar", help="enviar una imagen o una carpeta (sin --gastar es un ensayo)")
    a.add_argument("origen", metavar="imagen_o_carpeta")
    a.add_argument("--piezas", help="ids separados por comas")
    a.add_argument("--caja", help="recorte x0,y0,x1,y1")
    a.add_argument("--nombre", help="nombre de la hoja")
    a.add_argument("--textura", choices=list(CREDITOS_TEXTURA), default="8k")
    a.add_argument("--geometria", choices=list(CREDITOS_GEOMETRIA), default="standard")
    a.add_argument("--sin-mapas", action="store_true", help="sin mapas PBR (ni normales)")
    a.add_argument("--gastar", action="store_true", help="enviar de verdad (gasta créditos)")
    a.add_argument("--otra", action="store_true", help="enviar aunque la hoja ya tenga tarea")
    a.add_argument("--sin-esperar", action="store_true")
    a.set_defaults(f=cmd_enviar)
    a = sp.add_parser("recoger", help="esperar y bajar lo pendiente")
    a.add_argument("hoja", nargs="?")
    a.set_defaults(f=cmd_recoger)
    sp.add_parser("estado", help="tabla de hojas").set_defaults(f=cmd_estado)
    args = ap.parse_args()
    try:
        base_api()
        return args.f(args)
    except Fallo as e:
        print(f"ERROR: {e}")
        return 1
    except KeyboardInterrupt:
        print("\nInterrumpido. Lo enviado sigue en Meshy: arte\\meshy\\MESHY_HOJA.cmd recoger")
        return 1


if __name__ == "__main__":
    sys.exit(main())
