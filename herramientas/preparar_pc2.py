"""Empaquetado local. No invoca Godot ni realiza simulaciones."""
import hashlib
import copy
import re
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = root / 'herramientas/fisica_pc2'
out = root / 'output/PruebasFisica'
base = out / 'MagicSymbols-Pruebas.zip'
full = out / 'MagicSymbols-Camaras-PC2.zip'
patch = out / 'Actualizacion-Camaras-PC2.zip'
previous = out / 'Actualizacion-Molino-PC2.zip'
incremental = out / 'Molino-a-Camaras-PC2.zip'
prefix = 'MagicSymbols/'
game = [
    'LAB_CAMARAS.cmd','laboratorios/CamarasDelAlquimista.tscn','laboratorios/alquimista/sala.gd',
    'laboratorios/alquimista/partida.gd','objetos/mecanismos/optica_alquimista.gd',
    'objetos/mecanismos/rampa_alquimista.gd','objetos/mecanismos/presion_alquimista.gd',
    'LAB_MOLINO.cmd','laboratorios/MolinoDeLasNubes.tscn','laboratorios/molino_nubes.gd',
    'objetos/mecanismos/molino_nubes.gd','nucleo/materiales/combustion_gradual.gd',
    'LAB_SANTUARIO.cmd','laboratorios/SantuarioDelTiempo.tscn','magia/cronica_temporal.gd',
    'laboratorios/santuario/santuario.gd','laboratorios/santuario/partida.gd',
    'magia/cronica_taller.gd','LAB_VINCULOS.cmd','laboratorios/TallerDeVinculos.tscn','laboratorios/taller_vinculos.gd',
    'objetos/mecanismos/ensamblaje_magico.gd',
    'LAB_VALLE.cmd','laboratorios/ValleDeLosElementos.tscn','laboratorios/valle/valle.gd',
    'laboratorios/valle/paisaje.gd','laboratorios/valle/partida.gd',
    'LAB_INTERACCIONES.cmd','laboratorios/Interacciones.tscn','laboratorios/interacciones.gd',
    'mundo/estados_suelo_3d.gd','mundo/reacciones_suelo_3d.gd','magia/lanzador_3d.gd',
    'magia/lanzador/lanzador_datos.gd','magia/lanzador/lanzador_clases.gd','magia/lanzador/lanzador_terreno.gd','magia/lanzador/lanzador_progresion.gd','magia/lanzador/lanzador_interfaz.gd','magia/lanzador/lanzador_construccion.gd','magia/lanzador/lanzador_trazado.gd','magia/lanzador/lanzador_disparo.gd','magia/lanzador/lanzador_haz.gd','magia/lanzador/lanzador_apuntado.gd',
    'presentacion/prevision_reaccion_3d.gd','escenas/puzle.gd',
    'escenas/puzle/puzle_datos.gd','escenas/puzle/puzle_bancal.gd','escenas/puzle/puzle_clases.gd',
    'escenas/puzle/puzle_lector.gd','escenas/puzle/puzle_reglas.gd','escenas/puzle/puzle_piezas.gd',
    'LAB_VIADUCTO.cmd','laboratorios/ElViaducto.tscn','laboratorios/el_viaducto.gd',
    'nucleo/materiales/elemento_estructural.gd','objetos/mecanismos/viaducto.gd',
    'LAB_FUNDICION.cmd','laboratorios/LaFundicion.tscn','laboratorios/la_fundicion.gd',
    'nucleo/materiales/red_ambiental.gd','objetos/mecanismos/fundicion.gd',
    'laboratorios/lab_conjuntos_mecanicos.gd','herramientas/prueba_conjuntos_mecanicos.gd',
    'herramientas/prueba_flotador.gd',
    'LAB_MONTANA.cmd','laboratorios/LaMontana.tscn','laboratorios/la_montana.gd',
    'nucleo/materiales/catalogo.gd','nucleo/materiales/estado_material.gd','nucleo/materia.gd',
    'objetos/flotador_3d.gd','objetos/mecanismos/pista_montana.gd',
    'LAB_PUENTES.cmd','laboratorios/PasosDelRio.tscn','laboratorios/pasos_del_rio.gd',
    'jugador/apoyo_movil.gd','objetos/mecanismos/puente_navegable.gd',
    'mundo/caminos_3d.gd','enemigos/combate_3d.gd','enemigos/combate/combate_datos.gd','enemigos/combate/combate_estados.gd','enemigos/combate/combate_danio.gd','enemigos/combate/combate_movimiento.gd','enemigos/combate/combate_elemental.gd','enemigos/combate/combate_empuje.gd','enemigos/combate/combate_ia_ataques.gd','enemigos/combate/combate_visual.gd','enemigos/combate/combate_muerte.gd','herramientas/prueba_caminos.gd',
    'LAB_VIENTO.cmd','laboratorios/CanalDelViento.tscn','laboratorios/canal_del_viento.gd',
    'mundo/aire_compartido.gd','objetos/mecanismos/banco_viento.gd',
    'presentacion/vela_viento_3d.gd','laboratorios/embarcadero.gd',
    'LAB_DEPOSITO.cmd','laboratorios/DepositoCuatroElementos.tscn',
    'laboratorios/deposito_cuatro_elementos.gd','objetos/mecanismos/deposito_elemental.gd',
    'objetos/mecanismos/conjunto_mecanico_3d.gd','objetos/mecanismos/circuito_tuberia.gd',
    'objetos/cuerda_3d.gd','objetos/nexo_rayo_3d.gd','objetos/lava_3d.gd','objetos/objetos_3d.gd',
    'mundo/campo_gas_3d.gd','mundo/cobertura_vapor.gd'
]

