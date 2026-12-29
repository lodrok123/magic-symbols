# Pj3D · datos: tablas de clips y de modelos por personaje, estado común (modelo, AnimationPlayer, árbol, equipo) y `glb_de`.
extends Node3D

const SINONIMOS: Dictionary = {
	"idle": ["idle"],
	"walk": ["walking", "walk"],
	"walk02": ["walk002"],
	"walk_back": ["walk_backward", "walkbackward", "walk_back"],
	"run": ["running", "run"],
	# El cast genérico es el que se queda en su sitio (4.8: MageSoellCast001 arrastraba la cadera 0,36).
	"cast": ["magesoellcast003", "charged_spell_cast_001", "magesoellcast001", "magespellcast001", "spell_cast",
		"spellcast", "soellcast", "cast"],
	# Clips de lanzar por forma (ANIM_CAST); sin ellos, "leer" (readandwrite).
	"cast_proyectil": ["magesoellcast003"],
	"cast_corro": ["chargedgroundslam"],
	"cast_columna": ["chargedspellcast002"],
	"cast_muro": ["magesoellcast002"],
	# T-CP1 (18/10): el empuje a dos manos (variación x_empuje) y los tres clips a UNA mano del Pipeline (diario 150; están en woodland_wanderer_suave.glb).
	"cast_empuje": ["magesoellcast001"],
	"cast_empuje_blender": ["blender_empuje"],      # 9/12 piloto Empuje Blender (ClipsFamilia.FUENTE_EMPUJE_BLENDER)
	"cast_mano_frente": ["castonehandfront"],
	"cast_mano_alto": ["castonehandup"],
	"cast_mano_suelo": ["castonehandground"],
	"hit": ["hit_reaction", "hit", "facepunchreaction", "slapreaction"],
	"death": ["shot_and_fall_backward", "shot_in_the_back_and_fall", "death", "dead", "die"],
	# Ahogarse (diario 231): el clip «Drowning» de los goblins. Sin esta entrada el rol solo se encontraba por el segundo barrido (`contains("drown")`).
	"drown": ["drowning", "drown", "ahogarse"],
	# Ser empujado y levantarse (22/10): los dos clips se traen de goblin_behit_flyup.glb y goblin_stand_up.glb (ver `_preparar_empujado`) con estos nombres.
	# OJO: no llamarlos «…hit…» (el segundo barrido de `_buscar_clip` busca por «contains» y el rol `hit` se llevaría el empujado).
	"empujado": ["empujado"],
	"levantarse": ["levantarse"],
	# Mano quemada (22/10): el clip se construye por código sobre el Idle (`_preparar_mano_quemada`); sin «hit» ni «burn» en el nombre por el mismo motivo de arriba.
	"mano_quemada": ["manoquemada"],
	# 16/12 (Kimodo, tanda 1; ver ClipsFamilia.FUENTE_KIMODO_GOBLIN): sacudirse el fuego al prenderse, tambaleo de aturdido y encogerse de miedo. Sin «hit», «idle» ni «burn» en los nombres.
	"quemarse": ["kim_quemarse"],
	"aturdido": ["kim_aturdido"],
	"asustado": ["kim_asustado"],
	"talk": ["stand_talking", "talking", "hablar"],
	# Clips propios del elfo (22/10, Pablo, Tripo): saludar (greet_02, una vez) y celebrar (cheer, una vez). Sin rol previo que encaje: `wave` es el
	# saludo con la mano de la elfa (wave/hello) y no se mezcla con ellos.
	# 24/10: la jugadora trae también un «saludo» propio (Meshy, jugadora_clips.glb); va el último para que el elfo siga con su greet_02.
	"saludo": ["greet_02", "greet", "saludo"],
	"celebrar": ["cheer", "kim_celebra"],
	# Clips de trabajo del goblin base (22/10, Pablo, Tripo): talar (golpear con un hacha que el modelo no lleva) y cavar. Acciones continuas de NPC.
	"talar": ["chop"],
	"cavar": ["dig"],
	# Marimanta (23/10, Meshy): el clip de frotarse las manos tramando algo; el rol «pensar» de las NPC (mano libre en la barbilla en la ficha, que Meshy no trae).
	"pensar": ["scheming", "pensar"],
	"attack": ["leftslash", "slash", "attack", "punch"],
	# Chamán goblin (28/10): clips generados por AnimacionesChaman. `trazar` = barre el suelo con la punta del bastón (bucle, dos mitades); `clavar` = alza el bastón y lo clava en el centro de la runa.
	"trazar": ["trazar"],
	"clavar": ["clavar"],
	"lanzar": ["lanzar"],         # el gesto de lanzar la bola de veneno con el bastón (AnimacionesChaman)
	# 27/12/2026: chamán (acechar, ritual_roto, huir y las alternativas trazar_bajo y clavar_dos_manos) y druida (los demás); ver AnimacionesChamanDruida.
	"acechar": ["acechar"], "ritual_roto": ["ritual_roto"], "huir": ["huir"], "trazar_bajo": ["trazar_bajo"], "clavar_dos_manos": ["clavar_dos_manos"],
	"asomar": ["asomar"], "lanzar_alto": ["lanzar_alto"], "disparar": ["disparar"], "retirada": ["retirada"], "correr_agachado": ["correr_agachado"],
	# Gólem de piedra (28/10): clips generados por AnimacionesGolem. `expuesto`: cae de rodillas con el núcleo a la vista y se levanta; `resbalar`: cae de espaldas (queda tumbado; `levantarse` lo incorpora).
	"expuesto": ["expuesto"],
	"resbalar": ["resbalar"],
	# Goblin asesino (22/10): dos clips de Gribble que no son del juego base y que el Juego puede pedir por su rol (no los usa ninguna regla del árbol).
	"guardia": ["guardia"],
	"paso_lado": ["paso_lado"],
	"leer": ["readandwrite", "reading", "read", "writing"],
	"wave": ["wave", "hello"],
	"roll": ["roll_dodge_1", "roll_dodge", "rolldodge", "roll"],
	"swim": ["swim_forward", "swimforward"],
	"drink": ["standanddrink", "drink_potion"],
	"pick_up": ["collectobject", "pick_up"],
	# Clips nuevos de la jugadora (24/10, Meshy; ver ClipsFamilia.FUENTE_CLIPS_JUGADORA). Todos una vez salvo `empujar` (bucle, sin avance de cadera).
	"abrir_cofre": ["abrir_cofre"],     # se inclina y baja las dos manos: el cofre legendario
	"agacharse": ["agacharse"],         # se agacha con las manos juntas y se levanta: cofres pequeños y coger del suelo
	"ofrecer": ["ofrecer"],             # de pie, adelanta la mano derecha con la palma abierta (hablar / dar algo; el `talk` de siempre no cambia)
	"empujar": ["empujar"],             # empuja andando (mecánica de empuje del jugador, aún sin construir: Jugador3D.empujando)
	# Coger, cargar y lanzar (4/11, Meshy; ver ClipsFamilia.FUENTE_CLIPS_CARGA y CargarObjeto3D). Todos una vez salvo los dos de cargar (bucle).
	"cargar_idle": ["cargar_idle"],       # quieta con las dos manos sobre la cabeza
	"cargar_andar": ["cargar_andar"],     # un ciclo de paso con las manos arriba, en el sitio
	"levantar": ["levantar"],             # se agacha, coge del suelo y lo sube sobre la cabeza (dejar_objeto al revés)
	"lanzar_objeto": ["lanzar_objeto"],   # anticipación, suelta al frente con las dos manos y remate
	"dejar_objeto": ["dejar_objeto"],     # baja el objeto al suelo, lo deja y se levanta
	"coger_lanzar": ["coger_lanzar"],     # objetos pequeños: se agacha, coge con la derecha, da un paso y lanza (sin cargarlos)
	# Santa Compaña y mouro (12/11): roles `cast_*` para que su estado del árbol se llame `lanzar_*`, que SÍ existe en el grafo reducido de los enemigos (`ArbolAnimPj.ESTADOS_REDUCIDO`).
	"cast_agarre": ["chargedspellcast001"],       # el toque del mouro (antes pedido por nombre en `MouroEspectro3D._clip_toque`)
	"cast_recoger": ["collectobject"],            # la ánima nueva guía se agacha a recoger la cruz del suelo (`AnimaCompana3D.recoger_cruz`)
	"cast_surgir": ["mixamo_incorporarse"],       # el mouro sale del pozo y la ánima repuesta de la tierra: se levantan del suelo (Getting_Up de Mixamo, ver `ClipsFamilia.FUENTE_MIXAMO_SURGIR`)
	# Conjuro UAL (25/11; flecha + fuego): las cuatro fases que encadenan `apuntar_conjuro` y `lanzar_conjuro` (ver CONJURO_UAL). Estados del árbol «lanzar_conjuro_*».
	"cast_conjuro_entrar": ["ual_conjuro1entrar"],
	"cast_conjuro_mantener": ["ual_conjuro2mantener"],
	"cast_conjuro_soltar": ["ual_conjuro3soltar"],
	"cast_conjuro_salir": ["ual_conjuro4salir"],
	# UAL 2 (25/11; ClipsFamilia.FUENTE_CLIPS_UAL2): abrir un cofre pequeño (Cofre3D) y romper con la mano algo que se saca (aún sin objeto que lo pida).
	"abrir_cofre_pequeno": ["ual_abrircofrepequeno"],
	"romper_objeto": ["ual_romper"],
	# 18/12/2026: el salto de UAL (ClipsFamilia.FUENTE_CLIPS_UAL): despegue (una vez), en el aire (bucle) y aterrizaje (una vez). Los pide Jugador3D._animar_salto.
	"salto_inicio": ["ual_saltoinicio"],
	"salto_aire": ["ual_saltoaire"],
	"salto_caer": ["ual_saltocae"],
}

