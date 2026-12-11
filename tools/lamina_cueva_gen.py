"""Lámina de comparación de la cueva generada (11/12/2026): filas = mano / Gen01 / Gen02, columnas = entrada, relé de braseros, cristal dormido.
    python tools/lamina_cueva_gen.py <carpeta>      (deja lamina_cueva_gen.jpg en la carpeta)"""
import sys
from PIL import Image, ImageDraw

carpeta = sys.argv[1]
filas = [("mano", "A mano (CuevaTerraFina)"), ("gen01", "Generada 1 (misma semilla)"), ("gen02", "Generada 2 (otra semilla)")]
cols = ["entrada", "rele_braseros", "cristal_dormido"]
w, h = 640, 360
hoja = Image.new("RGB", (w * 3, (h + 24) * 3), (20, 20, 20))
d = ImageDraw.Draw(hoja)
for i, (k, tit) in enumerate(filas):
    d.text((6, i * (h + 24) + 6), tit, fill=(255, 230, 160))
    for j, c in enumerate(cols):
        try:
            im = Image.open(f"{carpeta}/{k}_{c}.png").convert("RGB").resize((w, h), Image.LANCZOS)
        except FileNotFoundError:
            continue
        hoja.paste(im, (j * w, i * (h + 24) + 24))
hoja.save(f"{carpeta}/lamina_cueva_gen.jpg", quality=88)
print("ok", f"{carpeta}/lamina_cueva_gen.jpg")
