# -*- coding: utf-8 -*-
"""12/12/2026 · LÁMINAS DE REVISIÓN de los lugares únicos del bosque (Pablo: «crea láminas de revisión»).
Una lámina por lugar: el plano del concepto, la foto del juego (el lugar entero y de cerca), qué hay montado y qué falta.

    python herramientas/laminas_lugares_bosque.py
Lee docs/conceptos/lugares_bosque/<n>.jpg (concepto) y juego/<n>.jpg, juego/<n>_cerca.jpg (python herramientas/capturas_lugares_bosque.py).
Escribe docs/conceptos/lugares_bosque/laminas/<n>_<plantilla>.jpg y laminas/todas.jpg (las nueve en una hoja).
"""
import os, sys, textwrap
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, 'herramientas'))
import montar_lugares_bosque as montar

TANDA = os.path.join(RAIZ, 'docs', 'conceptos', 'lugares_bosque')
DEST = os.path.join(TANDA, 'laminas')

# Lo que NO está hecho o no está comprobado de cada lugar (se lee en la lámina).
FALTA = {
    1: ['El texto de la tabla (no hay pieza de cartel con texto).', 'El generador no deja ponerlo en el claro de entrada.'],
    2: ['Los cuencos son los cazos del campamento goblin: falta un cuenco de savia.', 'La savia no arde: es quemar un zarzal, un solo paso.'],
    3: ['Nada obliga a usar el rebote para los braseros.', 'Las zarzas que cierran el corro al coger el glifo no están.'],
    4: ['El foso es una pila de piedra, sin fondo propio del bosque.', 'Los lobernos esperan a la vista: no saltan los muros.'],
    5: ['No hay objeto «miel»: la colmena da lo que ya daba.', 'Sin jugar: no sé si el jabalí cabe por la puerta.'],
    6: ['La rueda del molino es la pieza de puzle; la casa es decorado.', 'Sin jugar: la compuerta, la rueda y el puente no están probados.'],
    7: ['No existe el objeto «nota»: el cofre da oro y pone la flag.', 'La rima no se lee (sin cartel con texto). Sin huellas.'],
    8: ['Sin guardias: no hay personajes que hablen en el bosque.', 'La puerta pide la nota del apostadero. No va en el claro de salida.'],
    9: ['Beber no cura ni rellena la tinta.', 'No fija la reaparición.'],
}
FONDO, TINTA, GRIS, OCRE = (246, 242, 232), (40, 30, 20), (110, 100, 90), (150, 90, 30)


def fuente(t, negrita=True):
    for n in (('arialbd.ttf',) if negrita else ()) + ('arial.ttf',):
        try:
            return ImageFont.truetype(os.path.join(os.environ.get('WINDIR', 'C:/Windows'), 'Fonts', n), t)
        except OSError:
            pass
    return ImageFont.load_default()


def encajar(im, w, h):
    k = min(w / im.width, h / im.height)
    return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)


def parrafo(d, x, y, texto, f, ancho, color=TINTA, salto=6):
    for linea in textwrap.wrap(texto, ancho):
        d.text((x, y), linea, font=f, fill=color)
        y += f.size + salto
    return y


def lamina(l):
    W, H = 1800, 1000
    im = Image.new('RGB', (W, H), FONDO)
    d = ImageDraw.Draw(im)
    d.text((30, 20), '%d · %s' % (l['n'], l['titulo'].upper()), font=fuente(40), fill=TINTA)
    d.text((30, 72), 'Lugar único del bosque · primera pasada · plantilla %s · mapa %s' % (l['cat'], l['mapa']), font=fuente(19, False), fill=GRIS)
    # Columna izquierda: el plano del concepto y los textos.
    concepto = encajar(Image.open(os.path.join(TANDA, '%d.jpg' % l['n'])), 560, 330)
    d.text((30, 112), 'CONCEPTO', font=fuente(17), fill=OCRE)
    im.paste(concepto, (30, 138))
    y = 138 + concepto.height + 22
    d.text((30, y), 'QUÉ HAY MONTADO', font=fuente(17), fill=OCRE)
    y = parrafo(d, 30, y + 26, l['que'], fuente(20, False), 56) + 14
    d.text((30, y), 'QUÉ FALTA O NO ESTÁ PROBADO', font=fuente(17), fill=OCRE)
    y += 26
    for f in FALTA[l['n']]:
        y = parrafo(d, 30, y, '· ' + f, fuente(20, False), 56, (120, 40, 30)) + 4
    d.text((30, H - 66), 'Entra por: %s · salidas por: %s · necesita: %s' % (l['entrada'], l['bocas'], l['necesita']), font=fuente(17, False), fill=GRIS)
    d.text((30, H - 38), 'Jugarlo solo: escenas/Prueba%s.tscn' % l['mapa'], font=fuente(17, False), fill=GRIS)
    # Derecha: el juego.
    d.text((620, 112), 'EN EL JUEGO · el lugar entero', font=fuente(17), fill=OCRE)
    ancha = encajar(Image.open(os.path.join(TANDA, 'juego', '%d.jpg' % l['n'])), 1150, 560)
    im.paste(ancha, (620, 138))
    y2 = 138 + ancha.height + 14
    d.text((620, y2), 'EN EL JUEGO · con la cámara normal, desde el centro', font=fuente(17), fill=OCRE)
    cerca = encajar(Image.open(os.path.join(TANDA, 'juego', '%d_cerca.jpg' % l['n'])), 1150, H - (y2 + 26) - 20)
    im.paste(cerca, (620, y2 + 26))
    return im


def main():
    os.makedirs(DEST, exist_ok=True)
    todas = []
    for l in montar.lugares():
        im = lamina(l)
        im.save(os.path.join(DEST, '%d_%s.jpg' % (l['n'], l['cat'])), quality=88)
        todas.append((l, Image.open(os.path.join(TANDA, 'juego', '%d.jpg' % l['n'])).resize((800, 450), Image.LANCZOS)))
    hoja = Image.new('RGB', (3 * 800, 3 * 500), FONDO)
    d = ImageDraw.Draw(hoja)
    for k, (l, f) in enumerate(todas):
        x, y = (k % 3) * 800, (k // 3) * 500
        hoja.paste(f, (x, y + 50))
        d.text((x + 14, y + 10), '%d · %s' % (l['n'], l['titulo']), font=fuente(26), fill=TINTA)
    hoja.save(os.path.join(DEST, 'todas.jpg'), quality=86)
    print('escritas %d láminas y todas.jpg en %s' % (len(todas), DEST))


if __name__ == '__main__':
    main()
