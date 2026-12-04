"""Rig del goblin asesino nuevo (Meshy «Patchwork Goblin Scout», 30/11/2026) con el esqueleto de goblin_base.

Mismo esqueleto Mixamo de 65 huesos (`mixamorig:*`) que el asesino anterior, así que sus clips le siguen llegando por
ClipsFamilia (FUENTES["goblin_asesino"]: Gribble + reacciones del guerrero) y el ataque doble lo construye AtaqueDoble
por código. Por eso el GLB sale SIN clips.

Entrada: la figura ya separada por tools/separar_goblin_asesino.py (pies en z = 0, 0,98 de alto, mirando a -Y).

blender -b --python tools/autorig_goblin_asesino.py -- arte/meshy/goblin_asesino_meshy.glb arte/modelos/goblin_asesino.glb
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from autorig_tendera import riggear  # noqa: E402


# Articulaciones medidas sobre la malla separada (render de frente y de lado con rejilla), pies en z = 0.
TRONCO = {
    "Hips": (0, -0.005, 0.360),
    "Spine": (0, -0.005, 0.405),
    "Spine1": (0, -0.005, 0.450),
    "Spine2": (0, -0.002, 0.500),
    "Neck": (0, 0.005, 0.570),
    "Head": (0, 0.000, 0.610),
    "HeadTop_End": (0, 0.000, 0.960),
}
EXTREMIDADES = {
    "Shoulder": (0.035, 0.010, 0.512),
    "Arm": (0.100, 0.012, 0.502),
    "ForeArm": (0.165, 0.012, 0.462),
    "Hand": (0.233, 0.010, 0.400),
    "UpLeg": (0.065, -0.005, 0.322),
    "Leg": (0.075, 0.000, 0.180),
    "Foot": (0.080, 0.012, 0.060),
    "ToeBase": (0.085, -0.070, 0.020),
    "Toe_End": (0.085, -0.125, 0.015),
}
# Por encima de esto todo es de Head (gorro enorme, orejas, pelo); rampa desde el cuello.
UMBRAL_CABEZA = (0.600, 0.635)

tocados = {"bolsa": 0, "borlas": 0}


def ajustar(p, color, w, pre):
    # a) La bolsa de cuero de la cadera derecha (x < 0, delante) va rígida a la pelvis: que el muslo no la deforme.
    if -0.145 < p.x < -0.060 and 0.305 < p.z < 0.400 and p.y < -0.040:
        tocados["bolsa"] += 1
        return {pre + "Hips": 1.0}
    # b) El nudo y las borlas de la cuerda cuelgan por delante, entre las piernas: de la pelvis, no de un muslo.
    if -0.045 < p.x < 0.050 and 0.255 < p.z < 0.400 and p.y < -0.050:
        tocados["borlas"] += 1
        return {pre + "Hips": 1.0}
    return w


def main():
    destino, salida = sys.argv[sys.argv.index("--") + 1:]
    riggear(destino, salida, "GoblinAsesino", TRONCO, EXTREMIDADES, UMBRAL_CABEZA, ajustar, clips_base=())
    print("Bolsa: %d vertices; borlas: %d vertices" % (tocados["bolsa"], tocados["borlas"]))


if __name__ == "__main__":
    main()
