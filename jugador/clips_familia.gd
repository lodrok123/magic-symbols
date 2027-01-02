class_name ClipsFamilia
extends RefCounted

## Los clips de una familia (docs/PLAN_RIGGING.md §3.6) para un modelo que no trae los suyos: se leen del GLB de otro modelo con los MISMOS
## nombres de hueso Mixamo y se pasan al esqueleto del nuevo (retarget en código, una vez por sesión).
##
## Por qué hace falta retarget: los dos esqueletos se llaman igual pero NO tienen la misma pose de reposo (cada hueso tiene su propio eje local y
## proporciones distintas: elfo_base tiene piernas más largas y la cadera a 0,48 u de 0,98; chibi_elf a 0,64 de 1,7). Una pista de rotación de Godot
## es el giro LOCAL absoluto, así que copiarla tal cual tuerce el cuerpo. Aquí se copia el MOVIMIENTO: lo que cada hueso gira en el espacio del modelo
## respecto a su reposo (`delta = global_animado · global_reposo⁻¹`) se aplica al reposo del esqueleto destino y se vuelve a pasar a local.
## Es lo que hace el importador de Godot con BoneMap + Rest Fixer, pero sin tocar el GLB. Los huesos que la fuente no tiene (los dedos) siguen a su
## padre en su pose de reposo. La traslación de la cadera se reescala con la relación de alturas de cadera, y todo el clip se sube/baja la misma
## cantidad fija para que, con el Idle, el pie más bajo quede a la altura que tiene en el reposo (pies en el suelo).
## Un modelo puede tomar clips de VARIOS GLB y con otros nombres (FUENTES: el goblin asesino usa Gribble para moverse y el goblin guerrero para las reacciones), y un
## clip suelto de otro GLB se traduce con `traducir_clip` (el empujado y levantarse de Pj3D).

## CLIPS NUEVOS DE LA JUGADORA (24/10): los generó Pablo en Meshy con el esqueleto ligero de la elfa (28 huesos `mixamorig`) y arte/meshy/clips_jugadora.py los recorta y
## renombra en arte/meshy/jugadora_clips.glb (solo esqueleto y clips). Los nombres de destino son los roles de Pj3D.SINONIMOS. «referencia»: el Saludo (de pie, con los pies
## en el suelo) fija la altura de los pies, porque el GLB no trae Idle.
##   abrir_cofre  se inclina y baja las dos manos (cofre legendario, SecuenciaCofreLegendario3D)   agacharse  se agacha con las manos juntas y se levanta (cofres pequeños, coger del suelo)
##   ofrecer      de pie, adelanta la mano derecha con la palma abierta                             saludo     saluda con la mano
##   empujar      empujando andando, en bucle y sin avance (un ciclo de paso)
const RUTA_CLIPS_JUGADORA: String = "res://arte/meshy/jugadora_clips.glb"
const FUENTE_CLIPS_JUGADORA: Dictionary = {
	"ruta": RUTA_CLIPS_JUGADORA, "referencia": "Saludo", "clips": {
		"abrir_cofre": "AbrirCofre", "agacharse": "Agacharse", "ofrecer": "Ofrecer", "saludo": "Saludo", "empujar": "Empujar",
	},
	# Las proporciones de cada elfa difieren (piernas, cadera) y en una agachada la cadera retargeteada hunde o levanta la suela unos centímetros: se corrige en cada fotograma.
	"plantar": ["AbrirCofre", "Agacharse", "Ofrecer", "Saludo", "Empujar"]}

## CLIPS DE COGER, CARGAR Y LANZAR (4/11): Meshy «Willow Fernstep» pasada a Mixamo (la MISMA jugadora que jugadora_base: mismos 65 huesos). arte/meshy/clips_carga.py recorta y renombra los seis clips
## en arte/meshy/jugadora_carga_clips.glb (solo esqueleto y clips, 0,5 MB; el GLB de 20 MB con malla no está en el repo). Los nombres de destino son los roles de Pj3D.SINONIMOS y los instantes
## medidos (la suelta, las manos abajo) están en Pj3D.INSTANTE_CLIP. «referencia»: CargarIdle (de pie, pies en el suelo) fija la altura de los pies.
##   cargar_idle   quieta con las dos manos sobre la cabeza (bucle)         cargar_andar  un ciclo de paso con las manos arriba, en el sitio (bucle)
##   levantar      se agacha, coge del suelo y lo sube sobre la cabeza       lanzar_objeto  anticipación, suelta al frente con las dos manos y remate
##   dejar_objeto  baja el objeto al suelo, lo deja y se levanta             coger_lanzar   se agacha, coge con la derecha, da un paso y lanza (objetos pequeños, sin cargarlos)
## `dejar_objeto` y `levantar` (el mismo clip al revés) vienen con TODO el cuerpo 0,17 más alto que el resto (cadera 1,02 en vez de 0,85: flotaba): `plantar` les pone la suela en el suelo.
const RUTA_CLIPS_CARGA: String = "res://arte/meshy/jugadora_carga_clips.glb"
const FUENTE_CLIPS_CARGA: Dictionary = {
	"ruta": RUTA_CLIPS_CARGA, "referencia": "CargarIdle", "clips": {
		"cargar_idle": "CargarIdle", "cargar_andar": "CargarAndar", "lanzar_objeto": "LanzarObjeto", "dejar_objeto": "DejarObjeto", "levantar": "Levantar", "coger_lanzar": "CogerLanzar",
	},
	"plantar": ["DejarObjeto", "Levantar"]}

## Los tres casts a UNA mano del Pipeline (diario 150: CastOneHandFront / Up / Ground, la otra mano sujeta el libro) viven en woodland_wanderer_suave.glb. La jugadora nueva (jugadora_base)
## los toma de ahí traducidos a su esqueleto (los tres sirven también de pose de referencia del brazo del libro, BrazoLibro3D). Los nombres se conservan: son los de Pj3D.SINONIMOS.
const RUTA_UNA_MANO: String = "res://arte/modelos/woodland_wanderer_suave.glb"
const FUENTE_UNA_MANO: Dictionary = {
	"ruta": RUTA_UNA_MANO, "referencia": "Idle", "clips": {
		"CastOneHandFront": "CastOneHandFront", "CastOneHandUp": "CastOneHandUp", "CastOneHandGround": "CastOneHandGround",
	}}

## CLIPS DE MIXAMO (5/11, diario 385): clips de la librería de Mixamo (esqueleto Y Bot, los MISMOS 65 huesos que jugadora_base) juntados en un GLB por herramientas/mixamo_clips_a_glb.gd.
## Entran por el mismo retarget que el resto de fuentes. «referencia»: el Idle de Mixamo (de pie, pies en el suelo). «centrar»: los clips «in place» de Mixamo traen la cadera puesta a
## un lado (Two_Hand_Spell_Casting, 0,33 alturas de cadera). Nombres de destino con prefijo «Mixamo_» para no pisar los roles de la elfa (chibi_elf va antes y gana de todos modos):
##   Mixamo_CastDosManos  conjuro a dos manos, una vez (3,4 s)        Mixamo_Nadar      nado de crol, avanza la cadera (4,5 s)
##   Mixamo_Flotar        de pie en el agua moviendo brazos, bucle    Mixamo_Voltereta  de pie, voltereta adelante y de pie; avanza ~4 alturas de cadera (2,4 s)
## Para usar uno como rol del juego basta cambiar aquí su nombre de destino por el del rol de Pj3D.SINONIMOS (y quitarlo de la fuente que lo diera antes).
## 5/11 (Pablo: «los marcados en negrita… las que veas buenas no las borres, déjalas porque pueden valer, como alt»): los 16 de docs/CLIPS_MIXAMO_CANDIDATOS.md entran
## como ALTERNATIVAS con su nombre Mixamo_* (ningún rol cambia de clip) repartidos por familia: jugadora, goblins (arquero y guerrero: rig de 27 huesos, el retarget
## solo copia los huesos que existen en el destino), ancianas (Marimanta y el chamán, 65 huesos) y NPC (alquimista). Se miran en LabJugadora3D (jugadora) y en
## LabHumanoide3D con «como el juego» (el resto). Los 21 clips van en UN solo GLB (arte/meshy/mixamo_clips.glb, herramientas/mixamo_clips_a_glb.gd).
##   Jugadora: Mixamo_CastArea1 / 2 (conjuro a dos manos hacia el suelo / recoger y soltar, una vez) · Mixamo_Curar (curación a una mano) · Mixamo_GolpeGrande (golpe recibido grande
##   de frente) · Mixamo_MorirAtras (cae muerta de espaldas) · Mixamo_Incorporarse (se levanta del suelo) · Mixamo_EmpujePesado (empuja algo pesado, bucle) · Mixamo_Beber (8,9 s) ·
##   Mixamo_AbrirTapa (abre la tapa de un cofre, 8,9 s). Goblins: Mixamo_TensarArco · Mixamo_Disparar (el retroceso del disparo) · Mixamo_GritoGuerra (provocación con hacha).
##   Ancianas: Mixamo_Rezar (de pie, balanceándose). NPC: Mixamo_Tabernero (sirve bebidas, 13,6 s).
## Los nombres de destino no contienen ninguna clave de Pj3D.SINONIMOS (hit, idle, walk, empujar, levantarse…): el tercer barrido de `_buscar_clip` busca por «contains».
## 5/11 (Pablo): Mixamo_Voltereta y Mixamo_Beber son YA los roles `roll` y `drink` de la jugadora (Pj3D.CLIPS_DE["jugadora_base"]); los casts y Curar se quedan como alternativas
## para hechizos distintos (muro, pilar…). Old_Man_Idle / Old_Man_Walk se probaron y se RETIRARON: llevan las manos juntas en la barriga, el bastón plantado de Marimanta y el
## chamán no encuentra la mano (se queda suelto) y el andar parece gesticular; no sirven con bastón. Siguen dentro del GLB por si hace falta un anciano sin bastón.
const RUTA_CLIPS_MIXAMO: String = "res://arte/meshy/mixamo_clips.glb"
const FUENTE_CLIPS_MIXAMO: Dictionary = {
	# centrar (medido con prueba_mixamo_clips.gd, desvío medio en alturas de cadera): Two_Hand_Spell_Casting 0,33 · Treading_Water · Magic_Heal 0,26. Push (0,59, recorre 1,17) y
	# Standing_React_Large_From_Front_2 (0,70, recorre 1,09) NO se centran: se desplazan de verdad (empuja andando; el golpe la echa atrás).
	"ruta": RUTA_CLIPS_MIXAMO, "referencia": "Idle", "centrar": ["Two_Hand_Spell_Casting", "Treading_Water", "Magic_Heal"], "clips": {
		"Mixamo_CastDosManos": "Two_Hand_Spell_Casting", "Mixamo_Nadar": "Swimming", "Mixamo_Flotar": "Treading_Water", "Mixamo_Voltereta": "Stand_To_Roll",
		"Mixamo_CastArea1": "Standing_2H_Magic_Area_Attack_01", "Mixamo_CastArea2": "Standing_2H_Magic_Area_Attack_02", "Mixamo_Curar": "Magic_Heal",
		"Mixamo_GolpeGrande": "Standing_React_Large_From_Front_2", "Mixamo_MorirAtras": "Falling_Back_Death", "Mixamo_Incorporarse": "Getting_Up",
		"Mixamo_EmpujePesado": "Push", "Mixamo_Beber": "Drinking", "Mixamo_AbrirTapa": "Opening_A_Lid",
	}}