def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()

def append(z):
    for name in ('OTRA_SESION_PC2.md','herramientas/analizar_pc2.py'):
        z.write(root/name,prefix+name)
    for path in sorted((root/'docs/fisica_local').iterdir()):
        if path.suffix not in ('.md','.json'):
            continue
        text = path.read_text(encoding='utf-8')
        if path.suffix == '.md':
            # Los lectores del RomFS y las notas previas permanecen en el PC de investigación.
            text = re.sub(r'\[([^\]]+)\]\((?:\.\./\.\./herramientas/auditoria_[^)]+|\.\./ROMFS_[^)]+)\)',
                          r'\1 (solo en el PC de investigación)',text)
        z.writestr(prefix+path.relative_to(root).as_posix(),text.encode('utf-8'))
    for path in sorted(src.iterdir()) + [root/'herramientas/paquete_fisica/INICIAR.cmd']:
        if path.suffix not in {'.cmd','.txt','.gd','.ps1'}:
            continue
        name = path.name if path.suffix in {'.cmd','.txt'} else path.relative_to(root).as_posix()
        text = path.read_text(encoding='utf-8')
        if path.suffix != '.gd':
            text = text.replace('\n','\r\n')
        z.writestr(prefix+name,text.encode('utf-8-sig' if path.suffix in {'.txt','.ps1'} else 'utf-8'))
    for name in game:
        data = (root/name).read_bytes()
        if name.endswith('.cmd'):
            data = data.replace(b'\r\n',b'\n').replace(b'\n',b'\r\n')
        z.writestr(prefix+name,data)

def combine(tmp):
    # El ZIP base local es grande. Conservar los bloques comprimidos intactos,
    # omitir las rutas reemplazadas y escribir un único directorio central.
    with zipfile.ZipFile(base) as old, zipfile.ZipFile(patch) as delta, zipfile.ZipFile(tmp,'w',zipfile.ZIP_DEFLATED) as z:
        entries = sorted(old.infolist(),key=lambda item:item.header_offset)
        skip = set(delta.namelist())
        with base.open('rb') as f:
            for i,item in enumerate(entries):
                if item.filename in skip:
                    continue
                end = entries[i+1].header_offset if i+1<len(entries) else old.start_dir
                info = copy.copy(item)
                info.header_offset = z.fp.tell()
                f.seek(item.header_offset)
                remaining = end-item.header_offset
                while remaining:
                    chunk = f.read(min(remaining,4*1024*1024))
                    if not chunk:
                        raise EOFError(item.filename)
                    z.fp.write(chunk)
                    remaining -= len(chunk)
                z.filelist.append(info)
                z.NameToInfo[info.filename] = info
        z.start_dir = z.fp.tell()
        for name in delta.namelist():
            z.writestr(name,delta.read(name))

if __name__ == '__main__':
    if digest(base) != base.with_suffix('.sha256').read_text().split()[0]:
        raise ValueError('Ha cambiado el ZIP de partida')
    with zipfile.ZipFile(patch,'w',zipfile.ZIP_DEFLATED) as z:
        append(z)
    tmp = full.with_suffix('.parcial')
    combine(tmp)
    with zipfile.ZipFile(tmp) as z, zipfile.ZipFile(patch) as delta, zipfile.ZipFile(base) as old:
        assert len(set(z.namelist())) == len(z.namelist())
        assert set(z.namelist()) == set(old.namelist()) | set(delta.namelist())
        for item in old.infolist():
            if item.filename in delta.NameToInfo:
                continue
            saved = z.getinfo(item.filename)
            assert (item.CRC,item.file_size)==(saved.CRC,saved.file_size)
        for name in delta.namelist():
            assert z.read(name)==delta.read(name)
            if name.endswith('.md'):
                import posixpath
                for link in re.findall(r'\]\(([^)#]+)', z.read(name).decode('utf-8')):
                    target = posixpath.normpath(posixpath.join(posixpath.dirname(name),link))
                    assert target in z.NameToInfo, (name,link)
        assert z.testzip() is None
    tmp.replace(full)
    outputs = [full,patch]
    if previous.exists():
        if digest(previous) != previous.with_suffix('.sha256').read_text().split()[0]:
            raise ValueError('Ha cambiado la entrega del Molino')
        with zipfile.ZipFile(previous) as before, zipfile.ZipFile(patch) as after:
            assert set(before.namelist()) <= set(after.namelist())
            with zipfile.ZipFile(incremental,'w',zipfile.ZIP_DEFLATED) as changes:
                for name in after.namelist():
                    if name not in before.NameToInfo or before.read(name)!=after.read(name):
                        changes.writestr(name,after.read(name))
            with zipfile.ZipFile(incremental) as changes:
                assert changes.testzip() is None
                for name in after.namelist():
                    source = changes if name in changes.NameToInfo else before
                    assert source.read(name)==after.read(name)
        outputs.append(incremental)
    for path in outputs:
        sha = digest(path)
        path.with_suffix('.sha256').write_text(sha+'  '+path.name+'\n')
        print(path.name,path.stat().st_size,sha,flush=True)
