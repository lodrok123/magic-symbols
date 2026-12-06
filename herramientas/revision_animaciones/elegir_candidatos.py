# Elige los clips sospechosos (usados por el juego) y sus instantes peores a partir de medidas.json.
import json
BASE = r"E:\magic-symbols\docs\revision_animaciones_2026-12-06"
d = json.load(open(BASE + r"\medidas.json", encoding="utf-8"))
SEL = {
 "jugadora_intermedia": ["CastOneHandFront","CastOneHandGround","CastOneHandUp","agacharse","SwimForward","Walk002","Running","Walking","Dead","saludo","MageSoellCast002","MageSoellCast003","ChargedSpellCast001","coger_lanzar","UAL_Romper","Mixamo_Voltereta","cargar_idle","Idle"],
 "goblin_warrior_chibi": ["Drowning","Empujado","LeftSlash","ManoQuemada","Levantarse","Walk002","SlapReaction"],
 "goblin_archer_chibi": ["Dead","ArcheryShot"],
 "goblin_asesino": ["PunaladaDoble","walk","paso_lado","AtaqueDoble","guardia","drowning","run"],
 "goblin_chaman": ["clavar","trazar","lanzar","ManoQuemada","Running","Scheming_Hand_Rub","Talk_with_Left_Hand_on_Hip"],
 "golem_piedra": ["attack","hit","levantarse"],
 "elemental_bosque": ["attack","cast","walking","hit_fire"],
 "goblin_base": ["dig","chop","hablar"],
 "moura_viajera": ["Walking_Woman","Talk_with_Left_Hand_Raised","Idle","Running"],
 "inquisidor": ["Double_Combo_Attack","Running"],
 "pedro_chosco": ["Running"],
 "grandmaster": ["charged_spell_cast_001","walking"],
 "santa_compana_cruz": ["CollectObject","RollDodge","Running","Walking"],
 "ranger_human": ["Idle"],
}
RUIDO = ("tobillo", "muñeca")
out = []
for p in d["personajes"]:
    if p["id"] not in SEL: continue
    por = {c["clip"]: c for c in p["clips"]}
    for clip in SEL[p["id"]]:
        c = por.get(clip)
        if c is None: print("FALTA", p["id"], clip); continue
        av = sorted(c["avisos"], key=lambda a: (a["aviso"].startswith(RUIDO), -a["valor"]))
        marcas = []
        for a in av:
            if a["t"] > 0 and all(abs(a["t"] - m) > 0.12 for m in marcas):
                marcas.append(a["t"])
            if len(marcas) == 2: break
        out.append({"id": p["id"], "clip": clip, "roles": c["roles"], "dur": c["dur"], "avisos": c["avisos"], "marcas": marcas})
json.dump(out, open(BASE + r"\candidatos.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), "candidatos")
