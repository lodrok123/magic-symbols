"""Cruce local de química, controladores físicos y canales de contacto. Solo metadatos."""
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import auditoria_romfs as r

output = Path(__file__).resolve().parents[1]/'docs/fisica_local'
output.mkdir(exist_ok=True)
shared = {}
for name in ['ResidentCommon.pack.zs','Bootup.Nin_NX_NVN.pack.zs']:
    shared.update(dict(r.pack(name)))
for folder in ['Chemical','Component','Phive']:
    for path in (r.root/folder).rglob('*.bgyml'):
        shared.setdefault(path.relative_to(r.root).as_posix(),path.read_bytes())

stats = Counter()
families = defaultdict(Counter)
examples = defaultdict(list)
unique = {}
profiles = {}
errors = []
missing = Counter()
channels = {}
for key,raw in shared.items():
    if key.startswith(('Reaction/CollisionReactionSystemSetting','Reaction/WaterReactionSystemSetting')):
        fields = r.byml(raw)
        channels[key.split('/')[1]] = sorted(fields)

def register(key,actor):
    stats[key] += 1
    if len(examples[key]) < 4:
        examples[key].append(actor)

def scan(actor, raw):
    archive = dict(r.sarc(r.unpack(raw)))
    def lookup(path):
        return archive.get(path,shared.get(path))
    def chain(path):
        seen = set()
        while path:
            if path in seen:
                raise ValueError('ciclo')
            seen.add(path)
            data = lookup(path)
            if data is None:
                missing[path.split('/')[0]] += 1
                return
            row = r.byml(data)
            yield row
            path = r.ref(row.get('$parent'))
    def merged(path):
        result = {}
        for row in chain(path):
            for key, value in row.items():
                result.setdefault(key,value)
        return result
    for key in archive:
        if key.startswith('Chemical/MaterialParam/') and key not in unique:
            unique[key] = merged(key)
    root = 'Actor/'+actor+'.engine__actor__ActorParam.bgyml'
    if not lookup(root):
        stats['sin_raiz'] += 1
        return
    components = {}
    for row in chain(root):
        for field,value in row.get('Components',{}).items():
            components.setdefault(field,r.ref(value))
    chemistry = components.get('ChemicalRef')
    if not chemistry:
        return
    stats['con_referencia_quimica'] += 1
    parts = merged(chemistry).get('Object',[])
    if not parts:
        stats['sin_partes_resueltas'] += 1
        return
    profiles.setdefault(chemistry,parts)
    stats['con_partes'] += 1
    physical = merged(components.get('PhysicsRef'))
    controller = r.ref(physical.get('ControllerSetPath'))
    # Se buscan nombres declarados en la cadena, sin asumir la fusión de listas del motor.
    bodies, sensors, aliases, sensor_sets = set(),set(),set(),set()
    for cfg in chain(controller):
        for field, collection, name in [('RigidBodyEntityNamePathAry',bodies,'Name'),
                                        ('RigidBodySensorNamePathAry',sensors,'Name'),
                                        ('AliasSensorList',aliases,'AliasSensor'),
                                        ('ControllerSensorNamePathAry',sensor_sets,'Name')]:
            collection.update(item.get(name) for item in cfg.get(field,[]) if item.get(name))
    marks = set()
    if bodies: marks.add('cuerpo_declarado')
    if sensors: marks.add('sensor_declarado')
    if len(parts)>1: marks.add('varias_partes')
    materials = set()
    for part in parts:
        m = r.ref(part.get('ChemicalMaterial'))
        if m:
            materials.add(m)
            if m not in unique: unique[m] = merged(m)
        mat = unique.get(m,{})
        if mat.get('IsBurn'):
            marks.add('combustible')
            if part.get('IsBurnoutPrevention'): marks.add('combustible_con_proteccion')
            if part.get('IsNotUpdraftSource'): marks.add('combustible_sin_ascendente')
            if part.get('CannotWetNaturally'): marks.add('combustible_sin_mojado_natural')
            if not part.get('RequestDeathIfBurned'): marks.add('combustible_sin_solicitud_explicita')
        if mat.get('IsConductor'):
            marks.add('conductor')
            if mat.get('IsMagneticSubstance'): marks.add('conductor_magnetico')
            if mat.get('IsMagneticSubstance') is False: marks.add('conductor_no_magnetico')
        if mat.get('IsMagneticSubstance'): marks.add('magnetico')
        for k in ('IsUseMainRigidMass','IsUseMainRigidVolume','IsUseMainRigidMassByVolume',
                  'IsUseRigidVolume','IsSeparateObj','IsUseAliasSensor','IsInnerAffect',
                  'IsNotUpdraftSource','IsSupressGrassIgnition','IsCreateTemperatureRB',
                  'WakeUp_IfWaterAmount','IsNotElectricWaterBallSource','InitialWetting',
                  'CannotWetNaturally','InitialBurn','InitialElectrify','IsLightRadiate'):
            if part.get(k) is True: marks.add(k)
        if part.get('SpecifiedRigid'):
            marks.add('cuerpo_nombrado')
            if part['SpecifiedRigid'] in bodies: marks.add('nombre_cuerpo_coincide')
            if part['SpecifiedRigid'] in sensors:
                marks.add('nombre_sensor_coincide')
                if part.get('SpecifiedRigidSet') in sensor_sets: marks.add('sensor_y_conjunto_coinciden')
            if part['SpecifiedRigid'] not in bodies|sensors: marks.add('sin_coincidencia_literal')
            families['conjunto_por_actor_y_parte'][part.get('SpecifiedRigidSet') or 'sin_nombre']+=1
        if part.get('AliasSensor') and part.get('IsUseAliasSensor'):
            marks.add('alias_explicito')
            if part['AliasSensor'] in aliases: marks.add('alias_coincide')
    if len(materials)>1: marks.add('multimaterial')
    if 'conductor' in marks and 'combustible' in marks: marks.add('conduccion_y_combustion_en_actor')
    if 'multimaterial' in marks and 'cuerpo_nombrado' in marks: marks.add('multimaterial_con_cuerpo_nombrado')
    if 'IsUseMainRigidMass' in marks and bodies: marks.add('masa_principal_y_cuerpo')
    for flag in marks: register(flag,actor)

