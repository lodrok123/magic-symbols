# -*- coding: utf-8 -*-
"""PRUEBA DE RENDIMIENTO DE LA DEMO (22/12/2026): coste de cada parte, tirones y memoria en toda la ruta, y comparación con la medida guardada.

    python herramientas/medir_demo.py [--niveles A,B] [--solo coste,tirones,cpu,fugas] [--salida carpeta] [--fijar-base]

Lee los niveles de `Niveles.RUTA_DEMO` (si la ruta cambia, no hay que tocar nada aquí) y encadena, un Godot cada vez:
  coste    medir_rendimiento_demo.gd   GPU y CPU en 4 sitios de cada nivel, quitando una parte cada vez; memoria de vídeo y texturas.
  tirones  medir_tirones.gd            recorrido andando, apuntando y lanzando: fotogramas de más de 25 ms.
  cpu      perfil_cpu_scripts.gd       ms por fotograma de cada script (sin ventana).
  fugas    medir_fugas.gd              tres vueltas a la ruta con ventana: lo que crece de una a otra es fuga.
Deja <salida>/informe.md y <salida>/resumen.json. Con --fijar-base guarda el resumen en docs/rendimiento/base_demo.json; sin él, compara con ese archivo y acaba con
código 1 si algo ha empeorado más que el ruido (MARGEN). Las cifras solo se comparan en la misma máquina, sin otro Godot abierto (si hay alguno, avisa y no mide).
"""
import argparse, io, json, os, re, subprocess, sys, tempfile, time

sys.stdout.reconfigure(encoding='utf-8')
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(REPO, 'docs', 'rendimiento', 'base_demo.json')
OBJETIVO_MS = 16.7
# clave del resumen -> (nombre, margen relativo, margen absoluto): solo cuenta como empeorado lo que pasa de LOS DOS
MARGEN = {
    'gpu_ms': ('GPU, peor sitio (ms)', 0.10, 0.5), 'fotograma_p95_ms': ('Fotograma, percentil 95 (ms)', 0.15, 2.0),
    'cpu_render_ms': ('CPU de dibujo (ms)', 0.15, 0.4), 'scripts_ms': ('Scripts por fotograma (ms)', 0.15, 0.4),
    'llamadas': ('Llamadas de dibujo', 0.10, 100), 'vram_mb': ('Memoria de vídeo (MB)', 0.05, 80), 'carga_s': ('Carga (s)', 0.25, 4.0),
    'tirones_100k': ('Tirones al andar (por 1.000 fotogramas)', 0.30, 3.0), 'peor_andar_ms': ('Peor fotograma andando (ms)', 0.30, 60.0),
}


def godot():
    f = os.path.join(REPO, 'tools', 'godot_local.txt')
    if os.path.exists(f):
        r = io.open(f, encoding='utf-8-sig').readline().strip().strip('"')
        if os.path.exists(r):
            c = r.replace('_win64.exe', '_win64_console.exe')
            return c if c.endswith('_console.exe') and os.path.isfile(c) else r
    casa = os.path.expanduser(r'~\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe')
    return casa if os.path.exists(casa) else os.path.join(REPO, 'tools', 'Godot_v4.7.2-stable_win64.exe')


def otros_godot():
    s = subprocess.run(['tasklist', '/FO', 'CSV', '/NH'], capture_output=True, text=True, errors='replace').stdout
    return sum(1 for l in s.splitlines() if l.lower().startswith('"godot'))


def ruta_demo():
    t = io.open(os.path.join(REPO, 'nucleo', 'niveles.gd'), encoding='utf-8').read()
    b = re.search(r'const RUTA_DEMO: Array = \[(.*?)\n\]', t, re.S).group(1)
    filas = re.findall(r'^\s*\["(\w+)", *"\w+", *"(\w+):', b, re.M)
    esc = dict(re.findall(r'^\s*"(\w+)": *"(res://[^"]+)"', t, re.M))
    return list(dict.fromkeys([filas[0][0]] + [f[1] for f in filas])), esc   # 24/12: la ruta repite niveles; cada uno una vez


