"""Hoja de contactos de captura_casteo_libro_juego.gd: una fila por receta (plano cercano) y debajo la cámara del juego recortada alrededor de la jugadora.
python herramientas/hoja_casteo_libro_juego.py [carpeta]"""
import sys, os
from PIL import Image, ImageDraw

d = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'docs', 'capturas', 'casteo_libro_juego_2026-12-09')
recetas = ['bola_fuego', 'pilar_fuego', 'barrera_tierra']
tiempos = ['0,08 s', '0,18', '0,30', '0,45', '0,75', '1,1', '1,5']
W, H = 320, 180
filas = []
for r in recetas:
    for cam in ['cerca', 'juego']:
        fila = []
        for i in range(len(tiempos)):
            p = os.path.join(d, '%s_%d_%s.png' % (r, i, cam))
            if not os.path.exists(p):
                continue
            im = Image.open(p).convert('RGB')
            if cam == 'juego':
                w, h = im.size
                im = im.crop((int(w * 0.30), int(h * 0.22), int(w * 0.70), int(h * 0.67)))   # la jugadora está en el centro de la cámara del juego
            fila.append(im.resize((W, H)))
        filas.append((r + ' · ' + cam, fila))
hoja = Image.new('RGB', (150 + W * len(tiempos), 24 + len(filas) * (H + 4)), (20, 20, 24))
g = ImageDraw.Draw(hoja)
for i, t in enumerate(tiempos):
    g.text((150 + i * W + 6, 6), t, fill=(230, 230, 230))
for j, (nombre, fila) in enumerate(filas):
    y = 24 + j * (H + 4)
    g.text((6, y + H // 2 - 6), nombre, fill=(230, 230, 230))
    for i, im in enumerate(fila):
        hoja.paste(im, (150 + i * W, y))
hoja.save(os.path.join(d, 'hoja.png'))
print('hoja', hoja.size)
