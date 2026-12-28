class_name Pj3D
extends Node3D

## Un personaje del pipeline como modelo 3D vivo (la chibi, hero_v2...). Sin sprites ni atlas:
## se carga el GLB maestro de res://arte/modelos/<id>.glb, se apoya en el suelo y se anima con el
## AnimationPlayer del propio modelo. Se gira libremente hacia donde se mueve (no hay 8 filas).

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

## Si cada personaje se valida al cargarlo (una vez por id y sesión).
static var validar_al_cargar: bool = true
static var _validados: Dictionary = {}

## Proporciones por personaje: [cabeza, piernas, torso] y, opcionales, 4.º hombros y 5.º pecho (ver proporcion_chibi.gd). 1 = como viene.
## chibi_test es la elfa ANTIGUA (cabeza muy grande y piernas cortas): así se parece a bookseller_chibi.
## La elfa nueva (chibi_elf desde el 5 de octubre, hecha a partir de la librera) ya viene bien: sin corrección.
const PROPORCIONES: Dictionary = {
	"chibi_test": [0.76, 1.4, 1.1],
	# 24/10 (Pablo: «veo la cabeza excesivamente desproporcionada… no me gustan las proporciones, busca las de los otros personajes»): la cabeza de jugadora_base a 0,80. Sin tocar piernas ni torso.
	# Medido con herramientas/medidas_cabezas.gd (mismo método para todos): a 1,0 la cabeza (sin capucha) era 2,65 alturas y 2,87 veces el ancho de los hombros; a 0,80 es 3,12 alturas y 2,30
	# veces los hombros (bookseller_chibi 2,32, alchemist_elf 2,12; chibi_elf 2,90 con sus trenzas). Con la capucha, que va entera al hueso Head y encoge con ella, 2,70 alturas (antes 2,29).
	# El personaje sigue midiendo 1,0 (set_alto): el cuerpo crece ~6 %. Se mira y se cambia en laboratorios/LabJugadora3D.tscn (-/+).
	"jugadora_base": [0.80, 1.0, 1.0],
	# 20/11 (Pablo: «más corpulento de hombros»): elegido de la comparativa docs/capturas/inquisidor/corpulencia_*.png. Pecho 1,15 (Spine2) + hombros 1,4 (clavícula); la cabeza se compensa y no crece. Sin tocar cabeza, piernas ni torso.
	"inquisidor": [1.0, 1.0, 1.0, 1.4, 1.15, 1.15],   # 6.º = cadera (20/11, Pablo: «muy delgado, proporciones más anchas»)
}

## Postura por personaje: [cabeza, cuello, columna, brazos, rodillas, pies, pelvis] en grados (ver ProporcionChibi). Los clips de Meshy
## dejan a la elfa cabizbaja y con los hombros encogidos (se ve de lado); esto la yergue sin volver a renderizar.
## Se afina en vivo en PruebaTest2 con , . (cabeza; Shift: brazos) y U I (rodillas; Shift: pies) y Y O (pelvis); el valor bueno se apunta aquí.
const POSTURA_JB_CABEZA: float = -3.0      ## jugadora_base (ver su fila): grados de cabeza hacia atrás (negativo en este eje). Vale para TODOS los clips: más de −3 la hace mirar arriba al andar y al correr
## jugadora_base: grados que se estiran las rodillas. 25/10 (Pablo: «los pies están muy adelantados»): con 22 el tobillo quedaba 4 cm (de 1 de alto) por
## delante del de chibi_elf y la rodilla a 174–177° (la fuente, 164–168°): estirar la rodilla gira la espinilla y adelanta el pie. Medido con el pie ya alineado
## (ClipsFamilia.ALINEAR_REPOSO «Foot»): 0 → tobillo 4 cm por DETRÁS y rodilla 152–156°; 11 → tobillo +0,059/−0,012 y rodilla 163/167°, clavado sobre la fuente.
const POSTURA_JB_RODILLAS: float = 11.0
const POSTURA_JB_BRAZOS: float = 14.0      ## 12/11: grados que se abren los brazos (ver POSTURAS); con 14 cuelgan por fuera del costado de la túnica del loberno
const POSTURAS: Dictionary = {
	# Afinado por Pablo el 5/10 mirando de lado y de frente (la cabeza va en negativo: el eje X local del hueso
	# apunta al revés de lo que se supuso; en cuello y columna no).
	"chibi_elf": [-4.0, 8.0, 6.0, 24.0, 12.0, 0.0, -14.0],
	"chibi_elf_v2": [-4.0, 8.0, 6.0, 24.0, 12.0, 0.0, -14.0],
	# 24/10 (Pipeline, diario 255; Pablo: «aparece encorvada»): sus clips son los de chibi_elf, que en idle doblan la rodilla 27–31° y cabecean hacia
	# abajo (la elfa lo arreglaba con su fila de arriba). Medido con herramientas/prueba_rigging_postura.gd tras alinear piernas y brazos al reposo de la
	# fuente (ClipsFamilia.ALINEAR_REPOSO): rodillas 22 → idle 3–9° de flexión (antes 63–69°) (los pies bajan ~0,9 cm: ProporcionChibi no recoloca la cadera);
	# cabeza −3 (aquí también va en negativo) → la cabeza a +0,5…+7,4° (media +2,8°) en idle, en vez de +3,5…+10,4°; andando −6,6…−8,6° y corriendo −14…−16°
	# (la cabeza de su reposo ya va 10° más atrás que la de chibi_elf: por eso no se corrige más). La columna ya queda a ≤5° de la de chibi_elf: 0.
	# 12/11 (Pablo, con el atuendo del loberno: «separaría algo los brazos»): brazos 8° más abiertos en reposo, en todos los clips; la manga corta ya no se cose al brazo.
	"jugadora_base": [POSTURA_JB_CABEZA, 0.0, 0.0, POSTURA_JB_BRAZOS, POSTURA_JB_RODILLAS, 0.0, 0.0],
	# 3/12 (Pablo: «intégrala como la nueva jugadora base»): la jugadora de proporción intermedia lleva los mismos clips; solo las rodillas (los clips de la elfa
	# chibi las doblan en reposo), el valor probado en laboratorios/LabProporcionesRazas.tscn. Sin abrir los brazos: sus mangas no rozan el costado.
	"jugadora_intermedia": [0.0, 0.0, 0.0, 0.0, POSTURA_JB_RODILLAS, 0.0, 0.0],
}

## MANO RELAJADA (24/10, Pablo: «tampoco está bien la postura de las manos al andar»). jugadora_base tiene 66 huesos con dedos (Mixamo), pero sus clips vienen de
## chibi_elf (28 huesos, una sola pista de dedo), así que en TODOS los clips los dedos se quedan en el reposo de Mixamo: la mano abierta y plana con los dedos
## separados. Al cargar se cierra cada falange unos grados sobre su eje local +X (medido con cinemática directa: 40° sobre +X acercan la punta del índice al pulgar
## y a la muñeca; −X la alejan), girando el REPOSO del hueso, que es lo que un clip sin pista para ese hueso deja puesto. id -> [grados por falange de índice,
## corazón, anular y meñique (falanges 1–3), grados por falange del pulgar (2–3)]. El pulgar se cierra menos: si no, cruza la palma. Las puntas (4) no se tocan.
## 10/11 (Pablo, cruz de la Santa Compaña: «sí, ciérralos»): dos datos más, opcionales, para la mano DERECHA sola: [.., .., dedos derecha, pulgar derecha].
## El portador de la cruz la EMPUÑA con la derecha (el mango va delante de la palma, Equipo3D.CRUZ_APOYO) y lleva la izquierda suelta; con los
## dedos en el reposo de Mixamo quedaban estirados detrás del mango, como apoyando la mano en él. Grados medidos con herramientas/medidas_palma_pieza.gd.
const MANO_RELAJADA: Dictionary = {
	"jugadora_base": [22.0, 8.0],
	"jugadora_intermedia": [22.0, 8.0],      # 2/12: mismos dedos de Mixamo en reposo abierto
	# 11/11: con el mango afinado (radio 0,019) cada falange, de 0,017, gira lo que abarca de su contorno: 0,017 / 0,023 rad ≈ 40°.
	"santa_compana_cruz": [14.0, 6.0, 40.0, 18.0],
	# 1/12 (Pablo, goblin asesino nuevo: «¿puedes cerrar el puño? en ambas manos»): las dos manos empuñan una daga; puño cerrado sobre el mango.
	"goblin_asesino": [55.0, 30.0],
	# 15/12 (Pablo, revisión de animaciones, «lanzar» del chamán: «haz que quede con el puño cerrado»): la derecha empuña el bastón; la izquierda se queda como estaba.
	"goblin_chaman": [0.0, 0.0, 55.0, 30.0],
}
const DEDOS: PackedStringArray = ["Index", "Middle", "Ring", "Pinky"]
const EJE_CIERRE_DEDO: Vector3 = Vector3.RIGHT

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
## Sombra de contacto propia, por GLB: [ancho, largo en unidades del modelo, opacidad]. El loberno es alargado y sus calcetines oscuros necesitan asiento contra la hierba.
const SOMBRA_PROPIA: Dictionary = {"loberno_fraga": [2.1, 4.0, 0.55]}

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

# --- V5 «personajes juguete» (docs/PLAN_EOW_VISUAL.md): rim de color, silueta tras paredes y sombra de contacto ---
## Interruptores (static var para poder apagarlos desde una prueba o una captura «antes» sin tocar el código). Cada cosa se apaga sola.
static var rim_activo: bool = true                 ## el fresnel de color en el borde (MaterialPersonaje3D.rim)
static var silueta_activa: bool = true             ## la silueta a través de lo que tapa a la JUGADORA
static var silueta_enemigos: bool = false          ## lo mismo para los enemigos (apagado: con muchos goblins sería un enjambre de manchas)
static var sombra_contacto_activa: bool = true     ## la mancha suave bajo los pies (SombraContacto3D)
static var pbr_juguete_activo: bool = true         ## rugosidad media-alta en vez de 1,0 (sin ello no hay brillo de plástico)

## V5 punto 5: shader de juguete (rampa de 3 tonos + matcap, sin PBR) en lugar del StandardMaterial3D. false = lo de antes. Constantes en MaterialPersonaje3D
## (MATCAP_INTENSIDAD, PISO_SOMBRA, BRILLO_LUZ; el color de la sombra es el global `amb_sombra_pers` de Ambiente3D). Hay que fijarlo ANTES de cargar() el personaje.
static var material_juguete: bool = true
var _juguete: Array = []                           ## [material de control, ShaderMaterial, último estado copiado] por superficie opaca

const ROUGHNESS_JUGUETE: float = 0.72              ## media-alta: un brillo ancho y suave, no un espejo (metalness sigue en 0)
const RIM_POTENCIA: float = 7.0                    ## cuánto se pega el brillo a la arista (más = más fino). 21/10 (Pablo): con 1,8 / 1,1 rodeaba al personaje como un halo
const RIM_INTENSIDAD: float = 0.6               ## 22/10: con potencia 3,0 y 0,5 el rim cubría casi media superficie (en una pose inclinada, capa y gorro enteros) y velaba al personaje de pálido en zonas oscuras (fondo del cauce); con 7,0 solo la arista. Ver RIM_COBERTURA_MAX
static var rim_solo_jugadora: bool = true           ## 21/10 (Pablo): el rim solo en la jugadora; NPC y enemigos sin borde (el material sigue, a intensidad 0, por la silueta)
const RIM_UMBRAL_VISIBLE: float = 0.08          ## brillo añadido por el rim a partir del cual se nota sobre el color del personaje
const RIM_COBERTURA_MAX: float = 0.30           ## fracción máxima de la superficie (normales uniformes en el hemisferio visto) donde el rim supera ese umbral
const RIM_JUGADORA: Color = Color(1.0, 0.72, 0.42)   ## cálido: la elfa es lo que el ojo debe encontrar primero
const RIM_NPC: Color = Color(1.0, 0.86, 0.66)        ## cálido pálido, para que no compita con la jugadora
const RIM_ENEMIGO: Color = Color(0.55, 0.72, 1.0)    ## frío por defecto; Combate3D lo cambia al color de su debilidad (set_rol_visual)
const SILUETA_COLOR: Color = Color(0.72, 0.66, 0.92, 0.95)     ## 4/11: relleno plano de la jugadora tapada (lavanda apagada; antes ámbar translúcido 0,42)
const SILUETA_CLAROSCURO: float = 0.35
const CONTORNO_COLOR: Color = Color(0.17, 0.10, 0.30, 1.0)     ## ciruela oscuro: el dorado de los marcos (TemaInterfaz.BORDE_CALIDO) se perdía sobre el follaje amarillo-verdoso
const CONTORNO_PX: float = 3.5                            ## grosor del anillo en píxeles de pantalla
static var contorno_activo: bool = true               ## el anillo claro alrededor de la silueta (false = solo el relleno)
const SILUETA_SESGO_ALTURAS: float = 0.4           ## cuánto más cerca (en alturas del personaje) debe estar lo que lo tapa para dibujar la silueta
const SOMBRA_DIAMETRO_ALTURAS: float = 0.7         ## diámetro de la mancha en alturas del modelo
const SOMBRA_ALFA: float = 0.36
const IDS_JUGADORA: Array = ["woodland_wanderer", "chibi_elf", "chibi_test", "jugadora_base", "jugadora_intermedia"]   ## prefijos de id que son la jugadora (rol «jugadora»); jugadora_base (23/10) es la candidata a sustituirla
## Ropa por piezas (Ropa3D) que lleva puesta un personaje al cargarlo: id -> [ids de prenda de arte/modelos/ropa.json]. Sin entrada, el modelo va como viene.
## 12/11 (atuendos, `Atuendos`): se empieza con el atuendo de viaje verde (túnica, capa corta y capucha, recuperadas de git como `capa_verde` y `capucha_verde`);
## el uniforme de Monte Sumicio (`piernas`, `capa`, `capucha`; 11/11) y el atuendo del lobo se compran a la librera y se ponen desde el Vestuario del menú.
const ROPA_POR_DEFECTO: Dictionary = {
	"jugadora_base": ["tunica", "capa_verde", "capucha_verde"],
	"jugadora_intermedia": ["aventurera_int"],
}
## Ropa FIJA (3/12): prendas que el personaje lleva SIEMPRE debajo de todo y que no cuentan como ropa puesta: ni se quitan (`quitar_ropa`), ni salen en
## `ropa_puesta` (no se guardan en la partida ni las toca el Vestuario). La jugadora nueva es un cuerpo descalzo en ropa interior: su camisa, pantalón y botas.
const ROPA_FIJA: Dictionary = {
	"jugadora_intermedia": ["conjunto_int"],
}

var rol_visual: String = "npc"                     ## «jugadora» | «npc» | «enemigo»: decide el color del rim y si lleva silueta
var _rim_mat: ShaderMaterial = null
var _sil_mat: ShaderMaterial = null
var _con_mat: ShaderMaterial = null
var _sombra: MeshInstance3D = null
var _caja_vacia: bool = true
var _yaw: float = 0.0
var _chispas: Node3D = null      ## BoneAttachment3D con las partículas de la mano mientras se lanza
var _sk_ahora: Skeleton3D = null              ## caché de `hueso_ahora` (se pide cada fotograma)
var _huesos_ahora: Dictionary = {}            ## nombre pedido -> índice de hueso


func cargar(p_id: String) -> bool:
	id = p_id
	_atuendo_vigente = false
	var ruta: String = "res://arte/modelos/%s.glb" % glb_de(id)
	if not ResourceLoader.exists(ruta):
		push_warning("Pj3D: falta %s. Ejecuta poc_25d\\COPIAR_MODELOS.cmd y abre Godot para que lo importe." % ruta)
		return false
	var escena: PackedScene = load(ruta) as PackedScene
	if escena == null:
		push_warning("Pj3D: %s no se pudo cargar como escena." % ruta)
		return false
	_modelo = escena.instantiate() as Node3D
	add_child(_modelo)
	_apoyar_en_el_suelo(_modelo)
	_preparar_materiales(_modelo)
	set_brillo_ojos()
	_relajar_manos()     # antes de traducir los clips: ClipsFamilia lee el reposo de los dedos (no tienen pista) y así los deja en todos los clips

	var aps: Array[Node] = _modelo.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		_ap = _poner_clips_de_familia(glb_de(id))
		if _ap != null:
			aps.append(_ap)
	if not aps.is_empty():
		_ap = aps[0] as AnimationPlayer
		_poner_clips_extra(_ap)
		for nombre in _ap.get_animation_list():
			_ap.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		_preparar_empujado()
		_preparar_mano_quemada()
		_preparar_ataque_doble()
		_arbol = ArbolAnimPj.new()
		_arbol.name = "ArbolAnim"
		_ap.get_parent().add_child(_arbol)
		_arbol.montar(_ap, grafo, _buscar_clip("cast_conjuro_mantener") if id == "jugadora_intermedia" else "")

	_anular_raiz("roll")
	_colocar_nado()
	_acortar_paso()
	_calmar_cabeza()
	_aplicar_factor_zancada()
	_corregir_postura()
	if id == "jugadora_intermedia" and _ap != null:
		preload("res://jugador/correcciones_revision_jugadora.gd").aplicar(_ap, _esqueleto())
		_montar_golpe_grimorio()
		_reacciones_mid = ReaccionesMid.preparar(_ap, _esqueleto())
	if id == "goblin_warrior_chibi" and _ap != null:
		preload("res://jugador/correcciones_revision_goblin.gd").aplicar(_ap, _esqueleto())
	if _ap != null:
		preload("res://jugador/correcciones_revision_npc.gd").aplicar(id, _ap, _esqueleto())
	# Elemental de bosque: sus clips traen la cadera desplazada (attack se adelanta 0,3 y acaba 8 cm fuera de sitio; walk se
	# balancea ±0,33; hit_fire acaba 7 cm atrás). El Juego es quien lo mueve, así que se queda en su sitio: si no, al
	# cambiar de clip el modelo salta de golpe (los «tirones»).
	if id.begins_with("elemental"):
		for rol in ["attack", "walk", "hit"]:
			_anular_raiz(rol)
	for rol in (RAIZ_ANULADA.get(id, []) as Array):
		_anular_raiz(String(rol))
	_crear_proporcion()
	if id == "jugadora_intermedia":
		var sk_pelo := _esqueleto()
		var pelo := preload("res://jugador/pelo_suelto_3d.gd").new()
		pelo.name = "PeloSuelto"
		sk_pelo.add_child(pelo)
		pelo.preparar(sk_pelo, casteo_libro_activo)
	_equipo = Equipo3D.equipar(id, _modelo)
	_marcar_equipo()
	if CON_PUNO.has(id):
		_poner_punos()
	if id == "jugadora_base":
		_ajustar_resguardo(true)
	for prenda in (ROPA_FIJA.get(id, []) as Array):
		poner_ropa(String(prenda))
	vestir_por_defecto()
	_crear_sombra()
	set_rol_visual(_rol_por_defecto())
	set_modo_luz(modo_luz)
	jugar("idle")
	if validar_al_cargar and not _validados.has(id):
		_validados[id] = true
		var avisos: PackedStringArray = validar()
		for a in avisos:
			push_warning("Pj3D[%s]: %s" % [id, a])
	return true


## Modelos sin animaciones propias (elfo_base, de Tripo): se les monta un AnimationPlayer con los clips de su familia, traducidos a su esqueleto
## (ClipsFamilia, PLAN_RIGGING §3.6). Devuelve null si el GLB no tiene familia o no se pudo.
func _poner_clips_de_familia(glb_id: String) -> AnimationPlayer:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var clips: Dictionary = {}
	if glb_id == AnimacionesChaman.GLB:
		# Chamán goblin: los clips de Marimanta y del goblin guerrero traducidos a su esqueleto (ClipsFamilia) y los dos del ritual, generados por código.
		var sk_c: Skeleton3D = sks[0] as Skeleton3D
		clips = ClipsFamilia.clips_para(glb_id, _modelo, sk_c).duplicate()
		var propios: Dictionary = AnimacionesChaman.construir(sk_c, String(_modelo.get_path_to(sk_c)) + ":")
		for nombre in propios:
			clips[nombre] = propios[nombre]
		# 27/12/2026: los del chamán y el druida (algunos son capas sobre el Running / Walking ya traducidos).
		var otros: Dictionary = AnimacionesChamanDruida.construir(sk_c, String(_modelo.get_path_to(sk_c)) + ":", clips)
		for nombre in otros:
			clips[nombre] = otros[nombre]
	elif glb_id == AnimacionesGolem.GLB:
		# Gólem de piedra: todos sus clips (golpe con los dos puños incluido) se generan por código; no hay familia de la que traerlos.
		var sk_g: Skeleton3D = sks[0] as Skeleton3D
		clips = AnimacionesGolem.construir(sk_g, String(_modelo.get_path_to(sk_g)) + ":")
	else:
		# Dos variantes pueden compartir GLB y querer clips DISTINTOS (la Santa Compaña: el de la cruz anda como quien lleva una
		# lanza y el de la vela no), así que primero se mira si hay fuentes para el id del personaje y si no, para su modelo.
		var clave: String = id if ClipsFamilia.tiene_fuente(id) else glb_id
		if not ClipsFamilia.tiene_fuente(clave):
			return null
		clips = ClipsFamilia.clips_para(clave, _modelo, sks[0] as Skeleton3D)
	if clips.is_empty():
		push_warning("Pj3D[%s]: no se pudieron traer los clips de la familia" % id)
		return null
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	_modelo.add_child(ap)
	ap.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	for nombre in clips.keys():
		lib.add_animation(nombre, clips[nombre] as Animation)
	ap.add_animation_library("", lib)
	return ap


## Modelos que traen sus propios clips y reciben otros de más (la elfa jugadora: abrir_cofre, agacharse, ofrecer, saludo, empujar; ClipsFamilia.EXTRAS), traducidos a su esqueleto.
func _poner_clips_extra(ap: AnimationPlayer) -> void:
	if not ClipsFamilia.tiene_extras(glb_de(id)):
		return
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var clips: Dictionary = ClipsFamilia.extras_para(glb_de(id), _modelo, sks[0] as Skeleton3D, ap)
	var lib: AnimationLibrary = ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	for nombre in clips.keys():
		if not lib.has_animation(nombre):
			lib.add_animation(nombre, clips[nombre] as Animation)
	if (sks[0] as Skeleton3D).find_bone("honda_mano") >= 0:      # 28/12: los clips prestados no traen la honda del hondero y salía tiesa; se le hornea colgando
		preload("res://jugador/honda_colgante_3d.gd").colgar(ap, sks[0] as Skeleton3D)
		preload("res://jugador/piedras_hondero_3d.gd").poner(sks[0] as Skeleton3D)     # 28/12: las piedras del zurrón, la mano y la honda


## El segundo del clip del rol `nombre` (a velocidad 1) en que ocurre lo que el Juego sincroniza (INSTANTE_CLIP); 0 si el rol no tiene.
static func instante_clip_de(p_id: String, nombre: String) -> float:
	return float((INSTANTE_CLIP_MODELO.get(p_id, {}) as Dictionary).get(nombre, INSTANTE_CLIP.get(nombre, 0.0)))


static func instante_clip(nombre: String) -> float:
	return float(INSTANTE_CLIP.get(nombre, 0.0))


## Id del GLB que carga un personaje (el suyo, o el del que comparte modelo).
static func glb_de(p_id: String) -> String:
	return String(MODELO_DE.get(p_id, p_id))


## Pone la prenda `prenda_id` (arte/modelos/ropa.json, ver Ropa3D) sobre el cuerpo: sigue el esqueleto y por tanto todas las animaciones. true si quedó puesta.
## Solo para modelos con el esqueleto de jugadora_base (las prendas llevan sus nombres de hueso).
func poner_ropa(prenda_id: String) -> bool:
	if _modelo == null:
		return false
	# 3/12: cada prenda está encajada para UN cuerpo (ropa.json «cuerpo»; sin él, jugadora_base). La del otro cuerpo no se pone: saldría deformada o invisible.
	if (String(Ropa3D.datos_de(prenda_id).get("cuerpo", "jugadora_base")) == "jugadora_intermedia") != (glb_de(id) == "jugadora_intermedia"):
		return false
	var puesta := Ropa3D.poner(_modelo, prenda_id, _preparar_materiales) != null
	if puesta and prenda_id in ["aventurera_int", "teja_int", "loberno_int", "tunica_campana_int", "chaleco_rojo_int"]:
		_ajustar_resguardo(true)
	if puesta:
		_atuendo_vigente = false
		_actualizar_pelo_suelto()
	return puesta


## Pone la ropa de serie del personaje (ROPA_POR_DEFECTO). La usa `cargar` y, al leer una partida, quien se quede sin nada puesto (3/12: una partida guardada
## con la jugadora anterior trae prendas que el cuerpo nuevo no admite).
func vestir_por_defecto() -> void:
	for prenda in (ROPA_POR_DEFECTO.get(id, []) as Array):
		poner_ropa(String(prenda))


func quitar_ropa(prenda_id: String) -> void:
	if (ROPA_FIJA.get(id, []) as Array).has(prenda_id):
		return
	if _modelo != null:
		Ropa3D.quitar(_modelo, prenda_id)
		_atuendo_vigente = false
		if prenda_id in ["aventurera_int", "teja_int", "loberno_int", "tunica_campana_int", "chaleco_rojo_int"]:
			_ajustar_resguardo(false)
		_actualizar_pelo_suelto()


