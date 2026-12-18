"""Crear desde la raíz con Python 3. El PC de destino solo necesita Windows x64."""
import hashlib
import re
import sys
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
out = root / 'output/PruebasFisica'
out.mkdir(parents=True, exist_ok=True)
(out / '.gdignore').touch()
archive = out / 'MagicSymbols-Pruebas.zip'
base = 'MagicSymbols/'
engine = 'tools/Godot_v4.7.2-stable_win64.exe'

def sources():
    files = set()
    dirs = 'art arte assets audio enemigos escenas jugador laboratorios magia mundo nucleo objetos presentacion herramientas'
    allowed = set('.gd .uid .tres .res .tscn .scn .gdshader .gdshaderinc .txt .json .tsv .csv .cfg .translation .import .fontdata .theme .fnt .xml'.split())
    for folder in dirs.split():
        for path in (root / folder).rglob('*'):
            if path.suffix not in allowed or not path.is_file():
                continue
            name = path.relative_to(root).as_posix()
            if name.startswith(('arte/blender/', 'arte/conceptos/', 'audio/referencia/', 'arte/herramientas/')):
                continue
            if folder == 'herramientas' and path.suffix not in {'.gd', '.uid'}:
                continue
            files.add(name)
    files.update([engine, 'project.godot', 'default_bus_layout.tres', 'icon.svg.import',
                  '.godot/global_script_class_cache.cfg', '.godot/uid_cache.bin', '.godot/scene_groups_cache.cfg'])
    for name in sorted(files):
        if not name.endswith('.import'):
            continue
        meta = (root / name).read_text(encoding='utf-8')
        dest = re.findall(r'^path(?:\.\w+)?="res://(\.godot/imported/[^"]+)"', meta, re.M)
        if not dest or not (root / name[:-7]).is_file():
            files.discard(name)
            continue
        files.add(name[:-7])
        for item in dest:
            if (root / item).is_file():
                files.add(item)
            else:
                print('Importación ausente:', item, flush=True)
    return sorted(files)

def build():
    files = sources()
    print(len(files), 'archivos, bytes:', sum((root / p).stat().st_size for p in files), flush=True)
    with zipfile.ZipFile(archive, 'x', zipfile.ZIP_DEFLATED, compresslevel=1) as z:
        for i, name in enumerate(files):
            if i % 1000 == 0:
                print(i, name, flush=True)
            z.write(root / name, base + name)

def finish():
    with zipfile.ZipFile(archive, 'a', zipfile.ZIP_DEFLATED, compresslevel=1) as z:
        for path in sorted((root / 'herramientas/paquete_fisica').glob('*')):
            if not path.is_file():
                continue
            assert base + path.name not in z.namelist()
            z.writestr(base + path.name, path.read_text(encoding='utf-8').replace('\n', '\r\n').encode('utf-8-sig' if path.suffix == '.ps1' else 'utf-8'))
        for name in ['prueba_balsa_fisica.gd', 'escenario_embarcadero_extendido.gd']:
            path = 'herramientas/' + name
            if base + path not in z.namelist():
                z.write(root / path, base + path)
    with archive.open('rb') as f:
        digest = hashlib.file_digest(f, 'sha256').hexdigest()
    archive.with_suffix('.sha256').write_text(digest + '  ' + archive.name + '\n')
    print(archive, archive.stat().st_size, digest)

if __name__ == '__main__':
    if '--finalizar' not in sys.argv:
        build()
    if '--base' not in sys.argv:
        finish()