const FUENTE_MIXAMO_GOBLIN: Dictionary = {
	"ruta": RUTA_CLIPS_MIXAMO, "referencia": "Idle", "clips": {
		"Mixamo_TensarArco": "Standing_Draw_Arrow", "Mixamo_Disparar": "Standing_Aim_Recoil", "Mixamo_GritoGuerra": "Standing_Taunt_Battlecry",
	}}
const FUENTE_MIXAMO_ANCIANA: Dictionary = {
	"ruta": RUTA_CLIPS_MIXAMO, "referencia": "Idle", "clips": {
		"Mixamo_Rezar": "Praying_2",
	}}
## CONJURO UAL (25/11, Pablo: «para la flecha + fuego (hechizos de movimiento) usa en bucle el conjunto UAL conjuro 1, 2, 3 y 4»): los cuatro clips del conjuro de la Universal
## Animation Library de Quaternius (CC0; arte/ual/ual1_standard_mixamo.glb, huesos renombrados con tools/ual_a_mixamo.py). Los encadena Pj3D (`apuntar_conjuro` / `lanzar_conjuro`):
##   UAL_Conjuro1Entrar  alza la mano derecha (una vez)          UAL_Conjuro2Mantener  la mano en alto, cargando (bucle, mientras se apunta)
##   UAL_Conjuro3Soltar  empuja la mano al frente (una vez)      UAL_Conjuro4Salir     baja la mano (una vez)
## «referencia»: Idle (Godot quita el «_Loop» de Idle_Loop al importar). «alinear_extra»: los clips UAL traen pista de DEDOS y el reposo de la mano del maniquí (dedos casi
## rectos) no es el de la jugadora (cerrados por Pj3D.MANO_RELAJADA): sin alinear las falanges, cada una sumaba unos 20° de más y los dedos se metían en la palma (100–126° por
## falange, medido con herramientas/medidas_dedos_ual.gd; alineados copian los del maniquí). Solo para esta fuente: las demás no cambian.
const RUTA_CLIPS_UAL: String = "res://arte/ual/ual1_standard_mixamo.glb"
const DEDOS_ALINEAR: Array = [
	"HandThumb1", "HandThumb2", "HandThumb3", "HandIndex1", "HandIndex2", "HandIndex3", "HandMiddle1", "HandMiddle2", "HandMiddle3",
	"HandRing1", "HandRing2", "HandRing3", "HandPinky1", "HandPinky2", "HandPinky3"]
const FUENTE_CLIPS_UAL: Dictionary = {
	# «espejo» (25/11): en el original el brazo que lanza es el IZQUIERDO (el que lleva el libro): reflejados, lanza con la derecha y el libro va en la izquierda.
	"espejo": ["Spell_Simple_Enter", "Spell_Simple_Idle", "Spell_Simple_Shoot", "Spell_Simple_Exit"],
	# 25/11 (Pablo: «la mano izquierda debería estar en posición de sostener un libro y la derecha, la que estira, tendría que tener los dedos juntos: se separan en el medio»).
	# Tras el espejo: la izquierda pierde las pistas de dedos (se queda en su reposo, el de Pj3D.MANO_RELAJADA, como en todos los lanzamientos con libro; el brazo lo pone
	# BrazoLibro3D) y en la derecha los dedos se juntan (`juntar_dedos`: sin abrirse en abanico, conservando cuánto se doblan).
	"dedos_reposo": ["Left"], "dedos_juntos": ["Right"],
	"ruta": RUTA_CLIPS_UAL, "referencia": "Idle", "alinear_extra": DEDOS_ALINEAR, "clips": {
		"UAL_Conjuro1Entrar": "Spell_Simple_Enter", "UAL_Conjuro2Mantener": "Spell_Simple_Idle",
		"UAL_Conjuro3Soltar": "Spell_Simple_Shoot", "UAL_Conjuro4Salir": "Spell_Simple_Exit",
		# 18/12/2026 (Pablo: «busca una animación para saltar»): el salto de UAL en tres partes, encadenado por Jugador3D._animar_salto. Jump_Start (1,33 s: la cadera sube de
		# 0,5 a 0,9 en los primeros 0,1 s y el resto es la pose de subida), Jump (el Jump_Loop, en el aire, 2,5 s en bucle) y Jump_Land (1,27 s: se agacha hasta 0,4 a los 0,2 s y
		# a los 0,8 s ya está de pie). Godot quita el «_Loop» al importar.
		"UAL_SaltoInicio": "Jump_Start", "UAL_SaltoAire": "Jump", "UAL_SaltoCae": "Jump_Land",
	}}
## UAL 2 (25/11, Pablo, tras la galería LabGaleriaUAL3D): dos clips de la segunda librería de Quaternius (CC0; arte/ual/ual2_standard_mixamo.glb). Instantes medidos con
## herramientas/medidas_clips_ual.gd (Pj3D.INSTANTE_CLIP):
##   UAL_AbrirCofrePequeno  Chest_Open, 1,37 s: «usa chest open para cofres pequeños». Con la IZQUIERDA baja a la tapa (lo más bajo a 0,47–0,53 s) y la sube hasta 0,93 s.
##   UAL_Romper             Consume, 1,33 s: «puede valer para otro tipo de objeto, algo que saques y rompes con la mano». Sube la izquierda a la cara (0,40 s), la tiene ahí
##                          hasta 0,93 s y la baja. Rol `romper_objeto`: listo para cuando exista ese objeto (aún no lo pide nadie).
## «referencia»: Idle_FoldArms (UAL 2 no trae Idle; de pie con los brazos cruzados, los pies igual de plantados).
const RUTA_CLIPS_UAL2: String = "res://arte/ual/ual2_standard_mixamo.glb"
const FUENTE_CLIPS_UAL2: Dictionary = {
	"ruta": RUTA_CLIPS_UAL2, "referencia": "Idle_FoldArms", "alinear_extra": DEDOS_ALINEAR, "clips": {
		"UAL_AbrirCofrePequeno": "Chest_Open", "UAL_Romper": "Consume",
	}}
## BLOQUEO CON ESCUDO DEL GOBLIN (27/12/2026, Pablo: «crea animaciones de bloqueo para el escudo de madera y el de metal»): tres clips de UAL 2 como materia prima; los cuatro
## clips de bloqueo (uno de golpe y uno de aguante por material) los construye `Escudo3D.preparar_bloqueo` sobre estos. Los nombres de destino no contienen ninguna clave de
## Pj3D.SINONIMOS (lo comprueba herramientas/prueba_bloqueo_escudos.gd). Sin `alinear_extra`: el goblin no tiene dedos.
const FUENTE_UAL2_ESCUDO: Dictionary = {
	"ruta": RUTA_CLIPS_UAL2, "referencia": "Idle_FoldArms", "bucle": ["Idle_Shield"], "clips": {
		"esc_para": "Shield_OneShot", "esc_aguanta": "Idle_Shield", "esc_agazapa": "Shield_Dash",
		# 27/12/2026 (Pablo: «haz que el metal se caliente y lo suelte»): el respingo al soltar la tapadera y agacharse a recogerla (`Escudo3D`, METAL AL ROJO).
		"esc_quema": "Idle_Shield_Break", "esc_recoge": "Farm_PlantSeed",
	}, "recortar": {"Farm_PlantSeed": [0.25, 2.35]}}
## SURGIR (12/11): el único clip de Mixamo que se añade al fantasma (el mouro sale del pozo, `MouroEspectro3D`) y a las dos ánimas de la Santa Compaña (la repuesta sale de la tierra,
## `SantaCompana3D`) es el de levantarse del suelo (Getting_Up, rol `cast_surgir` de `Pj3D.SINONIMOS`).
const FUENTE_MIXAMO_SURGIR: Dictionary = {
	"ruta": RUTA_CLIPS_MIXAMO, "referencia": "Idle", "clips": {"Mixamo_Incorporarse": "Getting_Up"}}
const FUENTE_MIXAMO_NPC: Dictionary = {
	"ruta": RUTA_CLIPS_MIXAMO, "referencia": "Idle", "centrar": ["Bartending"], "clips": {"Mixamo_Tabernero": "Bartending"}}   # la cadera a 0,49 alturas hacia atrás; se mueve 0,39 por la barra

## 1/12 (Pablo, jefe elemental «SENTADO»): clips de Mixamo (arte/meshy/elemental_mixamo_clips.glb, herramientas/mixamo_clips_a_glb.gd; para probar salen del espejo Linzhan/Mixamo-Animations-Characters,
## para el juego final se bajan de mixamo.com «Without Skin») para el elemental del bosque (28 huesos de Meshy: se copian los que tiene). Ver ElementalJefe (`aparicion=sentado`).
const RUTA_CLIPS_ELEMENTAL: String = "res://arte/meshy/elemental_mixamo_clips.glb"
const FUENTE_ELEMENTAL_SENTADO: Dictionary = {
	"ruta": RUTA_CLIPS_ELEMENTAL, "clips": {
		# Pareja elegida: sentado en el suelo, adormilado (Sitting_Dazed, bucle 8,3 s) y su levantarse (Stand_Up_2, 8,3 s: se acelera). Alternativa: en cuclillas (Sitting_Idle_3, 4,3 s) y Sit_To_Stand (2,3 s; empalman a 0,5°).
		"Mixamo_ElemSentado": "Sitting_Dazed", "Mixamo_ElemIncorpora": "Stand_Up_2",
		"Mixamo_ElemSentado2": "Sitting_Idle_3", "Mixamo_ElemIncorpora2": "Sit_To_Stand",
		# 6/12 (Pablo, despertar según el vídeo de referencia; DIARIO 6/12, MS-207): agachado de frente con las manos abajo (Goalkeeper_Idle, bucle 4,6 s), erguirse desde
		# agachado con las manos en el suelo (Stand, 3,1 s: se usa su tramo central). De un fotograma de Goalkeeper_Idle salen las poses propias (agachado y guardia). Ver ElementalJefe.GUION.
		"Mixamo_ElemAgachado": "Goalkeeper_Idle", "Mixamo_ElemErguirse": "Stand",
	}}

