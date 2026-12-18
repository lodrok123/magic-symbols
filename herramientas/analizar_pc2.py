"""Analizar un ZIP devuelto por PROBAR_TODO.cmd, sin extraer ni ejecutar archivos."""
import csv
import io
import math
import statistics
import sys
import zipfile
from collections import defaultdict
from pathlib import Path

def rows(z, filename):
    match = [f for f in z.infolist() if f.filename.replace('\\','/').split('/')[-1] == filename]
    if len(match) != 1 or match[0].file_size > 2_000_000:
        raise ValueError(f'Falta {filename}, está repetido o excede el tamaño previsto')
    return list(csv.DictReader(io.StringIO(z.read(match[0]).decode('utf-8-sig')),delimiter=';'))

def number(x):
    value = float(x.replace(',','.'))
    if not math.isfinite(value):
        raise ValueError('Valor no finito')
    return value

def safe(v):
    return ''.join(c if c.isalnum() or c in ' ·._-/' else ' ' for c in str(v))[:120]

def analizar(archivo):
    with zipfile.ZipFile(archivo) as z:
        modo = z.read('modo.txt').decode('ascii').strip() if 'modo.txt' in z.namelist() else 'anterior'
        resumen = rows(z,'resumen.csv')
        medidas = rows(z,'medidas.csv') if any(f.endswith('medidas.csv') for f in z.namelist()) else []
    casos = defaultdict(dict)
    avisos = []
    tiempos = []
    esperadas = {'anterior':21,'completo':29,'quimica':8,'viento':3,'completo_viento':32,'puentes':4,'completo_puentes':36,'montana':3,'completo_montana':39,'completo_cargas':39,'cargas':2,'fundicion':3,'completo_fundicion':42,'viaducto':3,'completo_viaducto':45,'interacciones':3,'completo_interacciones':48,'valle':3,'completo_valle':51,'taller':3,'completo_taller':54,'santuario':3,'completo_santuario':57,'rebobinado':3,'completo_rebobinado':60,'molino':3,'completo_molino':63,'camaras':3,'completo_camaras':66}[modo]
    if len(resumen) != esperadas or len({r['prueba'] for r in resumen}) != esperadas:
        avisos.append(f'Se esperaban {esperadas} ejecuciones diferentes.')
    if modo in ('cargas','completo_cargas','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        for nombre in ('prueba_flotador','prueba_conjuntos_mecanicos'):
            if not any(r['prueba'].endswith('-'+nombre+'-60') for r in resumen):
                avisos.append('Falta '+nombre)
    quimica = {}
    for r in resumen:
        if r['estado'] != 'OK':
            avisos.append(safe(r['prueba']) + ' · ' + safe(r['estado']))
        if r['aviso_cierre'].lower() == 'true':
            avisos.append(safe(r['prueba']) + ' · revisar recursos al salir')
        if r['agua_ms']:
            tiempos.append(number(r['agua_ms']))
    for r in medidas:
        if r['prueba']=='fisica_pc2/quimica':
            caso = safe(r['caso'])
            if caso in quimica or r['ok'].lower() != 'true':
                avisos.append(f'{caso} · revisar el registro')
            quimica[caso] = (int(number(r['valor'])),r['ok'].lower()=='true')
            continue
        key = (safe(r['prueba']),safe(r['caso']),safe(r['unidad']))
        hz = int(r['hz'])
        if hz in casos[key] or hz not in (30,60,120):
            raise ValueError('Frecuencia inesperada o repetida')
        casos[key][hz] = number(r['valor']) if r['valor'] else None
        if r['ok'].lower() != 'true':
            avisos.append(f'{key[1]} · {hz} Hz fuera de tolerancia')
    if modo in ('quimica','completo','completo_viento','completo_puentes','completo_montana','completo_cargas','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras') and set(quimica)!={f'Q{i:02}' for i in range(1,9)}:
        avisos.append('Faltan resultados de química o hay identificadores imprevistos.')
    n = {'quimica':0,'viento':12,'completo_viento':39,'puentes':16,'completo_puentes':55,'montana':18,'completo_montana':73,'completo_cargas':73,'cargas':0,'fundicion':24,'completo_fundicion':97,'viaducto':32,'completo_viaducto':129,'interacciones':36,'completo_interacciones':165,'valle':32,'completo_valle':197,'taller':40,'completo_taller':237,'santuario':40,'completo_santuario':277,'rebobinado':32,'completo_rebobinado':309,'molino':36,'completo_molino':345,'camaras':40,'completo_camaras':385}.get(modo,27)
    if len(casos)!=n or any(set(serie)!={30,60,120} for serie in casos.values()):
        avisos.append(f'Se esperaban {n*3} mediciones físicas. Revisar pruebas incompletas.')
    if modo in ('puentes','completo_puentes','completo_montana','completo_cargas','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        pasos = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/puentes'}
        if pasos!={f'P{i:02}' for i in range(1,17)}:
            avisos.append('Revisar los identificadores P01 a P16.')
        if not any('prueba_caminos' in r['prueba'] for r in resumen):
            avisos.append('Falta el control de rutas del juego.')
    if modo in ('viento','completo_viento','completo_puentes','completo_montana','completo_cargas','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        viento = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/viento'}
        if viento!={f'V{i:02}' for i in range(1,13)}:
            avisos.append('Revisar los identificadores V01 a V12.')
    if modo in ('montana','completo_montana','completo_cargas','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        montana = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/montana'}
        if montana!={f'M{i:02}' for i in range(1,19)}:
            avisos.append('Revisar los identificadores M01 a M18.')
    if modo in ('fundicion','completo_fundicion','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/fundicion'}
        if ids!={f'U{i:02}' for i in range(1,25)}:
            avisos.append('Revisar los identificadores U01 a U24.')
    if modo in ('viaducto','completo_viaducto','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/viaducto'}
        if ids!={f'E{i:02}' for i in range(1,33)}:
            avisos.append('Revisar los identificadores E01 a E32.')
    if modo in ('interacciones','completo_interacciones','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/interacciones'}
        if ids!={f'J{i:02}' for i in range(1,37)}:
            avisos.append('Revisar los identificadores J01 a J36.')
    if modo in ('valle','completo_valle','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/valle'}
        if ids!={f'L{i:02}' for i in range(1,33)}:
            avisos.append('Revisar los identificadores L01 a L32.')
    if modo in ('taller','completo_taller','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/taller'}
        if ids!={f'A{i:02}' for i in range(1,41)}:
            avisos.append('Revisar los identificadores A01 a A40.')
    if modo in ('santuario','completo_santuario','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/santuario'}
        if ids!={f'S{i:02}' for i in range(1,41)}:
            avisos.append('Revisar los identificadores S01 a S40.')
    if modo in ('rebobinado','completo_rebobinado','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/rebobinado'}
        if ids!={f'R{i:02}' for i in range(1,33)}:
            avisos.append('Revisar los identificadores R01 a R32.')
    if modo in ('molino','completo_molino','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/molino'}
        if ids!={f'N{i:02}' for i in range(1,37)}:
            avisos.append('Revisar los identificadores N01 a N36.')
    if modo in ('camaras','completo_camaras'):
        ids = {key[1].split(' ')[0] for key in casos if key[0]=='fisica_pc2/camaras'}
        if ids!={f'D{i:02}' for i in range(1,41)}:
            avisos.append('Revisar los identificadores D01 a D40.')
    if modo not in ('quimica','viento','puentes','montana','cargas','fundicion','viaducto','interacciones','valle','taller','santuario','rebobinado','molino','camaras') and len(tiempos) != 3:
        avisos.append('Faltan tiempos de la simulación de agua.')
    lines = ['# Resultados de física del segundo PC','',f'{len(resumen)} ejecuciones y {len(medidas)} mediciones.','']
    if tiempos:
        lines += [f'Agua · mediana de {statistics.median(tiempos):.2f} ms por paso. Objetivo inferior a 4 ms.',
                  'Valores en ms por paso · ' + ', '.join(f'{v:.2f}' for v in tiempos),'']
    lines += ['## Incidencias y avisos',''] + ['- '+s for s in (avisos or ['Sin incidencias registradas.'])]
    if quimica:
        lines += ['','## Química y mecanismos','','| Caso | Controles | Resultado |','|---|---:|---|']
        for caso,(n,ok) in sorted(quimica.items()):
            lines.append(f"| {caso} | {n} | {'OK' if ok else 'Revisar'} |")
    if casos:
        lines += ['','## Variación por paso físico','',
              'La amplitud es la diferencia entre máximo y mínimo. Un guion indica que falta una medición.',
              '','| Ensayo | Medición | Unidad | 30 Hz | 60 Hz | 120 Hz | Amplitud |','|---|---|---|---:|---:|---:|---:|']
    for key,serie in sorted(casos.items()):
        vals = [serie.get(hz) for hz in (30,60,120)]
        vals.append(max(vals)-min(vals) if None not in vals else None)
        lines.append('| '+' | '.join([key[0].split('/')[-1],*key[1:]] + ['—' if v is None else f'{v:.5g}' for v in vals])+' |')
    target = archivo.with_suffix('.analisis.md')
    target.write_text('\n'.join(lines)+'\n',encoding='utf-8')
    print(target)

if __name__ == '__main__':
    if len(sys.argv)!=2:
        raise SystemExit('Indica el ZIP de resultados del segundo PC.')
    analizar(Path(sys.argv[1]).resolve())
