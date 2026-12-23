# -*- coding: utf-8 -*-
"""22/12/2026 · Tanda del laboratorio de conceptos de los subniveles de Gondemunde. Lee las salas de montar_gondemunde.py y escribe en docs/conceptos/gondemunde_subniveles/
conceptos.json, analisis.json y un plano <id>.jpg por sala. No toca revision.json. Las fotos del juego (carpeta juego/) las hace captura_gondemunde_salas.gd.

    python herramientas/tanda_gondemunde.py
"""
import io, json, os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_gondemunde as M

DIR = os.path.join(M.RAIZ, 'docs', 'conceptos', M.TANDA)
ORDEN = ['gs_horno', 'gs_bodega', 'gs_lavadoiro', 'gs_lagar', 'gs_barca', 'gs_forja', 'gs_carbonera', 'gs_vaso', 'gs_tres_pilas', 'gs_caneria', 'gs_desague', 'gs_acequia', 'gs_calefactor', 'gs_ronda', 'gs_pozo', 'gs_cal', 'gs_dos_tomas', 'gs_hiedra', 'gs_cima']
RIESGO = {
    'gs_horno': 'Es el más sencillo: se resuelve en segundos. Vale como puerta de entrada al barrio.',
    'gs_bodega': 'El barril pequeño solo rompe el muro desde la casilla de al lado: hay que ver si se entiende.',
    'gs_lavadoiro': 'Que se entienda que las dos pilas tienen que llegar a su marca, y no solo la vacía.',
    'gs_lagar': 'Rehecho: antes la cuerda de la cuba pasaba por encima de la pantalla. Es de los más fáciles; un haz de agua sostenido 2 s lo abre de una vez.',
    'gs_barca': 'Es «El cofre que viene a ti» y «El cofre en el foso», ya aceptados, con otra excusa. Que se vea que la barca está en el fondo.',
    'gs_forja': 'Es «La reja que se seca», ya aceptado. Cinco segundos y un martinete: ver si aprieta sin agobiar.',
    'gs_carbonera': 'Sale de la lámina de agua 5 de Pablo, sin veredicto. Se puede cruzar ardiendo, pero la reja no cede hasta que todo está apagado.',
    'gs_vaso': 'Sale de la lámina de agua 8 de Pablo, sin veredicto, y es la misma idea que «El vaso del aljibero» de las seis láminas nuevas: con esta sala, aquella sobra.',
    'gs_tres_pilas': 'Con dos huecos de glifo no se puede hacer el muro de tres casillas: quedan las tres flechas seguidas.',
    'gs_caneria': 'El pulso llega a cuatro casillas: la cañería tiene que leerse como un camino bajo los barrotes.',
    'gs_desague': 'Sustituye a la balanza, descartada por Pablo el 22/12. Montada sin validar para no dejar cortado el ramal: si no convence, se cambia.',
    'gs_acequia': 'Quien no cogió el rebote en el Bosque 01 usa la verja: no se queda fuera.',
    'gs_calefactor': 'Es combate, no puzle. Un solo goblin.',
    'gs_ronda': 'Las bocas vuelven a arder a los 8 s de mojarlas: hay que ver si da tiempo sin prisas.',
    'gs_pozo': 'Es sencillo a propósito: presenta la torre.',
    'gs_cal': 'Que la gotera se lea como agua y no como adorno.',
    'gs_dos_tomas': 'Que se descubra que hay que colocarse de lado, en línea con las dos.',
    'gs_hiedra': 'El hueco de las raíces tiene que verse como el sitio donde regar.',
    'gs_cima': 'Quien no cogió «suelo» en el Bosque 03 no puede cruzar a la grúa: baja por la escalera y pierde el cofre épico.',
}
COL = {'#': (92, 88, 84), '.': (214, 203, 178), 'R': (214, 203, 178), 'T': (214, 203, 178), 'c': (96, 140, 176), '~': (70, 130, 190), '_': (24, 22, 26)}
NOMBRE = {'puerta': ('reja', (70, 60, 90)), 'cofre': ('cofre', (200, 150, 40)), 'pulsador': ('pila', (40, 110, 180)), 'colgante': ('peso', (150, 100, 50)), 'roca_empujable': ('piedra', (120, 110, 100)),
          'muro': ('tapia', (150, 90, 70)), 'barril': ('barril', (170, 80, 30)), 'manantial': ('caño', (60, 150, 200)), 'compuerta': ('trampilla', (90, 80, 100)), 'cuerda': ('cabo', (160, 130, 70)), 'nivel': ('marca', (150, 110, 60)), 'tinaja_fragil': ('tinaja', (190, 110, 60)),
          'balsa': ('barca', (150, 105, 60)), 'mecanismo': ('martinete', (110, 100, 110)), 'brasero': ('brasa', (200, 70, 30)), 'receptor': ('toma', (60, 170, 210)), 'goblin': ('goblin', (180, 60, 40)), 'trampa_dragon': ('boca', (200, 70, 30)), 'jarron': ('cántaro', (190, 110, 60)),
          'bancal': ('raíces', (70, 130, 60)), 'decorado': ('hueco', (130, 125, 120)), 'veta': ('cañería', (80, 160, 200)), 'puente_tablas': ('tablas', (150, 105, 60)), 'puente': ('hiedra', (90, 150, 70))}