## 9/12 (piloto Empuje Blender): el gesto Empuje del cast x_mano hecho por script en Blender (herramientas/blender/clip_empuje_piloto.py: poses clave, IK de pies, solapes) sobre el esqueleto de
## jugadora_intermedia (mismos huesos que jugadora_base: entra por el mismo retarget). Libro en la IZQUIERDA, lanza la DERECHA. 21 fotogramas a 30 fps: f0 preparar · f3 arrancar · f8 SOLTAR (disparo) · f10 rebase · f20 recuperar.
## «referencia»: «Reposo» (el primer fotograma del idle) fija la altura de los pies. Se usa con CastPoints.EMPUJE_BLENDER.
const RUTA_EMPUJE_BLENDER: String = "res://arte/animaciones/jugadora_empuje_blender.glb"
const FUENTE_EMPUJE_BLENDER: Dictionary = {
	"ruta": RUTA_EMPUJE_BLENDER, "referencia": "Reposo", "clips": {"Blender_Empuje": "Blender_Empuje"}}

## Modelos que SÍ traen AnimationPlayer propio (la elfa jugadora) y solo reciben clips de más: id de GLB -> fuentes (mismo formato que FUENTES). Nunca pisan un clip que ya tenga.
const EXTRAS: Dictionary = {
	"woodland_wanderer_suave": [FUENTE_CLIPS_JUGADORA, FUENTE_CLIPS_CARGA],
	"woodland_wanderer": [FUENTE_CLIPS_JUGADORA, FUENTE_CLIPS_CARGA],
	"chibi_elf": [FUENTE_CLIPS_JUGADORA, FUENTE_CLIPS_CARGA],
	"chibi_elf_v2": [FUENTE_CLIPS_JUGADORA, FUENTE_CLIPS_CARGA],
	# 5/11: alternativas de Mixamo (ver FUENTE_MIXAMO_*). Los goblins tienen el rig de Meshy de 27 huesos (sin dedos ni Toe_End): se copian los huesos que tienen.
	"goblin_archer_chibi": [FUENTE_MIXAMO_GOBLIN, FUENTE_KIMODO_GOBLIN],       # 16/12: + los de Kimodo (quemarse, aturdido, golpe…)
	"goblin_warrior_chibi": [FUENTE_MIXAMO_GOBLIN, FUENTE_KIMODO_GOBLIN, FUENTE_UAL2_ESCUDO],   # 27/12: + los de bloquear con escudo (el espadachín comparte GLB)
	"goblin_tapadero": [FUENTE_MIXAMO_GOBLIN, FUENTE_KIMODO_GOBLIN, FUENTE_UAL2_ESCUDO],   # 28/12: cuerpo propio, mismos 28 huesos que el guerrero (sus dedos los lleva PunoGoblin)
	# 28/12: trae los suyos (Idle, Walking, Running y DisparoHonda); de fuera, golpe, muerte, quemarse y ahogarse. Con ellos la honda cuelga en su reposo, rígida con la mano.
	"goblin_hondero": [FUENTE_KIMODO_GOBLIN, {"ruta": "res://arte/modelos/goblin_warrior_chibi.glb", "referencia": "Idle", "clips": {"drowning": "Drowning"}}],
	"marimanta": [FUENTE_MIXAMO_ANCIANA],
	"alchemist_elf": [FUENTE_MIXAMO_NPC],
	"elemental_bosque": [FUENTE_ELEMENTAL_SENTADO],        # 1/12: sentado y levantarse del jefe (ver FUENTE_ELEMENTAL_SENTADO)
}

## Modelo (id de GLB) -> de dónde toma sus clips. Solo para modelos que NO traen AnimationPlayer propio. Cada fuente es un GLB de la familia (mismos
## nombres de hueso Mixamo, aunque no la misma pose de reposo) con:
##   · «ruta»: el GLB (con esqueleto y AnimationPlayer; la malla da igual y puede faltar: arte/meshy/solo_clips.py la quita);
##   · «referencia»: el clip de la fuente con el que los pies de la fuente pisan el suelo del destino (el reposo de pie; por defecto «Idle»);
##   · «clips»: {nombre en el destino: nombre en la fuente}. Vacío = todos los de la fuente con su propio nombre;
##   · «centrar» (opcional): nombres de clip de la fuente cuya cadera se centra sobre el personaje (`_centrar_cadera`).
## Si dos fuentes dan el mismo nombre de clip, gana la primera.
## SANTA COMPAÑA (9/11): la Willow Fernstep de Meshy pasada por Mixamo (los mismos huesos que jugadora_base), recortada a esqueleto
## y clips con arte/meshy/solo_clips.py (0,3 MB; el GLB con malla son 19 MB y no entra en el repo). Trae cuatro, y de ellos importan
## dos, uno para cada portador de la procesión:
##   Spear_Walk     anda con la mano CERRADA sobre un mango, como quien lleva una lanza: el que porta la cruz-bastón
##   Unsteady_Walk  anda tambaleándose, de ánima: el que porta la vela
## Las entradas van por ID DE PERSONAJE, no por GLB, porque las dos variantes comparten modelo (ver Pj3D.MODELO_DE).
const RUTA_CLIPS_SANTA: String = "res://arte/meshy/santa_compana_clips.glb"
## 9/11 (Pablo: «mira cómo no está bien al andar»): el andar va con el nombre «Walking», NO con el rol «walk». Pj3D.SINONIMOS
## busca el rol walk como ["walking", "walk"] EN ESE ORDEN, así que mientras el clip se llamó «walk» el juego seguía andando con
## el «Walking» de la elfa y el andar de cada portador no se usaba nunca. Y ese Walking es el que se ve cruzado: medido con
## herramientas/medidas_piernas_clip.gd, junta los pies a 0,045 cuando en reposo están a 0,196 (anda sobre una línea, y con la
## túnica ancha las piernas se solapan). Unsteady_Walk los separa 0,12-0,26 y Spear_Walk, 0,068.
const FUENTE_SANTA_CRUZ: Dictionary = {
	"ruta": RUTA_CLIPS_SANTA, "referencia": "Spear_Walk", "clips": {"Walking": "Spear_Walk", "run": "Running"}}
const FUENTE_SANTA_VELA: Dictionary = {
	"ruta": RUTA_CLIPS_SANTA, "referencia": "Walking", "clips": {"Walking": "Unsteady_Walk", "run": "Running"}}

## CLIPS DE MARCHA (15/12/2026, Pablo: «revisados los clips, aprobados»): frenadas, medias vueltas, arranques, paso lateral y retroceso de Mixamo, juntados en
## arte/animaciones/marcha_mixamo_clips.glb con herramientas/mixamo_clips_a_glb.gd. Traen el avance en la cadera: `ClipsMarcha` (jugador/clips_marcha.gd) saca
## la copia «en el sitio» que usa `Pj3D.jugar_marcha`. Los nombres de destino no contienen ninguna clave de Pj3D.SINONIMOS. Si el GLB no está (los FBX de Mixamo
## no se redistribuyen: cada máquina los baja), la fuente no aporta nada y la jugadora se mueve como antes.
##   mx_frena_c / mx_frena_p      frenada corriendo / andando          mx_vuelta_c / mx_vuelta_p   media vuelta corriendo / andando
##   mx_arranca_c / mx_arranca_p  arranque a correr / a andar          mx_lado_i / mx_lado_d / mx_atras   paso lateral izquierda / derecha y retroceso (bucles)
## El resto de los 16 aprobados van como alternativas (mx_alt_*), sin usar todavía.
const RUTA_CLIPS_MARCHA: String = "res://arte/animaciones/marcha_mixamo_clips.glb"
const FUENTE_CLIPS_MARCHA: Dictionary = {
	"ruta": RUTA_CLIPS_MARCHA, "referencia": "Idle", "clips": {
		"mx_frena_c": "Run_To_Stop_3", "mx_frena_p": "Female_Stop_Walking", "mx_vuelta_c": "Running_Turn_180", "mx_vuelta_p": "Walking_Turn_180",
		"mx_arranca_c": "Idle_To_Running", "mx_arranca_p": "Start_Walking_3", "mx_lado_i": "Standing_Walk_Left", "mx_lado_d": "Standing_Walk_Right",
		"mx_atras": "Walking_Backwards",
		"mx_alt_frena_c2": "Run_To_Stop_2", "mx_alt_frena_c3": "Standing_Run_Forward_Stop", "mx_alt_frena_p2": "Stop_Walking", "mx_alt_curva": "Sprint_Turn",
		"mx_alt_vuelta_quieta": "Quick_180_Turn", "mx_alt_lado_i": "Left_Strafe_Walk", "mx_alt_lado_d": "Right_Strafe_Walk",
	}}

## CLIPS DE KIMODO (15/12/2026, Pablo: «para sentarse, tumbarse, asustarse, reír y llorar están correctas»): animación generada por IA (Kimodo de NVIDIA en UE 5.9,
## modelo Kimodo-SOMA-RP con NVIDIA Open Model License) sobre el esqueleto de jugadora_intermedia y juntada en arte/animaciones/kimodo_clips.glb con
## herramientas/mixamo_clips_a_glb.gd (funde el hueso raíz de Unreal y saca los bucles). Sin dedos (se quedan en Pj3D.MANO_RELAJADA). Ningún rol los usa todavía:
## están para NPC y escenas. Los nombres de destino no contienen ninguna clave de Pj3D.SINONIMOS.
##   kim_sentarse / kim_sentada   se sienta en el suelo (5 s, una vez) / sentada, bucle 2 s      kim_tumbarse / kim_tumbada   se tumba a dormir (6 s) / tumbada, bucle 2 s
##   kim_llorar / kim_llorando    llora de pie (4 s) / bucle 2 s      kim_asustarse  susto, una vez (3 s)      kim_reir / kim_reir2  se ríe, dos versiones (4 s)
## «referencia»: «andar» (el andar de Kimodo, de pie) fija la altura de los pies. «bucle»: clips de la fuente que se marcan en bucle (el GLB no guarda el modo).
## 16/12/2026 (Pablo, tanda 1 de docs/KIMODO_LISTA_ANIMACIONES_2026-12-15.md: «v2 están bien. Puedes utilizarlos»): seis clips más en el mismo GLB, para la jugadora
## y para los goblins (FUENTE_KIMODO_GOBLIN; el retarget de ClipsFamilia los lleva a su rig de Meshy). Roles en Pj3D.SINONIMOS y CLIPS_DE:
##   kim_quemarse  se sacude el fuego a palmadas (sacudirse_fuego_v2, recortado a 1,5 s): el «mano_quemada» del escudo y el prenderse (Combate3D)
##   kim_aturdido  tambaleo de aturdido, bucle de 2 s (aturdido_v2): goblin aturdido y la jugadora con la guardia rota
##   kim_golpe     encaja un golpe en el pecho y se recompone en el sitio (golpe_estomago_v2): `hit` del asesino y del guerrero
##   kim_morir     se tambalea, cae de rodillas y de bruces (morir_lado_v2): `death` del asesino
##   kim_asustado  encogido con los brazos sobre la cabeza, bucle (idle_asustado_v2) · kim_celebra  salta con el puño arriba (celebrar_v2): sin regla que los pida todavía
const RUTA_CLIPS_KIMODO: String = "res://arte/animaciones/kimodo_clips.glb"
const KIMODO_TANDA1: Dictionary = {
	"kim_quemarse": "sacudirse_fuego_v2", "kim_aturdido": "aturdido_v2_bucle", "kim_golpe": "golpe_estomago_v2", "kim_morir": "morir_lado_v2",
	"kim_asustado": "idle_asustado_v2_bucle", "kim_celebra": "celebrar_v2"}
