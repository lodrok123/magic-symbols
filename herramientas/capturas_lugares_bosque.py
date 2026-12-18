# -*- coding: utf-8 -*-
"""12/12/2026 · Láminas del juego de los lugares únicos del bosque: lanza herramientas/captura_lugares_bosque.gd lugar a lugar (un proceso de Godot por
lugar) y deja las fotos en docs/conceptos/lugares_bosque/juego/<n>.jpg y <n>_cerca.jpg (nivel 2 del laboratorio de conceptos, tecla J).

    python herramientas/capturas_lugares_bosque.py [n ...]      sin números: los nueve
Necesita ventana (se ve parpadear Godot). Tarda ~30 s por lugar.
"""
import os, sys, subprocess

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, 'herramientas'))
import montar_lugares_bosque as montar


def godot():
    for g in (os.environ.get('GODOT_EXE', ''), os.path.join(RAIZ, 'tools', 'Godot_v4.7.2-stable_win64.exe')):
        if g and os.path.exists(g):
            return g
    local = os.path.join(RAIZ, 'tools', 'godot_local.txt')
    if os.path.exists(local):
        g = open(local, encoding='utf8').read().strip().strip('"')
        if os.path.exists(g):
            return g
    sys.exit('No encuentro Godot: define GODOT_EXE o tools/godot_local.txt')


def main():
    solo = [int(a) for a in sys.argv[1:]]
    exe = godot()
    malos = []
    for l in montar.lugares():
        if solo and l['n'] not in solo:
            continue
        print('[%d] %s' % (l['n'], l['mapa']), flush=True)
        try:
            r = subprocess.run([exe, '--path', RAIZ, '--script', 'res://herramientas/captura_lugares_bosque.gd', '--', l['mapa'], str(l['n'])],
                               capture_output=True, text=True, encoding='utf8', errors='replace', timeout=400)
            for s in (r.stdout + r.stderr).splitlines():
                if s.startswith(('lugar ', 'FALLO', 'FALLOS')) or 'Puzle3D' in s or 'SCRIPT ERROR' in s:
                    print('   ' + s[:300], flush=True)
            if r.returncode != 0:
                malos.append(l['mapa'])
        except subprocess.TimeoutExpired:
            print('   tiempo agotado', flush=True)
            malos.append(l['mapa'])
    print('lugares con fallos: %s' % (', '.join(malos) or 'ninguno'))


if __name__ == '__main__':
    main()
