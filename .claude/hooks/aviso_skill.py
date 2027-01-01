# Hook UserPromptSubmit: si el mensaje toca una skill del proyecto, lo recuerda en una línea.
#
# La tabla está en avisos.json (junto a este archivo). Para añadir una skill se toca solo la tabla:
#   skill   nombre de la skill
#   cuando  de qué parece tratar el mensaje (va dentro del aviso)
#   si      expresiones regulares; basta con que encaje una (sin distinguir mayúsculas ni acentos)
#   no      opcional; si encaja alguna, no se avisa
#
# Ante cualquier fallo no imprime nada y sale con 0. Prueba: python tools\prueba_avisos.py
import json
import os
import re
import sys
import unicodedata

# Mensajes que no escribe Pablo (los pone la aplicación) y órdenes con barra.
AUTOMATICOS = (
    "<task-notification", "<side-sessions-event", "<ci-monitor-event", "[system notification",
    "another claude session sent", "this session is being continued", "<system-reminder",
    "<command-", "<local-command", "/",
)
# Informes de otros agentes: la marca puede llegar detrás de una línea de presentación.
ENTRE_AGENTES = ("<agent-message", "<task-notification", "[subagent hand-back]", "<teammate-message")
PEGADO = re.compile(r"<pasted_content\b[^>]*>.*?(?:</pasted_content\b[^>]*>|\Z)", re.S | re.I)


def plano(texto):
    """Minúsculas y sin acentos (la ñ queda como n), igual para el mensaje y para las expresiones."""
    sueltas = unicodedata.normalize("NFD", texto)
    return "".join(c for c in sueltas if not unicodedata.combining(c)).lower()


def encaja(expresiones, texto):
    for expresion in expresiones:
        try:
            # IGNORECASE y no plano(expresion).lower(), que convertiría \S en \s.
            sin_acentos = "".join(
                c for c in unicodedata.normalize("NFD", expresion) if not unicodedata.combining(c))
            if re.search(sin_acentos, texto, re.I):
                return True
        except (re.error, TypeError):
            continue  # una expresión mal escrita no apaga las demás
    return False


def avisos(mensaje, tabla):
    principio = mensaje.lstrip().lower()[:600]
    if principio.startswith(AUTOMATICOS) or any(m in principio for m in ENTRE_AGENTES):
        return []
    texto = plano(PEGADO.sub(" ", mensaje)[:20000])
    lineas = []
    for entrada in tabla:
        try:
            if encaja(entrada.get("no", []), texto) or not encaja(entrada["si"], texto):
                continue
            lineas.append(
                "Este mensaje parece tratar de %s: en este proyecto lo cubre la skill `%s` "
                "(herramienta Skill, antes de empezar)." % (entrada["cuando"], entrada["skill"]))
        except (KeyError, TypeError, AttributeError):
            continue
    return lineas


def main():
    datos = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
    mensaje = datos["prompt"]
    if not isinstance(mensaje, str):
        return
    ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), "avisos.json")
    with open(ruta, "rb") as archivo:
        tabla = json.loads(archivo.read().decode("utf-8-sig"))
    lineas = avisos(mensaje, tabla)
    if not lineas:
        return
    salida = {"hookSpecificOutput": {"hookEventName": "UserPromptSubmit", "additionalContext": "\n".join(lineas)}}
    sys.stdout.buffer.write(json.dumps(salida, ensure_ascii=False).encode("utf-8"))


if __name__ == "__main__":
    try:
        main()
    except BaseException:
        pass  # nunca estropear una sesión
    sys.exit(0)
