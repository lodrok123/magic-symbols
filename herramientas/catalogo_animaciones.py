#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
CATÁLOGO DE ANIMACIONES de Magic Symbols (solo lee; no modifica nada del repo).

Recorre todos los .glb/.gltf con animaciones del repo (arte/, Render Studio/...) y de la carpeta Descargas, saca de cada clip su nombre, duración
(máximo del accessor de tiempo del glTF), fps aproximados, huesos animados y esqueleto, lo cruza con el código del juego (¿se nombra el clip en
algún .gd/.tscn/.tres? ¿lo recoge un rol de Pj3D.SINONIMOS o una tabla de ClipsFamilia?) y le asigna una categoría. Añade los clips que el juego
construye por código (ManoQuemada, golem, chamán, AtaqueDoble...) y, aparte, el índice del espejo de Mixamo (metadata.csv, 2.446 clips que NO están
descargados) por si hay que buscar uno: ahí están Terrified, Being_Electrocuted, Swatting_Bugs, Shaking_It_Off...

Uso (cualquier carpeta; Python 3.8+, sin dependencias):
    python herramientas/catalogo_animaciones.py                      # escribe los dos TSV en docs/
    python herramientas/catalogo_animaciones.py --fecha 2026-12-08   # otro sufijo de fecha en el nombre
    python herramientas/catalogo_animaciones.py --descargas D:\\Otra  # otra carpeta de Descargas
    python herramientas/catalogo_animaciones.py --mixamo-meta C:\\ruta\\metadata.csv
    python herramientas/catalogo_animaciones.py --sin-descargas      # solo lo que hay en el repo

Salida (UTF-8, tabuladores; columnas: categoria, clip, fuente, archivo, rig, duracion_s, licencia, usado_en, notas):
    docs/CATALOGO_ANIMACIONES_<fecha>.tsv              lo que hay a mano (repo + Descargas + clips por código)
    docs/CATALOGO_ANIMACIONES_<fecha>_espejo_mixamo.tsv  índice del espejo de Mixamo (no descargado; duración = fotogramas / 30)
Al final imprime totales por categoría y por fuente y las candidatas a «quemándose»/pánico (marcadas CANDIDATA en notas).