def corre(args, log, tope, datos):
    env = dict(os.environ, APPDATA=datos)          # partidas y ajustes aparte: ni toca los de quien mide ni depende de ellos
    t0 = time.time()
    with open(log, 'w', encoding='utf-8') as f:
        p = subprocess.Popen([godot(), '--path', REPO] + args, stdout=f, stderr=subprocess.STDOUT, env=env, cwd=REPO)
        try:
            cod = p.wait(timeout=tope)
        except subprocess.TimeoutExpired:
            subprocess.run(['taskkill', '/PID', str(p.pid), '/T', '/F'], capture_output=True)
            cod = 'tope'
    print('    %s · código %s · %d s' % (os.path.basename(log), cod, time.time() - t0), flush=True)
    return io.open(log, encoding='utf-8', errors='replace').read()


def lee(f):
    return json.load(io.open(f, encoding='utf-8')) if os.path.exists(f) else None


def resume(nivel, sal):
    r = {}
    d = lee(os.path.join(sal, nivel + '.json'))
    if d:
        todo = [f for v in d['vistas'] for f in v['filas'] if f['quita'] == 'todo']
        peor = max(todo, key=lambda f: f['gpu_ms'])
        ruido = max([v.get('ruido_gpu_ms', 0) for v in d['vistas']])
        r.update(gpu_ms=peor['gpu_ms'], cpu_render_ms=max(f['cpu_render_ms'] for f in todo), fotograma_p95_ms=max(f['fotograma_p95_ms'] for f in todo),
                 llamadas=max(f['llamadas'] for f in todo), triangulos=max(f['triangulos'] for f in todo), vram_mb=d['vram_mb'], carga_s=d['carga_s'], ruido_gpu_ms=ruido)
        if 'sin_enemigos' in d:
            r['enemigos_ms'] = round(d['con_enemigos']['fotograma_ms'] - d['sin_enemigos']['fotograma_ms'], 2)
        partes = {}
        for v in d['vistas']:
            for f in v['filas']:
                if f['quita'] != 'todo':
                    partes.setdefault(f['quita'], []).append(f['ahorra_gpu_ms'])
        r['partes'] = {k: round(sum(x) / len(x), 2) for k, x in partes.items()}
        grupos = {}
        for v in d['vistas']:
            for g in v.get('grupos', []):
                grupos.setdefault(g['grupo'], []).append(g)
        r['grupos'] = sorted(([k, max(g['ahorra_gpu_ms'] for g in x), max(g['ahorra_llamadas'] for g in x), max(g['triangulos'] for g in x)] for k, x in grupos.items()),
                             key=lambda x: -x[1])[:10]
        r['texturas'] = d.get('texturas', {})
    t = lee(os.path.join(sal, nivel + '_tirones.json'))
    if t:
        an = [f for f in t['fotogramas'] if f['fase'] == 'andar']
        lentos = [f for f in an if f['ms'] > t['umbral']]
        r['tirones_100k'] = round(1000.0 * len(lentos) / max(1, len(an)), 1)
        r['peor_andar_ms'] = round(max([f['ms'] for f in an] or [0]), 0)
        r['apuntar_ms'] = t['apuntar_ms']
        r['peores'] = [[round(f['ms']), f['fase'], f['celda'], f['pipes'], f['proc'], f['fis'], f['gpu']]
                       for f in sorted((f for f in t['fotogramas'] if f['ms'] > t['umbral'] and f['fase'] != 'salto'), key=lambda f: -f['ms'])[:12]]
        lan = sorted(f['ms'] for f in t['fotogramas'] if f['fase'] == 'lanzar')
        r['lanzar_p99_ms'] = round(lan[int(len(lan) * 0.99)], 1) if lan else 0
    c = os.path.join(sal, nivel + '_cpu.log')
    if os.path.exists(c):
        txt = io.open(c, encoding='utf-8', errors='replace').read()
        m = re.search(r'total cronometrado ≈ ([\d.]+) ms', txt)
        if m:
            r['scripts_ms'] = float(m.group(1))
        r['scripts'] = [[float(a), float(b), int(n), q.strip()] for a, b, n, q in
                        re.findall(r'^@@ +([\d.]+) \| +([\d.]+) \| +(\d+) \| +[\d.]+ \| (.+)$', txt, re.M)][:10]
    return r


