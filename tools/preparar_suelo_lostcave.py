"""Texturas de SUELO a partir del pack Stylized Lost Cave (3/12/2026, prueba de la Cueva de Terra Fina: «suelo con la misma calidad y
coherencia que los muros»).

Uso (desde la raíz del repo; necesita Pillow y el pack preparado con tools\\preparar_lostcave.cmd):
    python tools/preparar_suelo_lostcave.py

Saca de arte/lostcave/_fuente/texturas/ la LOSA DE ROCA del pack (T_Rock_Tiles: es la piedra con la que se hornean las rocas de los muros) y su
TIERRA (T_Landscape_Dirt), las baja a 1K y las oscurece como la roca de los muros (el «_BaseColor_Value» 0,73 de Unity × ROCA_BRILLO 0,8 de
tabla_lostcave.gd), para que suelo y muro sean la misma piedra con la misma luz. Escribe en arte/lostcave/texturas/ (fuera de git, como el pack):
    suelo_lc_roca.png, suelo_lc_roca_n.png, suelo_lc_tierra.png, suelo_lc_tierra_n.png
Las carga escenas/cueva_terrafina_luz.gd al montar la escena (sin importarlas: Image.load_from_file).
"""
import os
from PIL import Image, ImageEnhance

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FUENTE = os.path.join(RAIZ, "arte", "lostcave", "_fuente", "texturas")
DESTINO = os.path.join(RAIZ, "arte", "lostcave", "texturas")
LADO = 1024
BRILLO_ROCA = 0.73 * 0.8          # el mismo que la roca horneada de los muros
BRILLO_TIERRA = 0.55              # la tierra del pack es clara y anaranjada: más oscura para que no salte junto a la roca
SATURACION_TIERRA = 0.55

TRABAJOS = [
	("T_Rock_Tiles_BC.png", "suelo_lc_roca.png", BRILLO_ROCA, 1.0),
	("T_Rock_Tiles_N.png", "suelo_lc_roca_n.png", None, None),
	("T_Landscape_Dirt_BC.png", "suelo_lc_tierra.png", BRILLO_TIERRA, SATURACION_TIERRA),
	("T_Landscape_Dirt_N.png", "suelo_lc_tierra_n.png", None, None),
]

for origen, destino, brillo, sat in TRABAJOS:
	im = Image.open(os.path.join(FUENTE, origen)).convert("RGB").resize((LADO, LADO), Image.LANCZOS)
	if brillo is not None:
		im = ImageEnhance.Color(im).enhance(sat)
		im = ImageEnhance.Brightness(im).enhance(brillo)
	im.save(os.path.join(DESTINO, destino))
	print("escrito", destino)
