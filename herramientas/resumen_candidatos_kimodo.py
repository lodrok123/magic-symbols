"""Junta en una hoja por clip las fotos de tres cuartos de cada personaje (una fila por personaje), para revisar los candidatos de Kimodo de un vistazo.
    python herramientas/resumen_candidatos_kimodo.py
Lee docs/capturas/kimodo_candidatos/<id>_<clip>.png (de herramientas/captura_clips_pj.gd con fuente:) y escribe docs/capturas/kimodo_candidatos/resumen/<clip>.png.
"""
import os
from PIL import Image, ImageDraw

CARPETA = os.path.join(os.path.dirname(__file__), '..', 'docs', 'capturas', 'kimodo_candidatos')
IDS = ['jugadora_intermedia', 'goblin_warrior_chibi', 'goblin_asesino', 'goblin_archer_chibi']
CELDA = 350
ESCALA = 0.6

def main():
    salida = os.path.join(CARPETA, 'resumen')
    os.makedirs(salida, exist_ok=True)
    clips = sorted({f[len(i) + 1:-4] for f in os.listdir(CARPETA) for i in IDS if f.startswith(i + '_') and f.endswith('.png')})
    for clip in clips:
        filas = []
        for i in IDS:
            r = os.path.join(CARPETA, '%s_%s.png' % (i, clip))
            if os.path.exists(r):
                im = Image.open(r)
                filas.append((i, im.crop((0, 0, im.width, CELDA))))
        if not filas:
            continue
        w = int(filas[0][1].width * ESCALA)
        h = int(CELDA * ESCALA)
        hoja = Image.new('RGB', (w, h * len(filas)), (255, 255, 255))
        d = ImageDraw.Draw(hoja)
        for k, (i, im) in enumerate(filas):
            hoja.paste(im.resize((w, h)), (0, k * h))
            d.text((6, k * h + 4), i, fill=(0, 0, 0))
        hoja.save(os.path.join(salida, clip + '.png'))
        print(clip, len(filas))

def gifs(fps=12):
    """Un GIF por clip con los personajes lado a lado, de los fotogramas de captura_clips_pj.gd ... gif:<n>."""
    dir_f = os.path.join(CARPETA, 'gif_fotogramas')
    if not os.path.isdir(dir_f):
        return
    salida = os.path.join(CARPETA, 'gif')
    os.makedirs(salida, exist_ok=True)
    nombres = os.listdir(dir_f)
    clips = sorted({f[len(i) + 1:-7] for f in nombres for i in IDS if f.startswith(i + '_') and f.endswith('.png')})
    lado = 220
    for clip in clips:
        ids = [i for i in IDS if os.path.exists(os.path.join(dir_f, '%s_%s_00.png' % (i, clip)))]
        n = len([f for f in nombres if f.startswith(ids[0] + '_' + clip + '_') and f[len(ids[0]) + len(clip) + 2:-4].isdigit()])
        cuadros = []
        for k in range(n):
            hoja = Image.new('RGB', (lado * len(ids), lado + 16), (255, 255, 255))
            d = ImageDraw.Draw(hoja)
            for j, i in enumerate(ids):
                hoja.paste(Image.open(os.path.join(dir_f, '%s_%s_%02d.png' % (i, clip, k))).resize((lado, lado)), (j * lado, 16))
            d.text((4, 2), clip, fill=(0, 0, 0))
            cuadros.append(hoja.convert('P', palette=Image.ADAPTIVE))
        cuadros[0].save(os.path.join(salida, clip + '.gif'), save_all=True, append_images=cuadros[1:], duration=int(1000 / fps), loop=0)
        print('GIF', clip, n)


if __name__ == '__main__':
    main()
    gifs()