const KIMODO_BUCLES: Array = ["descansar_sentada_bucle", "dormir_bucle", "llorar_bucle", "idle_asustado_v2_bucle", "aturdido_v2_bucle"]
## El tramo de la sacudida que se usa: lo bastante corto para el aturdimiento del escudo (1,2 s) y para no dejar quieto al que arde mucho rato.
const KIMODO_RECORTES: Dictionary = {"sacudirse_fuego_v2": [0.3, 1.8]}
const FUENTE_CLIPS_KIMODO: Dictionary = {
	"ruta": RUTA_CLIPS_KIMODO, "referencia": "andar", "bucle": KIMODO_BUCLES, "recortar": KIMODO_RECORTES, "clips": {
		"kim_sentarse": "descansar_sentada", "kim_sentada": "descansar_sentada_bucle", "kim_tumbarse": "dormir", "kim_tumbada": "dormir_bucle",
		"kim_llorar": "llorar", "kim_llorando": "llorar_bucle", "kim_asustarse": "asustarse", "kim_reir": "reir", "kim_reir2": "reir_v2",
		"kim_quemarse": "sacudirse_fuego_v2", "kim_aturdido": "aturdido_v2_bucle", "kim_golpe": "golpe_estomago_v2", "kim_morir": "morir_lado_v2",
		"kim_asustado": "idle_asustado_v2_bucle", "kim_celebra": "celebrar_v2",
	}}
const FUENTE_KIMODO_GOBLIN: Dictionary = {
	"ruta": RUTA_CLIPS_KIMODO, "referencia": "andar", "bucle": KIMODO_BUCLES, "recortar": KIMODO_RECORTES, "clips": KIMODO_TANDA1}

const FUENTES: Dictionary = {
	"elfo_base": [
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
	],
	# Jugadora base (23/10, Meshy «Willow Fernstep» pasada a Mixamo, 65 huesos con dedos + headfront): los 22 clips de la elfa actual.
	"jugadora_base": [
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
		FUENTE_CLIPS_JUGADORA,       # 24/10: abrir_cofre, agacharse, ofrecer, saludo y empujar (ver arriba)
		FUENTE_UNA_MANO,             # 24/10: los tres casts a una mano (CastOneHandFront / Up / Ground)
		FUENTE_CLIPS_CARGA,          # 4/11: cargar_idle, cargar_andar, levantar, lanzar_objeto, dejar_objeto y coger_lanzar (ver arriba)
		FUENTE_CLIPS_MIXAMO,         # 5/11: Mixamo_CastDosManos, Mixamo_Nadar, Mixamo_Flotar y Mixamo_Voltereta (ver arriba)
		FUENTE_CLIPS_UAL,            # 25/11: los cuatro del conjuro de Quaternius (flecha + fuego; ver arriba)
		FUENTE_CLIPS_UAL2,           # 25/11: abrir cofre pequeño y romper (ver arriba)
		FUENTE_EMPUJE_BLENDER,       # 9/12: el Empuje hecho en Blender (piloto)
	],
	# Jugadora de proporción intermedia (2/12, prueba de laboratorio; tools/autorig_jugadora_intermedia.py): el mismo esqueleto que jugadora_base, sus mismos clips.
	"jugadora_intermedia": [
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
		FUENTE_CLIPS_JUGADORA, FUENTE_UNA_MANO, FUENTE_CLIPS_CARGA, FUENTE_CLIPS_MIXAMO, FUENTE_CLIPS_UAL, FUENTE_CLIPS_UAL2, FUENTE_EMPUJE_BLENDER,
		FUENTE_CLIPS_MARCHA,         # 15/12: frenadas, medias vueltas, arranques y paso lateral (ver arriba)
		FUENTE_CLIPS_KIMODO,         # 15/12: sentarse, tumbarse, asustarse, reír y llorar generados con Kimodo (ver arriba)
	],
	# Chamán goblin (28/10): el esqueleto de Marimanta (66 huesos con las MISMAS bases de hueso: tools/autorig_chaman.py) y sus 7 clips (idle, andar de anciana, hablar, tramar, correr); las reacciones
	# (hit, death, ahogarse), del goblin guerrero como las del asesino. `trazar` y `clavar` los genera AnimacionesChaman. Con `{}` se traen todos los de Marimanta con su nombre.
	"goblin_chaman_rig": [
		{"ruta": "res://arte/modelos/marimanta.glb", "referencia": "Idle_02", "clips": {}},
		{"ruta": "res://arte/modelos/goblin_warrior_chibi.glb", "referencia": "Idle", "clips": {
			"hit": "SlapReaction", "death": "Die", "drowning": "Drowning",
		}},
		FUENTE_MIXAMO_ANCIANA,       # 5/11: Mixamo_Rezar, alternativa para mirar (los Old_Man_* se retiraron: no sujetan el bastón)
	],
	# Santa Compaña (9/11): el rig sale de tools/autorig_fantasma.py con el fantasma de donante, así que su esqueleto es el de
	# elfo_base y hereda los 22 clips de la elfa. Lo único que cambia entre las dos variantes es el ANDAR, y por eso van por id.
	# Fantasma elfo (10/11, Pablo: «el fantasma se bloquea en el laboratorio»). Su esqueleto es el de elfo_base (tools/autorig_fantasma.py),
	# pero se añadió al LabHumanoide3D sin esta entrada: cargaba con CERO clips y se quedaba clavado en reposo, sin que nada fallara.
	# Hereda los clips de la elfa, igual que elfo_base, salvo el ANDAR (Pablo, 10/11: «ponle el andar tipo zombi»): el tambaleante
	# Unsteady_Walk, que entra como «Walking» por la misma razón que en la procesión (ver FUENTE_SANTA_VELA). Va primero y gana.
	"fantasma_elfo_rig": [
		FUENTE_SANTA_VELA,
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
		FUENTE_MIXAMO_SURGIR,
	],
	"santa_compana_cruz": [
		FUENTE_SANTA_CRUZ,
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
		FUENTE_MIXAMO_SURGIR,
	],
	"santa_compana_vela": [
		FUENTE_SANTA_VELA,
		{"ruta": "res://arte/modelos/chibi_elf.glb", "referencia": "Idle", "clips": {}},
		FUENTE_MIXAMO_SURGIR,
	],
	# Goblin asesino (22/10): el movimiento sale de «Gribble the Goblin, All Animations» (Meshy; solo su esqueleto y sus clips) y las reacciones, de los
	# clips del goblin guerrero (el mismo rig de Meshy). Nombres de destino = los de los roles de Pj3D.SINONIMOS.
	"goblin_asesino": [
		{"ruta": "res://arte/meshy/gribble_clips.glb", "referencia": "Combat_Stance", "centrar": ["Combat_Stance"], "clips": {
			"idle": "Combat_Stance",                              # guardia con las rodillas dobladas
			"walk": "Crouch_Walk_with_Torch",                     # el andar agazapado hacia delante (lleva el brazo de la antorcha)
			"run": "Running",
			"paso_lado": "Cautious_Crouch_Walk_Right_inplace",    # agazapado, pero de LADO (no sirve para avanzar)
			"guardia": "_01a165a5_cbee_74b5_b15b_32bb9f9f273a",   # sin nombre: pasos de boxeador con la guardia alta; avanza (no es un ataque)
		}},
		{"ruta": "res://arte/modelos/goblin_warrior_chibi.glb", "referencia": "Idle", "clips": {
			"hit": "SlapReaction", "death": "Die", "drowning": "Drowning",
		}},
		# 1/12 (Pablo: «busca en el repositorio de mixamo si hay algún ataque tipo puñalada», con un vídeo de estocada a fondo con las dos manos):
		# arte/meshy/asesino_mixamo_clips.glb, del espejo Linzhan/Mixamo-Animations-Characters (para el juego se bajan de mixamo.com) con
		# herramientas/mixamo_clips_a_glb.gd. Sin pistas de dedos (dedos_reposo): las manos se quedan en el puño de Pj3D.MANO_RELAJADA.
		#   estocada          Double_Dagger_Stab: guardia, zancada y las DOS dagas hacia delante a la vez (la de la referencia)
		#   estocada_zancada  Standing_Torch_Melee_Attack_Stab: zancada más honda, pero clava con un solo brazo (alternativa)
		#   idle_cuchillo     Knife_Idle: guardia con cuchillo en agarre invertido (alternativa al idle)
		#   asesinato         Stealth_Assassination_2: asesinato por la espalda, 7 s (para el acecho)
		{"ruta": "res://arte/meshy/asesino_mixamo_clips.glb", "referencia": "Knife_Idle",
			"centrar": ["Knife_Idle", "Double_Dagger_Stab", "Standing_Torch_Melee_Attack_Stab"], "dedos_reposo": ["Left", "Right"], "clips": {
			"estocada": "Double_Dagger_Stab", "estocada_zancada": "Standing_Torch_Melee_Attack_Stab",
			"idle_cuchillo": "Knife_Idle", "asesinato": "Stealth_Assassination_2",
		}},
		FUENTE_KIMODO_GOBLIN,        # 16/12: golpe y muerte propios (kim_golpe, kim_morir; ver Pj3D.CLIPS_DE), quemarse y aturdido
	],
}

## Muestreo de los clips traducidos (los de la fuente van a 30 fps).
const FPS_MUESTREO: float = 30.0
## Cadera de la fuente por debajo de esto (u) = no se puede calcular la relación de alturas: se deja la escala en 1.
const CADERA_MIN: float = 0.01
## Terminaciones de los huesos que cuentan como «suela» para apoyar los pies (el más bajo de ellos manda).
const HUESOS_SUELA: PackedStringArray = ["Foot", "ToeBase", "Toe_End"]
## Clip de la fuente con el que se mide la altura de los pies si la fuente no dice otro (el reposo de pie).
const CLIP_REFERENCIA: String = "Idle"