func _actualizar_pelo_suelto() -> void:
	if id != "jugadora_intermedia":
		return
	var sk := _esqueleto()
	var pelo := sk.get_node_or_null("PeloSuelto") if sk != null else null
	if pelo != null:
		var prendas := ropa_puesta()
		pelo.call("activar", prendas.has("aventurera_int") or prendas.has("teja_int") or prendas.has("loberno_int") or prendas.has("capa_roja_v2_int"))


# El imán se consulta por cada pieza de botín. Evitar recorrer el esqueleto por fotograma.
var _atuendo_vigente := false
var _atuendo_cache := ""

func atuendo_actual() -> String:
	if not _atuendo_vigente:
		_atuendo_cache = Atuendos.puesto(self)
		_atuendo_vigente = true
	return _atuendo_cache


## Ids de las prendas que lleva puestas.
func ropa_puesta() -> Array[String]:
	var res: Array[String] = []
	if _modelo != null:
		var fija: Array = ROPA_FIJA.get(id, [])
		for p in Ropa3D.puestas(_modelo):
			if not fija.has(p):
				res.append(p)
	return res


## F3: lo que dice la ropa puesta (su `efecto` en objetos.tsv, ver `Ropa3D.efecto_de`): ¿te hace inmune a `estado`? y ¿cuánta DEF suma?
func inmune_a(estado: String) -> bool:
	return Ropa3D.inmune_ids(ropa_puesta(), estado)


func defensa_ropa() -> int:
	return Ropa3D.defensa_ids(ropa_puesta())


## Chamán: el bastón (la pieza de Equipo3D con PiezaApoyada3D) agarrado a la mano (`true`, mientras dura trazar/clavar/lanzar) o plantado en el suelo (`false`, idle y andar). null si no lleva.
func agarrar_baston(si: bool, mezcla: float = 0.15) -> void:
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() != null:
			var ap: Node = p.get_parent().get_node_or_null("Apoyo")
			if ap is PiezaApoyada3D:
				(ap as PiezaApoyada3D).agarrar(si, mezcla)


## El bastón del chamán (BastonChaman3D) o null.
func baston() -> BastonChaman3D:
	for p in _equipo:
		if is_instance_valid(p) and p is BastonChaman3D:
			return p as BastonChaman3D
	return null


## Tiñe el orbe del bastón (ver BastonChaman3D.teñir); no hace nada si no lleva.
func teñir_baston(color: Color, energia: float = 0.0) -> void:
	var b: BastonChaman3D = baston()
	if b != null:
		b.teñir(color, energia)


## Quita y vuelve a poner el equipo (p. ej. tras cambiar Equipo3D.nivel_grimorio).
func reequipar() -> void:
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() is BoneAttachment3D:
			var anclaje := p.get_parent()
			if id in SUMICIOS:
				# Conservar los materiales hasta que el renderizador termine el fotograma.
				anclaje.hide()
				anclaje.queue_free()
			else:
				anclaje.free()
	_equipo = Equipo3D.equipar(id, _modelo)
	_marcar_equipo()
	if id in ["jugadora_intermedia","jugadora_base"]:
		_ajustar_resguardo(true)


## En la manga corta se ve el tubo entero. Sus aros en el GLB están inclinados respecto de Y.
## Alinear su eje y el frente de la piedra con el antebrazo sin cambiar la pose de guardia.
func _ajustar_resguardo(vestida: bool) -> void:
	var br := pieza_equipo(Equipo3D.BRAZAL_ID)
	if br == null:
		return
	if not br.has_meta("encaje_original"):
		br.set_meta("encaje_original", br.transform)
	var original: Transform3D = br.get_meta("encaje_original")
	if not vestida:
		br.transform = original
		_ceñir_manga(Transform3D.IDENTITY,false)
		return
	var tubo := Equipo3D.Engarces.tubo()
	var brazo := Vector3(-0.10, 1.0, 0.0).normalized()
	var costado := brazo.cross(Vector3(-1, 0, 0.42)).normalized()
	var destino := Basis(brazo, deg_to_rad(55.0)) * Basis(costado, brazo, costado.cross(brazo))
	var escala := original.basis.get_scale().y
	# El cuero abraza la manga sin alargar la pieza ni desplazar los engarces.
	var prendas := ropa_puesta()
	# Holgura para el antebrazo descubierto al flexionar el codo.
	var radio := 1.34 if prendas.has("aventurera_int") else 1.19
	if prendas.has("tunica_campana_int"):
		radio = 1.86
	elif prendas.has("chaleco_rojo_int"):
		radio = 1.48
	var forma := Basis.from_scale(Vector3(radio,1.19,radio)*escala)
	br.transform = Transform3D(destino * forma * tubo.transposed(), Vector3(-0.014, 0.091, 0.0) * escala)
	if prendas.has("aventurera_int"):
		br.position += destino * forma * Vector3(-0.003, 0.0, 0.004)
	if id == "jugadora_intermedia":
		_ceñir_manga(br.transform*Transform3D(tubo,Vector3.ZERO),prendas.has("tunica_campana_int") or prendas.has("chaleco_rojo_int"))


# La muñeca de la partida y la del inventario parten del mismo patrón sin deformar.
func _ceñir_manga(tubo: Transform3D, ajustar: bool) -> void:
	for nodo in _modelo.find_children("*","MeshInstance3D",true,false):
		var mi := nodo as MeshInstance3D
		var prenda := String(mi.get_meta("ropa_id",""))
		if prenda not in ["tunica_campana_int","conjunto_int"] or mi.skin == null:
			continue
		if not mi.has_meta("patron_manga"):
			mi.set_meta("patron_manga",mi.mesh)
		var original := mi.get_meta("patron_manga") as ArrayMesh
		if not ajustar:
			mi.mesh = original
			continue
		var enlace := -1
		for i in mi.skin.get_bind_count():
			if String(mi.skin.get_bind_name(i)).ends_with("LeftForeArm"):
				enlace = i
				break
		if enlace<0:
			continue
		var a_local := tubo.affine_inverse()*mi.skin.get_bind_pose(enlace)
		var a_modelo := a_local.affine_inverse()
		var nueva := ArrayMesh.new()
		for s in original.get_surface_count():
			var a := original.surface_get_arrays(s)
			var zona := original.surface_get_name(s)
			var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var paso := int(pesos.size()/vertices.size())
			if prenda=="tunica_campana_int" or zona in ["camisa_brazo","Conjunto2"]:
				for j in vertices.size():
					var p := a_local*vertices[j]
					var radio := Vector2(p.x,p.z).length()
					if absf(p.y)>0.084 or radio>0.10 or vertices[j].x<0.15:
						continue
					var k := 1.0-smoothstep(0.046,0.084,absf(p.y))
					var factor := lerpf(1.0,minf(1.0,(0.021 if prenda=="conjunto_int" else 0.024)/maxf(radio,0.0001)),k)
					vertices[j] = a_modelo*Vector3(p.x*factor,p.y,p.z*factor)
					# El puño ceñido acompaña el giro del antebrazo.
					var menor := j*paso
					for b in range(menor,menor+paso):
						if indices[b]==enlace:
							menor = b
							break
						if pesos[b]<pesos[menor]:
							menor = b
					var suma := 1.0-pesos[menor] if indices[menor]!=enlace else 1.0
					if indices[menor]!=enlace:
						pesos[menor] = 0.0
						indices[menor] = enlace
					for b in range(j*paso,(j+1)*paso):
						pesos[b] *= (1.0-k)/maxf(0.001,suma)
					pesos[menor] += k
				a[Mesh.ARRAY_VERTEX] = vertices
				a[Mesh.ARRAY_BONES] = indices
				a[Mesh.ARRAY_WEIGHTS] = pesos
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if paso==8 else 0)
			nueva.surface_set_name(s,zona)
			nueva.surface_set_material(s,original.surface_get_material(s))
		mi.mesh = nueva



## Cambia el grimorio de la elfa (1 botánico, 2 rúnico, 3 legendario) y la vuelve a equipar.
func set_nivel_grimorio(n: int) -> void:
	Equipo3D.nivel_grimorio = clampi(n, 1, 3)
	reequipar()