## Segundo del clip (a velocidad 1) en que ocurre lo que el Juego sincroniza con él: en `abrir_cofre`, las manos llegan abajo, a la tapa (el clip recortado empieza 0,8 s después
## que el de Meshy y las manos llegan a 2,2 s); en `agacharse`, el fondo de la agachada, con las manos a ras de lo que se coge (a 1,75 s). Medidos con la cinemática de los huesos
## de las manos en el clip original (arte/meshy/clips_jugadora.py).
## 4/11 (clips de coger y lanzar, medidos con la cinemática directa de los huesos de las manos: arte/meshy/medir_clips_carga.py; segundos del clip RECORTADO a velocidad 1):
##   levantar 1,05 = las manos cerradas sobre el objeto, abajo, justo antes de subir (llegan abajo a 0,62 s y se quedan hasta ~1,25 s) · dejar_objeto 1,3 = el objeto ya apoyado (manos a ≤ 2 cm de su
##   mínimo desde 1,18 s) · lanzar_objeto 0,41 = la suelta, pico de velocidad de las manos (5,3 u/s del GLB, a 0,38–0,42 s) · coger_lanzar_agarre 0,72 = mano derecha en lo más bajo (y 0,31) y
##   coger_lanzar 2,13 = la suelta con la derecha (pico de 7,0 u/s). `coger_lanzar_agarre` no es un rol: es solo la clave de la segunda marca de ese clip.
## 25/11 (UAL 2, herramientas/medidas_clips_ual.gd): abrir_cofre_pequeno 0,53 = la mano izquierda en lo más bajo, en la tapa, justo antes de levantarla · romper_objeto 0,45 = la mano
##   izquierda llega arriba, a la cara (donde se rompería lo que lleva).
const INSTANTE_CLIP: Dictionary = {"abrir_cofre": 1.4, "agacharse": 1.75, "levantar": 1.05, "dejar_objeto": 1.3, "lanzar_objeto": 0.41, "coger_lanzar_agarre": 0.72, "coger_lanzar": 2.13,
	"abrir_cofre_pequeno": 0.53, "romper_objeto": 0.45}