## TOPE DE HUNDIMIENTO (9/11, Pablo: «sí, arréglalo»). El retarget sube o baja cada clip una cantidad FIJA, medida con el clip de referencia
## (el reposo de pie). Eso vale mientras el personaje esté de pie, pero no cuando el clip lo tumba o lo arrodilla: ahí las proporciones del
## destino no son las de la fuente y el cuerpo acaba por debajo del suelo. Medido con herramientas/medidas_hundimiento.gd (fracción del alto):
##   Dead                -0,229  al caer, el cuerpo TUMBADO entero se mete bajo el suelo
##   ChargedGroundSlam   -0,057  se arrodilla y la rodilla queda enterrada
##   RollDodge           -0,083  la voltereta
## Y no es cosa de un personaje: la jugadora se hunde en los mismos tres (Dead -0,130). Así que en cada fotograma se sube lo justo para que
## nada quede bajo el suelo. SOLO SUBE, nunca baja: un clip puede estar en el aire (saltos, nadar) y eso no se toca.
## Qué cuenta para el tope: NO vale mirar solo la «suela», porque en una muerte de espaldas lo que toca el suelo es la espalda y subir la
## figura por el pie la dejaría flotando. Tampoco vale mirar TODOS los huesos: al rodar, las manos pasan por el suelo y los dedos llegan a
## -0,24, así que la voltereta botaría 0,24 por culpa de un meñique. Se miran el tronco y las piernas, y se deja fuera la cadena del brazo.
## Lo que esto cuesta: en la voltereta el mayor salto vertical de la cadera entre dos fotogramas pasa de 0,097 a 0,121 del alto (el tope
## levanta mientras el cuerpo rueda). A cambio, en la muerte BAJA de 0,452 a 0,288: la caída queda menos brusca que antes.
const APOYO_FUERA: PackedStringArray = ["Shoulder", "Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky"]
## El suelo está en y = 0 en el espacio del esqueleto (el reposo apoya ahí los pies). Los huesos van DENTRO de la carne, así que dejar el más
## bajo justo en 0 todavía mete algo de malla bajo el suelo; es mucho mejor que los 0,23 de antes y no levanta la figura de más.
const SUELO_Y: float = 0.0
## false = sin tope (para medir el antes y el después en las pruebas; hay que vaciar la caché con `vaciar_cache()`).
static var tope_hundimiento_activo: bool = true
## Tolerancia (en grados) de la rotación del nodo del esqueleto respecto al modelo: por encima, el retarget asume que fuente y destino difieren y avisa.
const GIRO_NODO_TOL: float = 1.0

## ALINEAR EL REPOSO (24/10, Pipeline, diario 255; el «Rest Fixer» de PLAN_RIGGING §4): id del GLB destino -> huesos (nombre sin «mixamorig_» ni lado) cuyo TRAMO
## (de su articulación a la del hijo) se alinea con el de la fuente antes de copiar el movimiento. Sin alinear, el retarget copia el giro de cada hueso
## RESPECTO A SU REPOSO, así que una diferencia de reposo pasa entera al destino: chibi_elf tiene en reposo la rodilla doblada hacia ATRÁS (muslo −10,7°,
## espinilla +22°, 31° de ángulo) y sus clips la llevan hacia delante (idle: muslo +12,7°, espinilla −13,8°); jugadora_base tiene la pierna recta en
## reposo (6,6°), así que heredaba esos 31° de más: rodillas a 63–69° en idle y la cadera 8 cm más baja (medido en
## herramientas/prueba_rigging_postura.gd). Lo mismo los brazos: su reposo en A (31° de la vertical) frente al de la fuente (40°) los dejaba pegados al cuerpo y
## adelantados (idle: 4° de apertura y 8° hacia delante; chibi_elf, 12° y 0°). Alineado, el tramo del destino apunta adonde apunta el de la fuente (el giro
## sobre su propio eje sigue siendo el de antes). Solo los huesos listados: la columna, el cuello y la cabeza de jugadora_base van mejor sin alinear (su
## reposo es el de la malla y ya quedan a ≤5° de los de chibi_elf), y el pie y la mano conservan su reposo. Los clips de otros destinos (goblins, elfo_base,
## EXTRAS de la elfa) no cambian.
const ALINEAR_REPOSO: Dictionary = {
	# 24/10 (Pablo: «la postura de las manos al andar»): también la muñeca («Hand»: el tramo muñeca → primera falange, si la fuente tiene un hijo con el mismo
	# nombre; si no, queda como estaba). Los dedos no se alinean: no tienen pista en la fuente y su reposo lo cierra Pj3D.MANO_RELAJADA.
	# 25/10 (Pablo: «los pies están girados»): también el pie («Foot»: tramo tobillo → base de los dedos). Sin alinearlo, el pie izquierdo apuntaba 11,5° hacia
	# DENTRO en idle y el derecho 1,4°, cuando la fuente los lleva hacia fuera; el tramo alineado copia la orientación del pie de la fuente.
	"jugadora_base": ["UpLeg", "Leg", "Arm", "ForeArm", "Hand", "Foot"],
	"jugadora_intermedia": ["UpLeg", "Leg", "Arm", "ForeArm", "Hand", "Foot"],      # 2/12: como jugadora_base (mismo esqueleto, otra pose A)
	# 5/11 (Pablo: «en el alquimista revisa tabernero, están los brazos mal, no se posicionan adelante»): los rigs de Meshy de 27 huesos (alquimista, goblins) tienen el reposo de los
	# brazos distinto al Y Bot de Mixamo y los clips de Mixamo (solo entran por EXTRAS: sus clips propios no pasan por aquí) les dejaban los brazos caídos y atrás. Solo brazos.
	"alchemist_elf": ["Arm", "ForeArm", "Hand"],
	"goblin_archer_chibi": ["Arm", "ForeArm", "Hand"],
	"goblin_warrior_chibi": ["Arm", "ForeArm", "Hand"],
	"goblin_tapadero": ["Arm", "ForeArm", "Hand"],
	"goblin_hondero": ["Arm", "ForeArm", "Hand"],
	# 7/12 (Pablo, revisión de animaciones: «brazos cruzados» en ElemSentado, ElemSentado2, ElemIncorpora y ElemErguirse; «brazos al revés» en ElemIncorpora2):
	# el rig de Meshy del elemental tiene otro reposo de brazos que el Y Bot y los clips de Mixamo le cruzaban los brazos por delante del pecho.
	"elemental_bosque": ["Arm", "ForeArm", "Hand"],
}
## false = retarget de antes sin alinear (para medir el antes y el después en las pruebas; hay que vaciar la caché con `vaciar_cache()`).
static var alinear_activo: bool = true

## 1/1/2027 (habitante varón, Pj3D.MALLA_DE): dos mallas con los MISMOS huesos y las mismas fuentes de clips pero otras medidas (altura de cadera, largo de
## hueso) no pueden compartir los clips ya traducidos. Quien pide clips para una malla propia pone aquí su apellido («|habitante_varon») justo antes de pedir,
## y todo lo que se guarda va con él. Vacío para todos los demás: sus claves no cambian.
static var variante: String = ""
static var _cache: Dictionary = {}     ## id del GLB destino (+ variante) -> {nombre de clip: Animation}
static var _cache_clip: Dictionary = {}    ## id|ruta|clip -> Animation traducida suelta (ver `traducir_clip`)


static func tiene_fuente(glb_id: String) -> bool:
	return FUENTES.has(glb_id)


## Olvida los clips ya traducidos (las pruebas que comparan con y sin `alinear_activo`). Los Pj3D ya cargados conservan los suyos.
static func vaciar_cache() -> void:
	_cache.clear()
	_cache_clip.clear()


## Los huesos que se alinean al reposo de la fuente en el destino `glb_id` (ALINEAR_REPOSO), o ninguno.
static func alinear_de(glb_id: String) -> Array:
	return (ALINEAR_REPOSO.get(glb_id, []) as Array) if alinear_activo else []


static func tiene_extras(glb_id: String) -> bool:
	return EXTRAS.has(glb_id)


## Los clips de más (EXTRAS) de un modelo que ya trae los suyos, traducidos a su esqueleto `sk_d`. Mismas reglas que `clips_para`, y los clips que la fuente marca como «plantar»
## apoyan la suela más baja a la altura que tiene el Idle PROPIO del modelo (`ap`), no a la del reposo del esqueleto: la elfa jugadora pisa 2 % del alto por debajo de su reposo.
static func extras_para(glb_id: String, modelo_d: Node3D, sk_d: Skeleton3D, ap: AnimationPlayer = null) -> Dictionary:
	var clave: String = "extras|" + glb_id + variante
	if _cache.has(clave):
		return _cache[clave]
	var res: Dictionary = {}
	var objetivo: float = NAN
	if ap != null and ap.has_animation(CLIP_REFERENCIA):
		objetivo = _suela_de_clip(sk_d, ap.get_animation(CLIP_REFERENCIA))
	for f in (EXTRAS.get(glb_id, []) as Array):
		var fuente: Dictionary = (f as Dictionary).duplicate()
		if not is_nan(objetivo):
			fuente["suela_objetivo"] = objetivo
		_traer_de(fuente, modelo_d, sk_d, res, alinear_de(glb_id))
	if not res.is_empty():
		_cache[clave] = res
	return res


## Altura (espacio del esqueleto) de la suela más baja de `sk` con el clip `an` en su primer fotograma. El clip es de ESTE esqueleto (sus pistas, sus huesos).
static func _suela_de_clip(sk: Skeleton3D, an: Animation) -> float:
	var cadera: int = sk.find_bone("mixamorig_Hips")
	var rot: Dictionary = {}
	var p_cad: Vector3 = sk.get_bone_rest(cadera).origin if cadera >= 0 else Vector3.ZERO
	for t in range(an.get_track_count()):
		var b: int = sk.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if b < 0 or an.track_get_key_count(t) == 0:
			continue
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[b] = an.rotation_track_interpolate(t, 0.0)
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D and b == cadera:
			p_cad = an.position_track_interpolate(t, 0.0)
	var g: Dictionary = {}
	var minimo: float = INF
	for i in _Ctx._orden(sk):
		var q: Quaternion = rot.get(i, _Ctx._quat(sk.get_bone_rest(i).basis))
		var loc := Transform3D(Basis(q), p_cad if i == cadera else sk.get_bone_rest(i).origin)
		var p: int = sk.get_bone_parent(i)
		g[i] = loc if p < 0 else (g[p] as Transform3D) * loc
		for fin in HUESOS_SUELA:
			if sk.get_bone_name(i).ends_with(fin):
				minimo = minf(minimo, (g[i] as Transform3D).origin.y)
				break
	return minimo if minimo != INF else NAN


## Los clips de la familia ya traducidos al esqueleto `sk_d` del modelo `modelo_d` (raíz de la escena del GLB `glb_id`). Las pistas llevan la ruta
## del esqueleto relativa a `modelo_d`, así que el AnimationPlayer ha de colgar de `modelo_d` (root_node = ".."). Vacío si algo falla.
static func clips_para(glb_id: String, modelo_d: Node3D, sk_d: Skeleton3D) -> Dictionary:
	if _cache.has(glb_id + variante):
		return _cache[glb_id + variante]
	var res: Dictionary = {}
	for f in (FUENTES.get(glb_id, []) as Array):
		_traer_de(f as Dictionary, modelo_d, sk_d, res, alinear_de(glb_id))
	if not res.is_empty():
		_cache[glb_id + variante] = res
	return res


