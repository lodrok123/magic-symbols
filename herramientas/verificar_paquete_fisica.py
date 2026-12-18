"""Comprobar el ZIP y probar la copia extraída fuera del proyecto original."""
import re
import subprocess
import os
import time
import zipfile
from pathlib import Path

out = Path(__file__).resolve().parents[1] / 'output/PruebasFisica'
dest = out.parents[1] / ('qa-' + hex(time.time_ns())[-6:])
dest.mkdir()
(dest / '.gdignore').touch()
with zipfile.ZipFile(out / 'MagicSymbols-Pruebas.zip') as z:
    names = set(z.namelist())
    assert len(names) == len(z.infolist())
    for item in z.infolist():
        assert item.filename.startswith('MagicSymbols/') and '..' not in item.filename.split('/')
        z.extract(item, dest)  # La lectura completa verifica los CRC.
    print('CRC correctos:', len(names), flush=True)

root = dest / 'MagicSymbols'
for path in ['INICIAR.cmd', 'GODOT-LICENCIAS.txt', 'project.godot', '.godot/global_script_class_cache.cfg']:
    assert (root / path).is_file(), path
for scene in re.findall(r'set "escena=([^"]+)"', (root / 'INICIAR.cmd').read_text()):
    assert (root / 'laboratorios' / (scene + '.tscn')).is_file(), scene
missing = []
for p in root.rglob('*.import'):
    for target in re.findall(r'^path(?:\.\w+)?="res://([^"]+)"', p.read_text(encoding='utf-8'), re.M):
        if not (root / target).is_file():
            missing.append(target)
print('Importaciones sin destino:', len(missing), missing[:10], flush=True)
engine = root / 'tools/Godot_v4.7.2-stable_win64.exe'
env = dict(os.environ, APPDATA=str(dest / 'perfil'))
for name in ['prueba_balsa_fisica', 'escenario_embarcadero']:
    log = dest / (name + '.log')
    with (dest / (name + '-consola.txt')).open('wb') as console:
        subprocess.run([str(engine), '--headless', '--path', '.', '--fixed-fps', '15',
                        '--log-file', str(log), '--script', 'res://herramientas/' + name + '.gd'],
                       cwd=root, env=env, stdout=console, stderr=subprocess.STDOUT, check=True, timeout=900)
    text = log.read_text(encoding='utf-8')
    assert 'FALLOS: 0' in text and 'ERROR:' not in text, log
    print(name, 'OK', flush=True)