## Lo mismo por MODELO (id del personaje -> rol -> segundo del clip a velocidad 1): el gólem de piedra golpea el suelo con el puño a los AnimacionesGolem.INSTANTE_GOLPE s de `attack` (medido con herramientas/prueba_golem_anim.gd) y queda de rodillas a T_EXPUESTO_ABAJO s de `expuesto`.
const INSTANTE_CLIP_MODELO: Dictionary = {"golem_piedra": {"attack": AnimacionesGolem.INSTANTE_GOLPE, "expuesto": AnimacionesGolem.T_EXPUESTO_ABAJO},
	"goblin_chaman": {"clavar": AnimacionesChaman.INSTANTE_CLAVAR, "lanzar": AnimacionesChaman.INSTANTE_LANZAR,   # el chamán clava el bastón en el suelo a los INSTANTE_CLAVAR s de `clavar`
		# 27/12/2026: instantes clave de los clips de AnimacionesChamanDruida.
		"acechar": AnimacionesChamanDruida.INSTANTE_ACECHAR, "ritual_roto": AnimacionesChamanDruida.INSTANTE_RITUAL_ROTO, "huir": AnimacionesChamanDruida.INSTANTE_HUIR,
		"asomar": AnimacionesChamanDruida.INSTANTE_ASOMAR, "lanzar_alto": AnimacionesChamanDruida.INSTANTE_LANZAR_ALTO, "disparar": AnimacionesChamanDruida.INSTANTE_DISPARAR,
		"retirada": AnimacionesChamanDruida.INSTANTE_RETIRADA, "correr_agachado": AnimacionesChamanDruida.INSTANTE_CORRER_AGACHADO, "trazar_bajo": 1.25,
		"clavar_dos_manos": AnimacionesChaman.INSTANTE_CLAVAR}}

