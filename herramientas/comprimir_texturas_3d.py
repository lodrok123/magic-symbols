# -*- coding: utf-8 -*-
"""COMPRIME PARA LA TARJETA GRÁFICA LAS TEXTURAS 3D QUE ENTRARON COMO IMÁGENES 2D (22/12/2026).

Una textura de 2048 px ocupa 21 MB de memoria de vídeo sin comprimir y 5 MB en BPTC, sin diferencia a la vista. Godot importa las nuevas sin comprimir
hasta que alguien las cambia, y los modelos de Meshy traen tres cada uno.

    1. godot --headless --fixed-fps 30 --path . -s res://herramientas/texturas_sin_comprimir.gd -- C:/tmp/malas.json     (las que usa la ruta de la demo)
    2. python herramientas/comprimir_texturas_3d.py C:/tmp/malas.json [--aplicar] [--carpetas arte/meshy/,arte/modelos/]
    3. godot --headless --path . --import          (con el editor cerrado; tarda unos 2 s por textura)

Sin --aplicar solo dice lo que haría. NO toca los mipmaps: el shader común (Ocluso3D + Albedos3D) saca el tono medio de la piedra del mip más pequeño, y encenderlos
en una textura que no los tenía le cambia el color (el musgo del pasadizo se volvía amarillo en el Tránsito al Pantano). Si se quieren encender, es un cambio de aspecto:
fotos antes y después (`medir_rendimiento_demo.gd -- <Nivel> <carpeta> fotos`) y lo decide Pablo. Los ruidos y máscaras de los efectos y las texturas
del suelo quedan fuera de CARPETAS a propósito: ahorran poco y son datos, no color.
"""
import io, json, os, re, sys

sys.stdout.reconfigure(encoding='utf-8')
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CARPETAS = 'arte/meshy/,arte/modelos/,arte/cabana_guardabosques/,arte/provencal/,arte/equipo/,arte/sh_assets/'
# normal_map = 2 (desactivado): BPTC guarda los tres canales; con el formato de normales, un shader que lea el azul se quedaría sin él. detect_3d = 0: que el editor no lo cambie.
PONER = {'compress/mode': '2', 'compress/high_quality': 'true', 'compress/normal_map': '2', 'detect_3d/compress_to': '0'}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    carpetas = tuple((sys.argv[sys.argv.index('--carpetas') + 1] if '--carpetas' in sys.argv else CARPETAS).split(','))
    n, mb = 0, 0.0
    for ruta, v in json.load(io.open(args[0], encoding='utf-8')).items():
        rel = ruta.replace('res://', '')
        if v['modo'] != 0 or not rel.startswith(carpetas):
            continue
        p = os.path.join(REPO, rel + '.import')
        x = io.open(p, encoding='utf-8').read()
        if not re.search(r'(?m)^compress/mode=0$', x):          # ya cambiada
            continue
        for k, val in PONER.items():
            x, c = re.subn(r'(?m)^' + re.escape(k) + r'=.*$', k + '=' + val, x)
            assert c == 1, (rel, k)
        n += 1
        mb += v['lado'] ** 2 * 3 / 1048576.0
        print('  %s (%d px)' % (rel, v['lado']))
        if '--aplicar' in sys.argv:
            io.open(p, 'w', encoding='utf-8', newline='\n').write(x)
    print('%d texturas, unos %d MB de vídeo menos%s' % (n, mb, '' if '--aplicar' in sys.argv else ' (nada cambiado: añade --aplicar)'))


if __name__ == '__main__':
    main()