## Si el personaje tiene proporciones propias, cuelga del esqueleto un ProporcionChibi.
func _crear_proporcion() -> void:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	proporcion = ProporcionChibi.new()
	proporcion.name = "ProporcionChibi"
	sk.add_child(proporcion)
	proporcion.preparar()
	var p: Array = PROPORCIONES.get(id, [1.0, 1.0, 1.0])
	set_proporcion(float(p[0]), float(p[1]), float(p[2]), float(p[3]) if p.size() > 3 else 1.0, float(p[4]) if p.size() > 4 else 1.0, float(p[5]) if p.size() > 5 else 1.0)
	var q: Array = POSTURAS.get(id, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	set_postura(float(q[0]), float(q[1]), float(q[2]), float(q[3]), float(q[4]), float(q[5]), float(q[6]))


## Las manos que se cierran sobre lo que llevan (CON_PUNO). Va detrás de ProporcionChibi y antes del agarre del escudo, que le dice cuándo cerrar la izquierda.
func _poner_punos() -> void:
	var sk: Skeleton3D = _esqueleto()
	if sk == null:
		return
	var m: SkeletonModifier3D = PunoGoblin.new()
	m.name = "PunoGoblin"
	sk.add_child(m)
	m.preparar(sk, Equipo3D.espada_de(self))


## Cierra los dedos del reposo según MANO_RELAJADA (ver ahí). Devuelve cuántas falanges ha girado (0 si el personaje no está en la tabla o no tiene dedos).
func _relajar_manos() -> int:
	if not MANO_RELAJADA.has(id) or _modelo == null:
		return 0
	var grados: Array = MANO_RELAJADA[id]
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return 0
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var n: int = 0
	for lado in ["Left", "Right"]:
		# la derecha puede llevar su propio cierre (empuñar algo): ver MANO_RELAJADA
		var propia: bool = lado == "Right" and grados.size() >= 4
		var g_dedo: float = float(grados[2 if propia else 0])
		var g_pulgar: float = float(grados[3 if propia else 1])
		for dedo in DEDOS:
			for f in [1, 2, 3]:
				n += _cerrar_falange(sk, "mixamorig_%sHand%s%d" % [lado, dedo, f], g_dedo)
		for f in [2, 3]:
			n += _cerrar_falange(sk, "mixamorig_%sHandThumb%d" % [lado, f], g_pulgar)
	return n


static func _cerrar_falange(sk: Skeleton3D, nombre: String, grados: float) -> int:
	var i: int = sk.find_bone(nombre)
	if i < 0 or absf(grados) < 0.01:
		return 0
	var t: Transform3D = sk.get_bone_rest(i)
	t.basis = t.basis * Basis(Quaternion(EJE_CIERRE_DEDO, deg_to_rad(grados)))
	sk.set_bone_rest(i, t)
	sk.reset_bone_pose(i)
	return 1


## Cambia las proporciones en vivo; la altura (set_alto) se recalcula con ellas.
## `hombros` y `pecho` < 0 dejan el valor que ya tenía (los llamadores antiguos no lo pasan).
func set_proporcion(cabeza: float, piernas: float, torso: float, hombros: float = -1.0, pecho: float = -1.0, cadera: float = -1.0) -> void:
	if proporcion == null:
		return
	var alto_antes: float = alto_modelo() * scale.y
	proporcion.cabeza = cabeza
	proporcion.piernas = piernas
	proporcion.torso = torso
	if hombros >= 0.0:
		proporcion.hombros = hombros
	if pecho >= 0.0:
		proporcion.pecho = pecho
	if cadera >= 0.0:
		proporcion.cadera = cadera
	if alto_antes > 0.0:
		set_alto(alto_antes)


## Cambia la postura en vivo (grados; ver ProporcionChibi). No afecta a la altura medida.
func set_postura(cabeza: float, cuello: float, columna: float, brazos: float, rodillas: float = 0.0, pies: float = 0.0, pelvis: float = 0.0) -> void:
	if proporcion == null:
		return
	proporcion.cabeza_atras = cabeza
	proporcion.cuello_atras = cuello
	proporcion.columna_atras = columna
	proporcion.brazos_abrir = brazos
	proporcion.rodillas_estirar = rodillas
	proporcion.pies_abrir = pies
	proporcion.pelvis_atras = pelvis


func postura() -> Array:
	if proporcion == null:
		return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	return [proporcion.cabeza_atras, proporcion.cuello_atras, proporcion.columna_atras, proporcion.brazos_abrir,
		proporcion.rodillas_estirar, proporcion.pies_abrir, proporcion.pelvis_atras]


## Sombra de contacto bajo los pies (V5): la misma mancha suave que el decorado (SombraContacto3D) en vez del disco duro de antes, para que el
## personaje y las piezas se vean igual de asentados. Va en unidades del modelo (el `scale` del Pj3D la agranda con él). Se apaga con
## `apagar_sombra()` al morir/hundirse: si no, una mancha se quedaría en el suelo bajo un cuerpo que se hunde en el agua.
func _crear_sombra() -> void:
	if _sombra != null and is_instance_valid(_sombra):
		_sombra.queue_free()
		_sombra = null
	if not sombra_contacto_activa:
		return
	var d: float = alto_modelo() * SOMBRA_DIAMETRO_ALTURAS
	var propia: Array = SOMBRA_PROPIA.get(glb_de(id), [d, d, SOMBRA_ALFA])
	_sombra = SombraContacto3D.poner(self, float(propia[0]), float(propia[1]), 0.02, float(propia[2]))


## Quita la sombra de contacto (el personaje muere, se hunde o desaparece).
func apagar_sombra() -> void:
	if _sombra != null and is_instance_valid(_sombra):
		_sombra.visible = false


## ¿Cuál es el rol visual de este id? La jugadora por prefijo de id; el resto, NPC (Combate3D lo pasa a «enemigo» al equiparse).
func _rol_por_defecto() -> String:
	for p in IDS_JUGADORA:
		if id.begins_with(String(p)):
			return "jugadora"
	return "npc"


## Fija el rol visual: el color del rim (`color_rim` alfa 0 = el de serie del rol) y si lleva silueta a través de paredes.
func set_rol_visual(rol: String, color_rim: Color = Color(0, 0, 0, 0)) -> void:
	var cambio := rol_visual != rol
	rol_visual = rol
	if cambio and id in SUMICIOS:
		for par in _juguete:
			par[1].set_shader_parameter("sumicio", SUMICIOS[id] if rol == "enemigo" else 0)
		_pintar_equipo_sumicio()
	if _rim_mat == null:
		return
	var c: Color = color_rim
	if c.a <= 0.0:
		c = RIM_JUGADORA if rol == "jugadora" else (RIM_ENEMIGO if rol == "enemigo" else RIM_NPC)
	_rim_mat.set_shader_parameter("color", Vector3(c.r, c.g, c.b))
	_rim_mat.set_shader_parameter("intensidad", _intensidad_rim())
	var con_silueta: bool = silueta_activa and (rol == "jugadora" or (silueta_enemigos and rol == "enemigo"))
	_rim_mat.next_pass = (_con_mat if contorno_activo else _sil_mat) if con_silueta else null
	_actualizar_silueta()


## El sesgo de la silueta va en unidades de mundo: depende de lo alto que mide el personaje YA escalado.
func _actualizar_silueta() -> void:
	if _sil_mat != null:
		_sil_mat.set_shader_parameter("sesgo", alto_modelo() * scale.y * SILUETA_SESGO_ALTURAS)
	if _con_mat != null:
		_con_mat.set_shader_parameter("sesgo", alto_modelo() * scale.y * SILUETA_SESGO_ALTURAS)


## Pies en el origen y el centro del modelo sobre la vertical.
func _apoyar_en_el_suelo(modelo: Node3D) -> void:
	_caja_vacia = true
	_acumular_caja(modelo, Transform3D.IDENTITY)
	if _caja_vacia:
		return
	var cx: float = _caja.position.x + _caja.size.x * 0.5
	var cz: float = float(CENTRO_Z.get(glb_de(id), _caja.position.z + _caja.size.z * 0.5))
	modelo.position -= Vector3(cx, _caja.position.y, cz)


func _acumular_caja(n: Node, acum: Transform3D) -> void:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh != null:
			var caja_mi: AABB = t * mi.mesh.get_aabb()
			if _caja_vacia:
				_caja = caja_mi
				_caja_vacia = false
			else:
				_caja = _caja.merge(caja_mi)
	for h in n.get_children():
		_acumular_caja(h, t)


## Copia los materiales (sin metal: sin reflejos se ve negro) para poder alternar luz plana y suave.
func _preparar_materiales(modelo: Node3D) -> void:
	var pintada := glb_de(id) == "jugadora_intermedia"
	var mallas: Array[Node] = modelo.find_children("*", "MeshInstance3D", true, false)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is StandardMaterial3D:
				var copia: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				# 20/11: el shader de juguete no sabe aplicar una textura de emisión (solo el color plano `emission`): el mapa emisivo de Meshy (ojos que brillan)
				# pintaría todo el cuerpo de blanco. El brillo de los ojos ya va en el albedo, así que se apaga la emisión.
				if copia.emission_enabled and copia.emission_texture != null:
					copia.emission_enabled = false
				copia.metallic = 0.0
				copia.roughness = ROUGHNESS_JUGUETE if pbr_juguete_activo else 1.0
				# Rim (+ silueta encadenada): solo en superficies opacas. Un material con alfa (pelo, hojas) pintaría el rim sobre el recorte.
				if rim_activo and copia.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if _rim_mat == null:
						_rim_mat = MaterialPersonaje3D.rim(RIM_NPC, RIM_POTENCIA, RIM_INTENSIDAD)
						_sil_mat = MaterialPersonaje3D.silueta(SILUETA_COLOR, 0.4)
					_sil_mat.set_shader_parameter("claroscuro", SILUETA_CLAROSCURO)
					_con_mat = MaterialPersonaje3D.contorno(CONTORNO_COLOR, 0.4, CONTORNO_PX)
					_con_mat.next_pass = _sil_mat
					copia.next_pass = _rim_mat
				# Juguete (V5 punto 5): las superficies opacas se pintan con el shader de rampa + matcap; `copia` queda como material de control
				# (Combate3D le escribe el tinte; sincronizar_juguete() lo pasa al shader). Las de alfa (pelo, hojas) conservan su StandardMaterial3D.
				if material_juguete and copia.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and copia.cull_mode != BaseMaterial3D.CULL_FRONT:
					var sm: ShaderMaterial = MaterialPersonaje3D.juguete(copia)
					# Las zonas de recorte de capuchas incluyen triángulos del cuello y las orejas.
					var zona: String = mi.mesh.surface_get_name(s)
					var cabeza: bool = zona == "piel" or zona.begins_with("pelo_fuera_")
					sm.set_shader_parameter("jugadora_pintada", pintada)
					if pintada and (cabeza or zona in ["piel_cuerpo", "brazo_resguardo"]):
						sm.set_shader_parameter("piel_suave", true)
						sm.set_shader_parameter("rostro_elfa", cabeza)
						sm.set_shader_parameter("brillo_luz", 0.66)
					elif mi.mesh.surface_get_name(s) in ["oliva_canesu", "cuello_lino", "broche_jade", "vivo_oro", "teja_cruzada", "panuelo", "lino_marfil", "bandolera"]:
						sm.set_shader_parameter("tela_canesu", true)
						sm.set_shader_parameter("matcap_intensidad", 0.10)
					sm.next_pass = copia.next_pass
					_juguete.append([copia, sm, [copia.albedo_color, copia.emission_enabled, copia.emission, copia.emission_energy_multiplier, copia.shading_mode]])
					mi.set_surface_override_material(s, sm)
				else:
					MaterialPersonaje3D.marcar_plantilla(copia)      # el pelo también marca dónde se ve el personaje
					mi.set_surface_override_material(s, copia)
				_materiales.append(copia)


## Las piezas de equipo (el grimorio, un bastón) marcan la plantilla como el cuerpo: son parte de lo que «se ve» del personaje, y la silueta
## de «tapada» no debe pintarse encima de ellas (ver MaterialPersonaje3D, PLANTILLA). Sus materiales son del GLB de la pieza, compartidos:
## se duplican antes de tocarlos.
func _marcar_equipo() -> void:
	for pieza in _equipo:
		_marcar_pieza(pieza)
	if rol_visual == "enemigo" and id in SUMICIOS:
		_pintar_equipo_sumicio()


## Índices del shader de MaterialPersonaje3D. El mismo modelo puede aparecer como NPC. 0 = sin repintar: el asesino (26/12) ya trae los colores de su lámina.
const SUMICIOS := {"goblin_warrior_chibi": 1, "goblin_espadachin": 2, "goblin_tapadero": 0, "goblin_hondero": 0, "goblin_archer_chibi": 3, "goblin_asesino": 0, "goblin_chaman": 5}

func _pintar_equipo_sumicio() -> void:
	var enemigo := rol_visual == "enemigo"
	for pieza in _equipo:
		var tipo := str(pieza.get_meta("equipo_id", ""))
		if tipo.begins_with("daga_asesino") or tipo == "espada_mellada":
			continue                    # 26/12: traen su propio atlas y el verde del veneno; el tinte de Sumicio los apagaba. 28/12: la mellada, igual
		if tipo == "espada_goblin":
			pieza.rotation_degrees = Equipo3D.GARROTE_GIRO_GUERRERO_REVISION if enemigo else Equipo3D.GARROTE_GIRO
		var mallas := pieza.find_children("*", "MeshInstance3D", true, false)
		if pieza is MeshInstance3D:
			mallas.append(pieza)
		for nodo in mallas:
			var mi := nodo as MeshInstance3D
			if mi.mesh == null or "orbe" in str(mi.name).to_lower():
				continue
			for i in mi.mesh.get_surface_count():
				var base := mi.get_active_material(i) as StandardMaterial3D
				if base == null or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					continue
				if not enemigo:
					if base.has_meta("original_sumicio"):
						mi.set_surface_override_material(i, base.get_meta("original_sumicio"))
					continue
				var mat := base.duplicate() as StandardMaterial3D
				mat.set_meta("original_sumicio", base)
				var metal := tipo in ["espada_goblin", "flecha"]
				mat.albedo_color = Color("b8e3ff") if metal else Color("ffc98b")
				mat.emission_enabled = true
				mat.emission = Color(0.14, 0.28, 0.43) if metal else Color(0.155, 0.066, 0.029)
				if id == "goblin_archer_chibi":
					mat.albedo_color = Color("ffe0a6")
					mat.emission = Color(0.42, 0.21, 0.062)
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = 0.53 if mat.albedo_texture != null else 0.12
				mi.set_surface_override_material(i, mat)


## Lo mismo para una pieza suelta: las del equipo fijo y las que se cogen con la mano (`equipar`: el libro abierto al conjurar, una poción).
func _marcar_pieza(pieza: Node) -> void:
	if pieza == null or not is_instance_valid(pieza):
		return
	var mallas: Array[Node] = pieza.find_children("*", "MeshInstance3D", true, false)
	if pieza is MeshInstance3D:
		mallas.append(pieza)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is BaseMaterial3D and not mat.has_meta("plantilla"):
				var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
				MaterialPersonaje3D.marcar_plantilla(copia)
				copia.set_meta("plantilla", true)
				mi.set_surface_override_material(s, copia)


## Copia a los shaders de juguete lo que Combate3D (o set_modo_luz) escribió en los materiales de control. Solo toca los uniforms si algo cambió.
func sincronizar_juguete() -> void:
	for e in _juguete:
		var base: StandardMaterial3D = e[0]
		var estado: Array = e[2]
		if base.albedo_color != estado[0] or base.emission_enabled != estado[1] or base.emission != estado[2] \
				or base.emission_energy_multiplier != estado[3] or base.shading_mode != estado[4]:
			MaterialPersonaje3D.copiar_estado(base, e[1])
			e[2] = [base.albedo_color, base.emission_enabled, base.emission, base.emission_energy_multiplier, base.shading_mode]


## Color de la sombra suave de los personajes de juguete (frío o cálido según la zona). Desde el bloque de ambiente es un global
## (`amb_sombra_pers`): cambia para TODOS los personajes y criaturas a la vez, no por material. Nadie lo llama en el juego, solo la prueba.
func set_sombra_juguete(c: Color) -> void:
	Ambiente3D.poner_sombra_pers(c, Ambiente3D.sombra_pers().w)


func set_modo_luz(m: int) -> void:
	modo_luz = m
	for mat in _materiales:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if m == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sincronizar_juguete()
	# La luz plana es el modo «sin sombreado» del laboratorio: sin rim (un borde que brilla en un muñeco plano lo estropea). La silueta sigue.
	if _rim_mat != null:
		_rim_mat.set_shader_parameter("intensidad", _intensidad_rim())


## Intensidad del rim según el modo de luz y el rol (con `rim_solo_jugadora`, solo la jugadora brilla en el borde).
func _intensidad_rim() -> float:
	if modo_luz == 0 or (rim_solo_jugadora and rol_visual != "jugadora"):
		return 0.0
	return RIM_INTENSIDAD


## Alto del modelo tal como viene (antes de escalar), medido por su caja. 1,7 si no se pudo medir.
func alto_modelo() -> float:
	if _caja_vacia or _caja.size.y <= 0.0001:
		return 1.7
	return float(ALTO_CUERPO.get(glb_de(id), _caja.size.y)) + _cambio_por_proporcion()


## El material «Ojos» del modelo (el loberno nuevo lo trae en superficie aparte), o null. Es el material de control: para cambiar su brillo,
## `set_brillo_ojos()`.
func material_ojos() -> StandardMaterial3D:
	for m in _materiales:
		if m is StandardMaterial3D and (m as StandardMaterial3D).resource_name == "Ojos":
			return m
	return null


## Enciende los ojos (ver BRILLO_OJOS, que documenta cómo subirlo). Sin argumentos, el brillo de serie del modelo; sin entrada en la tabla no hace nada.
func set_brillo_ojos(energia: float = -1.0, color: Color = Color(0, 0, 0, 0)) -> void:
	var serie: Array = BRILLO_OJOS.get(glb_de(id), [])
	var m: StandardMaterial3D = material_ojos()
	if serie.is_empty() or m == null:
		return
	m.emission_enabled = true
	m.emission_texture = null
	m.emission = color if color.a > 0.0 else (serie[0] as Color)
	m.emission_energy_multiplier = energia if energia >= 0.0 else float(serie[1])
	sincronizar_juguete()


## Lo que crece o encoge el modelo por sus proporciones, en unidades del modelo.
func _cambio_por_proporcion() -> float:
	if proporcion == null:
		return 0.0
	var sk: Skeleton3D = proporcion.get_skeleton()
	if sk == null:
		return 0.0
	# Transformación del esqueleto respecto a la raíz del modelo.
	var t := Transform3D.IDENTITY
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	var escala: float = t.basis.get_scale().y
	var cabeza_y: float = 0.0
	var hc: int = proporcion._cabeza
	if hc >= 0:
		cabeza_y = (t * sk.get_bone_global_rest(hc).origin).y
	var alto_cabeza: float = maxf(0.0, (_caja.position.y + _caja.size.y) - cabeza_y) / maxf(escala, 0.0001)
	return proporcion.cambio_de_altura(alto_cabeza) * escala


## Escala el personaje para que mida `alto` unidades.
func set_alto(alto: float) -> void:
	set_escala(alto / alto_modelo())


func set_escala(s: float) -> void:
	scale = Vector3.ONE * s
	_actualizar_silueta()


## Gira suavemente hacia `d` (vector en el plano del suelo).
func mirar(d: Vector3, delta: float) -> void:
	if d.length() < 0.001:
		return
	var objetivo: float = atan2(d.x, d.z)
	_yaw = lerp_angle(_yaw, objetivo, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = _yaw


## 4/11 (Pablo, Bosque 02): GIRO DEL CUERPO CON LA CABEZA POR DELANTE. `mirar` (arriba) sigue siendo el giro exponencial de siempre, que usan enemigos, NPC y capturas (con delta ≥ 0,08 es un
## giro de golpe). Esto es solo para la jugadora andando (`Jugador3D._process`): el cuerpo gira hacia `d` a `GIRO_SUAVIZADO` · (lo que falta) pero nunca a más de `vel_max` °/s (un giro de 180°
## se ve como un giro, no como un salto; uno de 45° se nota), y la cabeza se adelanta: apunta a la dirección nueva (lo que le falta por girar al cuerpo, con tope ±CABEZA_MAX) antes que el cuerpo y
## vuelve al centro al llegar. A ~180° no cambia de sentido de repente: sigue por el lado por el que ya giraba (pulsar W-S-W deprisa no hace bailar al personaje de izquierda a derecha).
const GIRO_SUAVIZADO: float = 14.0         ## 1/s: la parte del ángulo que falta que se gira por segundo (con 12 era el de siempre)
const GIRO_MANTENER_LADO: float = 150.0    ## ° a partir de los cuales (casi de espaldas) se mantiene el sentido del giro que ya llevaba
const CABEZA_MAX: float = 60.0             ## ° máximos que la cabeza se separa del cuerpo
const CABEZA_SIGUE: float = 26.0           ## 1/s: lo deprisa que la cabeza va a su objetivo (se adelanta al cuerpo, que va a GIRO_SUAVIZADO)
const CABEZA_VUELVE: float = 9.0           ## 1/s: lo deprisa que vuelve al centro cuando el cuerpo ya ha llegado
const CABEZA_PAUSA: float = 0.08           ## s sin girar tras los que la cabeza vuelve al centro
var _cabeza_giro: float = 0.0              ## ° actuales de la cabeza respecto al cuerpo (+ = hacia +X con la cara en +Z)
var _cabeza_obj: float = 0.0
var _t_sin_girar: float = 99.0
var _lado_giro: float = 0.0                ## signo del último giro largo (para no cambiar de lado a 180°)


func girar_hacia(d: Vector3, delta: float, vel_max: float) -> void:
	if d.length() < 0.001 or delta <= 0.0:
		return
	var objetivo: float = atan2(d.x, d.z)
	var dif: float = angle_difference(_yaw, objetivo)
	if absf(dif) > deg_to_rad(GIRO_MANTENER_LADO) and _lado_giro != 0.0 and signf(dif) != _lado_giro and _t_sin_girar < 0.5:
		dif -= TAU * signf(dif)                        # el otro lado de la vuelta: el mismo en que ya giraba
	var tasa: float = minf(absf(dif) * GIRO_SUAVIZADO, deg_to_rad(vel_max))
	var paso: float = minf(tasa * delta, absf(dif)) * signf(dif)
	_yaw = wrapf(_yaw + paso, -PI, PI)
	rotation.y = _yaw
	var falta: float = dif - paso
	if absf(falta) > deg_to_rad(8.0):
		_lado_giro = signf(falta)
	_cabeza_obj = clampf(rad_to_deg(falta), -CABEZA_MAX, CABEZA_MAX)
	_t_sin_girar = 0.0


## Mueve la cabeza hacia su objetivo (o al centro si hace rato que no se gira) y se lo pasa a ProporcionChibi.
func _actualizar_cabeza(delta: float) -> void:
	_t_sin_girar += delta
	if _t_sin_girar > CABEZA_PAUSA:
		_cabeza_obj = 0.0
		if _t_sin_girar > 0.5:
			_lado_giro = 0.0
	if proporcion == null:
		return
	var v: float = CABEZA_SIGUE if absf(_cabeza_obj) > absf(_cabeza_giro) else CABEZA_VUELVE
	_cabeza_giro = lerpf(_cabeza_giro, _cabeza_obj, 1.0 - exp(-delta * v))
	if absf(_cabeza_giro) < 0.05 and _cabeza_obj == 0.0:
		_cabeza_giro = 0.0
	proporcion.cabeza_giro = _cabeza_giro


func cabeza_giro_actual() -> float:
	return _cabeza_giro


## Velocidad del clip de lanzar (1 = original). Se acelera el clip ENTERO (mismos fotogramas, en menos tiempo), no se recortan fotogramas.
## Va como velocidad propia de la reproducción (play(..., custom_speed)), así que no choca con set_velocidad_animacion.
const VEL_CAST: float = 1.6


## Empieza a lanzar un hechizo de `forma` y `elemento` (el "modo lanzar" de DISENO_FUTURO §0b): el clip de ANIM_CAST (o readandwrite) en bucle y
## partículas sutiles del elemento en la mano que lanza. Devuelve lo que dura el clip. Se termina con soltar_lanzar(). Solo el nombre del elemento:
## cómo se ve lo decide Vfx3D.
## T-CP1 (18/10): con `punto` (id de una variación de CastPoints) se usa el CAST POINT: el clip recortado, a su velocidad, con el libro en la mano que dice
## la variación y el brazo del libro quieto; `fraccion_clip()` dice por dónde va. Si el id no existe o su clip no está en el GLB, se lanza como siempre.
## El libro YA NO vuelve al cinto aquí (lo contrario de lo que pide el diseño): se queda en la mano mientras dura el lanzamiento y lo devuelve
## `soltar_lanzar()` al acabar.
func lanzar(forma: String, elemento: String, punto: String = "", sostener: float = -1.0) -> float:
	if _ap == null:
		return 0.0
	_quitar_chispas()
	if punto != "" and CastPoints.existe(punto) and casteo_libro() != null:
		return _lanzar_libro(punto, elemento, sostener)          # 9/12: la jugadora lanza con el libro (CasteoLibro3D)
	if punto != "" and CastPoints.existe(punto):
		var d: float = _lanzar_punto(punto, elemento, sostener)
		if d > 0.0:
			return d
	_cp = {}
	_brazo_libro_peso(0.0)
	var rol: String = String(ANIM_CAST.get(forma, "leer"))
	var clip: String = _buscar_clip(rol)
	if clip == "":
		rol = "leer"
		clip = _buscar_clip(rol)
	animacion_actual = ""
	jugar(rol, false, VEL_CAST)
	if animacion_actual != rol:
		return 0.0                                  # el árbol lo prohíbe (p. ej. nadando): no se lanza
	_poner_chispas(elemento)
	# Dura menos por ir más rápido: el Juego espera este tiempo para llamar a soltar_lanzar().
	return _ap.get_animation(clip).length / VEL_CAST if clip != "" else 0.0


## Para las partículas de la mano y vuelve a idle. `devolver_libro` false = el libro se queda en la mano (Jugador3D.terminar_apuntar lo usa al SOLTAR
## para lanzar: el libro tiene que seguir en la mano durante el lanzamiento); true = lo guarda en el cinto (el final de siempre).
func soltar_lanzar(devolver_libro: bool = true) -> void:
	if _arbol != null:
		_arbol.poner_mascara_libro(0)
	_quitar_chispas()
	if _casteo != null and is_instance_valid(_casteo) and _casteo.activo():
		if devolver_libro:
			_casteo.volver()                                  # 9/12: el libro se cierra y vuelve al cinto desde donde esté
		else:
			_casteo_sin_lanzar.call_deferred()                # se sale de apuntar para lanzar: si al final no se lanza, que no se quede apuntando
	_cp = {}
	_brazo_libro_peso(0.0)
	if _arbol != null:
		_arbol.vel_global = 1.0
		_arbol.retenido = false
	if devolver_libro:
		libro_en_manos(false, 0.15)
	animacion_actual = ""
	jugar("idle")


# --- T-CP1: cast points ---

## El lanzamiento por cast point en curso ({} = ninguno): id, clip, len (s del clip entero), a / b (s del recorte), t_inst (s del instante), vel,
## sostener (s que se congela tras el instante), hold (s que le quedan de congelado), paso (true cuando ya pasó el instante), fin (true al llegar a `b`).
var _cp: Dictionary = {}
var _brazo: BrazoLibro3D = null
var _libro_lado: String = "izquierda"          ## la mano en la que está ahora el libro


## Empieza el clip recortado de la variación `id`. Devuelve los segundos que dura (con la velocidad y el factor del elemento, más el `sostener`), o 0 si no
## se puede (variación sin clip en este GLB): entonces `lanzar` cae al camino de siempre.
## `sostener` ≥ 0: s que el gesto se queda congelado en el instante en ESTE lanzamiento (un haz: lo que dura el hechizo); < 0, el de la tabla.
func _lanzar_punto(id: String, elemento: String, sostener: float = -1.0) -> float:
	var d: Dictionary = CastPoints.datos(id)
	if sostener >= 0.0:
		d["sostener"] = sostener
	var rol: String = CastPoints.rol_clip(id)
	var clip: String = _buscar_clip(rol)
	if clip == "" and rol != String(d["clip"]):
		rol = String(d["clip"])                 # la variación pide un clip a una mano y este GLB no lo trae: el original
		clip = _buscar_clip(rol)
	# 9/12 (piloto Empuje Blender): un modelo sin el clip del Empuje de Blender (los que no son la jugadora) lanza x_mano con el original.
	if clip == "" and bool(d.get("sin_brazo", false)):
		var sostener_d: float = float(d["sostener"])
		d = CastPoints.datos_originales(id)
		d["sostener"] = sostener_d
		rol = CastPoints.rol_clip_de(d)
		clip = _buscar_clip(rol)
	if clip == "" or _arbol == null or _arbol.motivo_prohibida(_arbol.estado, "lanzar_" + id) != "":
		return 0.0
	var largo: float = _ap.get_animation(clip).length
	var ini_d: float = clampf(float(d["inicio"]), 0.0, 0.98)
	var rec: Vector2 = Vector2(ini_d, clampf(float(d["fin"]), ini_d + 0.02, 1.0))
	var vel: float = float(d["velocidad"]) / maxf(CastPoints.escala_tiempo(elemento), 0.05)
	var a: float = rec.x * largo
	var b: float = rec.y * largo
	var t_inst: float = a + clampf(float(d["instante"]), 0.0, 1.0) * (b - a)
	# 9/12 (cast fase A, Pablo: disparo rápido, salida normal): con `t_disparo` > 0 el tramo a → instante va a esa duración (a escala de elemento) y el resto a la velocidad de siempre.
	var vel_antes: float = vel
	var t_disparo: float = float(d.get("t_disparo", 0.0))
	if t_disparo > 0.0 and t_inst > a:
		vel_antes = (t_inst - a) / maxf(t_disparo * CastPoints.escala_tiempo(elemento), 0.02)
	var una_mano: bool = CastPoints.es_una_mano(id) and rol == String(d["clip_una_mano"])
	var lado: String = String(d.get("mano_libro", "izquierda")) if not una_mano else "izquierda"
	# El libro en la mano que corresponde (si ya estaba en la otra, pasa a esta).
	# 9/12 (cast fase A): el libro está ABIERTO hasta que se cierra al acabar (`Jugador3D._cerrar_libro_cast`): estado «en_mano_abierto».
	libro_en_manos(true, 0.3, lado, false)
	# El brazo del libro quieto (solo con el clip original: el de una mano ya trae el brazo del libro en su sitio, salvo en los esqueletos con pose a mano, POSE_LIBRO_BRAZO:
	# allí el clip a una mano viene traducido de otro reposo y deja la palma de lado, y el modificador sigue puesto).
	_brazo_libro_lado(lado)
	_brazo_libro_peso(CastPoints.peso_brazo if CastPoints.brazo_activo and not bool(d.get("sin_brazo", false)) and (not una_mano or POSE_LIBRO_BRAZO.has(self.id)) else 0.0)   # 9/12: el clip del Empuje de Blender trae el brazo del libro   # (`id` es el del punto de cast: el del personaje, con self)
	# El clip recortado [a, b] es un estado propio del árbol (sin bucle: al llegar a `b` se queda en ese fotograma).
	_arbol.vel_global = 1.0
	_arbol.pedir("lanzar_" + id, clip, {"desde": a, "hasta": b, "bucle": Animation.LOOP_NONE, "vel": vel_antes, "mezcla": float(d.get("mezcla", MEZCLA_CLIPS))})   # 9/12: `mezcla` opcional por variación (el Empuje de Blender: 0,05)
	animacion_actual = rol
	_cp = {"id": id, "clip": clip, "len": largo, "a": a, "b": b, "t_inst": t_inst, "vel": vel_antes, "vel_despues": vel, "sostener": float(d["sostener"]), "hold": 0.0,
		"paso": false, "fin": false, "lado": lado, "una_mano": una_mano}
	_poner_chispas(elemento, "derecha" if lado == "izquierda" else "izquierda")
	return (t_inst - a) / vel_antes + (b - t_inst) / vel + float(d["sostener"])


## ¿Hay un lanzamiento por cast point en curso?
func cast_activo() -> bool:
	return not _cp.is_empty() or _casteo_soltando() != null


## 10/12/2026 · HAZ SOSTENIDO: mientras se sostiene, el gesto del haz se queda como está (con el libro, el brazo señalando: el remate crece lo que pasa el reloj; con un clip de cast point, congelado en su instante).
func mantener_gesto_haz(dt: float) -> void:
	var c: CasteoLibro3D = _casteo_soltando()
	if c != null:
		c.remate_min = maxf(c.remate_min, CasteoLibro3D.T_REMATE) + dt
	elif not _cp.is_empty() and bool(_cp["paso"]):
		_cp["hold"] = maxf(float(_cp["hold"]), 0.3)
		if _arbol != null:
			_arbol.retenido = true


## Por dónde va el clip recortado: 0 en `inicio`, 1 en `fin` (el `instante` de CastPoints se mide en esta escala). -1 si no hay lanzamiento por cast point.
func fraccion_clip() -> float:
	var c: CasteoLibro3D = _casteo_soltando()
	if c != null:
		return c.fraccion()                             # 9/12: con el libro, 0 hasta que nace y 1 desde que nace
	if _cp.is_empty() or _arbol == null:
		return -1.0
	var rango: float = float(_cp["b"]) - float(_cp["a"])
	return clampf(_arbol.posicion() / maxf(rango, 0.0001), 0.0, 1.0)


## Segundos (de juego) que tarda el clip en llegar al instante desde que arranca. 0 si no hay lanzamiento por cast point.
func tiempo_instante() -> float:
	var c: CasteoLibro3D = _casteo_soltando()
	if c != null:
		return c.tiempo_hasta_nacer()
	if _cp.is_empty():
		return 0.0
	return (float(_cp["t_inst"]) - float(_cp["a"])) / maxf(float(_cp["vel"]), 0.0001)


## ¿Ya ha pasado el clip por el instante? (con `sostener` el clip queda congelado exactamente en él.)
func paso_instante() -> bool:
	var c: CasteoLibro3D = _casteo_soltando()
	if c != null:
		return c.nacio
	return not _cp.is_empty() and bool(_cp["paso"])


func punto_activo() -> String:
	var c: CasteoLibro3D = _casteo_soltando()
	if c != null:
		return c.id_punto
	return String(_cp.get("id", ""))


## Dónde está el punto del que nace el hechizo, en el mundo: `origen` de CastPoints (mano_libre · manos_alto · suelo_delante); `dir` es hacia donde se lanza
## (en el plano). La mano libre es la contraria a la del libro.
func posicion_punto(origen: String, dir: Vector3, lado_libro: String = "") -> Vector3:
	# 9/12: con el libro, el hechizo nace en la punta del dedo (al frente o arriba); en el suelo, en su casilla, como siempre.
	if origen != "suelo_delante" and casteo_libro_activo():
		return _casteo.punta_dedo()
	var lado: String = lado_libro if lado_libro != "" else String(_cp.get("lado", "izquierda"))
	var libre: String = "derecha" if lado == "izquierda" else "izquierda"
	match origen:
		"manos_alto":
			var m: Vector3 = posicion_mano(libre)
			return Vector3(global_position.x, maxf(m.y, global_position.y + alto_modelo() * scale.y), global_position.z)
		"suelo_delante":
			var d: Vector3 = Vector3(dir.x, 0.0, dir.z)
			d = d.normalized() if d.length() > 0.001 else Vector3.FORWARD
			return global_position + d * Terreno3D.casilla
	return posicion_mano(libre)


## Posición en el mundo de una mano ("izquierda" | "derecha"); si no hay esqueleto, un punto a la altura del pecho.
func posicion_mano(lado: String) -> Vector3:
	var sk: Skeleton3D = _esqueleto()
	if sk != null:
		var h: int = Equipo3D._hueso(sk, "LeftHand" if lado == "izquierda" else "RightHand")
		if h >= 0:
			return sk.global_transform * sk.get_bone_global_pose(h).origin
	return global_transform * Vector3(0.28 if lado == "derecha" else -0.28, 0.85, 0.30)


func _esqueleto() -> Skeleton3D:
	if _modelo == null:
		return null
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	return sks[0] as Skeleton3D if not sks.is_empty() else null


## El modificador del brazo del libro, creado la primera vez que se pide (con la pose de `Readandwrite`). Null si el modelo no puede (sin esqueleto o sin ese clip).
func _brazo_libro() -> BrazoLibro3D:
	if _brazo != null and is_instance_valid(_brazo):
		return _brazo
	var sk: Skeleton3D = _esqueleto()
	if sk == null or _ap == null:
		return null
	# La pose «libro recogido con la palma arriba» sale de CastOneHandFront (el Pipeline la hizo con la mano izquierda sujetando el libro, diario 150);
	# si el GLB no la trae, de Readandwrite (la lectura, con el libro más vertical).
	if POSE_LIBRO_BRAZO.has(id):
		# Pose a mano (ver POSE_LIBRO_BRAZO): el reposo de este esqueleto no casa con los clips traducidos, así que no se saca de ninguno.
		var mg := BrazoLibro3D.new()
		mg.name = "BrazoLibro"
		mg.influence = 0.0
		sk.add_child(mg)
		if not mg.preparar_giros(POSE_LIBRO_BRAZO[id] as Dictionary):
			mg.queue_free()
			return null
		_brazo = mg
		return _brazo
	var clip: String = _buscar_clip("cast_mano_frente")
	var t_ref: float = BrazoLibro3D.T_REF_UNA_MANO
	if clip == "":
		clip = _buscar_clip("leer")
		t_ref = BrazoLibro3D.T_REF_POR_DEFECTO
	if clip == "":
		return null
	var m := BrazoLibro3D.new()
	m.name = "BrazoLibro"
	m.influence = 0.0
	sk.add_child(m)
	if not m.preparar(_ap.get_animation(clip), t_ref):
		m.queue_free()
		return null
	_brazo = m
	return _brazo


func _brazo_libro_peso(w: float) -> void:
	if w <= 0.0 and (_brazo == null or not is_instance_valid(_brazo)):
		return
	var b: BrazoLibro3D = _brazo_libro()
	if b != null:
		b.influence = clampf(w, 0.0, 1.0)


func _brazo_libro_lado(lado: String) -> void:
	var b: BrazoLibro3D = _brazo_libro()
	if b != null:
		b.lado = lado


## Cada fotograma: si hay un lanzamiento por cast point, congela el clip en el instante (si `sostener`) y al llegar a `fin`.
## 5/11: piezas de Equipo3D que solo se ven en ciertos estados del árbol (la flecha del arquero, solo al disparar: fuera del ataque el proyectil no existe). Con el árbol apagado
## (laboratorios y pruebas que llevan el clip a mano) se ven siempre.
const EQUIPO_SOLO_EN: Dictionary = {"goblin_archer_chibi": {"flecha": ["atacar"]}}   # estados de ArbolAnimPj (atacar = el rol attack)


var _desde_frac: float = 0.0                 ## 5/12: fracción del clip por la que empezó el que suena (`jugar(..., desde)`); 0 en casi todos

## 7/12 (Pablo, revisión de animaciones): piezas que DESAPARECEN en ciertos estados del árbol. El bastón del chamán («haz desaparecer el bastón» al ser
## empujado, al morir y al ahogarse; en el suelo se quedaba plantado y firme) y las dagas del asesino al ahogarse. Vuelven al salir del estado
## (el bastón, al acabar de levantarse). Con el árbol apagado (laboratorios) no se ocultan.
const EQUIPO_OCULTO_EN: Dictionary = {
	"goblin_chaman": {"baston_chaman_equipo": ["empujado", "levantarse", "muerto", "drown"]},
	"goblin_asesino": {"daga_asesino_curva": ["drown"], "daga_asesino_recta": ["drown"]},
	# 26/12: al ahogarse sube los brazos y la maza (o la espada) y el escudo se le metían en la cabeza.
	"goblin_warrior_chibi": {"garrote": ["drown"], "escudo": ["drown"]},
	"goblin_espadachin": {"espada_goblin": ["drown"], "escudo": ["drown"]},
	"goblin_tapadero": {"espada_mellada": ["drown"]},
}

var _flecha_soltada := false


func _actualizar_equipo_solo_en() -> void:
	var reglas: Dictionary = EQUIPO_SOLO_EN.get(id, {})
	var ocultas: Dictionary = EQUIPO_OCULTO_EN.get(id, {})
	if reglas.is_empty() and ocultas.is_empty():
		return
	var libre: bool = _arbol == null or not _arbol.active
	if id == "goblin_archer_chibi":
		var tiempo := -1.0
		if not libre and estado_anim() == "atacar":
			tiempo = _arbol.posicion() + _desde_frac * 1.56
		elif libre and _ap != null and _ap.assigned_animation == "TensarSostenido":
			tiempo = _ap.current_animation_position
		if libre or estado_anim() != "atacar":
			_flecha_soltada = false
		_alinear_tiro(tiempo)
	for p in _equipo:
		if not is_instance_valid(p):
			continue
		var pieza: String = String(p.get_meta("equipo_id", ""))
		if ocultas.has(pieza):
			# 26/12: solo se devuelve lo que escondió esta regla (el escudo de adorno lo esconde `Escudo3D` cuando lleva el de verdad: no puede reaparecer aquí).
			if not libre and estado_anim() in (ocultas[pieza] as Array):
				if p.visible:
					p.visible = false
					p.set_meta("oculto_por_estado", true)
			elif p.has_meta("oculto_por_estado"):
				p.remove_meta("oculto_por_estado")
				p.visible = true
		if reglas.has(pieza):
			# 5/11 (Pablo: «cuando dispare la flecha, que desaparezca de su mano»): dentro de "atacar" la pieza se va al momento del golpe
			# (MOMENTO_GOLPE "attack", fracción del clip: el instante en que Combate3D suelta el proyectil) y no vuelve hasta el siguiente ataque.
			var en_estado: bool = estado_anim() in (reglas[pieza] as Array)
			if en_estado and estado_anim() == "atacar" and _arbol.largo() > 0.0 and _desde_frac + (_arbol.posicion() / _arbol.largo()) * (1.0 - _desde_frac) >= momento_golpe("attack"):   # 5/12: _desde_frac = el arquero empieza el clip más adelante
				en_estado = false
			p.visible = libre or (en_estado and not _flecha_soltada)


# Los anclajes originales corresponden a ArcheryShot. En TensarSostenido
# la muñeca derecha gira casi 90 grados respecto al eje del disparo.
func _alinear_tiro(tiempo: float) -> void:
	var arco: Node3D
	var flecha: Node3D
	for p in _equipo:
		if not is_instance_valid(p):
			continue
		match p.get_meta("equipo_id", ""):
			"arco": arco = p
			"flecha": flecha = p
	if arco == null or flecha == null:
		return
	if tiempo < 0.0 and not arco.has_meta("anclaje_reposo"):
		return
	for p in [arco, flecha]:
		if not p.has_meta("anclaje_reposo"):
			p.set_meta("anclaje_reposo", p.transform)
		p.transform = p.get_meta("anclaje_reposo")
		if tiempo < 0.0:
			p.remove_meta("anclaje_reposo")
	if tiempo < 0.0:
		return
	var izq: Node3D = arco.get_parent()
	var der: Node3D = flecha.get_parent()
	var puno := izq.to_global(Vector3(0.009, 0.094, -0.026))
	var cola := der.to_global(Vector3(-0.009, 0.085, -0.026))
	var escala := izq.global_basis.y.length()
	var arriba := global_basis.y.normalized()
	var eje := (puno + arriba * 0.065 * escala - cola).normalized()
	if eje.cross(arriba).length_squared() < 0.001:
		return
	var lado := arriba.cross(eje).normalized()
	var vertical := eje.cross(lado)
	# Inclinar las palas separa la silueta del torso desde la cámara alta.
	var inclinacion := lerpf(-18.0, -48.0, smoothstep(0.55, 0.91, tiempo))
	var base_arco := Basis(eje, deg_to_rad(inclinacion)) * Basis(-eje, vertical, lado)
	base_arco = base_arco.scaled_local(Vector3(1.2, 1.55, 2.65) * escala)
	var armado := Transform3D(base_arco, puno - base_arco.x * 0.28)
	arco.global_transform = arco.global_transform.interpolate_with(armado, smoothstep(0.41, 0.71, tiempo))
	var base_flecha := Basis(lado, eje, -vertical).scaled_local(Vector3(2.0, 1.95, 2.0) * escala)
	var cargada := Transform3D(base_flecha, cola + base_flecha.y * 0.30)
	flecha.global_transform = flecha.global_transform.interpolate_with(cargada, smoothstep(0.32, 0.73, tiempo))


# El efecto de combate puede adelantarse un fotograma al árbol de animación.
func soltar_flecha_visual(respaldo: Vector3) -> Vector3:
	for p in _equipo:
		if is_instance_valid(p) and p.get_meta("equipo_id", "") == "flecha" and p.has_meta("anclaje_reposo"):
			_flecha_soltada = true
			p.visible = false
			return p.global_position
	return respaldo


func _process(delta: float) -> void:
	_actualizar_agarre_baston(delta)
	_actualizar_cabeza(delta)
	_actualizar_inclinacion(delta)
	_actualizar_equipo_solo_en()
	if not _juguete.is_empty():
		sincronizar_juguete()    # juguete: el tinte que Combate3D escribe en el material de control pasa al shader
	_seguir_conjuro()
	if _cp.is_empty() or _arbol == null or not _arbol.listo():
		return
	# `posicion()` es relativa al recorte [a, b]; el instante, en segundos absolutos del clip como siempre. El congelado es la velocidad 0 del árbol:
	# se queda en el primer fotograma que pasa del instante (≤ 1 fotograma de diferencia con el seek exacto de antes).
	var t: float = float(_cp["a"]) + _arbol.posicion()
	if float(_cp["hold"]) > 0.0:
		_cp["hold"] = float(_cp["hold"]) - delta
		if float(_cp["hold"]) <= 0.0:
			_arbol.retenido = false
		return
	if not bool(_cp["paso"]) and t >= float(_cp["t_inst"]):
		_cp["paso"] = true
		_arbol.poner_vel_estado(float(_cp.get("vel_despues", _cp["vel"])))     # 9/12: pasado el instante, la salida va a la velocidad de siempre
		if float(_cp["sostener"]) > 0.0:
			_arbol.retenido = true
			_cp["hold"] = float(_cp["sostener"])
			return
	if not bool(_cp["fin"]) and t >= float(_cp["b"]) - 0.001:
		_cp["fin"] = true
		_arbol.retenido = true


func _poner_chispas(elemento: String, mano: String = "derecha") -> void:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var h: int = Equipo3D._hueso(sk, "RightHand" if mano == "derecha" else "LeftHand")
	if h < 0:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	# Las partículas se miden en el mundo (para un personaje de una unidad de alto) y se pasan al espacio del hueso.
	var mundo: float = alto_modelo() * scale.y
	var local: float = maxf(at.global_transform.basis.get_scale().y, 0.0001)
	var v := Vfx3D.new()
	var gp: GPUParticles3D = v.chispas_mano(elemento, mundo / local)
	v.free()
	at.add_child(gp)
	_chispas = at


## --- 5.9 Transición del libro: el grimorio APARECE EN LAS MANOS al abrir el libro y se deshace al cerrarlo ---
## Es una copia aparte del grimorio (el de la cadera/espalda no se toca ni se "coge"): una pieza nueva en la mano izquierda que
## crece desde 0 en `dur` s con unas motas del elemento (o blancas) y, al cerrar, se encoge y se borra. El tween ignora el
## `Engine.time_scale` (el libro abierto va al 30 %): dura `dur` segundos REALES.
## T-CP1 (18/10, diario 150): el libro descansa en la PALMA de la mano, que va hacia arriba (en los clips CastOneHand* y en la pose del brazo del libro).
## Medido en el esqueleto: en la mano izquierda la normal de la palma es el eje +X del hueso (en reposo, con la palma hacia abajo, X apunta al suelo; en
## CastOneHand* apunta arriba, 0,87), los dedos van por +Y y la palma ocupa X ≈ 0,04…0,07, Y ≈ 0,04…0,11. Así que el libro (su espesor 0,068 es su eje Z) se
## gira 90° en Y (su normal pasa a ser la de la palma), y su centro queda sobre la palma: x = 0,066 + media espesor (0,034) ≈ 0,10, y = centro de la palma,
## z = ancho medio. Antes: (0, 0,10, 0,05) y giro (90, 0, 0): el libro de canto, con la normal a lo largo de los dedos (lo ajustó la pose de Readandwrite, que lo
## sostiene casi vertical, leyendo). En la derecha el rig es el espejo: x → −x y los giros en Y y Z cambian de signo (`_libro_pose`).
var libro_mano: Array = [Vector3(0.10, 0.08, -0.01), Vector3(0.0, 90.0, 0.0)]    ## posición y giro respecto a la mano izquierda

## Pose del brazo del libro hecha a mano para los esqueletos cuyo reposo no casa con los clips traducidos (BrazoLibro3D.preparar_giros): id -> {Shoulder|Arm|ForeArm|Hand: grados (x, y, z)}.
## Jugadora nueva (24/10): reposo en A (el brazo cuelga a 31° de la vertical, palma hacia el muslo). Brazo vertical y algo adelantado, antebrazo al frente a ~95° del brazo, y la palma arriba
## (giro sobre el eje delante del antebrazo y de la mano); CastOneHandFront traducido a su esqueleto deja los dedos hacia arriba, con el libro junto a la cara.
const POSE_LIBRO_BRAZO: Dictionary = {
	"jugadora_base": {
		"Shoulder": Vector3(0.0, 0.0, 0.0),
		"Arm": Vector3(-10.0, 0.0, -31.0),
		"ForeArm": Vector3(-90.0, 0.0, -60.0),
		"Hand": Vector3(0.0, 0.0, -30.0),
	},
	# 3/12: la jugadora nueva. Su brazo en reposo cuelga a 38° de la vertical (el de jugadora_base, a 31°): el giro del brazo lo compensa. Sin afinar a ojo todavía.
	"jugadora_intermedia": {
		"Shoulder": Vector3(0.0, 0.0, 0.0),
		"Arm": Vector3(-10.0, 0.0, -38.0),
		"ForeArm": Vector3(-90.0, 0.0, -60.0),
		"Hand": Vector3(0.0, 0.0, -30.0),
	},
}
var _libro: Node3D = null

## A2 · EL LIBRO ES UNA MÁQUINA DE ESTADOS, no tres tweens sueltos (ya se mataron entre sí una vez: el libro «cosido» a la mano). Cuatro estados:
##   `cinto`            el libro del cinto a la vista; no hay libro en la mano.
##   `en_mano_abierto`  el libro en la mano mientras se apunta/lee (`apuntar()`, el laboratorio).
##   `en_mano_cerrado`  el libro en la mano durante el lanzamiento por cast point (`libro_en_manos(..., cerrado = true)`).
##   `volando`          el libro de la mano vuela de vuelta al cinto.
## UNA función de transición (`libro_en_manos`) y UN tween (`_libro_tween`: el de aparecer o el de volar; nunca los dos). Reglas: cerrar mientras VUELA no hace
## nada (el vuelo sigue; antes un segundo `false` seguido lo mataba y dejaba el libro a medio tamaño); abrir mientras vuela remata el vuelo (el libro llega
## al cinto) y saca otro; cerrar mientras APARECE lo recoge desde donde esté. `libro_asentar()` termina al instante lo que esté en marcha.
const LIBRO_ESTADOS: PackedStringArray = ["cinto", "en_mano_abierto", "en_mano_cerrado", "volando"]
signal libro_estado_cambiado(de: String, a: String)
var _libro_estado: String = "cinto"
var _libro_tween: Tween = null
var _libro_viejo: Node3D = null              ## el libro que está volando al cinto
var _libro_lleno: Vector3 = Vector3.ONE      ## la escala a la que se queda el libro en la mano


func libro_estado() -> String:
	return _libro_estado


func _libro_poner(e: String) -> void:
	if e == _libro_estado:
		return
	var de: String = _libro_estado
	_libro_estado = e
	libro_estado_cambiado.emit(de, e)


## El libro del cinto (la pieza "grimorio" de Equipo3D.EQUIPO): se esconde mientras el personaje lo sostiene y vuelve a verse
## cuando el de la mano llega a él. Null si el personaje no lleva grimorio.
func _libro_cinto() -> Node3D:
	for p in _equipo:
		if is_instance_valid(p) and p.name == "grimorio":
			return p
	return null


## Remata una vuelta al cinto que siga en marcha: borra el libro de la mano y muestra el del cinto. Termina en `cinto`.
func _acabar_vuelta_libro() -> void:
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	_libro_tween = null
	if _libro_viejo != null and is_instance_valid(_libro_viejo) and _libro_viejo.get_parent() != null:
		_libro_viejo.get_parent().queue_free()
	_libro_viejo = null
	var c: Node3D = _libro_cinto()
	if c != null:
		c.visible = true
	_libro_poner("cinto")


## Hace avanzar `delta` s el tween del libro (aparecer o volar). Solo para las pruebas y el laboratorio: en juego lo mueve el motor.
func libro_avanzar(delta: float) -> void:
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.custom_step(delta)


## Termina YA lo que el libro tenga en marcha (aparecer: llega a su tamaño; volar: llega al cinto). Lo usan las pruebas y el cierre del laboratorio.
func libro_asentar() -> void:
	if _libro_estado == "volando":
		_acabar_vuelta_libro()
		return
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	_libro_tween = null
	if _libro != null and is_instance_valid(_libro):
		_libro.scale = _libro_lleno


## ¿El libro está en un estado coherente? (un solo sitio: o en la mano o en el cinto, y el estado dice cuál.) Lo comprueba la prueba de las 1 000 secuencias.
func libro_valido() -> bool:
	if not LIBRO_ESTADOS.has(_libro_estado):
		return false
	var en_mano: bool = _libro != null and is_instance_valid(_libro) and _libro.is_inside_tree()
	match _libro_estado:
		"cinto":
			return not en_mano and _libro_viejo == null
		"volando":
			return not en_mano and _libro_viejo != null and is_instance_valid(_libro_viejo) and _libro_tween != null and _libro_tween.is_valid()
		_:
			return en_mano and _libro_viejo == null
	return false


## Un paso (k de 0 a 1) del vuelo del libro de la mano al cinto. El destino se vuelve a leer en cada paso: el cinto se mueve con la cadera.
func _volar_libro(k: float, viejo: Node3D, cinto: Node3D, t0: Transform3D, q0: Quaternion, s0: Vector3) -> void:
	if not is_instance_valid(viejo) or not is_instance_valid(cinto):
		return
	var d: Transform3D = cinto.global_transform
	var q: Quaternion = q0.slerp(d.basis.get_rotation_quaternion(), k)
	var s: Vector3 = s0.lerp(d.basis.get_scale(), k)
	viejo.global_transform = Transform3D(Basis(q).scaled(s), t0.origin.lerp(d.origin, k))


## Posición y giro del libro respecto a la mano `mano`: los de `libro_mano` en la izquierda y su espejo en la derecha.
func _libro_pose(mano: String) -> Array:
	var p: Vector3 = libro_mano[0] as Vector3
	var r: Vector3 = libro_mano[1] as Vector3
	if mano == "derecha":
		return [Vector3(-p.x, p.y, p.z), Vector3(r.x, -r.y, -r.z)]
	return [p, r]


## Cambia el libro de mano sin cerrarlo (el mismo nodo, otro BoneAttachment3D), con la pose espejada de esa mano.
func _pasar_libro(mano: String) -> void:
	var sk: Skeleton3D = _esqueleto()
	if sk == null or _libro == null or not is_instance_valid(_libro):
		return
	var h: int = Equipo3D._hueso(sk, "LeftHand" if mano == "izquierda" else "RightHand")
	if h < 0:
		return
	var at := BoneAttachment3D.new()
	at.name = "LibroMano"
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var viejo_at: Node = _libro.get_parent()
	if viejo_at != null:
		viejo_at.remove_child(_libro)
		viejo_at.queue_free()
	at.add_child(_libro)
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var pose_libro: Array = _libro_pose(mano)
	_libro.position = (pose_libro[0] as Vector3) / maxf(escala, 0.0001)
	_libro.rotation_degrees = pose_libro[1] as Vector3
	_libro_lado = mano


## `mano`: en cuál se sostiene (izquierda por defecto; T-CP1: con clips que lanzan con la izquierda, el libro va a la derecha). Si el libro ya está
## en la otra mano, pasa a esta. `cerrado`: el estado en mano es `en_mano_cerrado` (lanzando) en vez de `en_mano_abierto` (apuntando).
## Es LA transición del libro (ver arriba): `abrir` true saca el libro a la mano; false lo manda al cinto volando.
func libro_en_manos(abrir: bool, dur: float = 0.3, mano: String = "izquierda", cerrado: bool = false) -> void:
	if _ceremonia_libro_activa:
		return
	if _modelo == null:
		return
	if not abrir:
		if _libro == null or not is_instance_valid(_libro):
			_libro = null
			# Sin libro en la mano: el del cinto tiene que estar a la vista (salvo que ya venga volando de vuelta: entonces el vuelo sigue).
			if _libro_estado != "volando":
				var c0: Node3D = _libro_cinto()
				if c0 != null:
					c0.visible = true
				_libro_poner("cinto")
			return
		if _libro_tween != null and _libro_tween.is_valid():
			_libro_tween.kill()                       # (el de aparecer, si seguía: el libro se recoge desde el tamaño que tenga)
		var viejo: Node3D = _libro
		_libro = null
		var cinto: Node3D = _libro_cinto()
		_libro_viejo = viejo
		_libro_tween = viejo.create_tween().set_ignore_time_scale(true)
		if cinto == null:
			# Sin libro de cinto (otro personaje): se encoge y se borra, como antes.
			_libro_tween.tween_property(viejo, "scale", viejo.scale * 0.02, dur).set_ease(Tween.EASE_IN)
		else:
			# El libro de la mano VUELA al cinto (posición, giro y tamaño) y al llegar se esconde y se muestra el del cinto.
			var t0: Transform3D = viejo.global_transform
			var q0: Quaternion = t0.basis.get_rotation_quaternion()
			var s0: Vector3 = t0.basis.get_scale()
			_libro_tween.tween_method(_volar_libro.bind(viejo, cinto, t0, q0, s0), 0.0, 1.0, maxf(dur, 0.3)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_libro_tween.tween_callback(_acabar_vuelta_libro)
		_libro_poner("volando")
		return
	var destino: String = "en_mano_cerrado" if cerrado else "en_mano_abierto"
	if _libro != null and is_instance_valid(_libro):
		if mano != _libro_lado:
			_pasar_libro(mano)
		_libro_poner(destino)
		return
	_libro_lado = mano
	# Si aún estaba volviendo al cinto, se remata antes de sacar otro.
	if _libro_estado == "volando":
		_acabar_vuelta_libro()
	if _libro_tween != null and _libro_tween.is_valid():
		_libro_tween.kill()
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var h: int = Equipo3D._hueso(sk, "LeftHand" if mano == "izquierda" else "RightHand")
	if h < 0:
		h = Equipo3D._hueso(sk, "RightHand" if mano == "izquierda" else "LeftHand")
	if h < 0:
		return
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var at := BoneAttachment3D.new()
	at.name = "LibroMano"
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var g: Node3D = Equipo3D.pieza("grimorio")
	var pose_libro: Array = _libro_pose(mano)
	g.position = (pose_libro[0] as Vector3) / maxf(escala, 0.0001)
	g.rotation_degrees = pose_libro[1] as Vector3
	var lleno: Vector3 = Vector3.ONE / maxf(escala, 0.0001)
	g.scale = lleno * 0.02
	at.add_child(g)
	_libro = g
	_libro_lleno = lleno
	_libro_poner(destino)
	# El libro del cinto desaparece mientras el personaje lo sostiene (vuelve en _acabar_vuelta_libro).
	var cinto_oculto: Node3D = _libro_cinto()
	if cinto_oculto != null:
		cinto_oculto.visible = false
	_libro_tween = g.create_tween().set_ignore_time_scale(true)
	_libro_tween.tween_property(g, "scale", lleno, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Unas motas que suben al aparecer (las de la mano que lanza, en blanco).
	var mundo: float = alto_modelo() * scale.y
	var local: float = maxf(at.global_transform.basis.get_scale().y, 0.0001)
	var v := Vfx3D.new()
	var gp: GPUParticles3D = v.chispas_mano("viento", mundo / local)
	v.free()
	gp.one_shot = true
	gp.lifetime = maxf(dur * 2.5, 0.6)
	gp.explosiveness = 0.8
	at.add_child(gp)
	gp.emitting = true
	get_tree().create_timer(gp.lifetime + 0.4, true, false, true).timeout.connect(gp.queue_free)


## --- 6.11 Apuntar: el libro en las manos y `readandwrite` SOSTENIDO mientras se apunta; el `cast` solo al soltar ---
## Flujo del Juego (cadena de casteo 6.2):  T/página → `apuntar()`  ·  mientras se apunta, no hace falta llamar a nada más  ·
## al soltar/confirmar → `lanzar(forma, elemento)` (cierra el libro y pone el clip de lanzar)  ·  al terminar → `soltar_lanzar()`.
## Si se cancela el apuntado: `cancelar_apuntar()`. `readandwrite` va y vuelve (PINGPONG): sin salto al repetirse.
func apuntar(punto: String = "", elemento: String = "") -> void:
	_quitar_chispas()
	animacion_actual = ""
	var c: CasteoLibro3D = casteo_libro()
	if c != null:
		# 9/12: con el libro: el cuerpo en el conjuro de mantener y el libro articulado sale del cinto (el de la mano de siempre va escondido: lleva el estado).
		jugar(rol_apuntar())
		libro_en_manos(true)
		_esconder_libro_mano()
		c.apuntar(CasteoLibro3D.variante_de_punto(punto), elemento)
		return
	jugar("leer")
	libro_en_manos(true)


## --- 9/12 CASTEO CON EL LIBRO (CasteoLibro3D; concepto de Pablo «el libro es la varita», lab Ctrl+L) ---
## Solo la jugadora (`Jugador3D.montar` llama a `activar_casteo_libro`). Con `CasteoLibro3D.en_juego` false, todo vuelve a los cast points de siempre.
## El libro de la mano de siempre (`libro_en_manos`) se sigue sacando, pero escondido: lleva la máquina de estados del libro y lo que miran el lanzador y las pruebas;
## el que se ve es el grimorio articulado del componente.
var _casteo: CasteoLibro3D = null
var _casteo_permitido: bool = false


func activar_casteo_libro() -> bool:
	_casteo_permitido = true
	return casteo_libro() != null


## El componente, si este personaje lanza con el libro (se monta la primera vez y se rehace si cambia el modelo). Null si no.
func casteo_libro() -> CasteoLibro3D:
	if not _casteo_permitido or not CasteoLibro3D.en_juego or _modelo == null:
		return null
	if _casteo != null and is_instance_valid(_casteo):
		if is_instance_valid(_casteo._sk) and _modelo.is_ancestor_of(_casteo._sk):
			return _casteo
		_casteo.quitar()
	_casteo = CasteoLibro3D.new()
	_casteo.name = "CasteoLibro"
	_casteo.tiempo_real_apuntando = true
	add_child(_casteo)
	if not _casteo.preparar(self):
		_casteo.queue_free()
		_casteo = null
		_casteo_permitido = false
	return _casteo


func casteo_libro_activo() -> bool:
	return _casteo != null and is_instance_valid(_casteo) and _casteo.activo()


func _casteo_soltando() -> CasteoLibro3D:
	return _casteo if _casteo != null and is_instance_valid(_casteo) and _casteo.id_punto != "" and _casteo.fase == "soltar" else null


## La punta del dedo y la página (para el lanzador: de dónde sale la carga y de dónde la tinta).
func casteo_punta() -> Vector3:
	return _casteo.punta_dedo() if casteo_libro_activo() else posicion_mano("derecha")


func casteo_pagina() -> Vector3:
	return _casteo.pos_libro() if casteo_libro_activo() else posicion_mano("izquierda")


## El clip del cuerpo mientras se apunta (Jugador3D lo pide cada fotograma estando quieta): con el libro, el conjuro de mantener de UAL; si no, leer.
func rol_apuntar() -> String:
	if casteo_libro() != null and _buscar_clip("cast_conjuro_mantener") != "":
		return "cast_conjuro_mantener"
	return "leer"


## 15/12/2026: con clips de marcha, si el cuerpo se mueve de lado o hacia atrás respecto a donde mira (más de 50° del frente) las piernas las pone el clip de
## paso lateral o de retroceso y la corrección `PasoApuntado` se queda neutra. `paso_lateral_clip = false` = como antes (siempre el andar + PasoApuntado).
static var paso_lateral_clip: bool = true
const LATERAL_DESDE: float = 50.0            ## ° respecto al frente a partir de los cuales entra el clip lateral
const ATRAS_DESDE: float = 130.0             ## ° a partir de los cuales entra el de retroceso
const LATERAL_HOLGURA: float = 8.0           ## ° de histéresis para no alternar clips en el borde
var _sector_apuntar: String = ""            ## "" (frente), lado_izq, lado_der o atras


func _sector_de(movimiento: Vector3) -> String:
	if not paso_lateral_clip or movimiento.length() < 0.0001:
		return ""
	var local: Vector3 = global_basis.inverse() * movimiento
	var ang: float = rad_to_deg(atan2(local.x, local.z))          # 0 = al frente, + = hacia su izquierda (+X con la cara en +Z)
	var a: float = absf(ang)
	var h: float = LATERAL_HOLGURA
	var lado: String = "lado_izq" if ang > 0.0 else "lado_der"
	var nuevo: String = _sector_apuntar
	if _sector_apuntar == "":
		nuevo = "atras" if a > ATRAS_DESDE + h else (lado if a > LATERAL_DESDE + h else "")
	elif _sector_apuntar == "atras":
		nuevo = "atras" if a > ATRAS_DESDE - h else (lado if a > LATERAL_DESDE - h else "")
	else:
		nuevo = "atras" if a > ATRAS_DESDE + h else (lado if a > LATERAL_DESDE - h else "")
	return nuevo if nuevo == "" or tiene_marcha(nuevo) else ""


func apuntar_andando(movimiento: Vector3 = Vector3.ZERO, v_suelo: float = -1.0) -> void:
	_sector_apuntar = _sector_de(movimiento)
	if _sector_apuntar != "":
		jugar_marcha(_sector_apuntar, v_suelo)
	else:
		jugar("walk")
	if _arbol == null:
		return
	var frente := _casteo != null and _casteo.fase == "apuntar" and _casteo.variante == "frente"
	_arbol.poner_mascara_libro(mascara_apuntar if frente and _arbol.estado.begins_with("andar") else 0)
	if _arbol.mascara_libro == 0:
		return
	if _sector_apuntar != "":
		if is_instance_valid(paso_apuntado):
			paso_apuntado.orientar(global_basis.z)             # las piernas ya van de lado en el clip: la corrección, neutra
		return
	if not is_instance_valid(paso_apuntado) and paso_direccional:
		paso_apuntado = PasoApuntado.new()
		if not paso_apuntado.preparar(self, _arbol, _casteo._sk):
			paso_apuntado.free()
			paso_apuntado = null
	if is_instance_valid(paso_apuntado):
		paso_apuntado.orientar(movimiento if paso_direccional else global_basis.z)


func _esconder_libro_mano() -> void:
	if _libro != null and is_instance_valid(_libro):
		_libro.visible = false


## Lanza con el libro: el resto del gesto según la variante de `punto` (por dónde nace el hechizo). Devuelve lo que dura hasta que el libro vuelve al cinto.
func _lanzar_libro(punto: String, elemento: String, sostener: float) -> float:
	var c: CasteoLibro3D = casteo_libro()
	_cp = {}
	_brazo_libro_peso(0.0)
	libro_en_manos(true, 0.3, "izquierda", false)
	_esconder_libro_mano()
	var variante: String = CasteoLibro3D.variante_de_punto(punto)
	if variante != "suelo":
		animacion_actual = ""
		jugar(rol_apuntar())
	# Cast fase A (Pablo, 9/12: disparo rápido): de soltar a nacer, el `t_disparo` de la variación a la escala del elemento, como con los clips.
	var t_disp: float = float(CastPoints.datos(punto).get("t_disparo", 0.0)) * CastPoints.escala_tiempo(elemento)
	return c.soltar(variante, elemento, punto, sostener, t_disp)


## Se salió de apuntar para lanzar pero no se lanzó (el hechizo no cabía): el libro vuelve.
func _casteo_sin_lanzar() -> void:
	if _casteo != null and is_instance_valid(_casteo) and _casteo.fase == "apuntar":
		_casteo.volver()


func cancelar_apuntar() -> void:
	libro_en_manos(false, 0.15)
	soltar_lanzar()


## --- CONJURO UAL (25/11, Pablo: «para la flecha + fuego (hechizos de movimiento) usa en bucle el conjunto UAL conjuro 1, 2, 3 y 4») ---
## Las cuatro fases del conjuro de Quaternius (ClipsFamilia.FUENTE_CLIPS_UAL) encadenadas: al APUNTAR, entrar (una vez) y mantener (en bucle mientras se apunta);
## al SOLTAR, soltar y salir (una vez cada una) y, al acabar el lanzamiento, idle (`soltar_lanzar`). El libro va en la mano izquierda: el conjuro es de la derecha.
## Quien elige el conjuro es Lanzador3D (`usa_conjuro_ual`). Si al personaje le falta alguno de los cuatro clips, se apunta y se lanza como siempre.
const CONJURO_UAL: Array = ["cast_conjuro_entrar", "cast_conjuro_mantener", "cast_conjuro_soltar", "cast_conjuro_salir"]
## Velocidad de soltar y salir (1 = la del clip: 0,50 s y 0,43 s, ya cortos; los casts de siempre van a VEL_CAST porque duran 1–3 s).
const VEL_CONJURO_UAL: float = 1.0
var _conjuro_de: String = ""                   ## rol de la cadena que suena ahora; al terminar pasa a `_conjuro_sig` («» = sin cadena)
var _conjuro_sig: String = ""


func tiene_conjuro_ual() -> bool:
	if _ap == null:
		return false
	for rol in CONJURO_UAL:
		if _buscar_clip(String(rol)) == "":
			return false
	return true


## Apuntar con el conjuro: como `apuntar()` (libro en la mano, sin chispas) pero con entrar → mantener. Se puede llamar cada fotograma (Jugador3D, apuntado rápido
## quieta): si ya está entrando o manteniendo, no reinicia nada.
func apuntar_conjuro() -> void:
	if not tiene_conjuro_ual():
		if animacion_actual != "leer":
			apuntar()
		return
	if animacion_actual == CONJURO_UAL[0] or animacion_actual == CONJURO_UAL[1]:
		return
	_quitar_chispas()
	_cp = {}
	animacion_actual = ""
	_encadenar(CONJURO_UAL[0], CONJURO_UAL[1], 1.0)
	libro_en_manos(true, 0.3, "izquierda")
	_libro_conjuro()


## 25/11 (Pablo: «la mano izquierda debería estar en posición de sostener un libro»): durante el conjuro, el brazo izquierdo en la pose de llevar el libro (BrazoLibro3D, la misma
## de los lanzamientos por cast point; en jugadora_base, POSE_LIBRO_BRAZO). Los dedos de esa mano ya vienen sin pista (ClipsFamilia «dedos_reposo»). `soltar_lanzar` lo quita.
func _libro_conjuro() -> void:
	_brazo_libro_lado("izquierda")
	_brazo_libro_peso(CastPoints.peso_brazo if CastPoints.brazo_activo else 0.0)


## Soltar el conjuro: soltar → salir, con las chispas del elemento en la mano derecha. Devuelve lo que duran las dos (s); el Juego llama a `soltar_lanzar()` al acabar.
func lanzar_conjuro(elemento: String) -> float:
	if not tiene_conjuro_ual():
		return lanzar("proyectil", elemento)
	_quitar_chispas()
	_cp = {}
	animacion_actual = ""
	_encadenar(CONJURO_UAL[2], CONJURO_UAL[3], VEL_CONJURO_UAL)
	libro_en_manos(true, 0.3, "izquierda", true)      # lanzando: el libro «en_mano_cerrado», como en los cast points
	_libro_conjuro()
	_poner_chispas(elemento)
	return (duracion(CONJURO_UAL[2]) + duracion(CONJURO_UAL[3])) / VEL_CONJURO_UAL


## Pone `rol` una vez y deja `sig` para cuando acabe (`_seguir_conjuro`). `sig` en bucle si es el de mantener.
func _encadenar(rol: String, sig: String, vel: float) -> void:
	jugar(rol, true, vel)
	_conjuro_de = rol if animacion_actual == rol else ""
	_conjuro_sig = sig if _conjuro_de != "" else ""


## Cada fotograma: cuando el clip de la cadena llega al final, pone el siguiente. Si otro clip lo ha sustituido (andar, golpe, idle), la cadena se olvida.
func _seguir_conjuro() -> void:
	if _conjuro_de == "" or _arbol == null:
		return
	if animacion_actual != _conjuro_de:
		_conjuro_de = ""
		_conjuro_sig = ""
		return
	if _conjuro_sig == "" or not _arbol.terminado():
		return
	var sig: String = _conjuro_sig
	var vel: float = _arbol.vel_estado
	animacion_actual = ""
	var bucle: bool = sig == CONJURO_UAL[1]
	jugar(sig, not bucle, vel)
	_conjuro_de = sig if animacion_actual == sig and not bucle else ""
	_conjuro_sig = ""


## --- 6.12 Clips nuevos del héroe ---
## (a) GIRO AL ANDAR: `giro_al_andar(grados)` con el cambio de rumbo (grados, + = izquierda). Si pasa de 35º mezcla ~0,4 s con
## el arranque de `Walk002` (el tronco gira hacia el lado) y vuelve a `walk`. Solo actúa si va andando; no cambia `animacion_actual`.
## Walk002 gira hacia un solo lado: para el otro, el mismo clip se ve igual de suave (es una torsión corta, no una vuelta).
var _giro_activo: bool = false


func giro_al_andar(grados: float) -> void:
	if _arbol == null or _giro_activo or absf(grados) < 35.0:
		return
	if animacion_actual != "walk" and animacion_actual != "run":
		return
	var clip: String = _buscar_clip("walk02")
	if clip == "":
		return
	if not _arbol.pedir("giro", clip, {"bucle": Animation.LOOP_NONE, "mezcla": 0.12}):
		return
	_giro_activo = true
	var rol: String = animacion_actual
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		_giro_activo = false
		if animacion_actual == rol:
			_reproducir(rol, false, 1.0, 0.2, true))


## (b) VOLTERETA: `rodar()` reproduce `roll_dodge` UNA vez, sin desplazamiento de la cadera (lo mueve el Juego: ≤ 1 casilla, 4 s de
## espera). Devuelve lo que dura. Termina en `idle` con `soltar_rodar()` (o `jugar("idle")`).
func rodar() -> float:
	if _ap == null:
		return 0.0
	animacion_actual = ""
	jugar("roll", true)
	return duracion("roll")


func soltar_rodar() -> void:
	animacion_actual = ""
	jugar("idle")


## 11/10 (Pablo, con un vídeo de un gato real de referencia: «no adelantaría tanto las patas»): personajes cuyas patas se estiran
## demasiado al andar. id -> [rol del clip, factor, huesos de las patas]. Cada hueso de la lista gira solo `factor` de lo que giraba
## respecto a su postura MEDIA del ciclo: mismo ritmo y misma postura de fondo, pero pasos más cortos y patas más debajo del cuerpo.
## Los huesos del gato (Meshy los llama Bone_0xx) se sacaron midiendo el esqueleto: delanteras 030-027 y 035-032, traseras 009-006 y
## 014-011 (las que más giran en `walk`: 26°, 34°, 46° y 22° de la cadera a la pata).
const PASO_CORTO: Dictionary = {
	# 11/10 (ajustado con Pablo en el laboratorio LabGato3D): [rol, factor delanteras, factor traseras, factor resto, huesos delanteros,
	# huesos traseros, factor propio por hueso (opcional), extras (opcional)]. «Resto» = columna, cola, cabeza... (todo hueso con rotación que no sea de pata).
	"gato_guardabosques": ["walk", 0.23, 0.53, 0.50,
		["Bone_030", "Bone_029", "Bone_028", "Bone_027", "Bone_035", "Bone_034", "Bone_033", "Bone_032"],
		["Bone_009", "Bone_008", "Bone_007", "Bone_006", "Bone_014", "Bone_013", "Bone_012", "Bone_011"],
		# Factor propio por hueso: pisa al del grupo. Articulaciones de las patas a 0,35 (con factores bajos quedaban rígidas como palos);
		# cuello (025) y cabeza (024) a 0,25 para que la cabeza vaya estable (tutorial de Rusty Animator, «cat walk cycle»).
		{"Bone_029": 0.35, "Bone_034": 0.35, "Bone_028": 0.35, "Bone_033": 0.35,
		"Bone_008": 0.35, "Bone_013": 0.35, "Bone_007": 0.35, "Bone_012": 0.35, "Bone_025": 0.25, "Bone_024": 0.25},
		# Extras (11/10, «lockeado» por Pablo en LabGato3D; los números salen de allí, ver lab_gato_3d.gd):
		# · vaiven: grados que la articulación se DOBLA de más y vuelve, una vez por ciclo, con el máximo cuando su pie va por el aire
		#   (como en el vídeo de referencia: la muñeca se pliega al levantar la mano). Codo 028/033, muñeca 027/032, corvejón 007/012.
		# · eje: eje (espacio del padre) en que ese hueso dobla, medido; las dos patas de cada par van en espejo. Sin entrada = X.
		# · fase: momento del ciclo en que el pie de esa pata está más alto (medido en el clip walk).
		# · cola / retraso_cola: cada hueso de la cola, de la base a la punta, va retraso_cola (fracción del ciclo) más tarde que el anterior.
		{"vaiven": {"Bone_027": 35.0, "Bone_032": 35.0, "Bone_028": 15.0, "Bone_033": 15.0, "Bone_007": 25.0, "Bone_012": 25.0},
		"eje": {"Bone_028": Vector3(-29.1, 0.0, 9.1), "Bone_033": Vector3(-17.5, 0.0, 21.1), "Bone_032": Vector3(-2.4, 0.0, 28.4),
			"Bone_027": Vector3(-24.2, 0.0, 17.1), "Bone_007": Vector3(-28.9, 0.0, 9.0), "Bone_012": Vector3(-29.6, 0.0, 3.1)},
		"fase": {"Bone_028": 0.25, "Bone_027": 0.25, "Bone_012": 0.25, "Bone_033": 0.72, "Bone_032": 0.72, "Bone_007": 0.72},
		"cola": ["Bone_023", "Bone_022", "Bone_021", "Bone_020", "Bone_019", "Bone_018", "Bone_017", "Bone_016", "Bone_015"],
		"retraso_cola": 0.03}],
}

## Velocidad del clip por personaje (se multiplica por la de VEL_CLIP): id -> {clip: factor}. El gato anda a 0,27: con los pasos tan
## cortos de PASO_CORTO, a velocidad normal movía las patas demasiado deprisa para lo poco que avanzan.
## goblin_asesino: (28/10) ya no lleva factor aquí: el clip de andar de los goblins va a la velocidad que pide el suelo (Combate3D.ZANCADA_GOBLIN), sin patinar.
## jugadora_base roll 1.3 (5/11): la voltereta de Mixamo (Stand_To_Roll, 2,37 s) dura 0,91 s a ×2,6, lo mismo que la de la elfa (RollDodge 1,83 s a ×2); Jugador3D la recorta a 1,0 s como mucho.
const VEL_CLIP_PJ: Dictionary = {"gato_guardabosques": {"walk": 0.405}, "lince": {"walk": 0.5}, "gatipedro": {"walk": 0.5}, "golem_piedra": {"walk": 1.4}, "jugadora_base": {"walk": 1.6, "run": 1.2, "roll": 1.3}, "jugadora_intermedia": {"walk": 1.6 / ZANCADA_ANDAR_INT * RITMO_ANDAR_INT, "run": 1.2, "roll": 1.3}}   # 11/10: 0,27 en el laboratorio; Pablo pidió +50 % (con VEL_GATO igual, para que no patine)


## Factor de zancada por personaje y clip (12/10, Pablo con LabHumanoide3D): id -> {clip: {grupo: factor}}. Cada hueso del grupo gira solo
## `factor` de lo que se aleja de su postura media del ciclo (media.slerp(original, factor)): 1 = el clip tal cual, 0 = quieto. Los grupos se
## deducen del esqueleto: lo que cuelga de un UpLeg es «piernas», de un Shoulder «brazos», lo demás «resto». Es la misma cuenta del
## laboratorio, y se aplica ANTES de CORRECCION_POSTURA (el giro fijo va encima, como allí). El nombre del clip es el del GLB (exacto).
const FACTOR_ZANCADA: Dictionary = {
	"woodland_wanderer": {"Walking": {"brazos": 0.44}},
	# 10/11 (Pablo, LabHumanoide3D): el portador de la cruz mueve algo más los brazos al andar (su «Walking» es el Spear_Walk).
	"santa_compana_cruz": {"Walking": {"brazos": 1.26}},
	# 3/12 (Pablo, jugadora nueva: «revisa el paso, quizás es muy amplio; haz que las piernas lleguen un poco menos lejos; cuando corre la distancia de paso
	# está bien»): solo al andar. Con pasos más cortos el clip va más deprisa en VEL_CLIP_PJ (1,6 / ZANCADA_ANDAR_INT) para que los pies no patinen.
	"jugadora_intermedia": {"walk": {"piernas": ZANCADA_ANDAR_INT}},
}
## Medido con herramientas/sonda_zancada_intermedia.gd: con 0,82 el muslo abría 51,8° en el ciclo y entre los pies había un 7 % menos que antes (poco).
const ZANCADA_ANDAR_INT: float = 0.78
## 15/12/2026 (Pablo: «haría la animación de andar algo más lenta en general, los movimientos son muy acelerados»): con la zancada corta el clip iba a ×2,05
## (un paso cada 0,25 s). Este factor lo frena sin tocar la velocidad a la que avanza ni el largo del paso; los pies patinan lo que el clip ya no cubre.
## 1 = sin patinar, como antes. Primero 0,83; tras jugarlo, Pablo: «lo bajaba un 15 %» → 0,70: ×1,44, un paso cada 0,36 s, patina un 30 %.
const RITMO_ANDAR_INT: float = 0.70


func _aplicar_factor_zancada() -> void:
	if _ap == null or not FACTOR_ZANCADA.has(id):
		return
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var por_clip: Dictionary = FACTOR_ZANCADA[id]
	for clave in por_clip.keys():
		# El nombre exacto del clip o (3/12) su rol («walk»): los clips traducidos por ClipsFamilia llevan el nombre de la fuente.
		var nombre: String = String(clave) if _ap.has_animation(String(clave)) else _buscar_clip(String(clave))
		if nombre == "" or not _ap.has_animation(nombre):
			continue
		var an: Animation = _ap.get_animation(nombre)
		if an.has_meta("factor_zancada"):
			continue          # el clip es del recurso importado (compartido): una sola vez aunque haya dos instancias
		an.set_meta("factor_zancada", true)
		var factores: Dictionary = por_clip[clave]
		for t in range(an.get_track_count()):
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(t) < 2:
				continue
			var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
			var grupo: String = "resto"
			var b: int = sk.find_bone(hueso)
			while b >= 0:
				var n: String = sk.get_bone_name(b)
				if n.ends_with("UpLeg"):
					grupo = "piernas"
					break
				if n.ends_with("Shoulder"):
					grupo = "brazos"
					break
				b = sk.get_bone_parent(b)
			if not factores.has(grupo):
				continue
			var k: float = float(factores[grupo])
			var qs: Array = []
			for i in range(an.track_get_key_count(t)):
				qs.append(an.track_get_key_value(t, i))
			var q0: Quaternion = qs[0]
			var suma := Vector4.ZERO
			for q in qs:
				var qq: Quaternion = q
				if qq.dot(q0) < 0.0:
					qq = Quaternion(-qq.x, -qq.y, -qq.z, -qq.w)      # mismo giro en el otro hemisferio: para promediar bien
				suma += Vector4(qq.x, qq.y, qq.z, qq.w)
			var media: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
			for i in range(qs.size()):
				an.track_set_key_value(t, i, media.slerp(qs[i] as Quaternion, k))


## Corrección de postura por personaje (11/10, Pablo con LabGrandmaster3D): id -> {hueso: giro fijo en grados X, Y, Z}. Se aplica a
## TODOS los clips del personaje: q_nueva = giro · q_clip (giro en el espacio del hueso padre, mismo orden de ejes que Quaternion.from_euler,
## igual que el laboratorio). Arregla la postura del modelo de Meshy sin tocar el GLB, así que sobrevive a re-exportarlo.
const CORRECCION_POSTURA: Dictionary = {
	# 3/12 (Pablo, panel del LabHumanoide3D en modo «como el juego», todos los clips): la jugadora nueva endereza levemente la cabeza.
	"jugadora_intermedia": {
		"mixamorig_Head": Vector3(-6.5, 0.0, 0.0),
	},
	# Santa Compaña (9/11, Pablo: «los brazos están muy pegados al cuerpo, tienen que estar más separados»). Medido con
	# herramientas/medidas_giro_brazo.gd sobre este esqueleto: con los brazos colgando, CUALQUIER giro del hueso Arm los levanta,
	# y el eje X es el que más los separa por grado (a 25° abre 0,111 y sube 0,119; el eje Y abre más, 0,149, pero sube 0,271).
	# 9/11: el brazo DERECHO sale del panel del LabHumanoide3D (Pablo), que es como se resolvió Marimanta. Sustituye al ajuste
	# anterior de 14° en el hombro: el giro de RightShoulder ya abre el brazo, y el del antebrazo (80,5° en Y) es el que lo dobla
	# para sostener el bastón, que es lo que no conseguí midiendo.
	"santa_compana_cruz": {
		# 10/11 (Pablo: «he tocado un poco el hombro derecho»): +38 en el panel. OJO al leer el panel: en modo «como el juego» parte
		# de CERO y va ENCIMA de esta tabla (lab_humanoide_3d.gd lo dice), así que sus números se SUMAN a los de aquí cuando son del
		# mismo eje, no los sustituyen: −70 + 38 = −32.
		"mixamorig_RightShoulder": Vector3(-32.0, 0.0, 0.0),
		"mixamorig_RightArm": Vector3(2.0, -3.0, -1.5),
		"mixamorig_RightForeArm": Vector3(18.5, 80.5, -12.0),
		"mixamorig_RightHand": Vector3(12.0, 0.0, -0.5),
		"mixamorig_LeftArm": Vector3(14.0, 0.0, 0.0),
	},
	# 9/11: el de la vela también sale del panel del LabHumanoide3D (Pablo), con la postura de «sostener una bandera». El brazo
	# derecho se abre desde el HOMBRO (RightShoulder −37,5) y el codo solo lo acompaña (−5): medido con medidas_giro_brazo.gd,
	# en este esqueleto NINGÚN eje del antebrazo sube la mano más de 0,015 a 25°, así que el codo no es donde hay que tocar y
	# mis intentos de doblarlo (RightArm −30, codo +22 en X) no valían.
	"santa_compana_vela": {
		"mixamorig_LeftShoulder": Vector3(17.0, 0.0, -2.0),
		"mixamorig_RightShoulder": Vector3(-37.5, 0.0, 0.0),
		"mixamorig_RightForeArm": Vector3(-5.0, 0.0, 0.0),
	},
	"woodland_wanderer": {
		"mixamorig_LeftShoulder": Vector3(0.0, 19.0, 0.0),
		"mixamorig_LeftHand": Vector3(0.0, 0.0, 31.5),
		"mixamorig_RightArm": Vector3(4.5, 12.0, -3.5),
		"mixamorig_RightHand": Vector3(0.0, -25.0, -35.0),
		"mixamorig_RightShoulder": Vector3(0.0, -12.5, -0.5),
	},
	"grandmaster": {
		"mixamorig_LeftUpLeg": Vector3(7.0, 0.0, 0.0),
		"mixamorig_LeftLeg": Vector3(4.0, 8.5, 0.0),
		"mixamorig_LeftToeBase": Vector3(22.5, 0.0, -18.5),
		"mixamorig_RightFoot": Vector3(28.0, 0.0, 35.0),
		"mixamorig_RightToeBase": Vector3(13.5, 1.0, 32.0),
		"mixamorig_RightToe_End": Vector3(0.0, 0.0, 14.5),
	},
	# Marimanta (5/11, Pablo con LabHumanoide3D en modo juego, Idle_02): la mano derecha girada para que el puño agarre el bastón de frente.
	"marimanta": {
		"mixamorig_RightHand": Vector3(-3.5, -11.5, -40.5),
		"mixamorig_RightHandThumb2": Vector3(1.5, 4.0, 0.0),
		"mixamorig_RightHandIndex2": Vector3(0.0, 0.5, 0.0),
	},
}


func _corregir_postura() -> void:
	if _ap == null or not CORRECCION_POSTURA.has(id):
		return
	var giros: Dictionary = CORRECCION_POSTURA[id]
	for nombre in _ap.get_animation_list():
		var an: Animation = _ap.get_animation(nombre)
		if an.has_meta("postura_corregida"):
			continue          # el clip es del recurso importado (compartido): una sola vez aunque haya dos instancias
		an.set_meta("postura_corregida", true)
		for t in range(an.get_track_count()):
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
			if not giros.has(hueso):
				continue
			var g: Vector3 = giros[hueso]
			var extra: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))
			for i in range(an.track_get_key_count(t)):
				an.track_set_key_value(t, i, extra * (an.track_get_key_value(t, i) as Quaternion))


## 15/12 (Pablo: «hay cabeceos poco naturales» → «sí, suavízalos»): CABEZA MÁS QUIETA AL ANDAR Y AL CORRER. Medido con herramientas/medir_cabeza_marcha.gd: andando
## la cabeza cabeceaba 5,6° en cada paso y corriendo iba a 17–22° de como va quieta (y al arrancar o parar recorría esos 20° en pocos fotogramas); con la capucha
## grande se nota mucho. Aquí la cabeza de los clips `walk` y `run` se acerca a como va en `idle`, medida RESPECTO AL CUERPO (no respecto al cuello: amortiguar
## el giro local quita la compensación del vaivén del tronco y la cabeza oscila más de lado; probado): en cada clave, el giro de la cabeza visto desde la raíz
## del esqueleto queda a CALMA_CABEZA del camino entre el de quieta (0) y el del clip (1), y de ahí se despeja el giro local. Solo los personajes de la tabla.
const CALMA_CABEZA: Dictionary = {"jugadora_intermedia": 0.4}

func _calmar_cabeza() -> void:
	if _ap == null or _modelo == null or not CALMA_CABEZA.has(id):
		return
	var k: float = float(CALMA_CABEZA[id])
	var quieta: String = _buscar_clip("idle")
	var sks: Array = _modelo.find_children("*", "Skeleton3D", true, false)
	if quieta == "" or sks.is_empty():
		return
	var sk: Skeleton3D = sks[0]
	var cabeza: int = -1
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).ends_with("Head"):
			cabeza = b
	if cabeza < 0 or sk.get_bone_parent(cabeza) < 0:
		return
	var cadena: Array = []                       # de la raíz al padre de la cabeza
	var h: int = sk.get_bone_parent(cabeza)
	while h >= 0:
		cadena.push_front(h)
		h = sk.get_bone_parent(h)
	# El giro de la cabeza en idle visto desde la raíz (medio).
	var an_q: Animation = _ap.get_animation(quieta)
	var pistas_q: Dictionary = _pistas_giro(an_q, sk)
	var q0: Quaternion = _giro_cadena(an_q, pistas_q, sk, cadena, 0.0) * _giro_hueso(an_q, pistas_q, sk, cabeza, 0.0)
	var suma := Vector4(q0.x, q0.y, q0.z, q0.w)
	for i in range(1, 16):
		var t: float = an_q.length * float(i) / 16.0
		var q: Quaternion = _giro_cadena(an_q, pistas_q, sk, cadena, t) * _giro_hueso(an_q, pistas_q, sk, cabeza, t)
		if q.dot(q0) < 0.0:
			q = -q
		suma += Vector4(q.x, q.y, q.z, q.w)
	var ref: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
	for rol in ["walk", "run"]:
		var clip: String = _buscar_clip(rol)
		if clip == "" or clip == quieta:
			continue
		var an: Animation = _ap.get_animation(clip)
		if an.has_meta("cabeza_calmada"):
			continue          # el clip es un recurso compartido: una sola vez
		an.set_meta("cabeza_calmada", true)
		var pistas: Dictionary = _pistas_giro(an, sk)
		if not pistas.has(cabeza):
			continue
		var pt: int = pistas[cabeza]
		var nuevas: Array = []
		for i in range(an.track_get_key_count(pt)):
			var t: float = an.track_get_key_time(pt, i)
			var padre: Quaternion = _giro_cadena(an, pistas, sk, cadena, t)
			var mundo: Quaternion = padre * (an.track_get_key_value(pt, i) as Quaternion)
			nuevas.append((padre.inverse() * ref.slerp(mundo, k)).normalized())
		for i in range(nuevas.size()):
			an.track_set_key_value(pt, i, nuevas[i])