paths = sorted((r.root/'Pack/Actor').glob('*.pack.zs'))
with ThreadPoolExecutor(max_workers=6) as pool:
    for i in range(0,len(paths),64):
        batch = paths[i:i+64]
        for path,raw in zip(batch,pool.map(Path.read_bytes,batch)):
            try: scan(path.name[:-8],raw)
            except Exception as exc: errors.append([path.name,str(exc)])
        if i%2048==0: print(i,flush=True)
for data in unique.values():
    if not data: continue
    for pair in (('IsBurn','IsBurnOut'),('IsBurn','IsNoExtinguish'),
                 ('IsConductor','IsMagneticSubstance'),('IsConductor','NoElectrifyWater'),
                 ('IsFreezable','IsFreezableByColdWater'),('IsBurn','IsConductor')):
        flags = tuple(data.get(k,'ausente') for k in pair)
        families[' x '.join(pair)][str(flags)] += 1
    for key,val in data.items():
        if isinstance(val,bool) and val: families['materiales_opciones'][key]+=1
        if key in ('IgnitionFrame','BurnSpeedRate','Wettability','Capacitance','ChargingSpeed','FireProofLv'):
            families[key][str(round(val,4) if type(val)==float else val)]+=1
    for path in data.get('BurnElement',[]): families['productos_de_combustion'][r.label(path)]+=1
for parts in profiles.values():
    for part in parts:
        for key in ('WindAffectType','IsUseMainRigidMass','IsUseMainRigidVolume','IsSeparateObj'):
            families['partes_'+key][str(part.get(key,'ausente'))]+=1
report = dict(paquetes=len(paths),actores=stats,ejemplos=examples,perfiles=len(profiles),
              partes=sum(map(len,profiles.values())),materiales=sum(bool(x) for x in unique.values()),
              distribuciones=families,canales=channels,referencias_ausentes=missing,errores=errors)
(output/'interacciones.json').write_text(json.dumps(report,indent=2,sort_keys=True),encoding='utf8')
print(stats,missing,len(errors))