def num(x, dec=1):
    return ('%.*f' % (dec, x)).replace('.', ',') if isinstance(x, (int, float)) else '—'


def informe(res, base, fugas, sal):
    niv = list(res)
    l = ['# Rendimiento de la demo · %s' % time.strftime('%d/%m/%Y %H:%M'), '', 'Objetivo: 60 fps = %s ms por fotograma, a 1600 × 900.' % num(OBJETIVO_MS), '',
         '| Nivel | GPU peor sitio | p95 fotograma | CPU dibujo | Scripts | Enemigos | Llamadas | Vídeo MB | Carga s | Tirones /1.000 | Peor andando | Ruido GPU |', '|---|' + '---|' * 11]
    for n in niv:
        r = res[n]
        l.append('| %s | %s |' % (n, ' | '.join([num(r.get('gpu_ms')), num(r.get('fotograma_p95_ms')), num(r.get('cpu_render_ms')), num(r.get('scripts_ms'), 2), num(r.get('enemigos_ms'), 2),
                 num(r.get('llamadas'), 0), num(r.get('vram_mb'), 0), num(r.get('carga_s')), num(r.get('tirones_100k')), num(r.get('peor_andar_ms'), 0), num(r.get('ruido_gpu_ms'), 2)])))
    partes = []
    for n in niv:
        partes += [p for p in res[n].get('partes', {}) if p not in partes]
    if partes:
        l += ['', '## Lo que cuesta cada parte (ms de GPU que se ahorran al quitarla, media de los sitios)', '', '| Parte | ' + ' | '.join(niv) + ' |', '|---|' + '---|' * len(niv)]
        for p in sorted(partes, key=lambda p: -max(res[n].get('partes', {}).get(p, 0) for n in niv)):
            l.append('| %s | %s |' % (p, ' | '.join(num(res[n].get('partes', {}).get(p), 2) for n in niv)))
    for n in niv:
        r = res[n]
        l += ['', '## ' + n]
        if r.get('grupos'):
            l += ['', '**Mallas que más cuestan** (ms de GPU en su peor sitio · llamadas · triángulos): ' + '; '.join('%s %s · %d · %s' % (g[0], num(g[1], 2), g[2], '{:,}'.format(g[3]).replace(',', '.')) for g in r['grupos'][:8])]
        if r.get('texturas'):
            x = r['texturas']
            l += ['', '**Texturas** (%s MB en %d): ' % (num(x['total_mb'], 0), x['cuantas']) + '; '.join('%s %s' % (c[0], num(c[1], 0)) for c in x['carpetas'][:8]),
                  '', '**Las mayores**: ' + '; '.join('%s MB %d×%d %s' % (num(m[0]), m[1], m[2], m[3].replace('res://', '')) for m in x['mayores'][:8])]
        if r.get('scripts'):
            l += ['', '**Scripts más caros** (ms por fotograma de proceso + física, copias): ' + '; '.join('%s %s (%d)' % (s[3], num(s[0] + s[1], 2), s[2]) for s in r['scripts'][:8])]
        if r.get('peores'):
            l += ['', '**Peores fotogramas** (ms, fase, casilla, materiales compilados, proceso, física, GPU):'] + ['- %d ms · %s · %s · %d · %s · %s · %s' % (p[0], p[1], p[2], p[3], num(p[4]), num(p[5]), num(p[6])) for p in r['peores'][:8]]
    if fugas:
        l += ['', '## Memoria entre niveles', ''] + ['    ' + f for f in fugas]
    peor = []
    if base:
        l += ['', '## Frente a la medida guardada (%s)' % base.get('fecha', '?'), '', '| Nivel | Medida | Antes | Ahora | |', '|---|---|---|---|---|']
        for n in niv:
            b = base['niveles'].get(n, {})
            for k, (nom, rel, ab) in MARGEN.items():
                if k in b and k in res[n]:
                    d = res[n][k] - b[k]
                    if abs(d) > ab and abs(d) > rel * abs(b[k]):
                        l.append('| %s | %s | %s | %s | %s |' % (n, nom, num(b[k]), num(res[n][k]), '**peor**' if d > 0 else 'mejor'))
                        if d > 0:
                            peor.append((n, nom))
        l.append('' if peor else '\nNada ha empeorado por encima del ruido.')
    txt = '\n'.join(l) + '\n'
    io.open(os.path.join(sal, 'informe.md'), 'w', encoding='utf-8', newline='\n').write(txt)
    print(txt)
    return peor


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--niveles', default='')
    ap.add_argument('--solo', default='coste,tirones,cpu,fugas')
    ap.add_argument('--salida', default=os.path.join(REPO, 'output', 'rendimiento', time.strftime('%Y-%m-%d_%H%M')))
    ap.add_argument('--fijar-base', action='store_true')
    ap.add_argument('--aunque-haya-otros', action='store_true', help='mide aunque haya otro Godot abierto (las cifras no valdrán)')
    ap.add_argument('--rehacer-informe', action='store_true', help='no mide: vuelve a escribir el informe de --salida')
    a = ap.parse_args()
    ruta, esc = ruta_demo()
    niveles = [n for n in a.niveles.split(',') if n] or ruta
    solo = a.solo.split(',')
    sal = os.path.abspath(a.salida)
    os.makedirs(sal, exist_ok=True)
    if not a.rehacer_informe:
        n = otros_godot()
        if n and not a.aunque_haya_otros:
            print('Hay %d Godot abiertos: con ellos las cifras no valen. Ciérralos y repite (o usa --aunque-haya-otros).' % n)
            return 2
        datos = os.path.join(tempfile.gettempdir(), 'medir_demo_datos')
        os.makedirs(datos, exist_ok=True)
        ven = ['--resolution', '1600x900']
        for niv in niveles:
            print('===== ' + niv, flush=True)
            if 'coste' in solo:
                corre(ven + ['--fixed-fps', '60', '-s', 'res://herramientas/medir_rendimiento_demo.gd', '--', niv, sal.replace('\\', '/')], os.path.join(sal, niv + '_coste.log'), 1500, datos)
            if 'tirones' in solo:
                corre(ven + ['--disable-vsync', '-s', 'res://herramientas/medir_tirones.gd', '--', 'escena=' + esc[niv], 'paradas=8', 'salida=' + sal.replace('\\', '/') + '/' + niv + '_tirones.json'],
                      os.path.join(sal, niv + '_tirones.log'), 1200, datos)
            if 'cpu' in solo:
                corre(['--headless', '-s', 'res://herramientas/perfil_cpu_scripts.gd', '--', esc[niv], '300', 'desglose=no'], os.path.join(sal, niv + '_cpu.log'), 600, datos)
        if 'fugas' in solo:
            print('===== memoria entre niveles', flush=True)
            corre(ven + ['--fixed-fps', '30', '-s', 'res://herramientas/medir_fugas.gd', '--', 'viajes', '3', 'ruta'], os.path.join(sal, 'fugas.log'), 3600, datos)
    fl = os.path.join(sal, 'fugas.log')
    fugas = [x.rstrip() for x in io.open(fl, encoding='utf-8', errors='replace') if re.match(r'^(FOTO|FALLO|--- |  (objetos|nodos|recursos|huerfanos|memoria|vídeo))', x)] if os.path.exists(fl) else []
    res = {n: resume(n, sal) for n in niveles}
    res = {n: r for n, r in res.items() if r}
    resumen = {'fecha': time.strftime('%Y-%m-%d %H:%M'), 'niveles': res, 'fugas': fugas}
    json.dump(resumen, io.open(os.path.join(sal, 'resumen.json'), 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
    peor = informe(res, None if a.fijar_base else lee(BASE), fugas, sal)
    if a.fijar_base:
        json.dump(resumen, io.open(BASE, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
        print('Base guardada en ' + BASE)
    print('Informe: ' + os.path.join(sal, 'informe.md'))
    return 1 if peor else 0


if __name__ == '__main__':
    sys.exit(main())