## {hueso: pista} de las pistas de giro de `an` que mueven huesos de `sk`.
func _pistas_giro(an: Animation, sk: Skeleton3D) -> Dictionary:
	var r: Dictionary = {}
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and an.track_get_key_count(t) > 0:
			var b: int = sk.find_bone(str(an.track_get_path(t)).get_slice(":", 1))
			if b >= 0:
				r[b] = t
	return r


func _giro_hueso(an: Animation, pistas: Dictionary, sk: Skeleton3D, hueso: int, t: float) -> Quaternion:
	if pistas.has(hueso):
		return an.rotation_track_interpolate(pistas[hueso], t)
	return sk.get_bone_rest(hueso).basis.get_rotation_quaternion()


func _giro_cadena(an: Animation, pistas: Dictionary, sk: Skeleton3D, cadena: Array, t: float) -> Quaternion:
	var q := Quaternion.IDENTITY
	for b in cadena:
		q = q * _giro_hueso(an, pistas, sk, b, t)
	return q


func _acortar_paso() -> void:
	if _ap == null or not PASO_CORTO.has(id):
		return
	var d: Array = PASO_CORTO[id]
	var clip: String = _buscar_clip(String(d[0]))
	if clip == "":
		return
	var an: Animation = _ap.get_animation(clip)
	if an.has_meta("paso_acortado"):
		return          # el clip es del recurso importado (compartido): una sola vez aunque haya dos gatos
	an.set_meta("paso_acortado", true)
	var k_del: float = float(d[1])
	var k_tras: float = float(d[2])
	var k_resto: float = float(d[3])
	var huesos_del: Array = d[4]
	var huesos_tras: Array = d[5]
	var k_hueso: Dictionary = d[6] if d.size() > 6 else {}
	var extra: Dictionary = d[7] if d.size() > 7 else {}
	var vaiven: Dictionary = extra.get("vaiven", {})
	var cola: Array = extra.get("cola", [])
	var L: float = an.length
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(t) < 2:
			continue
		var hueso: String = str(an.track_get_path(t)).get_slice(":", 1)
		var k: float = k_resto
		if huesos_del.has(hueso):
			k = k_del
		elif huesos_tras.has(hueso):
			k = k_tras
		k = float(k_hueso.get(hueso, k))
		var n: int = an.track_get_key_count(t)
		var q0: Quaternion = an.track_get_key_value(t, 0)
		var suma := Vector4.ZERO
		for i in range(n):
			var q: Quaternion = an.track_get_key_value(t, i)
			if q.dot(q0) < 0.0:
				q = Quaternion(-q.x, -q.y, -q.z, -q.w)      # el mismo giro en el otro hemisferio: para promediar bien
			suma += Vector4(q.x, q.y, q.z, q.w)
		var media: Quaternion = Quaternion(suma.x, suma.y, suma.z, suma.w).normalized()
		var vals: Array = []
		for i in range(n):
			var q2: Quaternion = an.track_get_key_value(t, i)
			vals.append(media.slerp(q2, k))
		if vaiven.has(hueso):
			var amp: float = deg_to_rad(float(vaiven[hueso]))
			var eje: Vector3 = (extra.get("eje", {}) as Dictionary).get(hueso, Vector3.RIGHT)
			var fase: float = float((extra.get("fase", {}) as Dictionary).get(hueso, 0.0))
			for i in range(n):
				var ph: float = TAU * (an.track_get_key_time(t, i) / L - fase)
				vals[i] = Quaternion(eje.normalized(), amp * cos(ph)) * (vals[i] as Quaternion)
		var ic: int = cola.find(hueso)
		var retraso: float = float(extra.get("retraso_cola", 0.0)) * float(ic + 1) * L if ic >= 0 else 0.0
		for i in range(n):
			var nuevo: Quaternion = vals[i]
			if retraso > 0.0:
				nuevo = _muestrear_bucle(an, t, vals, an.track_get_key_time(t, i) - retraso)
			an.track_set_key_value(t, i, nuevo)