## Un clip suelto de OTRO GLB de la familia (p. ej. el BeHit_FlyUp del empujado) traducido al esqueleto `sk_d`, o null. Sin la subida de pies de los clips
## de `clips_para`: quien lo use (Pj3D._construir_clip) reescribe la cadera con sus propias alturas y solo toma de aquí la traslación RELATIVA y los giros.
## `escala_cadera` > 0 sustituye la relación de alturas de cadera por esa escala (para vuelos y caídas, que deben ser del mismo tamaño RELATIVO al modelo entero).
static func traducir_clip(glb_id: String, ruta: String, clip: String, modelo_d: Node3D, sk_d: Skeleton3D, escala_cadera: float = 0.0) -> Animation:
	var clave: String = glb_id + variante + "|" + ruta + "|" + clip
	if _cache_clip.has(clave):
		return _cache_clip[clave] as Animation
	var res: Animation = null
	var fuente: Node3D = _abrir(ruta)
	if fuente != null:
		var sks: Array[Node] = fuente.find_children("*", "Skeleton3D", true, false)
		var aps: Array[Node] = fuente.find_children("*", "AnimationPlayer", true, false)
		if not sks.is_empty() and not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation(clip):
			var c := _Ctx.new()
			c.preparar(fuente, sks[0] as Skeleton3D, modelo_d, sk_d, alinear_de(glb_id))
			if escala_cadera > 0.0:
				c.escala_cadera = escala_cadera
			res = (c.traducir((aps[0] as AnimationPlayer).get_animation(clip), String(modelo_d.get_path_to(sk_d)) + ":") as Array)[0]
		fuente.free()
	_cache_clip[clave] = res
	return res


static func _abrir(ruta: String) -> Node3D:
	if ruta == "" or not ResourceLoader.exists(ruta):
		return null
	var sc: PackedScene = load(ruta) as PackedScene
	return sc.instantiate() as Node3D if sc != null else null


## Traduce los clips de la fuente `f` (ver FUENTES) y los añade a `res` (sin pisar los que ya estén). `alinear`: ver ALINEAR_REPOSO.
static func _traer_de(f: Dictionary, modelo_d: Node3D, sk_d: Skeleton3D, res: Dictionary, alinear: Array = []) -> void:
	var fuente: Node3D = _abrir(String(f.get("ruta", "")))
	if fuente == null:
		return
	var sks: Array[Node] = fuente.find_children("*", "Skeleton3D", true, false)
	var aps: Array[Node] = fuente.find_children("*", "AnimationPlayer", true, false)
	if sks.is_empty() or aps.is_empty():
		fuente.free()
		return
	var ap_s: AnimationPlayer = aps[0] as AnimationPlayer
	var c := _Ctx.new()
	# «alinear_extra» (opcional): huesos que se alinean SOLO con esta fuente (los dedos de los clips UAL), además de los del destino.
	var alinear_f: Array = alinear + (f.get("alinear_extra", []) as Array) if not alinear.is_empty() else alinear
	c.preparar(fuente, sks[0] as Skeleton3D, modelo_d, sk_d, alinear_f)
	var base: String = String(modelo_d.get_path_to(sk_d)) + ":"
	# 1) la altura de los pies: con el clip de referencia de la fuente, cuánto hay que subir/bajar la cadera destino.
	var referencia: String = String(f.get("referencia", CLIP_REFERENCIA))
	var sube: float = 0.0
	if ap_s.has_animation(referencia):
		c.sube = 0.0
		var medido: Array = c.traducir(ap_s.get_animation(referencia), base)
		sube = c.suela_reposo - float(medido[1])
	c.sube = sube
	# El tope de hundimiento se enciende AQUÍ, no antes: la pasada de arriba mide con el clip de referencia cuánto hay que subir el
	# clip entero, y si el tope ya estuviera puesto falsearía esa medida. No se usa en `traducir_clip` (el empujado y levantarse de
	# Pj3D), que reescribe la cadera con sus propias alturas y no quiere que nadie le toque la vertical.
	c.tope = tope_hundimiento_activo
	# 2) los clips pedidos (o todos, con su nombre)
	var pedidos: Dictionary = (f.get("clips", {}) as Dictionary).duplicate()
	if pedidos.is_empty():
		for nombre in ap_s.get_animation_list():
			pedidos[nombre] = nombre
	for destino in pedidos.keys():
		var origen: String = String(pedidos[destino])
		if res.has(destino):
			continue
		if not ap_s.has_animation(origen):
			push_warning("ClipsFamilia: la fuente %s no tiene el clip «%s»" % [f.get("ruta", ""), origen])
			continue
		c.plantar = (f.get("plantar", []) as Array).has(origen)
		c.suela_objetivo = float(f.get("suela_objetivo", NAN))
		var traducido: Animation = (c.traducir(ap_s.get_animation(origen), base) as Array)[0]
		var tramo: Variant = (f.get("recortar", {}) as Dictionary).get(origen)
		if tramo != null:
			traducido = recortar(traducido, float(tramo[0]), float(tramo[1]))       # 16/12: solo un tramo del clip (KIMODO_RECORTES)
		if (f.get("bucle", []) as Array).has(origen):
			traducido.loop_mode = Animation.LOOP_LINEAR
		if (f.get("centrar", []) as Array).has(origen):
			_centrar_cadera(traducido, sk_d)
		if (f.get("espejo", []) as Array).has(origen):
			espejar(traducido, sk_d)
		for lado_j in (f.get("dedos_juntos", []) as Array):
			juntar_dedos(traducido, sk_d, String(lado_j))
		for lado_r in (f.get("dedos_reposo", []) as Array):
			quitar_dedos(traducido, String(lado_r))
		res[destino] = traducido
	fuente.free()


## Copia del tramo [desde, hasta] s de `an`, empezando en 0 (para «recortar» de una fuente). Cada pista lleva claves en los dos extremos, muestreadas del original.
static func recortar(an: Animation, desde: float, hasta: float) -> Animation:
	var r := Animation.new()
	hasta = minf(hasta, an.length)
	r.length = hasta - desde
	r.loop_mode = an.loop_mode
	for i in an.get_track_count():
		var tipo: int = an.track_get_type(i)
		var t: int = r.add_track(tipo)
		r.track_set_path(t, an.track_get_path(i))
		r.track_set_interpolation_type(t, an.track_get_interpolation_type(i))
		var extremos: Array = [desde, hasta]
		for e in extremos:
			var v: Variant
			match tipo:
				Animation.TYPE_POSITION_3D: v = an.position_track_interpolate(i, e)
				Animation.TYPE_ROTATION_3D: v = an.rotation_track_interpolate(i, e)
				Animation.TYPE_SCALE_3D: v = an.scale_track_interpolate(i, e)
				_: v = an.value_track_interpolate(i, e) if tipo == Animation.TYPE_VALUE else null
			if v != null:
				r.track_insert_key(t, float(e) - desde, v)
		for k in an.track_get_key_count(i):
			var kt: float = an.track_get_key_time(i, k)
			if kt > desde + 0.0001 and kt < hasta - 0.0001:
				r.track_insert_key(t, kt - desde, an.track_get_key_value(i, k))
	return r


## Quita al clip `an` el desplazamiento medio de la cadera en el plano del suelo, para que quede centrado sobre el personaje (los clips «en el sitio» de Mixamo traen la
## postura puesta a un lado: Combat_Stance de Gribble desplaza la cadera 0,34 de su alto de cadera). La altura no se toca.
## ESPEJO (25/11, Pablo: «cambia el lanzamiento de la mano izquierda a la derecha, por el libro en la otra mano»): refleja el clip `an` (ya traducido a `sk_d`) de izquierda a
## derecha. Se copia el MOVIMIENTO, como en el retarget: lo que gira cada hueso respecto a su reposo, en el espacio del esqueleto (`D = G · G_reposo⁻¹`), pasa a su hueso
## gemelo (Left ↔ Right) reflejado en el plano de simetría del cuerpo, y se vuelve a aplicar sobre el reposo de ese gemelo. Vale porque el reposo de la jugadora es simétrico
## (el de Mixamo). El eje lateral se mide del reposo (de la cadera derecha a la izquierda). La cadera se refleja también en posición. Todas las pistas de giro han de
## tener las claves en los mismos instantes (así salen de `_Ctx.traducir`).
static func espejar(an: Animation, sk_d: Skeleton3D) -> void:
	var n: int = sk_d.get_bone_count()
	var li: int = sk_d.find_bone("mixamorig_LeftUpLeg")
	var ri: int = sk_d.find_bone("mixamorig_RightUpLeg")
	if li < 0 or ri < 0:
		return
	var lat: Vector3 = (sk_d.get_bone_global_rest(li).origin - sk_d.get_bone_global_rest(ri).origin).normalized()
	var gemelo: Array = []
	var pista: Array = []                 # hueso -> pista de giro (-1 = sin pista)
	gemelo.resize(n)
	pista.resize(n)
	pista.fill(-1)
	var g_rest: Array = []
	for i in range(n):
		var nom: String = sk_d.get_bone_name(i)
		var otro: String = nom.replace("Left", "§").replace("Right", "Left").replace("§", "Right")
		var j: int = sk_d.find_bone(otro)
		gemelo[i] = j if j >= 0 else i
		g_rest.append(_Ctx._quat(sk_d.get_bone_global_rest(i).basis))
	var t_cad: int = -1
	var cadera: int = sk_d.find_bone("mixamorig_Hips")
	for t in range(an.get_track_count()):
		var b: int = sk_d.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			pista[b] = t
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D and b == cadera:
			t_cad = t
	var orden: Array = _Ctx._orden(sk_d)
	var ref: int = -1
	for i in range(n):
		if int(pista[i]) >= 0:
			ref = int(pista[i])
			break
	if ref < 0:
		return
	var reflejar := func(q: Quaternion) -> Quaternion:
		var u := Vector3(q.x, q.y, q.z)
		var r: Vector3 = -(u - 2.0 * u.dot(lat) * lat)
		return Quaternion(r.x, r.y, r.z, q.w)
	for k in range(an.track_get_key_count(ref)):
		var g: Array = []
		g.resize(n)
		for i in orden:
			var p: int = sk_d.get_bone_parent(i)
			var loc: Quaternion = an.track_get_key_value(int(pista[i]), k) if int(pista[i]) >= 0 else _Ctx._quat(sk_d.get_bone_rest(i).basis)
			g[i] = loc if p < 0 else (g[p] as Quaternion) * loc
		var g2: Array = []
		g2.resize(n)
		for i in orden:
			var j: int = int(gemelo[i])
			if int(pista[i]) < 0 or int(pista[j]) < 0:
				# sin pista (lo que el clip no anima: la capa, las puntas): sigue a su padre en su reposo, como lo reproducirá el juego
				var pr: int = sk_d.get_bone_parent(i)
				var rl: Quaternion = _Ctx._quat(sk_d.get_bone_rest(i).basis)
				g2[i] = rl if pr < 0 else (g2[pr] as Quaternion) * rl
				continue
			var d: Quaternion = (g[j] as Quaternion) * (g_rest[j] as Quaternion).inverse()
			g2[i] = (reflejar.call(d) as Quaternion) * (g_rest[i] as Quaternion)
		for i in orden:
			if int(pista[i]) < 0:
				continue
			var p2: int = sk_d.get_bone_parent(i)
			var loc2: Quaternion = (g2[i] as Quaternion) if p2 < 0 else (g2[p2] as Quaternion).inverse() * (g2[i] as Quaternion)
			an.track_set_key_value(int(pista[i]), k, loc2.normalized())
	if t_cad >= 0:
		var reposo: Vector3 = sk_d.get_bone_rest(cadera).origin
		for k in range(an.track_get_key_count(t_cad)):
			var v: Vector3 = an.track_get_key_value(t_cad, k) - reposo
			an.track_set_key_value(t_cad, k, reposo + v - 2.0 * v.dot(lat) * lat)


