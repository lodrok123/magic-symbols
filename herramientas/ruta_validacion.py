"""Misma cobertura que Niveles.niveles_validacion. Sin cargar Godot."""
from pathlib import Path
import re


def destinos():
    texto = (Path(__file__).resolve().parents[1] / "nucleo/niveles.gd").read_text(encoding="utf8")
    texto = re.sub(r"(?m)#.*$", "", texto)
    escenas = dict(re.findall(r'"(\w+)"\s*:\s*"(res://[^"]+\.tscn)"', texto))
    ruta = texto.split("const RUTA_DEMO", 1)[1].split("\n]", 1)[0]
    sub = texto.split("const SUBNIVELES", 1)[1].split("}", 1)[0]
    ids = []
    for inicio, fin in re.findall(r'\[\s*"(\w+)",\s*"[^"]*",\s*"(\w+)', ruta):
        ids.extend((inicio, fin))
    ids.extend(re.findall(r'"(\w+)"\s*:', sub))
    if not ids:
        raise ValueError("Ruta vacía")
    return [(n, escenas[n]) for n in dict.fromkeys(ids)]
