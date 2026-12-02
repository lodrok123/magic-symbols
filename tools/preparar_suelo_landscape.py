# Lleva a Godot la HIERBA DEL TERRENO de un pack Pure Nature (2/12/2026): la capa de Landscape que en Unreal alimenta el RVT.
#   python tools/preparar_suelo_landscape.py                      (Meadows, Grass01)
#   python tools/preparar_suelo_landscape.py FantasyForest Grass01
# Antes: tools/ue_exportar_suelo_landscape.py (deja las .tga en E:\ue_proyectos\Landscape_export).
# Deja arte/pure_nature/suelo/hierba_terreno.png y hierba_terreno_normal.png (fuera de git, como todo arte/pure_nature). Las usa
# presentacion/hierba_terreno.gd; si faltan, el suelo vuelve a la hierba pintada de siempre (arte/suelo_meshy/hierba_arriba.png).
# La normal de Unreal es de DirectX (verde hacia abajo) y Godot la quiere de OpenGL: se invierte el canal verde.
import os, sys
from PIL import Image, ImageChops

ORIGEN = r"E:\ue_proyectos\Landscape_export\texturas"
DESTINO = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "arte", "pure_nature", "suelo")
LADO = 1024      # la cámara del juego ve ~220 px de textura por unidad de mundo: 2048 no se aprecia

pack = sys.argv[1] if len(sys.argv) > 1 else "Meadows"
capa = sys.argv[2] if len(sys.argv) > 2 else "Grass01"
# Tercer argumento: nombre de salida. `arena_terreno` es la arena del camino (presentacion/arena_terreno.gd):
#   python tools/preparar_suelo_landscape.py Meadows Sand01 arena_terreno
salida = sys.argv[3] if len(sys.argv) > 3 else "hierba_terreno"


def abrir(sufijo):
    for ext in (".tga", ".png"):
        ruta = os.path.join(ORIGEN, "PureNature_%s__T_%s_%s%s" % (pack, capa, sufijo, ext))
        if os.path.exists(ruta):
            return Image.open(ruta)
    sys.exit("falta PureNature_%s__T_%s_%s en %s" % (pack, capa, sufijo, ORIGEN))


os.makedirs(DESTINO, exist_ok=True)
color = abrir("a").convert("RGB").resize((LADO, LADO), Image.LANCZOS)
color.save(os.path.join(DESTINO, salida + ".png"))
r, g, b = abrir("n").convert("RGB").resize((LADO, LADO), Image.LANCZOS).split()
Image.merge("RGB", (r, ImageChops.invert(g), b)).save(os.path.join(DESTINO, salida + "_normal.png"))
with open(os.path.join(DESTINO, "LEEME.md" if salida == "hierba_terreno" else "LEEME_%s.md" % salida), "w", encoding="utf-8") as f:
    f.write("%s: capa %s del terreno de Pure Nature %s (Landscape de BK, Fab).\n\nLa genera tools/preparar_suelo_landscape.py; no se edita a mano. Fuera de git.\n" % (salida, capa, pack))
media = color.resize((1, 1), Image.BOX).getpixel((0, 0))
print("%s: %s %s, %d px, color medio sRGB %s" % (salida, pack, capa, LADO, media))
