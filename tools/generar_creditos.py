"""Genera nucleo/datos/creditos.txt (lo que lee la pantalla de créditos) desde docs/CREDITOS.md.

Uso, desde la raíz del repo:   python tools/generar_creditos.py

Formato del .txt: una línea por párrafo; los títulos empiezan por «# » (el primero es el del juego), las viñetas por «· ».
Se quita el Markdown (negritas, comillas invertidas, enlaces) y la nota técnica del principio.
"""
import io
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, "docs", "CREDITOS.md")
DESTINO = os.path.join(RAIZ, "nucleo", "datos", "creditos.txt")


def limpiar(t: str) -> str:
    t = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", t)
    t = t.replace("**", "").replace("`", "")
    return t.strip()


def main() -> None:
    salida = ["# Créditos"]
    omitir = False
    for linea in io.open(ORIGEN, encoding="utf-8"):
        linea = linea.rstrip("\n")
        if linea.startswith("# "):
            continue
        if linea.startswith("## "):
            titulo = limpiar(linea[3:])
            omitir = False
            salida.append("")
            salida.append("# " + titulo)
            continue
        if not linea.strip():
            continue
        if linea.startswith("- "):
            salida.append("· " + limpiar(linea[2:]))
        elif re.match(r"^\d+\. ", linea):
            salida.append("· " + limpiar(re.sub(r"^\d+\. ", "", linea)))
        elif salida[-1] == "# Créditos":
            continue                                      # la nota técnica del principio no sale en el juego
        else:
            salida.append(limpiar(linea))
    # Quita la nota técnica (los dos párrafos entre el título y la primera sección): ya se saltó arriba.
    os.makedirs(os.path.dirname(DESTINO), exist_ok=True)
    with io.open(DESTINO, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(salida) + "\n")
    print("%s: %d líneas" % (os.path.relpath(DESTINO, RAIZ), len(salida)))


if __name__ == "__main__":
    main()