## Valor de la pista `t` (con valores `vals` en sus claves) en `tiempo`, dando la vuelta al ciclo (para retrasar la cola sin cortes).
func _muestrear_bucle(an: Animation, t: int, vals: Array, tiempo: float) -> Quaternion:
	var L: float = an.length
	tiempo = fposmod(tiempo, L)
	var n: int = vals.size()
	for i in range(n):
		var t0: float = an.track_get_key_time(t, i)
		var j: int = (i + 1) % n
		var t1: float = an.track_get_key_time(t, j) if j > 0 else an.track_get_key_time(t, 0) + L
		var tt: float = tiempo if tiempo >= t0 else tiempo + L
		if tt >= t0 and tt <= t1:
			return (vals[i] as Quaternion).slerp(vals[j], (tt - t0) / maxf(t1 - t0, 0.00001))
	return vals[0]


## ===================================================================================================================================
##  SER EMPUJADO Y LEVANTARSE (22/10): dos clips de otros GLB (Mixamo, los mismos 28 huesos con los mismos nombres que los goblins).
##    · goblin_behit_flyup.glb · «BeHit_FlyUp», 1,5 s: sale despedido hacia atrás y acaba tumbado. Rol `empujado`.
##    · goblin_stand_up.glb · «Stand_Up1», 8,27 s: se levanta del suelo. Se recorta al tramo útil y se acelera. Rol `levantarse`.
##  No se duplica ningún archivo: al cargar un goblin se LEEN esos GLB (una vez por sesión, en `_fuentes`) y se vuelcan a la librería del AnimationPlayer
##  del goblin como dos animaciones nuevas, «Empujado» y «Levantarse», ya remuestreadas a 30 fps. Qué se trae:
##    · TODAS las pistas de ROTACIÓN (los clips solo traen rotación en los huesos + traslación en la cadera: ninguna otra traslación que descartar).
##    · La traslación de la CADERA, reescrita: x/z fijas (en la posición de reposo de su Idle: el empuje horizontal lo pone el juego) y la y
##      reescalada (ver `_construir_clip`).
## ===================================================================================================================================
const FUENTE_EMPUJADO: String = "res://arte/modelos/goblin_behit_flyup.glb"
const FUENTE_LEVANTARSE: String = "res://arte/modelos/goblin_stand_up.glb"
const CLIP_FUENTE_EMPUJADO: String = "BeHit_FlyUp"
const CLIP_FUENTE_LEVANTARSE: String = "Stand_Up1"
const ANIM_EMPUJADO: String = "Empujado"
const ANIM_LEVANTARSE: String = "Levantarse"
## Modelos (GLB) de goblin que admiten los dos clips (comparten esqueleto Mixamo de 28 huesos).
## goblin_asesino (22/10): su esqueleto Mixamo tiene 65 huesos y otra pose de reposo; los dos clips se le traducen con ClipsFamilia (`_fuente_empuje`).
const MODELOS_EMPUJABLES: Array = ["goblin_warrior_chibi", "goblin_tapadero", "goblin_archer_chibi", "goblin_asesino", "goblin_chaman_rig"]
## Cuánto de alto vuela la cadera respecto al clip original (1 = como en el clip: sube ~0,75 alturas del modelo, o sea lo mismo en proporción
## al goblin del juego, que es el modelo escalado). Se aplica a la subida medida desde la cadera de pie.
const EMPUJADO_ESCALA_VUELO: float = 1.0
## Tramo útil de Stand_Up1 (s del clip original): de 0 a ~1,7 s está tumbado sin moverse y de ~6,4 s a 8,27 s ya está de pie quieto.
## Se reproduce a LEVANTARSE_VEL × (4,7 s / 4 = ~1,2 s).
const LEVANTARSE_DESDE: float = 1.7
const LEVANTARSE_HASTA: float = 6.4
const LEVANTARSE_VEL: float = 4.0
const EMPUJADO_FPS: float = 30.0
## Alto (u, tal como viene) de los modelos de goblin de Meshy de los que salen los clips de empujado y levantarse.
const ALTO_MODELO_GOBLIN_FUENTE: float = 1.7
## Suelo mínimo (altura del hueso más bajo, en unidades del modelo) del cuerpo tumbado: el de su pose de muerte, pero nunca por debajo de esto. El del arquero (Dead) queda ~0,08 más abajo
## que el del guerrero (Die) y al tumbarse el torso se hundía en el suelo (medido en capturas).
const EMPUJADO_SUELO_MIN: float = -0.10