## Qué clip de lanzar va con cada forma de Vfx3D.FORMAS (la tabla `anim_cast` de DISENO_FUTURO §0b): el rol de
## SINONIMOS que se busca en el GLB. Elegidos mirando los clips de la elfa: proyectil = lanzamiento al frente
## (MageSoellCast003); corro = golpe de manos al suelo (ChargedGroundSlam); columna = brazos alzados
## (ChargedSpellCast002); muro = brazos abiertos de lado (MageSoellCast002). Todos se quedan en su sitio
## (cadera < 0,3 alturas). Una forma sin entrada, o cuyo clip no exista en el GLB, usa `leer` (readandwrite).
const ANIM_CAST: Dictionary = {
	"proyectil": "cast_proyectil",
	"corro": "cast_corro",
	"columna": "cast_columna",
	"muro": "cast_muro",
}

## Clips que un personaje tiene con otro nombre del que dice SINONIMOS: id -> {rol: clip}. Se miran primero.
## goblin_warrior_chibi: su HitReaction arrastra la cadera 1,25 alturas (4.8 lo detectó); SlapReaction se queda en su sitio.
const CLIPS_DE: Dictionary = {
	# 5/11 (Pablo: «hay un roll que puedes sustituir por el Mixamo. El Drinking puedes usar el de Mixamo también»): la voltereta es Stand_To_Roll (2,37 s; RollDodge de la elfa, 1,83) y
	# beber es Drinking (8,9 s; bebe con la MANO IZQUIERDA de 2,25 a 5,75 s, como la poción de PIEZAS_MANO; BEBER_DESDE/HASTA 2–6 le valen igual que a StandAndDrink). Ver ClipsFamilia.FUENTE_CLIPS_MIXAMO.
	"jugadora_base": {"roll": "mixamo_voltereta", "drink": "mixamo_beber"},
	"jugadora_intermedia": {"roll": "mixamo_voltereta", "drink": "mixamo_beber"},      # 2/12: prueba de laboratorio (proporción intermedia), como jugadora_base
	# 16/12 (Pablo: «v2 están bien. Puedes utilizarlos»): golpe recibido y sacudirse el fuego de Kimodo (ClipsFamilia.FUENTE_KIMODO_GOBLIN). Antes: hit = SlapReaction (4,83 s y media
	# vuelta) y mano_quemada = la sacudida de mano hecha por código, que Pablo descartó (guerrero: «debe ser una animación de sacudirse el fuego»; arquero: «no parece que se queme», MS-451).
	"goblin_warrior_chibi": {"hit": "kim_golpe", "mano_quemada": "kim_quemarse"},
	"goblin_espadachin": {"hit": "kim_golpe", "mano_quemada": "kim_quemarse"},
	"goblin_tapadero": {"hit": "kim_golpe", "mano_quemada": "kim_quemarse"},      # 28/12: el de la tapadera, con cuerpo propio
	"goblin_hondero": {"attack": "disparohonda", "hit": "kim_golpe", "death": "kim_morir", "mano_quemada": "kim_quemarse"},      # 28/12: modelo de Pablo; la honda va en su esqueleto (herramientas/blender/honda/hondero.py)
	# El arquero no tiene clips de espada ni de retroceso con esos nombres: dispara con ArcheryShot y retrocede con Walk002.
	"goblin_archer_chibi": {"attack": "tensarsostenido", "walk_back": "walk002", "idle": "idle002", "mano_quemada": "kim_quemarse"},   # 16/12: mano_quemada = sacudirse el fuego de Kimodo (MS-451)   # 11/12 (MS-356, Pablo: «Sí, Idle 02»): reposo en guardia   # 7/12 (Pablo): dispara con TensarArco sostenido (correcciones_revision_arquero.gd), no con ArcheryShot
	# Elemental de bosque: su único clip de golpe recibido es el de FUEGO (Meshy «Hit_Fire_Reaction», 4,7 s; el GLB lo trae
	# como `hit_fire`). El Juego puede usarlo como `hit` o pedirlo por su nombre.
	"elemental_bosque": {"hit": "hit_fire"},
	# Loberno (13/10, Meshy «lobo_anim»): su correr se llama Gallop y sus golpes recibidos Idle_HitReact1/2 (el 2 se pide por su nombre).
	"loberno": {"run": "gallop", "hit": "idle_hitreact1"},
	# Lince cornudo (14/10, Meshy «Horned Lynx Pup» sobre el esqueleto Fox/Wolf): sustituye al gato de la mascota. Mismos nombres de clip que el loberno.
	"lince": {"run": "gallop", "hit": "idle_hitreact1"},
	"gatipedro": {"run": "gallop", "hit": "idle_hitreact1"},
	# Goblin asesino: sus ataques se construyen por código. Desde el 1/12 el `attack` es la puñalada a dos manos con zancada (PunaladaDoble, pedida por Pablo con
	# vídeo de referencia); los dos cortes cruzados del 22/10 (AtaqueDoble) quedan como `ataque_cruzado` (para volver a ellos: «attack»: «ataquedoble» y MOMENTOS_CORTE).
	# 16/12 (Kimodo, tanda 1): golpe recibido y muerte propios; antes, prestados del guerrero (SlapReaction y Die).
	"goblin_asesino": {"attack": "punaladadoble", "ataque_cruzado": "ataquedoble", "hit": "kim_golpe", "death": "kim_morir", "mano_quemada": "kim_quemarse"},
	# Marimanta (23/10, Meshy «Crimson Goblin Duchess»): andar de anciana sin avance de cadera (el FBX trae también el que avanza) y hablar con la mano en la cadera.
	"marimanta": {"walk": "elderly_shaky_walk_inplace", "talk": "talk_with_left_hand_on_hip"},
	# Chamán goblin (28/10): los clips de Marimanta (ver ClipsFamilia.FUENTES["goblin_chaman_rig"]). Con el bastón apoyado en el suelo el andar de anciana (apoya el peso en el palo) es el que mejor le queda.
	"goblin_chaman": {"talk": "talk_with_left_hand_on_hip"},       # 29/10: el walk NO es el de anciana (0,2 u por ciclo, no sirve para moverse): se resuelve al «Walking» normal de Marimanta (mismo esqueleto, sin retarget)
	# 20/11 Pedro Chosco: rig y clips de Pablo (Meshy + Mixamo); el clip sin nombre es el de extender la mano (ofrecer).
	"pedro_chosco": {"idle": "Idle_9", "walk": "Walking", "talk": "Talk_Passionately", "ofrecer": "_01a1a757_c763_7136_9350_6746fedb1697", "run": "Running", "cast": "mage_soell_cast"},
	# 20/11 Moura viajera: rig y clips de Pablo (Meshy + Mixamo); los pendientes sueltos quitados y la falda pesada a la cadera por detrás editando el GLB, ver diario.
	"moura_viajera": {"idle": "Idle", "walk": "Walking_Woman", "talk": "Talk_with_Left_Hand_Raised", "run": "Running"},
	# 20/11 Inquisidor: rig y clips de Pablo (Meshy + Mixamo); la capa roja pesada a la cadera editando el GLB (tools/glb_pesos_a_cadera.py --preset inquisidor_capa).
	# Faltan reposo (idle), hablar y la parada de escudo; por ahora solo andar, correr y el combo de ataque (el salto Basic_Jump está en el GLB pero SINONIMOS no tiene rol de salto).
	"inquisidor": {"walk": "Walking", "run": "Running", "attack": "Double_Combo_Attack"},
}