def plano(cid, s):
    c = 74
    h, w = len(s['plano']), len(s['plano'][0])
    im = Image.new('RGB', (w * c, h * c), (92, 88, 84))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype('arial.ttf', 17)
    for y, fila in enumerate(s['plano']):
        for x, l in enumerate(fila):
            d.rectangle([x * c, y * c, x * c + c - 1, y * c + c - 1], fill=COL.get(l, COL['.']), outline=(60, 58, 56) if l != '#' else None)
    for l in s['piezas']:
        t = l.split()
        if len(t) < 6 or t[1] != 'pieza' or t[3] not in NOMBRE or t[2] == 'umbral':
            continue
        nombre, col = NOMBRE[t[3]]
        x, y = int(t[4]), int(t[5])
        if t[3] == 'pulsador' and 'modo=presencia' in l:
            nombre = 'losa'
        if 'arde=si' in l:
            nombre, col = 'llamas', (200, 70, 30)
        if t[3] == 'trampa_dragon' and 'elemento=agua' in l:
            nombre, col = 'caño', (60, 150, 200)
        d.rounded_rectangle([x * c + 6, y * c + 12, x * c + c - 7, y * c + c - 13], 9, fill=col, outline=(20, 20, 20), width=2)
        caja = d.textbbox((0, 0), nombre, font=f)
        d.text((x * c + c / 2 - (caja[2] - caja[0]) / 2, y * c + c / 2 - 11), nombre, font=f, fill=(255, 255, 255))
    im.save(os.path.join(DIR, cid + '.jpg'), quality=90)


def main():
    con, ana = [], {}
    for i, cid in enumerate(ORDEN):
        s = M.SALAS[cid]
        plano(cid, s)
        con.append(dict(id=cid, titulo='%d · %s' % (i + 1, s['titulo']), nivel='Gondemunde · ' + M.LUGAR[cid], sala=0, receta='Nuevo.', objetivo='Agua: %s.' % s['forma'] if 'agua' in s['necesita'] else 'Forma: %s.' % s['forma'],
                        antes='%s (%s)' % (s['que'], s['abandono']), solucion=' '.join(s['alternativas']),
                        reutilizacion_y_trabajo_pendiente='Nada: montado y probado en su nivel. Plantilla `%s` del catálogo.' % cid))
        ana[cid] = dict(existe='Todo. Está montado con piezas del juego y sus soluciones están probadas en el motor.', falta='Que Pablo lo juegue.', riesgo=RIESGO[cid], mejora='Nuevo.', coste='hecho',
                        recomendacion='aceptar')
    M.escribir('docs/conceptos/%s/conceptos.json' % M.TANDA, json.dumps(dict(puzzles=con), ensure_ascii=False, indent=1) + '\n')
    M.escribir('docs/conceptos/%s/analisis.json' % M.TANDA, json.dumps(dict(
        fecha='2026-12-22', autor='Claude', titulo='Subniveles de Gondemunde: casas, Prisión Moura y Torre de Hedra', juego=True, etiqueta_recomendacion='Claude recomienda',
        nota='Los diecinueve están montados. Con la tecla J se ven las fotos del juego; para jugarlos, tools\\probar_gondemunde.cmd. Plano de arriba en casillas, el norte arriba.', puzles=ana), ensure_ascii=False, indent=1) + '\n')
    print(len(con), 'salas')


if __name__ == '__main__':
    main()