static var _fuentes: Dictionary = {}              ## ruta+clip -> Animation leída del GLB origen (una vez por sesión)
var _cadera_de_pie: Transform3D = Transform3D.IDENTITY   ## pose de la cadera en espacio de esqueleto con el Idle (referencia del escudo)
var _poses_de_pie: Array = []                     ## pose de TODOS los huesos con el Idle (espacio de esqueleto)
var _hueso_cadera: int = -1
var _sk_empuje: Skeleton3D = null


static func admite_empujado(p_id: String) -> bool:
	return MODELOS_EMPUJABLES.has(glb_de(p_id))


## ¿Trae este personaje los clips de empujado y levantarse (y su árbol los admite)?
func tiene_empujado() -> bool:
	return duracion("empujado") > 0.0 and duracion("levantarse") > 0.0


static func _animacion_fuente(ruta: String, nombre: String) -> Animation:
	var k: String = ruta + "|" + nombre
	if _fuentes.has(k):
		return _fuentes[k] as Animation
	var an: Animation = null
	if ResourceLoader.exists(ruta):
		var sc: PackedScene = load(ruta) as PackedScene
		if sc != null:
			var n: Node = sc.instantiate()
			var aps: Array[Node] = n.find_children("*", "AnimationPlayer", true, false)
			if not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation(nombre):
				an = (aps[0] as AnimationPlayer).get_animation(nombre).duplicate() as Animation
			n.free()
	_fuentes[k] = an
	return an


## El clip de empujado/levantarse para ESTE personaje: tal cual si comparte rig con los GLB de origen (los goblins de 28 huesos) o traducido a su esqueleto
## con ClipsFamilia si es de otra familia de reposo (goblin_asesino). Null si no se puede.
func _fuente_empuje(ruta: String, nombre: String) -> Animation:
	if ClipsFamilia.tiene_fuente(glb_de(id)):
		var sk: Skeleton3D = _esqueleto()
		# El vuelo se escala con la relación de ALTURAS DE MODELO (no la de cadera: las piernas del asesino son más largas en proporción), para que suba lo mismo en proporción.
		return ClipsFamilia.traducir_clip(glb_de(id), ruta, nombre, _modelo, sk, alto_modelo() / ALTO_MODELO_GOBLIN_FUENTE) if sk != null else null
	return _animacion_fuente(ruta, nombre)


## Rotaciones por hueso de `an` en `t` (nombre de hueso -> Quaternion).
static func _rots_en(an: Animation, t: float) -> Dictionary:
	var r: Dictionary = {}
	for i in range(an.get_track_count()):
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			r[String(an.track_get_path(i)).get_slice(":", 1)] = an.rotation_track_interpolate(i, t)
	return r


static func _pista_cadera(an: Animation) -> int:
	for i in range(an.get_track_count()):
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).to_lower().ends_with("hips"):
			return i
	return -1


## Cinemática directa: pose de cada hueso en espacio de esqueleto con las rotaciones `rots` (los huesos sin pista se quedan en reposo) y la cadera en `pos_cadera`.
func _fk(rots: Dictionary, pos_cadera: Vector3) -> Array:
	var n: int = _sk_empuje.get_bone_count()
	var g: Array = []
	g.resize(n)
	for i in range(n):
		var r: Transform3D = _sk_empuje.get_bone_rest(i)
		var nom: String = _sk_empuje.get_bone_name(i)
		var b: Basis = Basis(rots[nom] as Quaternion) if rots.has(nom) else r.basis
		var o: Vector3 = pos_cadera if i == _hueso_cadera else r.origin
		var loc := Transform3D(b, o)
		var p: int = _sk_empuje.get_bone_parent(i)
		g[i] = loc if p < 0 else (g[p] as Transform3D) * loc
	return g


## Lo más bajo que queda ningún hueso respecto a la cadera (<= 0 cuando está de pie; ~ −0,05 tumbado).
func _bajo_cadera(rots: Dictionary) -> float:
	var g: Array = _fk(rots, Vector3.ZERO)
	var mn: float = 0.0
	var h: float = (g[_hueso_cadera] as Transform3D).origin.y
	for t in g:
		mn = minf(mn, (t as Transform3D).origin.y - h)
	return mn


func _preparar_empujado() -> void:
	if _ap == null or not admite_empujado(id):
		return
	if _ap.has_animation(ANIM_EMPUJADO) and _ap.has_animation(ANIM_LEVANTARSE):
		_enganchar_sk_empuje()
		return
	var idle_n: String = _buscar_clip("idle")
	var muerte_n: String = _buscar_clip("death")
	var fly: Animation = _fuente_empuje(FUENTE_EMPUJADO, CLIP_FUENTE_EMPUJADO)
	var up: Animation = _fuente_empuje(FUENTE_LEVANTARSE, CLIP_FUENTE_LEVANTARSE)
	if idle_n == "" or muerte_n == "" or fly == null or up == null or not _enganchar_sk_empuje():
		push_warning("Pj3D[%s]: no se pudieron traer los clips de empujado y levantarse" % id)
		return
	var idle: Animation = _ap.get_animation(idle_n)
	var muerte: Animation = _ap.get_animation(muerte_n)
	var t_i: int = _pista_cadera(idle)
	var t_m: int = _pista_cadera(muerte)
	var t_f: int = _pista_cadera(fly)
	var t_u: int = _pista_cadera(up)
	if t_i < 0 or t_m < 0 or t_f < 0 or t_u < 0:
		return
	# De pie: la cadera del Idle (su altura y su x/z). El suelo del cuerpo TUMBADO: lo más bajo que llega ningún hueso en la pose final de SU clip de
	# muerte (la que ya se da por buena sobre el suelo): ningún hueso del empujado ni del levantarse baja de ahí.
	var p_idle: Vector3 = idle.track_get_key_value(t_i, 0)
	var rots_idle: Dictionary = _rots_en(idle, 0.0)
	_poses_de_pie = _fk(rots_idle, p_idle)
	_cadera_de_pie = _poses_de_pie[_hueso_cadera]
	var rots_m: Dictionary = _rots_en(muerte, muerte.length)
	var p_m: Vector3 = muerte.track_get_key_value(t_m, muerte.track_get_key_count(t_m) - 1)
	var suelo: float = maxf(p_m.y + _bajo_cadera(rots_m), EMPUJADO_SUELO_MIN)
	var xz := Vector2(p_idle.x, p_idle.z)
	# Empujado: la cadera sale con el pie más bajo a la misma altura que el del Idle y sube EMPUJADO_ESCALA_VUELO × lo que sube en el clip.
	var y_ini: float = p_idle.y + _bajo_cadera(rots_idle) - _bajo_cadera(_rots_en(fly, 0.0))
	var r1: Array = _construir_clip(fly, t_f, 0.0, fly.length, 1.0, y_ini, EMPUJADO_ESCALA_VUELO, suelo, xz)
	# Levantarse: empieza donde acabó el empujado y acaba con la cadera a la altura del Idle (la subida del clip, escalada para que case).
	var y_u0: float = (up.position_track_interpolate(t_u, LEVANTARSE_DESDE)).y
	var y_u1: float = (up.position_track_interpolate(t_u, LEVANTARSE_HASTA)).y
	var k: float = (p_idle.y - float(r1[1])) / maxf(y_u1 - y_u0, 0.001)
	var r2: Array = _construir_clip(up, t_u, LEVANTARSE_DESDE, LEVANTARSE_HASTA, LEVANTARSE_VEL, float(r1[1]), k, suelo, xz)
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(ANIM_EMPUJADO, r1[0] as Animation)
	lib.add_animation(ANIM_LEVANTARSE, r2[0] as Animation)


func _enganchar_sk_empuje() -> bool:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return false
	_sk_empuje = sks[0] as Skeleton3D
	_hueso_cadera = _sk_empuje.find_bone("mixamorig_Hips")
	if _hueso_cadera < 0:
		return false
	if _cadera_de_pie == Transform3D.IDENTITY and _ap != null:
		var idle_n: String = _buscar_clip("idle")
		if idle_n != "":
			var idle: Animation = _ap.get_animation(idle_n)
			var t_i: int = _pista_cadera(idle)
			if t_i >= 0:
				_poses_de_pie = _fk(_rots_en(idle, 0.0), idle.track_get_key_value(t_i, 0))
				_cadera_de_pie = _poses_de_pie[_hueso_cadera]
	return true


## Remuestrea `src` (tramo `desde`..`hasta`, `vel` veces más deprisa) a EMPUJADO_FPS con las pistas de rotación y la cadera reescrita:
## x/z = `xz`; y = `y_ini + (y_clip(t) − y_clip(desde)) × k`, y nunca más baja de lo que deja un hueso por debajo de `suelo` (ni el cuerpo tumbado ni la cabeza
## de camino al suelo se hunden). Devuelve [Animation, y de la cadera en el último fotograma].
func _construir_clip(src: Animation, t_cad: int, desde: float, hasta: float, vel: float, y_ini: float, k: float, suelo: float, xz: Vector2) -> Array:
	var dur: float = (hasta - desde) / vel
	var n: int = maxi(int(ceil(dur * EMPUJADO_FPS)), 2)
	var dest := Animation.new()
	dest.length = dur
	dest.loop_mode = Animation.LOOP_NONE
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(_sk_empuje)) + ":"
	var pistas: Dictionary = {}                          # hueso -> índice de pista destino
	var origen: Dictionary = {}                          # hueso -> índice de pista origen
	for i in range(src.get_track_count()):
		if src.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var nom: String = String(src.track_get_path(i)).get_slice(":", 1)
		if _sk_empuje.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(Animation.TYPE_ROTATION_3D)
		dest.track_set_path(d, NodePath(prefijo + nom))
		pistas[nom] = d
		origen[nom] = i
	var t_pos: int = dest.add_track(Animation.TYPE_POSITION_3D)
	dest.track_set_path(t_pos, NodePath(prefijo + _sk_empuje.get_bone_name(_hueso_cadera)))
	var y0: float = src.position_track_interpolate(t_cad, desde).y
	var y_fin: float = y_ini
	for f in range(n + 1):
		var u: float = dur * float(f) / float(n)
		var ts: float = desde + (hasta - desde) * float(f) / float(n)
		var rots: Dictionary = {}
		for nom in pistas.keys():
			var q: Quaternion = src.rotation_track_interpolate(int(origen[nom]), ts)
			rots[nom] = q
			dest.rotation_track_insert_key(int(pistas[nom]), u, q)
		var y: float = y_ini + (src.position_track_interpolate(t_cad, ts).y - y0) * k
		y = maxf(y, suelo - _bajo_cadera(rots))
		dest.position_track_insert_key(t_pos, u, Vector3(xz.x, y, xz.y))
		y_fin = y
	return [dest, y_fin]


## Transformadas MUNDIALES de la cadera: [actual, de pie]. Su cociente es cómo se ha movido el cuerpo (lo usa el escudo para ir con él mientras vuela).
## Vacío si el personaje no tiene esqueleto.
func cadera_mundo() -> Array:
	if _sk_empuje == null or _hueso_cadera < 0 or not _sk_empuje.is_inside_tree():
		return []
	var w: Transform3D = _sk_empuje.global_transform
	return [w * _sk_empuje.get_bone_global_pose(_hueso_cadera), w * _cadera_de_pie]


## Lo mismo para cualquier hueso (p. ej. el antebrazo que lleva el escudo): [transformada mundial ahora, transformada mundial de pie]. Vacío si no existe.
func hueso_mundo(hueso: String) -> Array:
	if _sk_empuje == null or not _sk_empuje.is_inside_tree() or _poses_de_pie.is_empty():
		return []
	var h: int = _sk_empuje.find_bone(hueso)
	if h < 0:
		return []
	var w: Transform3D = _sk_empuje.global_transform
	return [w * _sk_empuje.get_bone_global_pose(h), w * (_poses_de_pie[h] as Transform3D)]


## Transformada MUNDIAL de `hueso` AHORA MISMO (la escala del modelo va dentro de su base), o null si no hay esqueleto o hueso. A diferencia de `hueso_mundo` no necesita
## la pose de pie: sirve para colgarle algo a mano cada fotograma (el escudo del goblin). `hueso` = nombre completo o el final (`LeftForeArm`).
func hueso_ahora(hueso: String) -> Variant:
	if _sk_ahora == null or not is_instance_valid(_sk_ahora):
		_sk_ahora = _esqueleto()
		_huesos_ahora.clear()
	var sk: Skeleton3D = _sk_ahora
	if sk == null or not sk.is_inside_tree():
		return null
	if not _huesos_ahora.has(hueso):
		var h0: int = sk.find_bone(hueso)
		_huesos_ahora[hueso] = h0 if h0 >= 0 else Equipo3D._hueso(sk, hueso)
	var h: int = int(_huesos_ahora[hueso])
	if h < 0:
		return null
	return sk.global_transform * sk.get_bone_global_pose(h)


## La primera pieza de equipo puesta con ese id (null si no la lleva). 9/12: para el Brazal del Resguardo, que Guardia enciende.
func pieza_equipo(pieza: String) -> Node3D:
	for p in _equipo:
		if is_instance_valid(p) and String(p.get_meta("equipo_id", "")) == pieza:
			return p
	return null


## Muestra u oculta la pieza de equipo `pieza` (el id de `Equipo3D.EQUIPO`: «escudo», «garrote»…). Devuelve cuántas cambió. Lo usa el escudo del goblin (`Escudo3D`)
## para que el de adorno del brazo no se duplique con el de verdad.
func poner_equipo_visible(pieza: String, visible_: bool) -> int:
	var n: int = 0
	for p in _equipo:
		if is_instance_valid(p) and String(p.get_meta("equipo_id", "")) == pieza:
			p.visible = visible_
			n += 1
	return n


## ===================================================================================================================================
##  MANO QUEMADA (22/10): el clip del goblin que se sacude la mano del escudo cuando se le consume ardiendo (`Escudo3D._quemar_mano`, diario 239).
##  NO hay ningún clip así en los GLB de goblins (ni en arte/meshy/: se miraron los nombres) y no se trae ninguno de fuera: se CONSTRUYE POR CÓDIGO sobre el
##  Idle del propio goblin, como Empujado/Levantarse (misma librería, remuestreado a 30 fps): todas las pistas del Idle tal cual y, encima, la pose del brazo
##  que lleva el escudo (se alza, se dobla el codo, la mano se agita) y un encogimiento del torso. Dura MANO_QUEMADA_DUR = `Escudo3D.T_MANO_QUEMADA`.
## ===================================================================================================================================
const ANIM_MANO_QUEMADA: String = "ManoQuemada"
const MANO_QUEMADA_DUR: float = 1.2
const MANO_QUEMADA_HZ: float = 9.0              ## sacudidas por segundo de la mano
const MANO_QUEMADA_SUBE: float = 0.12           ## fracción del clip que tarda en llegar a la pose (el pinchazo de dolor es rápido)
const MANO_QUEMADA_BAJA: float = 0.8            ## fracción del clip desde la que vuelve a la pose del Idle (el aturdimiento acaba en reposo)
const MANO_QUEMADA_APAGA: float = 0.35          ## cuánto se apaga la sacudida a lo largo del clip (0 = igual, 1 = acaba quieta)
## Hueso -> [eje local, grados de la POSTURA (se llega a ella y se mantiene), grados de la SACUDIDA (oscila con MANO_QUEMADA_HZ)].
const MANO_QUEMADA_HUESOS: Dictionary = {
	"mixamorig_LeftArm": [Vector3(0.0, 0.0, 1.0), 40.0, 8.0],
	"mixamorig_LeftForeArm": [Vector3(1.0, 0.0, 0.0), -70.0, 10.0],
	"mixamorig_LeftHand": [Vector3(0.0, 0.0, 1.0), 0.0, 50.0],
	"mixamorig_Spine1": [Vector3(1.0, 0.0, 0.0), 18.0, 0.0],
}


## Cuánto de la pose (0..1) hay en el instante normalizado `u` (0..1): sube rápido, se mantiene y vuelve al final.
static func envolvente_mano_quemada(u: float) -> float:
	return smoothstep(0.0, MANO_QUEMADA_SUBE, u) * (1.0 - smoothstep(MANO_QUEMADA_BAJA, 1.0, u))


## El giro (local, se multiplica por la derecha) que se le añade a `hueso` en el instante normalizado `u` del clip.
static func giro_mano_quemada(hueso: String, u: float) -> Quaternion:
	var d: Array = MANO_QUEMADA_HUESOS[hueso]
	var e: float = envolvente_mano_quemada(u)
	var sacudida: float = float(d[2]) * e * (1.0 - MANO_QUEMADA_APAGA * u) * sin(TAU * MANO_QUEMADA_HZ * MANO_QUEMADA_DUR * u)
	return Quaternion((d[0] as Vector3).normalized(), deg_to_rad(float(d[1]) * e + sacudida))


## ¿Trae este personaje el clip (construido o heredado de su GLB)?
func tiene_mano_quemada() -> bool:
	return duracion("mano_quemada") > 0.0