## Roles a los que se quita el desplazamiento de la cadera al cargar (el Juego mueve al personaje): id -> [roles]. elfo_base: su walk (Tripo) avanza la cadera
## ~2,9 alturas de cadera por ciclo.
const RAIZ_ANULADA: Dictionary = {
	"elfo_base": ["walk"],
	# goblin_base: su walk (Tripo) avanza la cadera ~1,2 alturas del modelo por ciclo; chop, dig, hablar e idle se quedan en su sitio.
	"goblin_base": ["walk"],
	# goblin_asesino: el andar agazapado (Crouch_Walk_with_Torch) avanza la cadera ~1,4 alturas de cadera por ciclo y los pasos de guardia ~1,1.
	"goblin_asesino": ["walk", "guardia", "paso_lado", "run"],
}

## Rol que se usa en su lugar cuando el personaje no tiene clip para el pedido: id -> {rol pedido: rol sustituto}. Solo para los ids listados.
const ROL_SUSTITUTO: Dictionary = {
	"elfo_base": {"run": "walk"},
	"goblin_base": {"run": "walk"},
}

## Clips mínimos por tipo de personaje (la misma lista que docs/ASSETS_PENDIENTES.md §1).
const MINIMOS: Dictionary = {
	"heroe": ["idle", "walk", "run", "cast", "hit", "death", "roll", "leer", "swim"],
	"goblin": ["idle", "walk", "attack", "hit", "death"],
	"arquero": ["idle", "walk", "walk_back", "attack", "hit", "death"],
	"npc": ["idle", "walk", "talk"],
	# Elemental de bosque (Meshy «Verdant Guardian»): es un jefe lento. Su `hit` es el de fuego (ver CLIPS_DE). Tiene `cast` (el hechizo de las enredaderas) y `run`.
	"elemental": ["idle", "walk", "run", "attack", "cast", "hit", "death"],
	# Gólem de piedra (28/10): lento y pesado, sin correr ni conjurar; tiene `expuesto`, `resbalar` y `levantarse`.
	"golem": ["idle", "walk", "attack", "hit", "death", "expuesto", "resbalar", "levantarse"],
	# Chamán goblin (28/10): no ataca cuerpo a cuerpo; su ataque es la runa (trazar y clavar).
	"chaman": ["idle", "walk", "hit", "death", "trazar", "clavar", "lanzar"],
	# Bestia de cuatro patas (loberno): sin cast ni talk.
	"bestia": ["idle", "walk", "run", "attack", "hit", "death"],
}

