"""Auditoría de solo lectura para el RomFS local. No exporta recursos del juego."""
import ctypes as c
from pathlib import Path
from struct import unpack_from
from collections import Counter, defaultdict
import os, json


def ref(x):
    return x.removeprefix("Work/").lstrip("?").replace(".gyml",".bgyml") if isinstance(x,str) else ""

def label(x):
    return ref(x).split("/")[-1].split(".")[0]

def scan():
    counts, sections, components, profiles, materials, flags, complex_n = (Counter() for _ in range(7))
    resources, variants, samples, errors = {}, defaultdict(set), {}, []
    names = defaultdict(list)
    composition = Counter()
    material_settings = {}
    actor_parts = Counter()
    missing_materials = Counter()
    inheritance = Counter()
    main_profiles = Counter()
    profile_hashes = Counter()
    assoc = Counter()
    common = dict(pack("ResidentCommon.pack.zs"))
    unresolved, external, common_profiles = Counter(), Counter(), Counter()
    roots_missing, targets = [], Counter()
    secondary = Counter()
    empty_profiles, effective_parts, profile_sources = Counter(), Counter(), Counter()
    common_roots = []
    effective_mats = Counter()
    sample_inheritance = {}
    drop_reasons, drop_combos, drop_audit = Counter(), Counter(), Counter()
    drop_examples, special = {}, defaultdict(list)
    import hashlib
    files = sorted((root/"Pack/Actor").glob("*.pack.zs"))
    if not files:
        raise FileNotFoundError("Pack/Actor vacío o inexistente")
    for f in files:
        name = label(f.name)
        counts["packs"]+=1
        try:
            a = dict(sarc(unpack(f.read_bytes())))
            counts["opened"]+=1
            for k,v in a.items():
                sections[k.split("/")[0]]+=1
                if k.startswith(("Chemical/","Component/ChemicalParam/","Component/Reaction/")):
                    variants[k].add(hashlib.sha256(v).digest())
                    if k not in resources:
                        resources[k]=byml(v)
            main = "Actor/"+name+".engine__actor__ActorParam.bgyml"
            if main not in a:
                if main in common:
                    common_roots.append(name)
                else:
                    counts["no_root"]+=1
                    roots_missing.append(name)
                    continue
            chain, comps = [], {}
            while main:
                if main in chain or (main not in a and main not in common):
                    counts["parent_missing"]+=1
                    unresolved[main]+=1
                    break
                chain.append(main)
                actor=byml(a[main] if main in a else common[main])
                for key,value in actor.get("Components",{}).items():
                    comps.setdefault(key,value)
                main=ref(actor.get("$parent"))
            counts["inherits"]+=len(chain)>1
            inheritance[len(chain)] += 1
            composition[(("Q" if ref(comps.get("ChemicalRef")) else "-") +
                         ("R" if ref(comps.get("ReactionRef")) else "-") +
                         ("P" if ref(comps.get("PhysicsRef")) else "-"))] += 1
            components.update(key for key,v in comps.items() if v)
            for key in ("WindmillRef","ChemicalEmitterRef"):
                if ref(comps.get(key)):
                    special[key].append(name)
            drop=ref(comps.get("DropRef"))
            if drop:
                available=lambda p: a.get(p,common.get(p))
                reasons=set()
                if not available(drop):
                    drop_audit["missing"]+=1
                else:
                    drop_data=byml(available(drop))
                    if "DropTableResourceList" not in drop_data:
                        drop_audit["no_direct_list"]+=1
                    for table in drop_data.get("DropTableResourceList",[]):
                        if not available(ref(table)):
                            drop_audit["missing_table"]+=1
                            continue
                        row=byml(available(ref(table)))
                        reason=row.get("DropReason","unspecified")
                        reasons.add(reason)
                        if name in ("Item_Fruit_A","Item_FishGet_A","Item_Enemy_16","Obj_TreeBroadleaf_A_L"):
                            dest=[]
                            for path in row.get("DropTableElementResourceList",[]):
                                if available(ref(path)):
                                    for elem in byml(available(ref(path))).get("DropTableElement",[]):
                                        dest.append(label(elem.get("DropActorName")))
                            drop_examples.setdefault(name,{})[reason]=dest
                    drop_reasons.update(reasons)
                    if reasons:
                        drop_combos["+".join(sorted(reasons))]+=1
            for key in ("LumberedRef","ReactionRef","PerceptionEmitterRef","PerceptionReceiverRef","PhysicsRef"):
                p=ref(comps.get(key))
                if not p: continue
                secondary[(key + ("_local" if p in a else "_common" if p in common else "_outside"))]+=1
                if key=="LumberedRef" and p in a:
                    outputs=byml(a[p]).get("LumberedActor",[])
                    targets[len(outputs)]+=1
            link=ref(comps.get("ChemicalRef"))
            if not link: continue
            counts["refs"]+=1
            if link not in a:
                counts["external_ref"]+=1
                external[link]+=1
                if link not in common: continue
                common_profiles[link]+=1
            if "ChemicalRef" not in byml(a.get(chain[0],common.get(chain[0]))).get("Components",{}):
                counts["inherited_ref"]+=1
            profile=byml(a[link] if link in a else common[link])
            counts["profile_parent"]+="$parent" in profile
            obs=profile.get("Object",[])
            resolved=profile
            visited={link}
            while "Object" not in resolved and resolved.get("$parent"):
                base=ref(resolved["$parent"])
                if base in visited or (base not in a and base not in common):
                    counts["unresolved_profile"]+=1
                    break
                visited.add(base)
                resolved=byml(a.get(base,common.get(base)))
            if not obs:
                status="empty" if "Object" in profile else "inherited" if resolved.get("Object") else "absent"
                empty_profiles[status]+=1
                sample_inheritance.setdefault(status,[name,label(link),label(profile.get("$parent"))])
            final=resolved.get("Object",[])
            effective_parts[len(final)]+=1
            effective_mats.update(set(label(o.get("ChemicalMaterial")) for o in final))
            profile_sources["common" if link not in a else "local"]+=1
            complex_n[len(obs)]+=1
            profiles[label(link)]+=1
            main_profiles[link]+=1
            if label(link)=="SpObj_DefaultStone":
                profile_hashes[hashlib.sha256(json.dumps(obs,sort_keys=True).encode()).hexdigest()] += 1
            for o in obs:
                actor_parts[len(o)] += 1
                if ref(o.get("ChemicalMaterial")) not in a:
                    missing_materials[label(o.get("ChemicalMaterial"))] += 1
            for field in ("ReactionRef","PhysicsRef","PerceptionEmitterRef","PerceptionReceiverRef","LumberedRef","LifeRef"):
                if ref(comps.get(field)): assoc[field]+=1
            mats=sorted(set(label(o.get("ChemicalMaterial")) for o in obs))
            materials.update(mats)
            for m in mats:
                if len(names[m])<3:names[m].append(name)
            flags.update(set(k for o in obs for k,v in o.items() if v is True))
            if len(obs)>1 and len(mats)>1: counts["multi_material"]+=1
            if any(w in name for w in ("LumberedTreeBase","WaterWheel","RaftWood","IceBlock","WoodBall","TreeBroadleaf_A_L","SpObj_","WoodBox")) or (len(obs)>1 and len(samples)<80):
                samples[name]=[label(link),len(obs),mats]
        except Exception as exc:
            errors.append([name,str(exc)])
    dirs=Counter(k.rsplit("/",1)[0] for k in resources)
    collisions=[k for k,v in variants.items() if len(v)>1]
    fields=defaultdict(Counter)
    examples=defaultdict(dict)
    for k,obj in resources.items():
        family=k.split("/")[1]
        fields[family].update(obj.keys())
        if family=="MaterialParam":
            material_settings[label(k)] = {
                "parent":label(obj.get("$parent")),
                "positive":[field for field,value in obj.items() if value is True],
                "outputs":{field:[label(y) for y in value if isinstance(y,str)]
                    for field,value in obj.items() if isinstance(value,list) and field.endswith("Element")}}
            examples[family][label(k)]=sorted(set(obj)-{"Name"})
        if family=="ElementParam":
            examples[family][label(k)]=[obj.get("ElementType"),obj.get("FireLevel")]
    return dict(extra=globals_summary(),composition=composition,depth=inheritance,
                drop_reasons=drop_reasons,drop_combos=drop_combos,drop_audit=drop_audit,
                drop_examples=drop_examples,special=special,
                empty_profiles=empty_profiles,effective_parts=effective_parts,common_roots=common_roots,
                effective_materials=effective_mats,profile_sources=profile_sources,sample_inheritance=sample_inheritance,
                unresolved=unresolved,external=external,common_profiles=common_profiles,
                roots_missing=roots_missing,secondary=secondary,targets=targets,
                profile_paths=len(main_profiles),object_fields=actor_parts,
                common_stone_variants=len(profile_hashes),missing_materials=missing_materials,
                associations=assoc,material_settings=material_settings,
                counts=counts,sections=sections,components=components,profiles=profiles,
                materials=materials,flags=flags,parts=complex_n,examples=samples,
                resource_dirs=dirs,variant_paths=collisions,fields=fields,
                resource_keys=examples,material_examples=names,errors=errors)