## Quita al clip `an` las pistas de giro de los dedos de la mano `lado` («Left» | «Right»): esos dedos se quedan en su reposo (Pj3D.MANO_RELAJADA).
static func quitar_dedos(an: Animation, lado: String) -> void:
	for t in range(an.get_track_count() - 1, -1, -1):
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(an.track_get_path(t)).get_slice(":", 1).begins_with("mixamorig_%sHand" % lado) \
				and not String(an.track_get_path(t)).ends_with("Hand"):
			an.remove_track(t)


## DEDOS JUNTOS (25/11): en cada fotograma, el índice, el anular y el meñique de la mano `lado` se ponen como el CORAZÓN: la primera falange apunta adonde apunta la del
## corazón (sin abanico y doblada lo mismo) y las otras dos se doblan lo mismo que las suyas respecto a su reposo. Así la mano queda con los cuatro dedos juntos, como una
## palma abierta. Primero se probó solo quitar el abanico (girar en el plano de la palma): el índice y el corazón quedaban juntos, pero el anular y el meñique del clip se doblan
## el triple (70° frente a 28°) y la mano hacía una «V». `factor` 1 = como el corazón; 0 = como venían. El pulgar no se toca. Todo en el espacio del esqueleto; las pistas de
## giro han de tener las claves en los mismos instantes (las de `_Ctx.traducir`).
const DEDOS_JUNTOS_FACTOR: float = 1.0
## Paralelos, los dedos de la jugadora dejan huecos (los nudillos están separados y los dedos son finos): cada dedo se inclina además hacia el corazón en el plano de la palma
## lo justo para cerrar esta fracción del hueco en las puntas (0 = paralelos; 1 = las puntas en la línea del corazón, se montarían).
const DEDOS_JUNTOS_CIERRE: float = 0.6


static func juntar_dedos(an: Animation, sk_d: Skeleton3D, lado: String, factor: float = DEDOS_JUNTOS_FACTOR, cierre: float = DEDOS_JUNTOS_CIERRE) -> void:
	var pre: String = "mixamorig_%sHand" % lado
	var mano: int = sk_d.find_bone(pre)
	var medio: int = sk_d.find_bone(pre + "Middle1")
	var medio2: int = sk_d.find_bone(pre + "Middle2")
	var indice: int = sk_d.find_bone(pre + "Index1")
	var menique: int = sk_d.find_bone(pre + "Pinky1")
	if mano < 0 or medio < 0 or medio2 < 0 or indice < 0 or menique < 0:
		return
	var medio3: int = sk_d.find_bone(pre + "Middle3")
	var dedos: Array = []          # [falange 1, falange 2, falange 3] de los dedos que se juntan al corazón
	for d in ["Index", "Ring", "Pinky"]:
		var a: int = sk_d.find_bone(pre + d + "1")
		var b: int = sk_d.find_bone(pre + d + "2")
		var c3: int = sk_d.find_bone(pre + d + "3")
		if a >= 0 and b >= 0:
			dedos.append([a, b, c3])
	var n: int = sk_d.get_bone_count()
	var pista: Array = []
	pista.resize(n)
	pista.fill(-1)
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var b2: int = sk_d.find_bone(String(an.track_get_path(t)).get_slice(":", 1))
		if b2 >= 0:
			pista[b2] = t
	for par in dedos:
		if int(pista[int(par[0])]) < 0:
			return                   # sin pista en la falange no hay abanico que corregir: el clip deja ese dedo en su reposo
	var orden: Array = _Ctx._orden(sk_d)
	var ref: int = int(pista[medio])
	if ref < 0:
		return
	for k in range(an.track_get_key_count(ref)):
		# giros y posiciones globales (espacio del esqueleto) en esta clave; la cadera, en su reposo (no cambia direcciones)
		var g: Array = []
		var p: Array = []
		g.resize(n)
		p.resize(n)
		for i in orden:
			var pa: int = sk_d.get_bone_parent(i)
			var loc: Quaternion = an.track_get_key_value(int(pista[i]), k) if int(pista[i]) >= 0 else _Ctx._quat(sk_d.get_bone_rest(i).basis)
			g[i] = loc if pa < 0 else (g[pa] as Quaternion) * loc
			p[i] = sk_d.get_bone_rest(i).origin if pa < 0 else (p[pa] as Vector3) + (g[pa] as Quaternion) * sk_d.get_bone_rest(i).origin
		var dir_m: Vector3 = (p[medio2] as Vector3) - (p[medio] as Vector3)
		if dir_m.length() < 1e-10:
			continue
		dir_m = dir_m.normalized()
		# Dirección de cada falange del corazón (de su articulación a la siguiente), en el espacio del esqueleto.
		var cadena_m: Array = [medio, medio2, medio3, sk_d.find_bone(pre + "Middle4")]
		# El plano de la palma (para el cierre): su normal y el eje de lado a lado, perpendicular al corazón.
		var normal: Vector3 = ((p[menique] as Vector3) - (p[indice] as Vector3)).cross((p[medio] as Vector3) - (p[mano] as Vector3))
		var lateral: Vector3 = normal.cross(dir_m)
		# Umbrales diminutos: el esqueleto de la jugadora va en unidades muy pequeñas (los nudillos, a ~0,001 unos de otros; su producto vectorial, ~1e-6).
		var con_cierre: bool = cierre > 0.0 and normal.length() > 1e-14 and lateral.length() > 1e-14
		if con_cierre:
			normal = normal.normalized()
			lateral = lateral.normalized()
		for par in dedos:
			var cadena_f: Array = [int(par[0]), int(par[1]), int(par[2]), sk_d.find_bone(pre + sk_d.get_bone_name(int(par[0])).trim_prefix(pre).trim_suffix("1") + "4")]
			# Falange a falange, de la base a la punta: el giro mínimo que lleva su dirección (con su padre ya colocado) a la de la falange del corazón.
			var g_padre0: Quaternion = g[sk_d.get_bone_parent(int(cadena_f[0]))]
			var g_padre: Quaternion = g_padre0
			var g_base: Quaternion = Quaternion.IDENTITY
			var hecho: bool = false
			for j in range(3):
				var f: int = int(cadena_f[j])
				var sig: int = int(cadena_f[j + 1])
				var m: int = int(cadena_m[j])
				var m_sig: int = int(cadena_m[j + 1])
				if f < 0 or sig < 0 or m < 0 or m_sig < 0 or int(pista[f]) < 0:
					break
				var loc: Quaternion = an.track_get_key_value(int(pista[f]), k)
				var g_f: Quaternion = g_padre * loc
				var dir_f: Vector3 = g_f * sk_d.get_bone_rest(sig).origin
				var dir_c: Vector3 = (g[m] as Quaternion) * sk_d.get_bone_rest(m_sig).origin
				if dir_f.length() < 1e-10 or dir_c.length() < 1e-10:
					break
				var giro: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(dir_f.normalized(), dir_c.normalized()), factor)
				var g_nuevo: Quaternion = giro * g_f
				an.track_set_key_value(int(pista[f]), k, (g_padre.inverse() * g_nuevo).normalized())
				if j == 0:
					g_base = g_nuevo
					hecho = true
				g_padre = g_nuevo
			# Cierre: el dedo entero gira en la palma hacia el corazón (solo la 1ª falange; las otras la siguen con sus giros locales).
			var f1: int = int(cadena_f[0])
			if con_cierre and hecho:
				var largo: float = 0.0
				for j2 in range(1, 4):
					if int(cadena_f[j2]) >= 0:
						largo += sk_d.get_bone_rest(int(cadena_f[j2])).origin.length()
				var s: float = ((p[f1] as Vector3) - (p[medio] as Vector3)).dot(lateral)
				if largo > 1e-12:
					var a: float = asin(clampf(-cierre * s / largo, -0.7, 0.7))
					an.track_set_key_value(int(pista[f1]), k, (g_padre0.inverse() * (Quaternion(normal, a) * g_base)).normalized())


static func _centrar_cadera(an: Animation, sk_d: Skeleton3D) -> void:
	var cadera: int = sk_d.find_bone("mixamorig_Hips")
	if cadera < 0:
		return
	var reposo: Vector3 = sk_d.get_bone_rest(cadera).origin
	for t in range(an.get_track_count()):
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(an.track_get_path(t)).ends_with("mixamorig_Hips"):
			continue
		var n: int = an.track_get_key_count(t)
		if n == 0:
			continue
		var media := Vector2.ZERO
		for k in range(n):
			var v: Vector3 = an.track_get_key_value(t, k)
			media += Vector2(v.x, v.z)
		media /= float(n)
		var corrige := Vector2(media.x - reposo.x, media.y - reposo.z)
		for k in range(n):
			var v2: Vector3 = an.track_get_key_value(t, k)
			an.track_set_key_value(t, k, Vector3(v2.x - corrige.x, v2.y, v2.z - corrige.y))