## Roles cuyo clip debe quedarse en su sitio: la cadera no se aleja de donde empieza (en alturas de cadera).
## death, roll y swim sí se desplazan a propósito. `drown` se queda en sitio (el hundimiento lo hace Combate3D bajando el nodo); no está en MINIMOS a
## propósito: no todos los modelos de goblin futuros lo traerán y sin él `Combate3D` ya cae con la pose de muerte.
const EN_SITIO: Array = ["idle", "walk", "walk_back", "run", "cast", "attack", "hit", "leer", "talk", "wave", "drown"]

## Roles que van y vuelven en vez de saltar del final al principio (readandwrite termina 16º torcido respecto a como empieza).
const PINGPONG: Array = ["leer"]

const DESPLAZA_MAX: float = 0.35

## Clips que adelantan la cadera A PROPÓSITO y vuelven a su sitio (id -> {rol: tope en alturas de cadera}). 1/12: la puñalada del asesino (PunaladaDoble)
## es una zancada: la cadera avanza ~0,39 alturas de cadera y vuelve a la guardia al acabar.
const DESPLAZA_PERMITIDO: Dictionary = {"goblin_asesino": {"attack": 0.5}}

## Altura plausible del modelo tal como viene (los GLB de Meshy miden ~1,7): fuera de esto, cm contra m.
const ALTO_BRUTO: Vector2 = Vector2(0.5, 4.0)