func _preparar_mano_quemada() -> void:
	if _ap == null or not admite_empujado(id) or _ap.has_animation(ANIM_MANO_QUEMADA):
		return
	var idle_n: String = _buscar_clip("idle")
	var sk: Skeleton3D = _esqueleto()
	if idle_n == "" or sk == null:
		return
	var idle: Animation = _ap.get_animation(idle_n)
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(sk)) + ":"
	var dest := Animation.new()
	dest.length = MANO_QUEMADA_DUR
	dest.loop_mode = Animation.LOOP_NONE
	var n: int = maxi(int(ceil(MANO_QUEMADA_DUR * EMPUJADO_FPS)), 2)
	for i in range(idle.get_track_count()):
		var tipo: int = idle.track_get_type(i)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D:
			continue
		var nom: String = String(idle.track_get_path(i)).get_slice(":", 1)
		if sk.find_bone(nom) < 0:
			continue
		var d: int = dest.add_track(tipo)
		dest.track_set_path(d, NodePath(prefijo + nom))
		for f in range(n + 1):
			var u: float = float(f) / float(n)
			var ts: float = fposmod(MANO_QUEMADA_DUR * u, maxf(idle.length, 0.001))
			if tipo == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = idle.rotation_track_interpolate(i, ts)
				if MANO_QUEMADA_HUESOS.has(nom):
					q = q * giro_mano_quemada(nom, u)
				dest.rotation_track_insert_key(d, MANO_QUEMADA_DUR * u, q)
			else:
				dest.position_track_insert_key(d, MANO_QUEMADA_DUR * u, idle.position_track_interpolate(i, ts))
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(ANIM_MANO_QUEMADA, dest)


## ===================================================================================================================================
##  ATAQUE DOBLE (22/10): el goblin asesino corta con una daga en cada mano. El clip se construye por código (AtaqueDoble) sobre la guardia de su Idle y se llama
##  «AtaqueDoble»; el rol `attack` lo encuentra por CLIPS_DE. Sus dos instantes de corte (fracción del clip) son AtaqueDoble.CORTES.
## ===================================================================================================================================
## Modelos con ataque doble construido por código.
const MODELOS_ATAQUE_DOBLE: Array = ["goblin_asesino"]
## Instantes (fracción de la duración con que se reproduce) en que sale cada golpe de un rol, para los personajes con VARIOS (Combate3D programa uno por corte).
## Los demás usan `momento_golpe` (uno solo).
## 1/12: el asesino ataca con la puñalada doble (un solo golpe, con las dos dagas a la vez); los cortes cruzados siguen en `ataque_cruzado`.
const MOMENTOS_CORTE: Dictionary = {"goblin_asesino": {"attack": PunaladaDoble.CORTES, "ataque_cruzado": AtaqueDoble.CORTES}}


func _preparar_ataque_doble() -> void:
	if _ap == null or not MODELOS_ATAQUE_DOBLE.has(glb_de(id)) or _ap.has_animation(AtaqueDoble.NOMBRE_CLIP):
		return
	var idle_n: String = _buscar_clip("idle")
	var sk: Skeleton3D = _esqueleto()
	if idle_n == "" or sk == null:
		return
	var prefijo: String = String(_ap.get_node(_ap.root_node).get_path_to(sk)) + ":"
	var lib: AnimationLibrary = _ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		_ap.add_animation_library("", lib)
	lib.add_animation(AtaqueDoble.NOMBRE_CLIP, AtaqueDoble.construir(sk, _ap.get_animation(idle_n), prefijo))
	lib.add_animation(PunaladaDoble.NOMBRE_CLIP, PunaladaDoble.construir(sk, _ap.get_animation(idle_n), prefijo))


## Fracciones de la duración del clip del rol `nombre` en que sale cada golpe (una por corte). Vacío = un solo golpe (`momento_golpe`).
func momentos_corte(nombre: String) -> Array:
	return (MOMENTOS_CORTE.get(id, {}) as Dictionary).get(nombre, []) as Array


## Quita al clip `rol` el desplazamiento horizontal de la cadera (el personaje rueda en el sitio y lo mueve el Juego). Idempotente.
func _anular_raiz(rol: String) -> void:
	if _ap == null:
		return
	var clip: String = _buscar_clip(rol)
	if clip == "":
		return
	var an: Animation = _ap.get_animation(clip)
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or an.track_get_key_count(t) < 2:
			continue
		if not str(an.track_get_path(t)).to_lower().contains("hips"):
			continue
		var p0: Vector3 = an.track_get_key_value(t, 0)
		for k in range(an.track_get_key_count(t)):
			var v: Vector3 = an.track_get_key_value(t, k)
			an.track_set_key_value(t, k, Vector3(p0.x, v.y, p0.z))


## 15/10 (DIARIO 94) · NADO: el clip `swim` (SwimForward de Meshy) viene con la cadera MUY por debajo del origen (y ≈ −0,75 en unidades del modelo,
## frente a 0,74 de pie: el cuerpo tumbado quedaba 0,5 u BAJO los pies del personaje, o sea bajo el fondo del pozo o bajo un agua casi opaca) y con la
## cadera avanzando ~4,6 unidades del modelo (≈ 2,7 u en el juego) en cada vuelta de 4,5 s: el modelo se alejaba del jugador y volvía de golpe.
## Se arregla en el propio clip, como `_anular_raiz` con la voltereta: la cadera se queda sobre el origen (el Juego mueve al personaje) y se sube hasta
## `NADO_CADERA` × la altura de su cadera de pie (0,93: tumbado, con la espalda a ras de agua cuando los pies van a `superficie − HUNDIDO`, 0,35 u).
## Idempotente (las animaciones se comparten entre instancias del mismo GLB): fija la MEDIA de y y la x/z al valor pedido, no suma.
const NADO_CADERA: float = 0.93


func _colocar_nado() -> void:
	if _ap == null:
		return
	var swim: String = _buscar_clip("swim")
	var idle: String = _buscar_clip("idle")
	if swim == "" or idle == "":
		return
	var y_pie: float = NAN
	var an_i: Animation = _ap.get_animation(idle)
	for t in range(an_i.get_track_count()):
		if an_i.track_get_type(t) == Animation.TYPE_POSITION_3D and str(an_i.track_get_path(t)).to_lower().contains("hips") \
				and an_i.track_get_key_count(t) > 0:
			y_pie = (an_i.track_get_key_value(t, 0) as Vector3).y
	if is_nan(y_pie):
		return
	var an: Animation = _ap.get_animation(swim)
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or an.track_get_key_count(t) < 2:
			continue
		if not str(an.track_get_path(t)).to_lower().contains("hips"):
			continue
		var n: int = an.track_get_key_count(t)
		var media: float = 0.0
		for k in range(n):
			media += (an.track_get_key_value(t, k) as Vector3).y
		media /= float(n)
		var dy: float = y_pie * NADO_CADERA - media
		for k in range(n):
			var v: Vector3 = an.track_get_key_value(t, k)
			an.track_set_key_value(t, k, Vector3(0.0, v.y + dy, 0.0))


## (c) BEBER: `beber(dur = 1.5)` pone la poción (50 % de su tamaño en el suelo) en la mano derecha, reproduce `stand_drink` recortado
## a la parte en que bebe (de ~2,0 s a ~6,0 s del clip, acelerado para durar `dur`) y al terminar la quita y vuelve a `idle`. El Juego
## bloquea el movimiento ese tiempo. Devuelve `dur`. Emite `bebida_terminada` al acabar.
signal bebida_terminada
const BEBER_DESDE: float = 2.0
const BEBER_HASTA: float = 6.0
var _bebiendo: bool = false


## 28/10 · C1 (golpe cuerpo a cuerpo, tecla F): la jugadora NO tiene clip de golpe propio (su rol `attack` se resuelve a «FacePunchReaction», que es un golpe RECIBIDO). Se usa el empuje a dos manos que ya
## tiene (`cast_empuje` = MageSoellCast001, el de la variación x_empuje de los cast points): el tramo en que echa las manos hacia delante, acelerado para durar `dur`. Segundos del clip a velocidad 1
## (medidos con docs/capturas/golpe/): arranca con las manos recogidas, las extiende en `GOLPE_INSTANTE` y vuelve a recogerlas. Pedir un clip propio: docs/PENDIENTES.md, sección «Pablo».
const GOLPE_ROL: String = "cast_empuje"
const GOLPE_DESDE: float = 0.7
const GOLPE_HASTA: float = 1.8
const GOLPE_INSTANTE: float = 1.3
## 26/12: con GOLPE_GRIMORIO, la jugadora empuja con el grimorio (el clip de Mid y su libro: `golpe_grimorio_3d.gd`). El impacto del clip es el fotograma 17 de 60 por
## segundo; GOLPE_MID_HASTA está puesto para que caiga en el MISMO instante del golpe que antes (`golpe_retardo` no cambia, ni la duración).
static var GOLPE_GRIMORIO: bool = true
## 26/12: las otras acciones de Mid que usa el juego (`reacciones_mid.gd`): bloqueo, guardia perfecta, encajar un golpe con el libro abierto y el aterrizaje en carrera.
static var REACCIONES_MID: bool = true
const ReaccionesMid = preload("res://jugador/reacciones_mid.gd")
var _reacciones_mid: bool = false


## Reproduce la reacción `cual` (ReaccionesMid.TABLA) en `dur` s (0 = lo suyo). Devuelve lo que dura, o 0 si está apagada o no la tiene (quien llama sigue como antes).
func reaccion_mid(cual: String, dur: float = 0.0) -> float:
	if not REACCIONES_MID or not _reacciones_mid or _arbol == null:
		return 0.0
	var r: Dictionary = ReaccionesMid.TABLA[cual]
	var largo: float = ReaccionesMid.duracion(cual)
	if dur <= 0.0:
		dur = largo
	_arbol.vel_global = 1.0
	if not _arbol.pedir(String(r["estado"]), ReaccionesMid.clip(cual), {"desde": r["desde"], "hasta": r["hasta"], "vel": largo / dur, "mezcla": r["mezcla"],
			"bucle": Animation.LOOP_NONE, "ya": true}):
		return 0.0
	animacion_actual = "mid_" + cual
	return dur
const GolpeGrimorio = preload("res://jugador/golpe_grimorio_3d.gd")
const GOLPE_MID_INSTANTE: float = 17.0 / 60.0
const GOLPE_MID_HASTA: float = GOLPE_MID_INSTANTE * (GOLPE_HASTA - GOLPE_DESDE) / (GOLPE_INSTANTE - GOLPE_DESDE)
var _golpe_grimorio: GolpeGrimorio = null


func _montar_golpe_grimorio() -> void:
	if _golpe_grimorio != null and is_instance_valid(_golpe_grimorio):
		_golpe_grimorio.queue_free()
	_golpe_grimorio = GolpeGrimorio.new()
	_golpe_grimorio.name = "GolpeGrimorio"
	add_child(_golpe_grimorio)
	if not _golpe_grimorio.preparar(self, _ap):
		_golpe_grimorio.queue_free()
		_golpe_grimorio = null


## Cuánto tarda en llegar al instante del impacto un golpe de duración total `dur` (s).
static func golpe_retardo(dur: float) -> float:
	return (GOLPE_INSTANTE - GOLPE_DESDE) / ((GOLPE_HASTA - GOLPE_DESDE) / maxf(dur, 0.05))


## Pone el clip del golpe (una vez, en `dur` s). Devuelve false si el personaje no tiene el clip o el árbol lo prohíbe.
func golpear_cuerpo(dur: float) -> bool:
	if _arbol == null:
		return false
	if GOLPE_GRIMORIO and _golpe_grimorio != null:
		_arbol.vel_global = 1.0
		if not _arbol.pedir("golpe_cuerpo", GolpeGrimorio.CLIP, {"hasta": GOLPE_MID_HASTA, "bucle": Animation.LOOP_NONE, "vel": GOLPE_MID_HASTA / maxf(dur, 0.05), "mezcla": 0.06, "ya": true}):
			return false
		animacion_actual = "golpe_cuerpo"
		_golpe_grimorio.empezar()
		return true
	var clip: String = _buscar_clip(GOLPE_ROL)
	if clip == "":
		return false
	var largo: float = _ap.get_animation(clip).length
	var vel: float = (GOLPE_HASTA - GOLPE_DESDE) / maxf(dur, 0.05)
	_arbol.vel_global = 1.0
	if not _arbol.pedir("golpe_cuerpo", clip, {"desde": GOLPE_DESDE, "hasta": minf(GOLPE_HASTA, largo), "bucle": Animation.LOOP_NONE, "vel": vel, "mezcla": 0.06, "reiniciar": true}):
		return false
	animacion_actual = "golpe_cuerpo"
	return true


func beber(dur: float = 1.5) -> float:
	if _arbol == null or _bebiendo:
		return 0.0
	var clip: String = _buscar_clip("drink")
	if clip == "":
		return 0.0
	# El tramo que bebe (2…6 s del clip) es el estado «beber», acelerado para durar `dur`. Sin bucle: al llegar a 6 s se queda ahí hasta el idle.
	if not _arbol.pedir("beber", clip, {"desde": BEBER_DESDE, "hasta": BEBER_HASTA, "bucle": Animation.LOOP_NONE,
			"vel": (BEBER_HASTA - BEBER_DESDE) / maxf(dur, 0.2), "mezcla": 0.0}):
		return 0.0
	_bebiendo = true
	equipar("pocion")
	animacion_actual = "drink"
	_arbol.vel_global = 1.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(dur)
	tw.tween_callback(func() -> void:
		_bebiendo = false
		desequipar("pocion")
		animacion_actual = ""
		jugar("idle")
		bebida_terminada.emit())
	return dur


## Cuelga una pieza de Equipo3D.pieza(id) en una mano (por defecto la derecha) a un tamaño relativo al personaje; devuelve el
## nodo. Las que ya cuelgan del esqueleto (arma, escudo, grimorio) no se tocan. `Pj3D.equipar("pocion")` = poción en la mano.
## `PIEZAS_MANO` da por id: [hueso, posición, giro en grados, alto relativo al personaje].
const PIEZAS_MANO: Dictionary = {
	"pocion": ["LeftHand", Vector3(0.0, 0.08, 0.04), Vector3(0.0, 0.0, 0.0), 0.225],
}
var _piezas_mano: Dictionary = {}


func equipar(pieza_id: String) -> Node3D:
	if _modelo == null or not PIEZAS_MANO.has(pieza_id):
		return null
	desequipar(pieza_id)
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var d: Array = PIEZAS_MANO[pieza_id]
	var h: int = Equipo3D._hueso(sk, String(d[0]))
	if h < 0:
		return null
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var at := BoneAttachment3D.new()
	at.name = "Mano_" + pieza_id
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var p: Node3D = Equipo3D.pieza(pieza_id)
	var tam_modelo: float = Equipo3D.MEDIDA_PIEZA.get(pieza_id, 0.4)
	# alto relativo: la pieza mide `tam_modelo` en unidades del goblin (1,7); se lleva a (alto rel × alto del personaje) en el mundo.
	var f: float = (float(d[3]) * maxf(alto_modelo(), 0.01)) / maxf(tam_modelo, 0.0001)
	p.position = (d[1] as Vector3) / maxf(escala, 0.0001)
	p.rotation_degrees = d[2] as Vector3
	p.scale = Vector3.ONE * f / maxf(escala, 0.0001)
	at.add_child(p)
	_marcar_pieza(p)
	_piezas_mano[pieza_id] = at
	return p


func desequipar(pieza_id: String = "") -> void:
	if pieza_id == "":
		for k in _piezas_mano.keys():
			desequipar(String(k))
		return
	var at: Variant = _piezas_mano.get(pieza_id)
	if at != null and is_instance_valid(at):
		(at as Node).queue_free()
	_piezas_mano.erase(pieza_id)


func _quitar_chispas() -> void:
	if _chispas != null and is_instance_valid(_chispas):
		_chispas.queue_free()
	_chispas = null


## Segundos de mezcla al cambiar de clip en `jugar` (0 = salto seco).
const MEZCLA_CLIPS: float = 0.15
## Velocidad propia de algunos roles (1 = original), además de la que pida quien llama. 10/10 (Pablo): la voltereta al DOBLE de velocidad.
## El clip se reproduce entero, solo que en la mitad de tiempo; `duracion(rol)` ya devuelve lo que dura de verdad (el Juego la usa para
## el tiempo y la distancia de la voltereta).
const VEL_CLIP: Dictionary = {"roll": 2.0, "salto_inicio": 1.5, "salto_caer": 1.6}   # 18/12: el salto dura ~0,76 s en el aire (VEL_SALTO 8,4, GRAVEDAD 22): despegue y aterrizaje más vivos


## 5/12: `desde` = fracción (0..1) del clip por la que EMPIEZA a reproducirse (0 = desde el principio). Lo usa el arquero (`Combate3D.ARQUERO_CLIP_INICIO`) para saltarse el alzar el arco.
func jugar(nombre: String, una_vez: bool = false, vel: float = 1.0, desde: float = 0.0) -> void:
	if _arbol == null:
		return
	# Un personaje sin el clip pedido usa su sustituto (elfo_base no trae `run`: corre con `walk`).
	var sustituto: String = String((ROL_SUSTITUTO.get(id, {}) as Dictionary).get(nombre, ""))
	if sustituto != "" and _buscar_clip(nombre) == "":
		nombre = sustituto
	if nombre == animacion_actual:
		return
	_reproducir(nombre, una_vez, vel, _mezcla_entrada(nombre), false, desde)


func _mezcla_entrada(destino: String) -> float:
	if rol_visual != "jugadora":
		return MEZCLA_CLIPS
	match destino:
		"salto_inicio", "roll":
			return 0.06
		"salto_caer":
			return 0.08
		"walk", "walk02", "walk_back", "run":
			if animacion_actual in ["idle", "roll", "salto_caer", "mid_cae_corre"]:
				return 0.09
			if animacion_actual in ["walk", "walk02", "walk_back", "run"]:
				return 0.12
		"idle":
			if animacion_actual in ["walk", "walk02", "walk_back", "run"]:
				return 0.18
	return MEZCLA_CLIPS


## 1/12 (Pablo, aparición «b» del elemental jefe): reproduce el clip del rol `nombre` AL REVÉS (de su última pose a la primera: la muerte vista del revés es levantarse del suelo).
## El árbol no admite tiempo negativo en sus estados (recorte `start_offset`/`timeline_length`), así que se construye una copia INVERTIDA del clip (`<clip>__inverso`: cada pista con sus
## claves en orden contrario; las curvas de transición de cada clave se pierden, queda interpolación lineal/la de la pista) y se pide como estado «<estado>_inverso» (pasa el grafo reducido,
## que admite «muerto_*»). Sin bucle: se queda en la última pose (la de pie). `dur` > 0 = lo que debe durar (s, con la velocidad global del árbol ya puesta). Devuelve lo que durará, o 0 si no se pudo.
## Cuando acabe, quien llame debe poner `animacion_actual = ""` para que el clip normal (idle) vuelva a pedirse.
func jugar_invertido(nombre: String, dur: float = 0.0) -> float:
	if _arbol == null or _ap == null:
		return 0.0
	var clip: String = _buscar_clip(nombre)
	if clip == "" or not _ap.has_animation(clip):
		return 0.0
	var inv: String = clip.replace("/", "_") + "__inverso"
	if not _ap.has_animation(inv):
		var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
		if lib == null:
			lib = AnimationLibrary.new()
			_ap.add_animation_library("", lib)
		lib.add_animation(inv, _invertir_animacion(_ap.get_animation(clip)))
	var largo: float = _ap.get_animation(inv).length
	var vel: float = 1.0 if dur <= 0.0 else largo / dur / maxf(_arbol.vel_global, 0.05)
	if _arbol.pedir(estado_de(nombre) + "_inverso", inv, {"bucle": Animation.LOOP_NONE, "vel": vel, "reiniciar": true}):
		animacion_actual = nombre + "_inverso"
		return largo / (vel * maxf(_arbol.vel_global, 0.05))
	return 0.0


## Copia de `src` con el tiempo al revés (solo las pistas de posición, rotación y escala 3D, de valor y de forma de mezcla; el resto no se copia).
func _invertir_animacion(src: Animation) -> Animation:
	var r := Animation.new()
	r.length = src.length
	r.step = src.step
	r.loop_mode = Animation.LOOP_NONE
	for i in range(src.get_track_count()):
		var tipo: int = src.track_get_type(i)
		if tipo != Animation.TYPE_POSITION_3D and tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_SCALE_3D \
				and tipo != Animation.TYPE_VALUE and tipo != Animation.TYPE_BLEND_SHAPE:
			continue
		var t: int = r.add_track(tipo)
		r.track_set_path(t, src.track_get_path(i))
		r.track_set_interpolation_type(t, src.track_get_interpolation_type(i))
		r.track_set_enabled(t, src.track_is_enabled(i))
		for k in range(src.track_get_key_count(i) - 1, -1, -1):
			r.track_insert_key(t, src.length - src.track_get_key_time(i, k), src.track_get_key_value(i, k))
	return r


## El nombre del ESTADO del árbol para un rol de clip: los del héroe en español (andar, correr, nadar, apuntar, golpeado, rodar, beber, muerto, atacar),
## los de lanzar como «lanzar» / «lanzar_<forma>», y el resto con el nombre del rol (talk, walk_back...).
const ESTADO_DE: Dictionary = {"walk": "andar", "walk02": "andar", "run": "correr", "swim": "nadar", "leer": "apuntar", "hit": "golpeado", "roll": "rodar",
	"drink": "beber", "death": "muerto", "attack": "atacar", "cast": "lanzar"}


static func estado_de(rol: String) -> String:
	if ESTADO_DE.has(rol):
		return String(ESTADO_DE[rol])
	if rol.begins_with("cast_"):
		return "lanzar_" + rol.substr(5)
	return rol