root = Path(os.environ.get("TOTK_ROMFS", Path.home() / "Downloads/Games"))
lib = c.CDLL(os.environ.get("ZSTD_DLL", r"C:\Program Files\Git\mingw64\bin\libzstd.dll"))
P, N = c.c_void_p, c.c_size_t

def zfunc(name, result, *args):
    f = getattr(lib, "ZSTD_" + name)
    f.restype, f.argtypes = result, args
    return f

frame_size = zfunc("getFrameContentSize", c.c_ulonglong, P, N)
dict_id = zfunc("getDictID_fromFrame", c.c_uint, P, N)
get_id = zfunc("getDictID_fromDict", c.c_uint, P, N)
ctx = zfunc("createDCtx", P)()
if not ctx:
    raise MemoryError()
inflate = zfunc("decompress_usingDict", N, P, P, N, P, N, P, N)
dictionaries = {0:b""}

def unpack(data):
    n = frame_size(data, len(data))
    if n > 256 * 1024**2:
        raise ValueError("Tamaño desconocido o excesivo")
    d = dictionaries[dict_id(data, len(data))]
    out = c.create_string_buffer(n)
    if inflate(ctx, out, n, data, len(data), d, len(d)) != n:
        raise ValueError("Descompresión incompleta")
    return out.raw