## 28/12: modelos con dedos cuyas manos se cierran y abren en el juego (jugador/puno_goblin_3d.gd).
const PunoGoblin = preload("res://jugador/puno_goblin_3d.gd")

const CON_PUNO: PackedStringArray = ["goblin_tapadero"]

## Variantes que comparten GLB: el id del personaje -> el modelo que carga. El equipo (Equipo3D.EQUIPO),
## la altura y la postura se buscan por el id del personaje, así que una variante solo cambia lo que lleva.
const MODELO_DE: Dictionary = {
	"goblin_espadachin": "goblin_warrior_chibi",
	# Gólem de piedra (28/10): el cuerpo riggeado (tools/autorig_golem.py); el núcleo es una pieza aparte (Equipo3D.EQUIPO["golem_piedra"]).
	"golem_piedra": "golem_piedra_rig",
	# Chamán goblin (28/10): el cuerpo riggeado con el esqueleto de Marimanta (tools/autorig_chaman.py); el bastón es una pieza aparte (Equipo3D.EQUIPO["goblin_chaman"]).
	"goblin_chaman": "goblin_chaman_rig",
	# La elfa jugadora: el id conserva los ajustes (FACTOR_ZANCADA, CORRECCION_POSTURA) y el GLB es la versión con los
	# pesos de piel suavizados en mangas y abrigo (woodland_wanderer.glb queda como original, sin suavizar).
	"woodland_wanderer": "woodland_wanderer_suave",
	"woodland_wanderer_orig": "woodland_wanderer",   # solo para el laboratorio: la elfa sin suavizar, para comparar
	# 13/10: el loberno usa el modelo Emberstride (Meshy) pasado al esqueleto «Wolf» de 51 huesos (ver DIARIO 54). El GLB anterior (rig de Meshy,
	# con las tiras del cuello deformadas) queda como `loberno.glb` solo para compararlo en el laboratorio.
	# 16/10 (Pablo, Bosque 01) se había elegido `loberno.glb`; 17/10 Pablo dice que es una versión antigua y que el bueno es `emberheart` (Meshy,
	# esqueleto «Wolf», DIARIO 56): vuelve aquí. `loberno.glb` y `emberstride.glb` quedan sin uso (a borrar por el Pipeline, dueño de arte/modelos).
	# 27/12: loberno nuevo (lobo-zorro, mismo esqueleto y clips). `emberheart.glb` se queda en el repo sin uso en el juego. Ver ALTO_CUERPO y CENTRO_Z.
	"loberno": "loberno_fraga",
	# Santa Compaña (9/11): la procesión son VARIOS iguales seguidos y cada uno porta UNA cosa, así que el cuerpo es el mismo
	# GLB y lo único que cambia es la pieza de Equipo3D.EQUIPO: la cruz de campanillas o la palmatoria con la vela.
	"santa_compana_cruz": "santa_compana_rig",
	"santa_compana_vela": "santa_compana_rig",
	# Sin entrada aquí el id carga el GLB de su mismo nombre.
}