## Estado del retarget entre una fuente y un destino.
class _Ctx:
	var sk_s: Skeleton3D
	var sk_d: Skeleton3D
	var orden_d: Array = []                       ## índices de hueso destino, padres antes que hijos
	var orden_s: Array = []
	var mapa: Array = []                          ## hueso destino -> hueso fuente (-1 = no existe en la fuente)
	var rs: Quaternion = Quaternion.IDENTITY      ## rotación del esqueleto fuente respecto a la raíz de su escena
	var rd: Quaternion = Quaternion.IDENTITY
	var gr_s: Array = []                          ## rotación global de reposo (espacio de la raíz) de cada hueso
	var gr_d: Array = []
	var rl_d: Array = []                          ## rotación local de reposo destino
	var rl_s: Array = []
	var cadera_s: int = -1
	var cadera_d: int = -1
	var escala_cadera: float = 1.0
	var suela_d: Array = []                       ## huesos destino que cuentan como suela
	var apoyo_d: Array = []                       ## huesos destino que cuentan para el tope de hundimiento (tronco y piernas: ver APOYO_FUERA)
	var tope: bool = false                        ## true = en cada fotograma sube lo justo para que ningún hueso de `apoyo_d` quede bajo el suelo
	var suela_reposo: float = 0.0                 ## altura del hueso de suela más bajo con el esqueleto destino en reposo
	var sube: float = 0.0                         ## cuánto se desplaza en vertical la cadera destino en todos los clips
	var plantar: bool = false                     ## true = en CADA fotograma la cadera sube o baja lo justo para que la suela más baja quede a `suela_objetivo` (agachadas, empujar)
	var suela_objetivo: float = NAN               ## altura de esa suela con `plantar` (NAN = la del reposo del esqueleto destino, `suela_reposo`)
	var alin: Array = []                          ## hueso destino -> giro (espacio de la raíz) que lleva su tramo de reposo al de la fuente (identidad = sin alinear)

	func preparar(raiz_s: Node3D, p_sk_s: Skeleton3D, raiz_d: Node3D, p_sk_d: Skeleton3D, alinear: Array = []) -> void:
		sk_s = p_sk_s
		sk_d = p_sk_d
		rs = _giro_a_raiz(sk_s, raiz_s)
		rd = _giro_a_raiz(sk_d, raiz_d)
		if rs.angle_to(rd) > deg_to_rad(GIRO_NODO_TOL):
			push_warning("ClipsFamilia: el esqueleto fuente y el destino no están orientados igual en su escena (%.1f°)" % rad_to_deg(rs.angle_to(rd)))
		orden_s = _orden(sk_s)
		orden_d = _orden(sk_d)
		for i in range(sk_s.get_bone_count()):
			gr_s.append(rs * _quat(sk_s.get_bone_global_rest(i).basis))
			rl_s.append(_quat(sk_s.get_bone_rest(i).basis))
		var min_y: float = INF
		for i in range(sk_d.get_bone_count()):
			gr_d.append(rd * _quat(sk_d.get_bone_global_rest(i).basis))
			rl_d.append(_quat(sk_d.get_bone_rest(i).basis))
			mapa.append(sk_s.find_bone(sk_d.get_bone_name(i)))
			for fin in HUESOS_SUELA:
				if sk_d.get_bone_name(i).ends_with(fin):
					suela_d.append(i)
					min_y = minf(min_y, sk_d.get_bone_global_rest(i).origin.y)
					break
			# Tope de hundimiento: cuentan el tronco y las piernas, no la cadena del brazo (ver APOYO_FUERA). Y solo huesos que la
			# FUENTE también tiene, o sea, los que el clip anima de verdad: los de la capa y demás añadidos del destino los mueve
			# otro (la ropa), el retarget no responde de ellos, y una capa que roza el suelo al rodar es normal. Contándolos, la
			# voltereta de la jugadora levantaba al personaje 0,18 del alto por un pliegue de tela.
			var del_brazo: bool = false
			for fuera in APOYO_FUERA:
				if sk_d.get_bone_name(i).contains(fuera):
					del_brazo = true
					break
			if not del_brazo and sk_s.find_bone(sk_d.get_bone_name(i)) >= 0:
				apoyo_d.append(i)
		suela_reposo = min_y if min_y != INF else 0.0
		alin.resize(sk_d.get_bone_count())
		alin.fill(Quaternion.IDENTITY)
		for i in range(sk_d.get_bone_count()):
			if int(mapa[i]) >= 0 and _se_alinea(sk_d.get_bone_name(i), alinear):
				alin[i] = _giro_alinear(i, int(mapa[i]))
		cadera_s = sk_s.find_bone("mixamorig_Hips")
		cadera_d = sk_d.find_bone("mixamorig_Hips")
		if cadera_s >= 0 and cadera_d >= 0:
			var hs: float = sk_s.get_bone_rest(cadera_s).origin.y
			if hs > CADERA_MIN:
				escala_cadera = sk_d.get_bone_rest(cadera_d).origin.y / hs

	## Traduce `an` (de la fuente) al destino. Devuelve [Animation, altura media del pie más bajo (sin contar `sube`)].
	func traducir(an: Animation, prefijo: String) -> Array:
		var dest := Animation.new()
		dest.length = an.length
		dest.loop_mode = an.loop_mode
		var n_d: int = sk_d.get_bone_count()
		var pista_rot: Array = []     # hueso destino -> pista de rotación de la fuente (-1 = sin pista, se queda en reposo)
		pista_rot.resize(sk_s.get_bone_count())
		pista_rot.fill(-1)
		var pista_pos: int = -1
		for t in range(an.get_track_count()):
			var hueso: String = String(an.track_get_path(t)).get_slice(":", 1)
			var b: int = sk_s.find_bone(hueso)
			if b < 0:
				continue
			if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				pista_rot[b] = t
			elif an.track_get_type(t) == Animation.TYPE_POSITION_3D and b == cadera_s:
				pista_pos = t
		# Pistas destino: una de rotación por hueso con equivalente + la posición de la cadera.
		var pd_rot: Array = []
		pd_rot.resize(n_d)
		pd_rot.fill(-1)
		for i in range(n_d):
			if int(mapa[i]) >= 0:
				var t_n: int = dest.add_track(Animation.TYPE_ROTATION_3D)
				dest.track_set_path(t_n, NodePath(prefijo + sk_d.get_bone_name(i)))
				pd_rot[i] = t_n
		var t_pos: int = -1
		if cadera_d >= 0 and cadera_s >= 0:
			t_pos = dest.add_track(Animation.TYPE_POSITION_3D)
			dest.track_set_path(t_pos, NodePath(prefijo + sk_d.get_bone_name(cadera_d)))
		var pasos: int = maxi(int(ceil(an.length * FPS_MUESTREO)), 1)
		var suma_suela: float = 0.0
		var r_cad_d: Vector3 = sk_d.get_bone_rest(cadera_d).origin if cadera_d >= 0 else Vector3.ZERO
		var r_cad_s: Vector3 = sk_s.get_bone_rest(cadera_s).origin if cadera_s >= 0 else Vector3.ZERO
		for k in range(pasos + 1):
			var tiempo: float = minf(float(k) / FPS_MUESTREO, an.length)
			# Fuente: rotaciones globales animadas.
			var ga_s: Array = []
			ga_s.resize(sk_s.get_bone_count())
			for i in orden_s:
				var p: int = sk_s.get_bone_parent(i)
				var loc: Quaternion = rl_s[i]
				if int(pista_rot[i]) >= 0:
					loc = an.rotation_track_interpolate(int(pista_rot[i]), tiempo)
				ga_s[i] = (rs if p < 0 else ga_s[p] as Quaternion) * loc
			# Destino: el movimiento de la fuente sobre el reposo destino.
			var ga_d: Array = []
			ga_d.resize(n_d)
			var pos: Array = []
			pos.resize(n_d)
			var p_cad: Vector3 = r_cad_d
			if pista_pos >= 0:
				var delta_p: Vector3 = an.position_track_interpolate(pista_pos, tiempo) - r_cad_s
				p_cad = r_cad_d + rd.inverse() * (rs * delta_p) * escala_cadera
			p_cad.y += sube
			var suelo: float = INF
			var apoyo: float = INF
			for i in orden_d:
				var p: int = sk_d.get_bone_parent(i)
				var j: int = int(mapa[i])
				if j >= 0:
					ga_d[i] = ((ga_s[j] as Quaternion) * (gr_s[j] as Quaternion).inverse()) * (alin[i] as Quaternion) * (gr_d[i] as Quaternion)
				else:
					ga_d[i] = (rd if p < 0 else ga_d[p] as Quaternion) * (rl_d[i] as Quaternion)
				var padre_q: Quaternion = rd if p < 0 else ga_d[p] as Quaternion
				if int(pd_rot[i]) >= 0:
					dest.rotation_track_insert_key(int(pd_rot[i]), tiempo, (padre_q.inverse() * (ga_d[i] as Quaternion)).normalized())
				# Posición (espacio del esqueleto) para medir los pies.
				if p < 0:
					pos[i] = p_cad if i == cadera_d else sk_d.get_bone_rest(i).origin
				else:
					pos[i] = (pos[p] as Vector3) + (rd.inverse() * (ga_d[p] as Quaternion)) * sk_d.get_bone_rest(i).origin
				if suela_d.has(i):
					suelo = minf(suelo, (pos[i] as Vector3).y)
				if apoyo_d.has(i):
					apoyo = minf(apoyo, (pos[i] as Vector3).y)
			if plantar and suelo != INF:
				# Pies en el suelo en cada fotograma: toda la figura sube o baja lo que la suela más baja se aleja de su sitio.
				var corrige: float = (suela_reposo if is_nan(suela_objetivo) else suela_objetivo) - suelo
				p_cad.y += corrige
				suelo += corrige
			elif tope and apoyo != INF and apoyo < SUELO_Y:
				# Tope de hundimiento (ver arriba): nada del tronco ni de las piernas por debajo del suelo. SOLO SUBE.
				var sube_tope: float = SUELO_Y - apoyo
				p_cad.y += sube_tope
				suelo += sube_tope
			if t_pos >= 0:
				dest.position_track_insert_key(t_pos, tiempo, p_cad)
			suma_suela += (suelo if suelo != INF else 0.0) - sube
		return [dest, suma_suela / float(pasos + 1)]

	static func _quat(b: Basis) -> Quaternion:
		return b.orthonormalized().get_rotation_quaternion()

	## ¿El hueso `nombre` está en la lista `alinear` (nombres sin prefijo ni lado: «UpLeg» vale para mixamorig_LeftUpLeg y mixamorig_RightUpLeg)?
	static func _se_alinea(nombre: String, alinear: Array) -> bool:
		for a in alinear:
			for pre in ["_", ":", "Left", "Right"]:
				if nombre.ends_with(pre + String(a)):
					return true
		return false

	## Giro mínimo (espacio de la raíz) que lleva el tramo de reposo del hueso destino `i` (de su articulación a la de su hijo) al del hueso fuente `j`
	## (al hijo del mismo nombre). Identidad si el hueso no tiene un hijo común a los dos esqueletos.
	func _giro_alinear(i: int, j: int) -> Quaternion:
		for h in sk_d.get_bone_children(i):
			var hs: int = sk_s.find_bone(sk_d.get_bone_name(h))
			if hs < 0 or sk_s.get_bone_parent(hs) != j:
				continue
			var dir_d: Vector3 = rd * (sk_d.get_bone_global_rest(h).origin - sk_d.get_bone_global_rest(i).origin)
			var dir_s: Vector3 = rs * (sk_s.get_bone_global_rest(hs).origin - sk_s.get_bone_global_rest(j).origin)
			if dir_d.length() < CADERA_MIN * 0.01 or dir_s.length() < CADERA_MIN * 0.01:
				return Quaternion.IDENTITY
			return Quaternion(dir_d.normalized(), dir_s.normalized())
		return Quaternion.IDENTITY

	## Rotación del nodo `n` respecto a la raíz `raiz` (producto de las rotaciones de los nodos intermedios).
	static func _giro_a_raiz(n: Node3D, raiz: Node3D) -> Quaternion:
		var q: Quaternion = Quaternion.IDENTITY
		var actual: Node = n
		while actual != null and actual != raiz:
			if actual is Node3D:
				q = _quat((actual as Node3D).transform.basis) * q
			actual = actual.get_parent()
		return q

	## Índices de hueso con los padres antes que los hijos.
	static func _orden(sk: Skeleton3D) -> Array:
		var res: Array = []
		var visto: Dictionary = {}
		for i in range(sk.get_bone_count()):
			var cadena: Array = []
			var b: int = i
			while b >= 0 and not visto.has(b):
				cadena.push_front(b)
				visto[b] = true
				b = sk.get_bone_parent(b)
			res.append_array(cadena)
		return res