def u(b, pos):
    return unpack_from("<I", b, pos)[0]

def sarc(b):
    if b[:4] != b"SARC" or b[20:24] != b"SFAT" or u(b,8)!=len(b):
        raise ValueError("SARC no reconocido")
    start = u(b,12)
    n = unpack_from("<H",b,26)[0]
    table = 32 + 16*n
    if b[table:table+4] != b"SFNT":
        raise ValueError("SFNT")
    for i in range(n):
        info,a,end = unpack_from("<III",b,36+16*i)
        k = table+8+4*(info & 0xffffff)
        if not (k < start and a <= end <= len(b)-start):
            raise ValueError("Índice SARC")
        yield b[k:b.index(0,k,start)].decode(), b[start+a:start+end]

for _,d in sarc(unpack((root/"Pack/ZsDic.pack.zs").read_bytes())):
    dictionaries[get_id(d,len(d))] = d

def byml(b):
    if b[:2] != b"YB":
        raise ValueError("BYML")
    keys, strings, base = unpack_from("<III",b,4)
    def string(t,i):
        if not t or b[t]!=194 or i >= u(b,t)>>8:
            raise ValueError("Índice BYML")
        p=t+u(b,t+4+4*i)
        return b[p:b.index(0,p)].decode()
    def val(t,p):
        if t==160: return string(strings,u(b,p))
        if t in (192,193): return node(u(b,p))
        if t==208: return bool(u(b,p))
        if t in (209,210,211): return unpack_from(("<i","<f","<I")[t-209],b,p)[0]
        if t in (212,213,214): return unpack_from(("<q","<Q","<d")[t-212],b,u(b,p))[0]
        if t==255: return None
        raise ValueError(hex(t))
    def node(p):
        t,n=b[p],u(b,p)>>8
        if t==193:
            return {string(keys,u(b,j)&0xffffff):val(b[j+3],j+4) for j in range(p+4,p+4+8*n,8)}
        if t==192:
            return [val(b[p+4+i],p+4+((n+3)&~3)+4*i) for i in range(n)]
        raise ValueError("raíz "+hex(t))
    return node(base) if base else {}

def pack(path):
    return sarc(unpack((root/"Pack"/path).read_bytes()))

def globals_summary():
    stats={}
    for folder in ("Component","Phive","Perception","GameParameter","Chemical","WorldMgr","Ecosystem"):
        parsed,failed,types=0,[],Counter()
        for f in (root/folder).rglob("*.bgyml"):
            try:
                byml(f.read_bytes())
                parsed+=1
                types[f.parent.name]+=1
            except Exception as exc:
                failed.append([f.name,str(exc)])
        stats[folder]=dict(parsed=parsed,failed=failed,types=types)
    for path in ("Bootup.Nin_NX_NVN.pack.zs","ResidentCommon.pack.zs"):
        groups=Counter()
        for k,b in pack(path):
            if k.startswith(("Chemical/","Reaction/","Perception/")):
                obj=byml(b)
                groups[k.split("/")[0]]+=1
                if k.startswith("Reaction/"):
                    groups[k.split("/")[1].split(".")[0]]+=1
                if "HitReactionConditionList" in obj:
                    rules=obj["HitReactionConditionList"]
                    stats["hit_rules"]=[len(rules),sum("HitReactionType" in r for r in rules),
                                        sum(r.get("IsEnabledReaction") is False for r in rules)]
        stats[path]=groups
    return stats

if __name__=="__main__":
    print(json.dumps(scan(),ensure_ascii=False,indent=2,sort_keys=True))

