"""Trocea las dos hojas de Meshy del 12/12/2026 para la cueva (Pablo: «intégralo para el bioma cueva y sus niveles»).

  Rustic Passage Set  → arco_moura_ladrillo, arco_penas_musgo, carro_fardos
  Mossbound Ruins     → raices_colgantes, losas_musgo, berrocal_musgo

Cada hoja es UNA malla con tres piezas en fila. Se cortan por los huecos (votando por componente conexa), se centra cada pieza en su base y se
lleva a escala de juego con un factor UNIFORME (nada se deforma). Las tres piezas de una hoja comparten sus tres texturas.

Uso (desde la raíz del repo, con numpy):  python herramientas/separar_pasadizo_cueva.py [carpeta de los .glb]
Escribe arte/meshy/pasadizo_cueva/<pieza>.gltf + .bin y las texturas, y arte/piezas/<pieza>.tscn (lo que busca `; atrezo <pieza>`).
"""
import json
import os
import struct
import sys
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parent.parent
OUT = RAIZ / 'arte' / 'meshy' / 'pasadizo_cueva'
PIEZAS = RAIZ / 'arte' / 'piezas'
# hoja → (prefijo de texturas, cortes en X de la hoja, [(pieza, ancho en u del juego, cuerpo)]). El ancho es el lado X de la pieza ya puesta.
# cuerpo: None = solo aspecto; (ancho, alto, fondo) = caja de colisión centrada en la base.
HOJAS = {
    'Rustic_Passage_Set': ('pasaje', (-0.205, 0.198), [
        ('arco_moura_ladrillo', 3.4, None), ('arco_penas_musgo', 4.2, None), ('carro_fardos', 2.4, (1.5, 1.0, 1.1))]),
    'Mossbound_Ruins': ('musgo', (-0.198, 0.119), [
        ('raices_colgantes', 2.4, None), ('losas_musgo', 2.3, None), ('berrocal_musgo', 2.6, (1.7, 1.2, 1.2))]),
}
TIPOS = {5126: '<f4', 5125: '<u4', 5123: '<u2'}
NCOMP = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def separar(carpeta, tipo, prefijo, cortes, piezas):
    src = Path(carpeta) / ('Meshy_AI_%s_20261212_texture.glb' % tipo)
    raw = src.read_bytes()
    n = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20 + n])
    data = raw[28 + n:]

    def vista(i):
        v = doc['bufferViews'][i]
        o = v.get('byteOffset', 0)
        return data[o:o + v['byteLength']]

    def acc(i):
        a = doc['accessors'][i]
        v = doc['bufferViews'][a['bufferView']]
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        k = NCOMP[a['type']]
        return np.frombuffer(data, TIPOS[a['componentType']], a['count'] * k, o).reshape(-1, k)

    prim = doc['meshes'][0]['primitives'][0]
    at = prim['attributes']
    pos, uv, nor = acc(at['POSITION']).astype('<f4'), acc(at['TEXCOORD_0']).astype('<f4'), acc(at['NORMAL']).astype('<f4')
    caras = acc(prim['indices']).astype('<u4').reshape(-1, 3)
    for i, img in enumerate(doc['images']):
        nombre = '%s%d%s' % (prefijo, i, '.jpg' if img['mimeType'] == 'image/jpeg' else '.png')
        (OUT / nombre).write_bytes(vista(img.pop('bufferView')))
        img.pop('mimeType', None)
        img['uri'] = nombre
    # componentes conexas (soldando las costuras de UV) y a qué tramo de la hoja cae cada una
    _, sold = np.unique(pos, axis=0, return_inverse=True)
    sold = sold.reshape(-1)
    padre = np.arange(sold.max() + 1)
    enl = sold[caras]
    while True:
        antes = padre.copy()
        np.minimum.at(padre, enl, padre[enl].min(1)[:, None])
        padre = padre[padre]
        if np.array_equal(antes, padre):
            break
    comp = padre[sold]
    ids = np.digitize(pos[:, 0], cortes)
    for gcomp in np.unique(comp):
        m = comp == gcomp
        ids[m] = np.bincount(ids[m]).argmax()
    assert np.all(np.ptp(ids[caras], axis=1) == 0), 'un corte atraviesa triángulos'
    mat = doc['materials'][0]
    for i, (nombre, ancho, cuerpo) in enumerate(piezas):
        ind, inv = np.unique(caras[ids[caras[:, 0]] == i], return_inverse=True)
        p = pos[ind].copy()
        f = ancho / np.ptp(p[:, 0])                       # UN factor para los tres ejes
        p -= (p.max(0) + p.min(0)) / 2
        p *= f
        p[:, 1] -= p[:, 1].min()
        buf = bytearray()
        vistas, accs = [], []
        for arr, tipo_a, comp_t in ((p.astype('<f4'), 'VEC3', 5126), (nor[ind], 'VEC3', 5126), (uv[ind], 'VEC2', 5126), (inv.astype('<u4').reshape(-1), 'SCALAR', 5125)):
            vistas.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': arr.nbytes, 'target': 34963 if tipo_a == 'SCALAR' else 34962})
            a = {'bufferView': len(vistas) - 1, 'componentType': comp_t, 'count': len(arr), 'type': tipo_a}
            if len(accs) == 0:
                a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
            accs.append(a)
            buf.extend(arr.tobytes())
        g = {'asset': {'version': '2.0', 'generator': 'separar_pasadizo_cueva.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': nombre, 'mesh': 0}],
             'meshes': [{'name': nombre, 'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}, 'indices': 3, 'material': 0}]}],
             'materials': [dict(mat, name=prefijo)], 'textures': doc['textures'], 'images': doc['images'], 'samplers': doc.get('samplers', []),
             'accessors': accs, 'bufferViews': vistas, 'buffers': [{'uri': nombre + '.bin', 'byteLength': len(buf)}]}
        if not g['samplers']:
            g.pop('samplers')
        (OUT / (nombre + '.bin')).write_bytes(buf)
        (OUT / (nombre + '.gltf')).write_text(json.dumps(g), encoding='utf8')
        d = np.ptp(p, axis=0)
        print('%-22s %6d caras  factor %.2f  mide %.2f x %.2f x %.2f u' % (nombre, len(inv) // 3, f, d[0], d[1], d[2]))
        escena = ['[gd_scene format=3]', '', '[ext_resource type="PackedScene" path="res://arte/meshy/pasadizo_cueva/%s.gltf" id="1"]' % nombre, '']
        if cuerpo:
            escena += ['[sub_resource type="BoxShape3D" id="caja"]', 'size = Vector3(%.2f, %.2f, %.2f)' % cuerpo, '']
        escena += ['[node name="%s" type="Node3D"]' % nombre, 'metadata/id = "%s"' % nombre, 'metadata/bloquea = %s' % ('true' if cuerpo else 'false'), 'metadata/reactivo = false',
                   'metadata/inflamable = false', 'metadata/categoria = "atrezo"', '', '[node name="modelo" parent="." instance=ExtResource("1")]', '']
        if cuerpo:
            escena += ['[node name="cuerpo" type="StaticBody3D" parent="."]', 'collision_layer = 1024', 'collision_mask = 0', '',
                       '[node name="forma_0" type="CollisionShape3D" parent="cuerpo"]', 'position = Vector3(0, %.2f, 0)' % (cuerpo[1] / 2), 'shape = SubResource("caja")', '']
        (PIEZAS / (nombre + '.tscn')).write_text('\n'.join(escena), encoding='utf8')


if __name__ == '__main__':
    carpeta = sys.argv[1] if len(sys.argv) > 1 else str(Path.home() / 'Downloads')
    OUT.mkdir(parents=True, exist_ok=True)
    for tipo, (prefijo, cortes, piezas) in HOJAS.items():
        separar(carpeta, tipo, prefijo, cortes, piezas)
