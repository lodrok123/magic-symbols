# -*- coding: utf-8 -*-
"""Tabla de coste por nivel y por categoría a partir de los .json de herramientas/medir_rendimiento_demo.gd (13/12/2026, plan de optimización, fase 2).

    python herramientas/tabla_rendimiento.py <carpeta con los .json>

Escribe <carpeta>/tabla_rendimiento.md y la imprime. El objetivo de la demo es 60 fps: 16,7 ms por fotograma.
"""
import glob, io, json, os, sys

OBJETIVO_MS = 16.7
ORDEN = ['TerraFina', 'CuevaTerrafinaPrototipo01', 'Bosque01Prototipo01', 'BosqueProto02', 'MonteSumicio', 'BosqueCabana']


def n(x, dec=1):
    return ('%.*f' % (dec, x)).replace('.', ',')


def main():
    carpeta = sys.argv[1] if len(sys.argv) > 1 else 'output/rendimiento'
    datos = {}
    for ruta in glob.glob(os.path.join(carpeta, '*.json')):
        d = json.load(io.open(ruta, encoding='utf-8'))
        if 'vistas' in d:
            datos[d['nivel']] = d
    niveles = [x for x in ORDEN if x in datos] + sorted(x for x in datos if x not in ORDEN)
    lin = ['# Coste por nivel', '', 'Objetivo: 60 fps = %s ms por fotograma. «Peor sitio» = el de mayor tiempo real por fotograma de los cuatro medidos.' % n(OBJETIVO_MS), '',
           'Fotograma = tiempo real entre fotogramas sin sincronía (mediana / percentil 95 / peor de 90). Pico de proceso y de física = el peor fotograma del último segundo, según el motor.', '',
           '| Nivel | Carga (s) | Fotograma (ms) | p95 | Peor | fps | GPU (ms) | Pico de proceso (ms) | Pico de física (ms) | CPU de render (ms) | Llamadas | Triángulos | VRAM (MB) |',
           '|---|---|---|---|---|---|---|---|---|---|---|---|---|']
    for niv in niveles:
        d = datos[niv]
        todo = [f for v in d['vistas'] for f in v['filas'] if f['quita'] == 'todo']
        peor = max(todo, key=lambda f: f.get('fotograma_ms', f['gpu_ms']))
        ft = peor.get('fotograma_ms', 0.0)
        lin.append('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d | %s | %s |' % (
            niv, n(d['carga_s']), n(ft), n(peor.get('fotograma_p95_ms', 0)), n(peor.get('fotograma_peor_ms', 0)), n(1000.0 / ft, 0) if ft > 0 else '?',
            n(peor['gpu_ms']), n(peor.get('pico_proceso_ms', 0)), n(peor.get('pico_fisica_ms', 0)),
            n(peor['cpu_render_ms']), peor['llamadas'], '{:,}'.format(peor['triangulos']).replace(',', '.'), n(d.get('vram_mb', 0), 0)))
    lin += ['', '# Qué ahorra quitar cada categoría (ms de GPU, media de los sitios medidos)', '',
            '| Nivel | GPU con todo | ' + ' | '.join(c for c in _cats(datos)) + ' |', '|---|---|' + '---|' * len(_cats(datos))]
    for niv in niveles:
        d = datos[niv]
        fila = []
        for c in _cats(datos):
            v = [f['ahorra_gpu_ms'] for vv in d['vistas'] for f in vv['filas'] if f['quita'] == c]
            fila.append(n(sum(v) / len(v), 2) if v else '')
        base = [f['gpu_ms'] for vv in d['vistas'] for f in vv['filas'] if f['quita'] == 'todo']
        lin.append('| %s | %s | %s |' % (niv, n(sum(base) / len(base), 2), ' | '.join(fila)))
    lin += ['', '# Qué hay en cada nivel', '', '| Nivel | Nodos | Mallas sueltas | Lotes | Copias en lotes | Luces puntuales | Con sombra | Partículas | Enemigos |', '|---|---|---|---|---|---|---|---|---|']
    for niv in niveles:
        c = datos[niv].get('censo', {})
        lin.append('| %s | %s |' % (niv, ' | '.join(str(c.get(k, '')) for k in ['nodos', 'mallas_sueltas', 'lotes', 'copias_en_lotes', 'luces_puntuales', 'luces_con_sombra', 'particulas', 'enemigos'])))
    txt = '\n'.join(lin) + '\n'
    io.open(os.path.join(carpeta, 'tabla_rendimiento.md'), 'w', encoding='utf-8', newline='\n').write(txt)
    sys.stdout.reconfigure(encoding='utf-8')
    print(txt)


def _cats(datos):
    cats = []
    for d in datos.values():
        for v in d['vistas']:
            for f in v['filas']:
                if f['quita'] != 'todo' and f['quita'] not in cats:
                    cats.append(f['quita'])
    return cats


if __name__ == '__main__':
    main()