## 27/12: modelos cuya caja no sirve para medirlos, por GLB (unidades del modelo). El loberno nuevo tiene las orejas más altas (caja de 3,31) y la cola el
## doble de larga que el anterior, pero el cuerpo mide lo mismo: con estos dos valores sale en el juego a la misma escala (0,75 / 2,925) y sobre su colisión.
const ALTO_CUERPO: Dictionary = {"loberno_fraga": 2.925}   ## el alto que usa `alto_modelo()` en vez del de la caja

const CENTRO_Z: Dictionary = {"loberno_fraga": 0.0}        ## el punto del modelo (z) que queda sobre la vertical, en vez del centro de la caja

## 27/12 · Ojos con luz propia, por GLB: [color, energía] de la emisión del material «Ojos». Son la firma de la criatura y a distancia de juego miden pocos píxeles.
## Para la futura mirada paralizante: `pj.set_brillo_ojos(2.5)` (o más, con otro color) al empezar y `pj.set_brillo_ojos()` al acabar. Hasta energía 2,5 no se ha visto halo (medido a 0 / 0,75 / 1,5 / 2,5 en la arena).
## Ojo: el destello de golpe de Combate3D guarda la emisión y la repone al acabar; si la mirada cambia en medio del destello, volver a llamar al terminar.
const BRILLO_OJOS: Dictionary = {"loberno_fraga": [Color(1.0, 0.76, 0.16), 1.4]}

var id: String = ""

var proporcion: ProporcionChibi = null

## 12/11 (Pablo: «déjala con el modo 0, que se ven los colores más vivos» y, con la lámina de enemigos, «me gusta más con luz plana»): TODOS los personajes
## cargan en luz plana (0 = sin sombreado ni rim; 1 = luz suave por píxel). La L del juego que alternaba ya no existe (prueba_test2); el laboratorio y las
## pruebas siguen llamando a set_modo_luz a mano. Lámina: docs/capturas/luz_enemigos/lamina_luz_enemigos.png.
const MODO_LUZ_POR_DEFECTO: int = 0

var modo_luz: int = MODO_LUZ_POR_DEFECTO

var animacion_actual: String = ""

var _modelo: Node3D = null

var _equipo: Array[Node3D] = []

var _ap: AnimationPlayer = null

var _arbol: ArbolAnimPj = null   ## A1: la máquina de estados de la animación (ArbolAnimPj). Es lo ÚNICO que reproduce clips: `_ap` solo se lee.

var enlazar_zancada := true

## 0 marcha sin capa, 1 brazos, 2 brazos y clavículas.
var mascara_apuntar := 2

var paso_direccional := true

const PasoApuntado = preload("res://jugador/paso_apuntado_3d.gd")

var paso_apuntado: PasoApuntado

## Qué estados existen: ArbolAnimPj.GRAFO_HEROE (todos) o GRAFO_REDUCIDO (enemigos: idle, andar, correr, atacar, lanzar, golpeado, muerto).
var grafo: String = ArbolAnimPj.GRAFO_HEROE:
	set(v):
		grafo = v
		if _arbol != null:
			_arbol.grafo = v

var _materiales: Array[StandardMaterial3D] = []

var _caja: AABB = AABB()

var rol_visual: String = "npc"                     ## «jugadora» | «npc» | «enemigo»: decide el color del rim y si lleva silueta

var _caja_vacia: bool = true

## Id del GLB que carga un personaje (el suyo, o el del que comparte modelo).
static func glb_de(p_id: String) -> String:
	return String(MODELO_DE.get(p_id, p_id))