## Pide al árbol el clip del rol `nombre`. `una_vez`: el clip se reproduce entero y se queda en su último fotograma (muerte, golpe, disparo); para repetirlo hay
## que pasar antes por otro clip (jugar("idle")) o poner animacion_actual = "". Sin `una_vez` va en bucle (`leer`, en ida y vuelta). `forzar` salta la
## comprobación de que ya esté puesto. Si la regla del árbol lo prohíbe no cambia nada (ni animacion_actual).
func _reproducir(nombre: String, una_vez: bool, vel: float, mezcla: float, _forzar: bool = false, desde: float = 0.0) -> void:
	var clip: String = _buscar_clip(nombre)
	if clip == "":
		return
	var bucle: int = Animation.LOOP_NONE if una_vez else (Animation.LOOP_PINGPONG if PINGPONG.has(nombre) else Animation.LOOP_LINEAR)
	# Mezcla corta con el clip anterior. Sin ella el cambio es un salto seco: en el elemental la cadera pasa de 0,81 (idle) a 0,65
	# (walk) de golpe, y si la IA alterna quieto/andando en el borde del rango se ve como tirones. Medido en los GLB.
	var v: float = vel * float(VEL_CLIP.get(nombre, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(nombre, 1.0))
	var opciones: Dictionary = {"bucle": bucle, "vel": v, "mezcla": mezcla, "ya": nombre == "empujado"}   # 26/12: el vuelo no espera a otra mezcla (seguía andando hasta 0,2 s)
	if id == "jugadora_intermedia" and nombre in ["walk", "run"]:
		opciones.fase_pie = -1.0
		if enlazar_zancada and desde == 0.0 and not una_vez:
			opciones.fase_pie = preload("res://jugador/apoyos_pie.gd").entrada(_arbol, nombre, clip, _ap.get_animation(clip).length)
	var f: float = clampf(desde, 0.0, 0.95)
	if f > 0.0 and _ap != null and _ap.has_animation(clip):
		opciones["desde"] = f * _ap.get_animation(clip).length         # 5/12: empieza por esa fracción del clip (el recorte del árbol)
	elif _recorte(nombre, clip) != Vector2.ZERO:
		opciones["desde"] = _recorte(nombre, clip).x
		opciones["hasta"] = _recorte(nombre, clip).y
	if _arbol.pedir(estado_de(nombre), clip, opciones):
		animacion_actual = nombre
		_desde_frac = f
		if id == "goblin_chaman":
			_baston_segun_clip(nombre)


## 27/12/2026: AGARRE DESLIZANTE del bastón: a qué distancia de la punta lo coge la mano derecha (algunos clips lo cogen más abajo que Equipo3D.BASTON_CHAMAN_AGARRE).
## Desplaza la pieza a lo largo de su eje (+Z del hueso) en la transformación que usa PiezaApoyada3D al agarrar; plantado no cambia. `ya` = sin mezcla (capturas).
const VEL_AGARRE: float = 1.6      ## u/s del deslizamiento (27/12/2026)
var _agarre_baston: float = Equipo3D.BASTON_CHAMAN_AGARRE
var _agarre_meta: float = Equipo3D.BASTON_CHAMAN_AGARRE


func poner_agarre_baston(distancia: float, ya: bool = false) -> void:
	_agarre_meta = distancia
	if ya:
		_actualizar_agarre_baston(100.0)


func _actualizar_agarre_baston(delta: float) -> void:
	if is_equal_approx(_agarre_baston, _agarre_meta):
		return
	_agarre_baston = move_toward(_agarre_baston, _agarre_meta, VEL_AGARRE * delta)
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() != null:
			var ap := p.get_parent().get_node_or_null("Apoyo") as PiezaApoyada3D
			if ap != null:
				ap.poner_agarre(_agarre_baston, Equipo3D.BASTON_CHAMAN_AGARRE)


## 27/12/2026: los clips de AnimacionesChamanDruida llevan el bastón EN LA MANO: al pedirlos se agarra, y al salir a un clip de andar o reposo se vuelve a plantar
## (solo si lo agarró esto: `trazar`, `clavar` y `lanzar` los siguen gobernando ChamanRitual y Chaman3D).
var _baston_por_clip: bool = false


func _baston_segun_clip(nombre: String) -> void:
	_agarre_meta = AnimacionesChamanDruida.agarre_de(nombre)      # 27/12/2026: el agarre deslizante (se mezcla en _actualizar_agarre_baston)
	if AnimacionesChamanDruida.ROLES.has(nombre):
		agarrar_baston(true, MEZCLA_CLIPS)
		_baston_por_clip = true
	elif _baston_por_clip:
		_baston_por_clip = false
		if not AnimacionesChaman.ROLES.has(nombre):
			agarrar_baston(false, 0.25)


## Lo que dura el clip de `nombre` (s) a su velocidad normal (la de VEL_CLIP si la tiene: la voltereta va al doble; y la de VEL_CLIP_PJ del personaje, 5/11: antes no contaba y
## la voltereta de Mixamo de la jugadora decía 1,18 s cuando `jugar` la reproduce en 0,91), o 0 si no existe.
## La IA lo usa para no cortar una animación a medias (p. ej. el disparo del arquero dura 5 s, no 0,8).
func duracion(nombre: String) -> float:
	if _ap == null:
		return 0.0
	var clip: String = _buscar_clip(nombre)
	if clip == "":
		return 0.0
	var r: Vector2 = _recorte(nombre, clip)
	var largo: float = (r.y - r.x) if r != Vector2.ZERO else _ap.get_animation(clip).length
	return largo / (float(VEL_CLIP.get(nombre, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(nombre, 1.0)))


## 15/12/2026 (Pablo: «la voltereta es muy rápida, parece a cámara rápida»): el clip de Mixamo (Stand_To_Roll, 2,37 s) trae 0,5 s de pie antes de
## agacharse y otros 0,5 s ya levantada; meterlo entero en los 0,5 s de la voltereta (DUR_VOLTERETA, decisión del 6/12) lo ponía a ×4,7. Se reproduce
## solo el tramo que rueda (de agacharse a levantarse, 1,25 s): la voltereta dura lo mismo y el gesto va a ×2,5. Segundos del clip: (desde, hasta).
const RECORTE_CLIP: Dictionary = {"mixamo_voltereta": Vector2(0.55, 1.80),
	"ual_saltocae": Vector2(0.0, 0.8)}      # 18/12: el aterrizaje de UAL ya está de pie a los 0,8 s (cadera 0,9); el resto es quieta


## El tramo del clip que se reproduce para ese rol (Vector2.ZERO = entero).
func _recorte(nombre: String, clip: String) -> Vector2:
	if (nombre != "roll" and nombre != "salto_caer") or _ap == null or not RECORTE_CLIP.has(clip.to_lower()):
		return Vector2.ZERO
	var r: Vector2 = RECORTE_CLIP[clip.to_lower()]
	return Vector2(r.x, minf(r.y, _ap.get_animation(clip).length))


## 15/12/2026 · CLIPS DE MARCHA (Pablo: «revisados los clips, aprobados»): frenadas, medias vueltas, arranques, paso lateral y retroceso de Mixamo
## (ClipsFamilia.FUENTE_CLIPS_MARCHA). Cada tipo: el clip, el tramo que se usa (s del clip; medido con herramientas/medir_clips_candidatos.gd), a cuántas veces
## su velocidad va, qué se hace con el giro que trae en la cadera (ClipsMarcha.en_sitio: 0 se deja · 1 se quita y lo hace el nodo · 2 se quita en rampa) y,
## en los bucles, a cuántas u/s anda el clip (para llevar la cadencia con la velocidad real). `clips_marcha = false` = como antes (ningún tipo existe).
const ClipsMarcha := preload("res://jugador/clips_marcha.gd")
const MARCHA: Dictionary = {
	"frenar_correr": {"clip": "mx_frena_c", "desde": 0.10, "hasta": 0.90, "vel": 1.6, "giro": 2, "brazos": "idle", "tronco": true},
	"frenar_andar": {"clip": "mx_frena_p", "desde": 0.85, "hasta": 1.53, "vel": 1.3, "giro": 2, "brazos": "idle", "tronco": true},
	# 15/12 (Pablo: «al cambiar de dirección la pierna izquierda se abre demasiado hacia la izquierda»): la vuelta corriendo usaba Running_Turn_180 (mx_vuelta_c),
	# que planta la pierna muy abierta; ahora es la de andar más deprisa (los pies van juntos). Para volver: "clip": "mx_vuelta_c", "hasta": 0.67, "vel": 1.4.
	"vuelta_correr": {"clip": "mx_vuelta_p", "desde": 0.0, "hasta": 1.0, "vel": 2.0, "giro": 1},
	"vuelta_andar": {"clip": "mx_vuelta_p", "desde": 0.0, "hasta": 1.0, "vel": 1.8, "giro": 1},
	# 15/12 (Pablo: «ok 1, 2 y 4»): GIRO EN PARADO. Quieta, al pulsar hacia atrás, pivota sobre el sitio con Quick_180_Turn (el tramo del giro, 0,27–0,87 s) y
	# luego echa a andar. El clip solo gira hacia un lado: «espejo» da el otro (ClipsMarcha.espejar).
	"vuelta_parada_a": {"clip": "mx_alt_vuelta_quieta", "desde": 0.27, "hasta": 0.87, "vel": 1.8, "giro": 1, "brazos": "idle", "tronco": true},
	"vuelta_parada_b": {"clip": "mx_alt_vuelta_quieta", "desde": 0.27, "hasta": 0.87, "vel": 1.8, "giro": 1, "brazos": "idle", "tronco": true, "espejo": true},
	# «brazos»: el rol del que se toman los brazos (ClipsMarcha.poner_brazos): los arranques de Mixamo llevan los puños delante del pecho.
	"arrancar_correr": {"clip": "mx_arranca_c", "desde": 0.30, "hasta": 0.90, "vel": 1.5, "giro": 0, "brazos": "run", "tronco": true},
	"arrancar_andar": {"clip": "mx_arranca_p", "desde": 0.95, "hasta": 1.47, "vel": 1.3, "giro": 0, "brazos": "walk", "tronco": true},
	"lado_izq": {"clip": "mx_lado_i", "bucle": true, "u_s": 1.29, "giro": 0},
	"lado_der": {"clip": "mx_lado_d", "bucle": true, "u_s": 1.19, "giro": 0},
	"atras": {"clip": "mx_atras", "bucle": true, "u_s": 1.21, "giro": 0},
}
static var clips_marcha: bool = true
var _marcha: Dictionary = {}                 ## tipo → {"clip": nombre de la copia en el sitio, "giro": curva (rad)} o {} si no se pudo


func _preparar_marcha(tipo: String) -> Dictionary:
	if _marcha.has(tipo):
		return _marcha[tipo]
	var res: Dictionary = {}
	var d: Dictionary = MARCHA.get(tipo, {})
	if clips_marcha and not d.is_empty() and _ap != null and _modelo != null:
		var clip: String = _buscar_clip(String(d["clip"]))
		var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
		if clip != "" and not sks.is_empty():
			var hecho: Dictionary = ClipsMarcha.en_sitio(_ap.get_animation(clip), sks[0] as Skeleton3D, int(d.get("giro", 0)))
			if bool(d.get("espejo", false)):
				hecho["anim"] = ClipsMarcha.espejar(hecho["anim"])
				var curva_e: PackedFloat32Array = hecho["giro"]
				for ie in curva_e.size():
					curva_e[ie] = -curva_e[ie]
				hecho["giro"] = curva_e
			var nombre: String = clip.replace("/", "_") + "__sitio_" + tipo
			var rol_brazos: String = String(d.get("brazos", ""))
			if rol_brazos != "" and _buscar_clip(rol_brazos) != "":
				var v_bucle: float = float(VEL_CLIP.get(rol_brazos, 1.0)) * float(VEL_CLIP_PJ.get(id, {}).get(rol_brazos, 1.0))
				ClipsMarcha.poner_brazos(hecho["anim"], _ap.get_animation(_buscar_clip(rol_brazos)), float(d.get("desde", 0.0)), v_bucle / float(d.get("vel", 1.0)), bool(d.get("tronco", false)))
			var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
			if lib == null:
				lib = AnimationLibrary.new()
				_ap.add_animation_library("", lib)
			if not lib.has_animation(nombre):
				lib.add_animation(nombre, hecho["anim"])
			res = {"clip": nombre, "giro": hecho["giro"]}
	_marcha[tipo] = res
	return res


## GOLPE GRANDE (15/12/2026, Pablo: «sí, primero A + B»): el golpe grande (Sensacion3D.tamano_golpe = 2) usa Mixamo_GolpeGrande, que Pablo validó el 6/12 y no usaba
## nadie; hasta ahora todo golpe era el mismo FacePunchReaction. El clip trae a la jugadora echada atrás en la cadera y en el juego ya la empuja `Jugador3D.push`, así
## que se reproduce una copia EN EL SITIO (ClipsMarcha.en_sitio). Mismo estado del árbol que el golpe normal («golpeado»). El nombre de la copia no contiene ninguna
## clave de SINONIMOS. Devuelve false si el personaje no tiene el clip (quien llama usa el golpe normal). `golpe_grande_clip = false` lo apaga (para comparar).
const CLIP_GOLPE_GRANDE: String = "Mixamo_GolpeGrande"
const CLIP_GOLPE_GRANDE_SITIO: String = "GolpeGrandeSitio"
static var golpe_grande_clip: bool = true


func jugar_golpe_grande() -> bool:
	if not golpe_grande_clip or _arbol == null or _ap == null or _modelo == null or not _ap.has_animation(CLIP_GOLPE_GRANDE):
		return false
	if not _ap.has_animation(CLIP_GOLPE_GRANDE_SITIO):
		var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			return false
		var hecho: Dictionary = ClipsMarcha.en_sitio(_ap.get_animation(CLIP_GOLPE_GRANDE), sks[0] as Skeleton3D, 0)
		var lib: AnimationLibrary = _ap.get_animation_library("") if _ap.has_animation_library("") else null
		if lib == null:
			lib = AnimationLibrary.new()
			_ap.add_animation_library("", lib)
		lib.add_animation(CLIP_GOLPE_GRANDE_SITIO, hecho["anim"])
	if not _arbol.pedir(estado_de("hit"), CLIP_GOLPE_GRANDE_SITIO, {"bucle": Animation.LOOP_NONE, "vel": 1.0, "mezcla": MEZCLA_CLIPS}):
		return false
	animacion_actual = "hit_grande"
	return true


func tiene_marcha(tipo: String) -> bool:
	return not _preparar_marcha(tipo).is_empty()


## Reproduce el clip de marcha `tipo`. Los de una vez (frenar, vuelta, arrancar) devuelven lo que duran en segundos reales (0 si no hay clip: quien llama
## sigue como antes). Los bucles (lado, atrás) devuelven 1 y llevan la cadencia con `v_suelo` (u/s a las que se mueve el cuerpo); se puede llamar cada fotograma.
func jugar_marcha(tipo: String, v_suelo: float = -1.0) -> float:
	var p: Dictionary = _preparar_marcha(tipo)
	if p.is_empty() or _arbol == null:
		return 0.0
	var d: Dictionary = MARCHA[tipo]
	var bucle: bool = bool(d.get("bucle", false))
	var vel: float = float(d.get("vel", 1.0))
	if bucle and v_suelo >= 0.0:
		vel = clampf(v_suelo / float(d["u_s"]), 0.6, 1.5)
	var rol: String = "marcha_" + tipo
	if animacion_actual == rol:
		if bucle:
			_arbol.poner_vel_estado(vel)
		return 1.0 if bucle else (float(d["hasta"]) - float(d["desde"])) / vel
	var o: Dictionary = {"bucle": Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE, "vel": vel, "mezcla": MEZCLA_CLIPS}
	if not bucle:
		o["desde"] = float(d["desde"])
		o["hasta"] = float(d["hasta"])
	# Los laterales se llaman «andar_*» para que el árbol no les quite la máscara del libro (solo la conserva en estados de andar).
	if not _arbol.pedir(("andar_" if bucle else "marcha_") + tipo, String(p["clip"]), o):
		return 0.0
	animacion_actual = rol
	return 1.0 if bucle else (float(d["hasta"]) - float(d["desde"])) / vel


## Lo que ha girado (rad, sobre la vertical) el clip de media vuelta `tipo` cuando lleva la fracción `frac` (0..1) de su tramo. El signo es el del clip.
func giro_marcha(tipo: String, frac: float) -> float:
	var p: Dictionary = _preparar_marcha(tipo)
	if p.is_empty():
		return 0.0
	var d: Dictionary = MARCHA[tipo]
	var curva: PackedFloat32Array = p["giro"]
	var t0: float = float(d.get("desde", 0.0))
	return ClipsMarcha.muestra(curva, lerpf(t0, float(d.get("hasta", t0)), clampf(frac, 0.0, 1.0))) - ClipsMarcha.muestra(curva, t0)


## 15/12 (Pablo: «ok 1, 2 y 4»): INCLINACIÓN EN LAS CURVAS. El cuerpo se ladea hacia dentro del giro, más cuanto más deprisa gira y más deprisa va
## (`grados`: + = hacia su izquierda, +X con la cara en +Z). Lo pide Jugador3D cada fotograma; aquí se suaviza y se aplica al modelo, que pivota en los pies.
const INCLINA_SIGUE: float = 9.0             ## 1/s
static var inclinacion_curvas: bool = true
var _inclina: float = 0.0
var _inclina_obj: float = 0.0

func inclinar(grados: float) -> void:
	_inclina_obj = grados if inclinacion_curvas else 0.0


func _actualizar_inclinacion(delta: float) -> void:
	if _modelo == null or (_inclina == 0.0 and _inclina_obj == 0.0):
		return
	_inclina = lerpf(_inclina, _inclina_obj, 1.0 - exp(-delta * INCLINA_SIGUE))
	if absf(_inclina) < 0.05 and _inclina_obj == 0.0:
		_inclina = 0.0
	_modelo.rotation.z = deg_to_rad(-_inclina)


## Pone el rumbo del cuerpo de golpe (rad; el que gira suave es `girar_hacia`). Lo usa la media vuelta, que lleva el giro del clip.
func poner_rumbo(yaw: float) -> void:
	_yaw = wrapf(yaw, -PI, PI)
	rotation.y = _yaw
	_t_sin_girar = 0.0


func rumbo() -> float:
	return _yaw


## En qué momento del clip `nombre` sale el golpe/la flecha, como fracción de su duración (0..1). Medido a ojo en el clip:
## ArcheryShot alza el arco hacia 1,5 s, apunta de 2,3 a 4,1 s y suelta a ~4,2 s (0,84).
## 6.13 FOTOGRAMA DE APUNTADO del arquero: segundo del clip (a velocidad 1) con los brazos extendidos y el arco en alto; el clip
## se bloquea ahí mientras apunta y se suelta desde ahí. En ArcheryShot los brazos están extendidos de ~2,8 s a ~3,7 s; se bloquea en 3,0 s.
## `momento_golpe` sigue siendo la fracción (de la duración con que se reproduce) en la que sale la flecha.
## 7/12: el arquero dispara con «TensarSostenido» y suelta al acabar de sostener (CorreccionesRevisionArquero.MOMENTO_SOLTAR ≈ 0,90).
## 28/12: el hondero suelta la piedra a los 2,35 s de 3,30 (SUELTA y FIN de herramientas/blender/honda/hondero.py); en ese instante la piedra del clip desaparece de la honda.
const MOMENTO_GOLPE: Dictionary = {"goblin_hondero": {"attack": 0.712}, "goblin_archer_chibi": {"attack": 0.904}}   # = correcciones_revision_arquero.MOMENTO_SOLTAR: (0,91 + 0,5) / 1,56




func momento_golpe(nombre: String) -> float:
	return float((MOMENTO_GOLPE.get(id, {}) as Dictionary).get(nombre, 0.5))


## 28/10 · RITMO del personaje (Combate3D lo pone: 0,8 a los goblins, pedido de Pablo): multiplica TODAS sus animaciones, menos las que piden `con_ritmo = false`.
## Es el único punto donde el ritmo entra en las animaciones: lo que se cronometra contra un clip (el golpe, la flecha, el ritual) divide su duración entre `ritmo`.
var ritmo: float = 1.0


## Velocidad de las animaciones (1 = normal). Sirve para que la elfa siga animada a velocidad normal
## cuando el mundo va a cámara lenta (grimorio abierto): se le pasa 1 / Engine.time_scale.
## `con_ritmo = false` para lo que va con la física o el mundo (empujado, ahogo) o ya trae la velocidad exacta que pide el suelo (andar sin patinar): ahí NO se multiplica por `ritmo`.
func set_velocidad_animacion(v: float, con_ritmo: bool = true) -> void:
	if _arbol != null:
		_arbol.vel_global = v * (ritmo if con_ritmo else 1.0)


## C4: factor del tiempo bruja (ver `ArbolAnimPj.vel_tiempo`).
func set_vel_tiempo(v: float) -> void:
	if _arbol != null:
		_arbol.vel_tiempo = v


## La velocidad de animación puesta con `set_velocidad_animacion` (1 si no hay árbol).
func velocidad_animacion() -> float:
	return _arbol.vel_global if _arbol != null else 1.0


## El estado de animación al que ha ido el personaje (idle, andar, lanzar_x_mano…) y el clip que reproduce; «» si no hay árbol.
func estado_anim() -> String:
	return _arbol.estado if _arbol != null else ""


func clip_actual() -> String:
	return _arbol.clip_actual() if _arbol != null else ""


## El árbol de animación (para el laboratorio F5 y las pruebas; no para reproducir clips).
func arbol() -> ArbolAnimPj:
	return _arbol


## Deja el personaje en el instante `t` (s) del clip del rol, quieto. Solo para pruebas y laboratorios (poner una pose conocida).
func pose_fija(rol: String, t: float) -> bool:
	var clip: String = _buscar_clip(rol)
	if _arbol == null or clip == "":
		return false
	animacion_actual = rol
	return _arbol.pedir("pose_" + rol, clip, {"desde": t, "bucle": Animation.LOOP_NONE, "mezcla": 0.0, "retenido": true})


func lista_clips() -> PackedStringArray:
	if _ap == null:
		return PackedStringArray()
	return _ap.get_animation_list()


## El nombre del clip del GLB que usa el rol `rol` ("" si no hay). Para pruebas y laboratorios.
func clip_de(rol: String) -> String:
	return _buscar_clip(rol) if _ap != null else ""


## 7/12 (perfil de CPU, herramientas/perfil_cpu_scripts.gd): `_buscar_clip` recorría la lista de clips (que el AnimationPlayer ordena en cada llamada) pasando cada nombre a
## minúsculas, y `duracion` la llama varias veces por enemigo y fotograma (`Combate3D._animar`, `v_base`, `umbral_correr`): unos 7 µs cada vez. El resultado solo depende del
## personaje (`id`) y de los NOMBRES de los clips, así que se guarda por rol. Se vacía en cuanto cambia la lista (señal `animation_list_changed`, que el AnimationPlayer emite en el acto
## al añadir, quitar o renombrar un clip o una biblioteca: comprobado en Godot 4.7), el AnimationPlayer o el `id`. Solo guarda el nombre: la duración se sigue leyendo del clip.
var _clips_cache: Dictionary = {}
var _clips_cache_ap: AnimationPlayer = null
var _clips_cache_id: String = ""


func _vaciar_cache_clips() -> void:
	_clips_cache.clear()


func _buscar_clip(nombre: String) -> String:
	if _ap == null:
		return _buscar_clip_en_lista(nombre)            # como antes (falla igual que antes si no hay AnimationPlayer)
	if _ap != _clips_cache_ap or id != _clips_cache_id:
		if _clips_cache_ap != _ap:
			if is_instance_valid(_clips_cache_ap) and _clips_cache_ap.animation_list_changed.is_connected(_vaciar_cache_clips):
				_clips_cache_ap.animation_list_changed.disconnect(_vaciar_cache_clips)
			if not _ap.animation_list_changed.is_connected(_vaciar_cache_clips):
				_ap.animation_list_changed.connect(_vaciar_cache_clips)
		_clips_cache_ap = _ap
		_clips_cache_id = id
		_clips_cache.clear()
	var guardado: Variant = _clips_cache.get(nombre)
	if guardado != null:
		return guardado
	var clip: String = _buscar_clip_en_lista(nombre)
	_clips_cache[nombre] = clip
	return clip


func _buscar_clip_en_lista(nombre: String) -> String:
	var lista: PackedStringArray = _ap.get_animation_list()
	var propios: Dictionary = CLIPS_DE.get(id, {})
	if propios.has(nombre):
		var k0: String = String(propios[nombre]).to_lower()
		for n in lista:
			if n.to_lower() == k0:
				return n
	var claves: Array = SINONIMOS.get(nombre, [nombre])
	for c in claves:
		var k: String = String(c).to_lower()
		for n in lista:
			if n.to_lower() == k:
				return n
	for c in claves:
		var k2: String = String(c).to_lower()
		for n in lista:
			if n.to_lower().contains(k2):
				return n
	return ""


## Tipo de personaje para la lista mínima de clips: heroe, goblin, arquero o npc.
static func tipo_de(p_id: String) -> String:
	if p_id.begins_with("golem"):
		return "golem"
	if p_id == "goblin_chaman":
		return "chaman"
	if p_id.begins_with("goblin_archer"):
		return "arquero"
	if p_id == "goblin_base":
		return "npc"   # goblin NPC (trabaja y habla), no enemigo: sin attack/hit/death
	if p_id.begins_with("goblin"):
		return "goblin"
	if p_id.begins_with("elemental"):
		return "elemental"
	if p_id.begins_with("lober") or p_id == "lince" or p_id == "gatipedro":
		return "bestia"
	if p_id.begins_with("chibi_elf") or p_id == "chibi_test" or p_id.begins_with("hero") or p_id.begins_with("woodland_wanderer") or p_id == "jugadora_base" or p_id == "jugadora_intermedia":
		return "heroe"
	return "npc"


## Comprueba el GLB cargado (DISENO_FUTURO §5, versión 3D): clips mínimos de su tipo, que los clips "en su sitio"
## no arrastren la cadera, y que la escala del modelo sea la de un personaje de ~1,7. Devuelve los avisos
## (vacío = todo bien); cargar() los saca por consola, como hacía ActorAnimator._check_sheets.
func validar() -> PackedStringArray:
	var avisos := PackedStringArray()
	if _modelo == null:
		return avisos
	if _ap == null:
		avisos.append("el GLB no trae AnimationPlayer: no hay ningún clip")
		return avisos
	var tipo: String = tipo_de(id)
	for rol in MINIMOS[tipo]:
		var clip: String = _buscar_clip(String(rol))
		if clip == "":
			var buscado: Array = CLIPS_DE.get(id, {}).values() + SINONIMOS.get(rol, [rol])
			avisos.append("falta el clip '%s' de un %s (busca: %s). Clips del GLB: %s" % [rol, tipo,
				", ".join(PackedStringArray(buscado)), ", ".join(_ap.get_animation_list())])
			continue
		if EN_SITIO.has(rol):
			var d: float = _desplazamiento(clip)
			if d > float((DESPLAZA_PERMITIDO.get(id, {}) as Dictionary).get(rol, DESPLAZA_MAX)):
				avisos.append("el clip '%s' (%s) arrastra la cadera %.2f alturas de cadera: se verá fuera de su sitio" % [rol, clip, d])
	if not _caja_vacia and (_caja.size.y < ALTO_BRUTO.x or _caja.size.y > ALTO_BRUTO.y):
		avisos.append("el modelo mide %.2f unidades tal como viene (se espera %.1f–%.1f, ~1,7): ¿escala en cm o en m?" % [
			_caja.size.y, ALTO_BRUTO.x, ALTO_BRUTO.y])
	return avisos


## Cuánto se aleja la cadera de su primera posición en el plano del suelo durante un clip, en alturas de cadera
## (0 = en su sitio). Lee la pista de posición del hueso "Hips"; 0 si el clip no la tiene.
func _desplazamiento(clip: String) -> float:
	var anim: Animation = _ap.get_animation(clip)
	if anim == null:
		return 0.0
	for i in range(anim.get_track_count()):
		if anim.track_get_type(i) != Animation.TYPE_POSITION_3D:
			continue
		if not String(anim.track_get_path(i)).to_lower().ends_with("hips"):
			continue
		var n: int = anim.track_get_key_count(i)
		if n < 2:
			return 0.0
		var p0: Vector3 = anim.track_get_key_value(i, 0)
		var alto: float = maxf(absf(p0.y), 0.0001)
		var mas: float = 0.0
		for k in range(1, n):
			var p: Vector3 = anim.track_get_key_value(i, k)
			mas = maxf(mas, Vector2(p.x - p0.x, p.z - p0.z).length())
		return mas / alto
	return 0.0




## Cesión visual reversible. No cambia los estados cinto/mano ni duplica sus tweens.
var _ceremonia_libro_activa: bool = false
var _ceremonia_visibilidad: Dictionary = {}
var _ceremonia_brazo_peso: float = 0.0

func iniciar_ceremonia_libro() -> bool:
	if _ceremonia_libro_activa:
		return false
	libro_asentar()
	_ceremonia_brazo_peso = _brazo.influence if is_instance_valid(_brazo) else 0.0
	_ceremonia_libro_activa = true
	for libro: Node3D in [_libro_cinto(), _libro]:
		if is_instance_valid(libro):
			_ceremonia_visibilidad[libro] = libro.visible
			libro.visible = false
	_brazo_libro_peso(0.0)
	return true

func terminar_ceremonia_libro() -> void:
	if not _ceremonia_libro_activa:
		return
	for libro in _ceremonia_visibilidad:
		if is_instance_valid(libro):
			libro.visible = bool(_ceremonia_visibilidad[libro])
	_ceremonia_visibilidad.clear()
	_ceremonia_libro_activa = false
	_brazo_libro_peso(_ceremonia_brazo_peso)

func punto_ceremonia_libro() -> Vector3:
	var cinto: Node3D = _libro_cinto()
	return cinto.global_position if is_instance_valid(cinto) else global_position + Vector3.UP * 0.45