Limitaciones: la categoría sale de reglas sobre el NOMBRE del clip (revisar los de «otra»); «usado_en» es una búsqueda de texto: los nombres genéricos
(Idle, Walk...) se dan como «probable» si el modelo o la fuente están en uso; los FBX no se leen (el Wolf FBX de Descargas se anota aparte).
Las licencias son las que constan en docs/FUENTES_ANIMACIONES_2026-12-07.md y en el diario; no son asesoría legal.
"""
import argparse
import collections
import csv
import hashlib
import json
import os
import re
import struct
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COLUMNAS = ["categoria", "clip", "fuente", "archivo", "rig", "duracion_s", "licencia", "usado_en", "notas"]

# ----------------------------------------------------------------------------------------------------------------------------------------------
# Licencias por fuente
LIC_UAL = "CC0 (Quaternius, sin atribución)"
LIC_MIXAMO = "Mixamo/Adobe: comercial sí, sin atribución; no redistribuir FBX crudos. Los clips vienen del espejo HF (solo investigación): rebajar de mixamo.com si entran al juego"
LIC_MESHY = "Meshy: plan gratis CC BY 4.0 (atribuir); de pago sin atribución. Comprobar el plan de Pablo"
LIC_WOLF = "sin comprobar (3dhaupt, descarga web gratuita; esqueleto Wolf de 51 huesos)"
LIC_PROPIA = "propia / generada por código"
LIC_NINGUNA = "sin determinar (descarga suelta en Descargas)"
LIC_MODELO = "Meshy/Mixamo/Tripo según el clip (ver nota); sin determinar clip a clip"

# ----------------------------------------------------------------------------------------------------------------------------------------------
# Categorías
C_LOCO = "locomoción"
C_IDLE = "reposo/idle"
C_MELEE = "ataque cuerpo a cuerpo"
C_RANGED = "ataque a distancia/arco"
C_CAST = "conjuro/magia"
C_HIT = "reacción a golpe"
C_DEATH = "caída/muerte"
C_UP = "levantarse"
C_FIRE = "quemarse/fuego"
C_WATER = "ahogarse/agua"
C_STUN = "aturdido"
C_EMOTE = "emote/social"
C_INTER = "interacción"
C_WORK = "trabajo de NPC"
C_QUAD = "cuadrúpedo"
C_OTRA = "otra"

# (regex sobre nombre en minúsculas con _ y espacios -> categoría); gana la primera que encaje
REGLAS = [
    (r"manoquemada|mano_quemada|hit_fire|on_fire|onfire|burn|ardiendo|brazo_ardiendo", C_FIRE),
    (r"drown|swim|treading|into_pool|ahog|wade|\bnadar|flotar", C_WATER),
    (r"stand_up|standup|getting_up|levantarse|layto|sit_to_stand|crouch_to_stand|incorporarse|get_up|surgir|stand_up1|sitting_exit|sit_exit", C_UP),
    (r"dazed|stun|dizzy|aturd", C_STUN),
    (r"electrocut|slap|face_?punch|hit_?react|hit_|^hit|_hit\b|hit$|knockback|react|stagger|flinch|pain|injur|hurt|beat|golpead", C_HIT),
    (r"behit|empujado|dead|death|\bdie\b|dying|^die|shot_in_the_back|shot_and_fall|resbalar|^fall|falling_back|knockdown|muerto|zombie_death", C_DEATH),
    (r"archery|\bbow\b|bow_|_bow|arrow|disparar|tensar|pistol|aim|shoot|throw|overhand|rifle|female_bow", C_RANGED),
    (r"cast|spell|magic|heal|conjur|ritual|trazar|clavar|lanzar$|chargedgroundslam|mage|charged_|summon|ual_conjuro|expuesto", C_CAST),
    (r"attack|slash|stab|sword|punch|kick|melee|combo|slam|zarpazo|dagger|shield|club|bite|parry|block|dash|hook|assassin|ataque|punalada|golpe|claw|bash", C_MELEE),
    (r"chest_open|open_?door|abrir|opening|\blid\b|collect|pick_?up|pickup|push|pull|interact|empujar|levantar$|dejar|cargar|coger|consume|drink|beber|"
     r"ofrecer|lanzar_objeto|carry|cargada|climb|stairs|lever|fetch", C_INTER),
    (r"talk|hablar|greet|wave|saludo|cheer|dance|^yes|^no$|gesture|listening|phone|rezar|pray|handonhip|scheming|clap|taunt|bigwave|personalized|"
     r"consult|pensar|celebr|laugh|cry|bored|yawn|shrug|victory", C_EMOTE),
    (r"farm_|chop|dig|tejer|amasar|escribir|readandwrite|leer|atender|recolectar|bartend|mostrador|fixing|treechop|sit|sleep|dormir|driving|"
     r"plant|water|harvest|fish|hammer|mine|sweep|barrer|cavar|talar|collect$", C_WORK),
    (r"idle|stand$|^stand|combat_stance|rest_pose|tpose|a_tpose|guardia|zombie_idle|stance", C_IDLE),
    (r"walk|run|jog|sprint|andar|correr|creep|sneak|crouch|jump|slide|roll|dodge|turn|ninja|gallop|spear_walk|unsteady|shaky|quick_walk|paso|"
     r"strafe|zombie_walk|zombie_scratch", C_LOCO),
]
REGLAS_C = [(re.compile(r, re.I), c) for r, c in REGLAS]

# Excepciones a mano: nombre en minúsculas -> categoría (se aplican antes que las reglas)
FIJAS = {
    "zombie_scratch": C_OTRA, "idle_shield_break": C_OTRA, "idle_rail_call": C_EMOTE, "idle_rail_loop": C_IDLE, "yes": C_EMOTE,
    "a_tpose": C_OTRA, "rest_pose": C_OTRA, "push_and_walk_forward": C_INTER, "sitting_idle_loop": C_WORK, "sitting_idle_3": C_WORK,
    "sitting_enter": C_WORK, "sitting_talking_loop": C_WORK, "sit_cross_legged": C_WORK, "driving_loop": C_WORK, "lantern": C_IDLE,
    "idle_lantern_loop": C_IDLE, "idle_torch_loop": C_IDLE, "idle_torch_turn_left": C_IDLE, "idle_talking_loop": C_EMOTE, "idle_talkingphone_loop": C_EMOTE,
    "idle_foldarms_loop": C_IDLE, "sitting_dazed": C_STUN, "hit_knockback": C_HIT, "zombie_idle_loop": C_IDLE, "zombie_walk_fwd_loop": C_LOCO,
    "sword_idle": C_IDLE, "pistol_idle_loop": C_IDLE, "stand_talking_angry": C_EMOTE, "standtalkingangry": C_EMOTE, "stand_talking": C_EMOTE,
    "stand_to_roll": C_LOCO, "roll_dodge_1": C_LOCO, "roll_dodge": C_LOCO, "rolldodge": C_LOCO, "roll": C_LOCO, "female_crouch_pick_gun_point_forward": C_INTER,
    "female_crouch_pick_throw_forward": C_INTER, "standanddrink": C_INTER, "readandwrite": C_WORK, "melee_hook_rec": C_MELEE, "shield_oneshot": C_MELEE,
    "idle_hitreact1": C_HIT, "idle_hitreact2": C_HIT, "muestra": C_OTRA, "slide_start": C_LOCO, "slide_loop": C_LOCO, "slide_exit": C_LOCO,
    "death01": C_DEATH, "climbup_1m": C_LOCO, "climb_stairs": C_LOCO, "idle_no_loop": C_IDLE, "sword_dash": C_MELEE, "shield_dash": C_MELEE,
    "standup": C_UP, "stand_up_2": C_UP, "goalkeeper_idle": C_IDLE, "stand": C_IDLE, "layToIdle".lower(): C_UP, "emp": C_OTRA,
    "ninjajump_idle_loop": C_LOCO, "ninjajump_land": C_LOCO, "ninjajump_start": C_LOCO, "farm_watering": C_WORK, "unsteady_walk": C_LOCO,
    "listening_gesture": C_EMOTE, "personalized_gesture": C_EMOTE, "phone_call_gesture": C_EMOTE, "bigwavehello": C_EMOTE, "handonhipgesture": C_EMOTE,
    "slow_orc_walk": C_LOCO, "spear_walk": C_LOCO, "elderly_shaky_walk": C_LOCO, "elderly_shaky_walk_inplace": C_LOCO,
    "crouch_walk_with_torch": C_LOCO, "cautious_crouch_walk_right_inplace": C_LOCO, "combat_stance": C_IDLE, "knife_idle": C_IDLE,
    "idle_alt": C_QUAD, "interact": C_INTER, "interact.001": C_INTER, "hit_chest": C_HIT, "hit_head": C_HIT,
    "dance_loop": C_EMOTE, "dance-loop": C_EMOTE, "consume": C_INTER,
    "agacharse": C_INTER, "lanzarobjeto": C_INTER, "cogerlanzar": C_INTER, "idle_shield_loop": C_IDLE, "standing_torch_burn_webs": C_INTER, "anim01a0e90d": C_OTRA, "cerrado": C_OTRA, "abrir": C_INTER,
    "terrified": C_STUN, "scared": C_EMOTE, "floating": C_OTRA, "shaking_it_off": C_EMOTE, "swatting_bugs": C_OTRA, "goofy_running": C_LOCO, "wiping_sweat": C_EMOTE,
    "focus": C_STUN, "zombie_agonizing": C_STUN, "stumble_backwards": C_HIT, "zombie_stumbling": C_LOCO,
}

# Palabras que marcan un clip de cuerpo humano/animal en zona «pánico / sacudirse / dolor» (candidatas a quemándose)
CANDIDATA_FUEGO = re.compile(
    r"electrocut|being_electro|terrif|^scared$|goofy_run|swatting|shaking_it_off|shake_off|^focus$|writh|agoniz|flail|^floating$|stumbling|hit_fire|manoquemada|"
    r"pain_gesture|injured_hurting|injured_stumble|zombie_scratch|stumble_back", re.I)

# Nombres demasiado genéricos para atribuir el uso al clip concreto
GENERICOS = {"idle", "walk", "run", "running", "walking", "dead", "death", "die", "attack", "jump", "eating", "sit", "gallop", "creep", "fall", "stand",
             "cast", "hablar", "talking", "creep", "gallop_jump", "bite", "bark", "howl", "fetch", "sneak", "rest_pose", "idle_2", "idle_2_headlow", "jump_to_idle"}

CUADRUPEDOS_STEM = {"canouro", "emberheart", "emberstride", "jabali", "lince", "lince_gato", "loberno", "gato_guardabosques", "meshy_gatipedro_anim",
                    "wolf", "fox", "lobo_anim", "exported-model", "exported-model (1)", "wolf-blender-2.82a"}


def categoria_de(nombre, texto_extra="", cuadrupedo=False):
    n = nombre.lower().strip()
    if cuadrupedo:
        return C_QUAD
    if n in FIJAS:
        return FIJAS[n]
    t = (n + " " + texto_extra.lower()).replace("-", "_")
    for rx, c in REGLAS_C:
        if rx.search(n):
            return c
    for rx, c in REGLAS_C:
        if texto_extra and rx.search(t):
            return c
    return C_OTRA


# ----------------------------------------------------------------------------------------------------------------------------------------------
# Lectura de glTF
def cargar_gltf(ruta):
    """Devuelve (json, bin_o_None)."""
    if ruta.lower().endswith(".glb"):
        with open(ruta, "rb") as fh:
            cab = fh.read(12)
            if len(cab) < 12 or cab[:4] != b"glTF":
                return None, None
            j = None
            binario = None
            while True:
                h = fh.read(8)
                if len(h) < 8:
                    break
                largo, tipo = struct.unpack("<II", h)
                datos = fh.read(largo)
                if tipo == 0x4E4F534A:
                    j = json.loads(datos)
                elif tipo == 0x004E4942 and binario is None:
                    binario = datos
            return j, binario
    with open(ruta, encoding="utf-8") as fh:
        return json.load(fh), None


def maximo_tiempo(j, binario, idx):
    ac = j["accessors"][idx]
    if ac.get("max"):
        return float(ac["max"][0]), int(ac["count"])
    if binario is not None and "bufferView" in ac:
        bv = j["bufferViews"][ac["bufferView"]]
        off = bv.get("byteOffset", 0) + ac.get("byteOffset", 0)
        n = int(ac["count"])
        try:
            vals = struct.unpack_from("<%df" % n, binario, off)
            return max(vals), n
        except struct.error:
            pass
    return None, int(ac.get("count", 0))


def clips_de(ruta):
    """Lista de dicts {nombre, dur, fps, huesos, canales} y metadatos del esqueleto."""
    try:
        j, binario = cargar_gltf(ruta)
    except Exception:
        return None
    if not j or not j.get("animations"):
        return None
    nodos = j.get("nodes", [])
    skins = j.get("skins", [])
    juntas = [nodos[i].get("name", "") for i in skins[0]["joints"]] if skins else []
    res = []
    for a in j["animations"]:
        dur = 0.0
        n_claves = 0
        for s in a.get("samplers", []):
            m, c = maximo_tiempo(j, binario, s["input"])
            if m is not None and m > dur:
                dur = m
            n_claves = max(n_claves, c)
        destinos = {ch["target"].get("node") for ch in a.get("channels", []) if "node" in ch.get("target", {})}
        fps = (n_claves - 1) / dur if dur > 0 and n_claves > 1 else 0
        res.append({"nombre": a.get("name", ""), "dur": dur, "fps": fps, "huesos": len(destinos), "canales": len(a.get("channels", []))})
    return {"clips": res, "juntas": juntas}


def etiqueta_rig(juntas):
    n = len(juntas)
    if n == 0:
        return "sin esqueleto (objeto animado)"
    p, s = juntas[0], juntas[1] if n > 1 else ""
    if p == "root" and any(x.startswith("mixamorig") for x in juntas[:3]):
        return "UAL (Quaternius) sobre mixamorig, %d huesos" % n
    if any(x.startswith("mixamorig") for x in juntas[:3]):
        pref = "mixamorig:" if "mixamorig:" in juntas[0] else "mixamorig_"
        tipo = {23: "esqueleto chibi de 23", 28: "Meshy biped (goblins, elemental, chibis) de 28", 32: "elfa Meshy de 32", 51: "Mixamo de 51", 65: "Mixamo Y Bot de 65",
                66: "Mixamo de 66", 73: "Meshy de 73", 92: "Meshy con ropa de 92"}.get(n, "Mixamo/Meshy de %d" % n)
        return "%s huesos (%s)" % (tipo, pref)
    if p == "Body" and s == "Back":
        return "cuadrúpedo Wolf/Fox, %d huesos (Body/Back)" % n
    if p == "_rootJoint":
        return "Wolf 3dhaupt Blender, %d huesos" % n
    if p == "Bone_000":
        return "gato Meshy, %d huesos (Bone_nnn)" % n
    if p == "pelvis":
        return "lince/gato, %d huesos (pelvis/body)" % n
    if p == "root" and s == "Hips":
        return "root/Hips sin prefijo, %d huesos (¿Meshy animal?)" % n
    if p == "Hips":
        return "Hips sin prefijo, %d huesos" % n
    return "%s…, %d huesos" % (p, n)


def clasifica_archivo(ruta, en_repo):
    """-> (fuente, licencia, es_cuadrupedo_por_nombre, nota_modelo)"""
    r = ruta.replace("\\", "/")
    base = os.path.basename(r)
    stem = os.path.splitext(base)[0]
    stl = stem.lower()
    if "/arte/ual/" in r:
        return "UAL Quaternius", LIC_UAL, False, ""
    if stl in ("mixamo_clips", "asesino_mixamo_clips", "elemental_mixamo_clips"):
        return "Mixamo (espejo HF)", LIC_MIXAMO, False, ""
    if stl in ("jugadora_clips", "jugadora_carga_clips", "gribble_clips", "santa_compana_clips"):
        return "Meshy (clips de familia)", LIC_MESHY, False, ""
    if stl.startswith("wolf") or stl == "fox" or "33-gltf-wolf" in r:
        return "Wolf/Fox 3dhaupt", LIC_WOLF, True, ""
    if stl in ("lobo_anim",):
        return "Meshy (lobo_anim)", LIC_MESHY, True, ""
    if re.search(r"Meshy_AI_.*_(Animation|All_Animations?|animated_mixamo)", base) or base.startswith("Meshy_"):
        return "Meshy (descarga %s)" % ("en repo" if en_repo else "en Descargas"), LIC_MESHY, "gatipedro" in stl, ""
    if "/arte/modelos/" in r:
        return "modelo del juego (%s)" % stl, LIC_MODELO, stl in CUADRUPEDOS_STEM, ""
    if "/arte/vfx_lanzables/" in r or "/arte/lostcave/" in r or stl in ("cofre", "cofre_anim", "barril_articulado", "raices_atrapar"):
        return "objeto propio (Blender/Meshy)", LIC_PROPIA, False, ""
    if stl in CUADRUPEDOS_STEM or stl.startswith("exported-model"):
        return "descarga suelta (animal)", LIC_NINGUNA, True, ""
    return "descarga suelta", LIC_NINGUNA, False, ""


# ----------------------------------------------------------------------------------------------------------------------------------------------
# Uso en el código
def leer_codigo(raiz):
    """-> {ruta_relativa: texto} de .gd/.tscn/.tres del juego (sin herramientas, docs ni .godot)."""
    excluidos = {".godot", ".git", "docs", "herramientas", "tools", "Render Studio", "respaldos", "output", "export_templates", "arte", "videos", "audio"}
    res = {}
    for dp, dn, fn in os.walk(raiz):
        dn[:] = [d for d in dn if d not in excluidos]
        for f in fn:
            if f.endswith((".gd", ".tscn", ".tres")):
                p = os.path.join(dp, f)
                try:
                    with open(p, encoding="utf-8", errors="ignore") as fh:
                        res[os.path.relpath(p, raiz).replace("\\", "/")] = fh.read()
                except OSError:
                    pass
    return res


class Uso:
    def __init__(self, raiz):
        self.codigo = leer_codigo(raiz)
        pj = self.codigo.get("jugador/pj_3d.gd", "")
        self.roles = self._sinonimos(pj)
        self.clips_de = self._clips_de(pj)
        cf = self.codigo.get("jugador/clips_familia.gd", "")
        # pares "destino": "origen" de las FUENTE_* (origen = nombre del clip en el GLB)
        self.origen_a_destinos = collections.defaultdict(set)
        for m in re.finditer(r'"([\w\.\-]+)"\s*:\s*"([\w\.\-]+)"', cf):
            self.origen_a_destinos[m.group(2)].add(m.group(1))
        self.todo = "\n".join(self.codigo.values())

    @staticmethod
    def _sinonimos(pj):
        m = re.search(r"const SINONIMOS: Dictionary = \{(.*?)\n\}", pj, re.S)
        res = {}
        if not m:
            return res
        bloque = re.sub(r"^\s*#.*$", "", m.group(1), flags=re.M)
        for r in re.finditer(r'"(\w+)"\s*:\s*\[([^\]]*)\]', bloque):
            for s in re.findall(r'"([^"]+)"', r.group(2)):
                res.setdefault(s.lower(), set()).add(r.group(1))
        return res

    @staticmethod
    def _clips_de(pj):
        m = re.search(r"const CLIPS_DE: Dictionary = \{(.*?)\n\}", pj, re.S)
        res = {}
        if not m:
            return res
        bloque = re.sub(r"^\s*#.*$", "", m.group(1), flags=re.M)
        for r in re.finditer(r'"(\w+)"\s*:\s*\{([^{}]*)\}', bloque):
            for rol, clip in re.findall(r'"(\w+)"\s*:\s*"([^"]+)"', r.group(2)):
                res.setdefault(clip.lower(), set()).add("%s:%s" % (r.group(1), rol))
        return res

    def archivos_con(self, texto):
        """Ficheros del juego que citan «texto» entre comillas (o como ruta .glb)."""
        pat = re.compile(r'["\'/]%s["\'\.]' % re.escape(texto))
        return [p for p, t in self.codigo.items() if pat.search(t)]

    def glb_en_uso(self, ruta_glb):
        stem = os.path.splitext(os.path.basename(ruta_glb))[0]
        return self.archivos_con(stem)

    def describe(self, clip, glb_ruta, en_repo):
        """-> (texto_usado_en, notas_extra)"""
        if not en_repo:
            return "no (fuera del repo, en Descargas)", ""
        nombre = clip.split("|")[-1]
        notas = []
        archivos = self.archivos_con(nombre) if nombre else []
        low = nombre.lower()
        roles = set()
        if low in self.roles:
            roles |= self.roles[low]
        for d in self.origen_a_destinos.get(nombre, ()):
            archivos_d = self.archivos_con(d)
            if "clips_familia" in "".join(archivos) or True:
                notas.append("ClipsFamilia: %s -> %s" % (nombre, d))
            if d.lower() in self.roles:
                roles |= self.roles[d.lower()]
        if low in self.clips_de:
            notas.append("CLIPS_DE %s" % ",".join(sorted(self.clips_de[low])))
        if roles:
            notas.append("rol Pj3D: %s" % ",".join(sorted(roles)))
        glb_arch = self.glb_en_uso(glb_ruta)
        glb_juego = [a for a in glb_arch if not a.startswith("laboratorios/")]
        jugables = [a for a in archivos if not a.startswith("laboratorios/")]
        solo_lab = [a for a in archivos if a.startswith("laboratorios/")]
        if jugables and low not in GENERICOS and (len(nombre) > 6):
            usado = "sí: " + ", ".join(os.path.basename(a) for a in jugables[:4])
        elif low in self.origen_a_destinos or roles:
            usado = "sí: ClipsFamilia/Pj3D" if (jugables or glb_juego) else "tabla de roles (modelo sin referencia)"
        elif glb_juego and low in GENERICOS:
            usado = "probable (nombre genérico; modelo/fuente en uso: %s)" % os.path.basename(glb_juego[0])
        elif glb_juego:
            usado = "disponible en modelo/fuente en uso (%s); sin referencia por nombre" % os.path.basename(glb_juego[0])
        elif solo_lab or glb_arch:
            usado = "solo laboratorio: " + ", ".join(os.path.basename(a) for a in (solo_lab or glb_arch)[:3])
        else:
            usado = "no"
        return usado, "; ".join(notas)


# ----------------------------------------------------------------------------------------------------------------------------------------------
# Clips que el juego construye por código (no están en ningún GLB)
PROCEDURALES = [
    # (categoria, clip, fuente/archivo, rig, duracion, usado, notas)
    (C_FIRE, "ManoQuemada", "jugador/pj_3d.gd (_preparar_mano_quemada) + correcciones_revision_goblin/arquero/npc.gd", "mixamorig de cada goblin", 1.2,
     "sí: Escudo3D._quemar_mano (escudo que se consume ardiendo)",
     "CANDIDATA quemándose (ya existe): se construye sobre el Idle002; sube el brazo, sacude la mano a 3 Hz y baja. Pablo dijo del guerrero (6/12): «debe ser una animación de sacudirse el fuego desde idle 02» (pendiente)."),
    (C_FIRE, "BrazoArdiendo (ANIM_BRAZO_ARDIENDO)", "enemigos/escudo_3d.gd", "esqueleto del portador del escudo", 1.2,
     "sí: Escudo3D", "CANDIDATA quemándose: el brazo del escudo ardiendo (se alza, se dobla el codo, la mano se agita)."),
    (C_DEATH, "Empujado (ANIM_EMPUJADO)", "jugador/pj_3d.gd (_preparar_empujado) sobre arte/modelos/goblin_behit_flyup.glb", "mixamorig 28 huesos", 0.0,
     "sí: Pj3D empujado", "sale despedido; dura lo que el clip de Meshy BeHit_FlyUp."),
    (C_UP, "Levantarse (ANIM_LEVANTARSE)", "jugador/pj_3d.gd sobre arte/modelos/goblin_stand_up.glb", "mixamorig 28 huesos", 0.0, "sí: Pj3D levantarse", "tras Empujado."),
    (C_MELEE, "AtaqueDoble", "jugador/ataque_doble.gd", "goblin asesino (28 huesos)", 1.0, "sí: goblin_asesino rol ataque_cruzado", "dos cortes cruzados."),
    (C_MELEE, "PunaladaDoble", "jugador/punalada_doble.gd", "goblin asesino (28 huesos)", 1.0, "sí: goblin_asesino rol attack", "puñalada a dos manos con zancada (dura algo más de 1 s por el estirado)."),
    (C_RANGED, "TensarSostenido", "jugador/correcciones_revision_arquero.gd (tensar_sostenido)", "goblin arquero (28 huesos)", 1.56,
     "sí: goblin_archer_chibi rol attack", "apunta 0,91 s, sostiene 0,5 s, suelta y recoge 0,15 s."),
    (C_STUN, "Anima compañía: ALZAR_CRUZ", "enemigos/anima_compana_3d.gd", "santa_compana_rig", 0.0, "sí: AnimaCompana3D.recoger_cruz", "recortada de CollectObject."),
    (C_IDLE, "Elem_SentadoDespierto", "enemigos/elemental_jefe.gd + poses_elemental.gd", "elemental_bosque", 3.0, "sí: elemental_jefe", "pose + respiración."),
    (C_IDLE, "Elem_Agachado", "enemigos/elemental_jefe.gd + poses_elemental.gd", "elemental_bosque", 2.8, "sí: elemental_jefe", "pose + respiración."),
    (C_IDLE, "Elem_Guardia", "enemigos/elemental_jefe.gd + poses_elemental.gd", "elemental_bosque", 2.6, "sí: elemental_jefe", "pose + respiración."),
    (C_UP, "Elem_Despertar", "enemigos/elemental_jefe.gd + poses_elemental.gd", "elemental_bosque", 0.0, "sí: elemental_jefe", "claves de pose suavizadas."),
    (C_IDLE, "golem: idle", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 3.0, "sí: golem_piedra", "bucle."),
    (C_LOCO, "golem: walk", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 1.6, "sí: golem_piedra", "ciclo de dos pasos."),
    (C_MELEE, "golem: attack", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 2.7, "sí: golem_piedra", "impacto a 1,43 s."),
    (C_STUN, "golem: expuesto", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 5.4, "sí: golem_piedra", "cae de rodillas, muestra el núcleo y se levanta."),
    (C_DEATH, "golem: resbalar", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 2.0, "sí: golem_piedra", "cae de espaldas."),
    (C_UP, "golem: levantarse", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 4.6, "sí: golem_piedra", ""),
    (C_HIT, "golem: hit", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 0.7, "sí: golem_piedra", ""),
    (C_DEATH, "golem: death", "jugador/animaciones_golem.gd", "golem_piedra_rig (mixamorig)", 2.6, "sí: golem_piedra", ""),
    (C_CAST, "chamán: trazar", "jugador/animaciones_chaman.gd", "goblin_chaman_rig (mixamorig)", 2.5, "sí: goblin_chaman", "barre el suelo con la punta del bastón."),
    (C_CAST, "chamán: clavar", "jugador/animaciones_chaman.gd", "goblin_chaman_rig (mixamorig)", 1.0, "sí: goblin_chaman", "alza el bastón y lo clava."),
    (C_RANGED, "chamán: lanzar", "jugador/animaciones_chaman.gd", "goblin_chaman_rig (mixamorig)", 1.1, "sí: goblin_chaman", "lanza la bola de veneno."),
]


# ----------------------------------------------------------------------------------------------------------------------------------------------
def sha1(ruta):
    h = hashlib.sha1()
    with open(ruta, "rb") as fh:
        for b in iter(lambda: fh.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def encontrar_glb(raiz, descargas, incluir_descargas):
    """-> lista de (ruta, en_repo)."""
    res = []
    vistos_hash = {}
    saltar = {".godot", ".git", "Diseño videogame"}
    for base, en_repo in [(raiz, True)] + ([(descargas, False)] if incluir_descargas and os.path.isdir(descargas) else []):
        for dp, dn, fn in os.walk(base):
            dn[:] = [d for d in dn if d not in saltar]
            for f in fn:
                if not f.lower().endswith((".glb", ".gltf")):
                    continue
                p = os.path.join(dp, f)
                if f.lower().endswith(".gltf") and os.path.exists(p[:-5] + ".glb"):
                    continue  # el mismo contenido que su .glb
                res.append((p, en_repo))
    # duplicados exactos: se queda la copia del repo
    unicos = []
    for p, r in sorted(res, key=lambda x: (not x[1], x[0])):
        try:
            h = sha1(p)
        except OSError:
            continue
        if h in vistos_hash:
            continue
        vistos_hash[h] = p
        unicos.append((p, r))
    return unicos


def fila_notas(partes):
    return "; ".join(p for p in partes if p)


def construye(args):
    uso = Uso(RAIZ)
    filas = []
    n_descartados = 0
    for ruta, en_repo in encontrar_glb(RAIZ, args.descargas, not args.sin_descargas):
        info = clips_de(ruta)
        if not info:
            continue
        fuente, lic, cuad_nombre, _ = clasifica_archivo(ruta, en_repo)
        rig = etiqueta_rig(info["juntas"])
        stem = os.path.splitext(os.path.basename(ruta))[0]
        rel = os.path.relpath(ruta, RAIZ).replace("\\", "/") if en_repo else "Descargas/" + os.path.relpath(ruta, args.descargas).replace("\\", "/")
        hay_cuad = cuad_nombre or ("Body" in info["juntas"][:1] and "Back" in info["juntas"][1:2])
        for c in info["clips"]:
            nombre = c["nombre"] or ""
            visible = nombre
            # Meshy suelto: el nombre real va en el archivo
            m = re.search(r"_Animation_(.+?)_withSkin", stem)
            if m and (re.fullmatch(r"[0-9a-f\-]{20,}(\.\d+)?|Armature.*", nombre) or not nombre):
                visible = m.group(1) + (" (uuid)" if re.fullmatch(r"[0-9a-f\-]{20,}", m.group(1)) else "")
            elif re.fullmatch(r"_?[0-9a-f_\-]{20,}(\.\d+)?", nombre):
                visible = nombre + " (sin nombre: ver archivo)"
            base_n = re.sub(r"\.\d+$", "", visible.split("|")[-1])
            extra = base_n
            cat = categoria_de(base_n, "", hay_cuad)
            usado, notas_uso = uso.describe(nombre, ruta, en_repo)
            partes = []
            if hay_cuad:
                sub = categoria_de(base_n, "", False)
                if sub != C_OTRA:
                    partes.append("tipo: " + sub)
            if CANDIDATA_FUEGO.search(base_n):
                partes.append("CANDIDATA sacudirse/pánico (reacción de cuerpo entero)" if "fire" not in base_n.lower() else "CANDIDATA quemándose (reacción al fuego)")
            if re.search(r"inplace", base_n, re.I):
                partes.append("sin avance de cadera")
            if 0 < c["dur"] < 0.3:
                partes.append("clip auxiliar de menos de 0,3 s (ruido de exportación)")
            if "sin nombre" in visible or "(uuid)" in visible or base_n.startswith("Armature|"):
                partes.append("clip personalizado de Meshy sin nombre: mirar el archivo/lab")
            partes.append("%.0f fps, %d huesos animados" % (c["fps"], c["huesos"]) if c["fps"] else "%d huesos animados" % c["huesos"])
            if fuente.startswith("modelo del juego"):
                partes.append("clip incrustado en el modelo")
            partes.append(notas_uso)
            filas.append([cat, visible, fuente, rel, rig, "%.2f" % c["dur"] if c["dur"] else "", lic, usado, fila_notas(partes)])
    # clips por código
    for cat, clip, arch, rig, dur, usado, notas in PROCEDURALES:
        filas.append([cat, clip, "por código (propia)", arch, rig, "%.2f" % dur if dur else "", LIC_PROPIA, usado, notas])
    # Wolf FBX de Descargas
    fbx = os.path.join(args.descargas, "33-fbx", "fbx", "Wolf_with_Animations.fbx")
    if not args.sin_descargas and os.path.exists(fbx):
        filas.append([C_QUAD, "Wolf FBX (walk, run, sit, creep, idle)", "Wolf/Fox 3dhaupt", "Descargas/33-fbx/fbx/Wolf_with_Animations.fbx", "Wolf 3dhaupt (FBX)", "",
                      LIC_WOLF, "no (los mismos 5 clips están en Wolf-Blender-2.82a.glb)", "FBX sin leer; mismos clips que el GLB"])
    return filas, uso


def mixamo_espejo(meta, fecha):
    if not os.path.exists(meta):
        return []
    filas = []
    with open(meta, encoding="utf-8", errors="replace", newline="") as fh:
        for r in csv.DictReader(fh):
            f = r["file"]
            nombre = os.path.basename(f)
            nombre = re.sub(r"\.fbx$", "", nombre, flags=re.I)
            desc = (r.get("description") or "").strip()
            cat = categoria_de(nombre.replace(" ", "_"), desc)
            frames = int(r.get("frames") or 0)
            notas = ["«%s»" % desc, "%d fotogramas (a 30 fps)" % frames]
            if CANDIDATA_FUEGO.search(nombre + " " + desc):
                notas.insert(0, "CANDIDATA sacudirse/pánico/dolor")
            filas.append([cat, nombre, "Mixamo (índice del espejo HF Linzhan/Mixamo-Animations-Characters)", "espejo: " + f,
                          "Mixamo Y Bot (mixamorig, 65 huesos)", "%.2f" % (frames / 30.0), LIC_MIXAMO, "no (no descargado)", "; ".join(notas)])
    return filas


def escribe(ruta, filas):
    with open(ruta, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, delimiter="\t", lineterminator="\n")
        w.writerow(COLUMNAS)
        for f in sorted(filas, key=lambda x: (x[0], x[2], x[1].lower(), x[3])):
            w.writerow([str(c).replace("\t", " ").replace("\n", " ") for c in f])


def main():
    ap = argparse.ArgumentParser(description="Catálogo de animaciones de Magic Symbols")
    ap.add_argument("--fecha", default="2026-12-07")
    ap.add_argument("--descargas", default=os.path.join(os.path.expanduser("~"), "Downloads"))
    ap.add_argument("--mixamo-meta", default=os.path.join(os.environ.get("TEMP", ""), "mixamo_meta", "metadata.csv"))
    ap.add_argument("--sin-descargas", action="store_true")
    args = ap.parse_args()
    filas, _ = construye(args)
    out = os.path.join(RAIZ, "docs", "CATALOGO_ANIMACIONES_%s.tsv" % args.fecha)
    escribe(out, filas)
    esp = mixamo_espejo(args.mixamo_meta, args.fecha)
    if esp:
        escribe(os.path.join(RAIZ, "docs", "CATALOGO_ANIMACIONES_%s_espejo_mixamo.tsv" % args.fecha), esp)
    print("filas:", len(filas), "->", out)
    print("\nPor categoría:")
    for k, v in collections.Counter(f[0] for f in filas).most_common():
        print("  %-26s %4d  (clips distintos: %d)" % (k, v, len({f[1].lower() for f in filas if f[0] == k})))
    print("\nPor fuente:")
    for k, v in collections.Counter(re.sub(r"\(.*?\)", "", f[2]).strip() for f in filas).most_common():
        print("  %-40s %4d" % (k, v))
    print("\nCandidatas a «quemándose» / pánico:")
    for f in filas + esp:
        if "CANDIDATA" in f[8] or f[0] == C_FIRE:
            print("  [%s] %s | %s | %ss" % (f[0], f[1], f[2][:40], f[5]))
    if esp:
        print("\nEspejo Mixamo: %d clips; por categoría:" % len(esp))
        for k, v in collections.Counter(f[0] for f in esp).most_common():
            print("  %-26s %4d" % (k, v))


if __name__ == "__main__":
    main()
