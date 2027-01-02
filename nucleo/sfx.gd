class_name Sfx
extends RefCounted

## EL SONIDO DEL MUNDO.
##
## Funciones estáticas (como `Sonidos`): sin nodo que
## colocar en ninguna escena y sin autoload que configurar. Quien quiera
## sonar llama `Sfx.play(self, "chispa")` y ya.
##
## --- DE DÓNDE SALE CADA SONIDO ---
##
## Hay dos orígenes y el reparto NO es por comodidad, es por lo que sabe
## hacer cada método:
##
##   SINTETIZADOS (tools/gen_sfx.py, .wav) — todo lo elemental. No existe
##   una grabación de "hielo cristalizando" ni de "el tiempo yendo hacia
##   atrás", así que da igual buscarla: hay que inventarla. Y sale
##   ganando, porque el crepitar del fuego y el del árbol ardiendo salen
##   del mismo generador y suenan a la misma familia.
##
##   GRABADOS (Kenney, CC0, .ogg) — el foley. Un paso, una puerta de
##   madera, un libro que se abre. Aquí la síntesis pierde siempre: el
##   oído conoce esos sonidos de memoria y detecta el fraude al instante.
##   Diez pisadas reales distintas valen más que cualquier algoritmo.
##
## Cambiar de bando es copiar un archivo y tocar una línea de CATALOGO.

const CARPETA: String = "res://audio/"
const Voz3D := preload("res://nucleo/voz_3d.gd")      ## 22/12: el reproductor 3D cuyo volumen de cerca es el del catálogo

## nombre lógico -> archivos, volumen en dB y cuánto varía el tono.
##
## LOS ARCHIVOS SON SIEMPRE UNA LISTA, aunque haya uno solo. Cuando hay
## varios se elige al azar, y eso importa muchísimo en lo que se repite:
## seis pisadas grabadas distintas no se oyen como "un sonido de pisada",
## se oyen como alguien andando. El oído detecta la repetición exacta
## antes que el propio sonido.
##
## LA VARIACIÓN DE TONO hace el mismo trabajo cuando no hay variantes que
## dar. Un ±10% aleatorio basta para que el trazo de tiza deje de sonar a
## ametralladora; los que suenan una vez por nivel (la pira) no la
## necesitan y llevan 0.
##
## Los .wav salen ya igualados en RMS por gen_sfx.py y los .ogg de Kenney
## vienen razonablemente parejos, así que estos decibelios NO están
## arreglando archivos: dicen la INTENCIÓN. El paso y el trazo van bajos
## porque suenan cien veces por nivel; la pira va alta porque suena una y
## es el final.
## 2/11 (tarea R): `static var` y no `const` para poder añadir una entrada EN CALIENTE (las pruebas, y los impactos por elemento de lentikula cuando se bajen) sin tocar este archivo.
static var CATALOGO: Dictionary = {
	# Prototipo de avisos naturales (1/12). Pendientes de escucha en partida.
	"prueba_aviso_goblin": {"f_sn": ["sn_aviso_goblin_respiro.wav"], "f": ["aviso_natural_respaldo.wav"], "db": 0.0, "tono": 0.0},
	"prueba_aviso_golem": {"f": ["aviso_golem_roce.wav"], "db": 0.0, "tono": 0.0},
	"prueba_aviso_limo": {"f_sn": ["sn_aviso_limo_compresion.wav"], "f": ["aviso_natural_respaldo.wav"], "db": 0.0, "tono": 0.0},
	"elemental_aviso": {"validado": true, "f": ["elemental_aviso.wav"], "db": 23.0, "tono": 0.0},   # 7/12 (Pablo, láminas de escucha): +23.0 dB
	"elemental_aturdido": {"validado": true, "f": ["elemental_aturdido.wav"], "db": 0.0, "tono": 0.0},
	# 1/12: los derivados tienen nivel y tono aplicados al PCM aprobado.
	"elemental_arde": {"validado": true, "f": ["oga_fuego_crepita_loop.wav"], "db": -20.0, "tono": 0.0},
	"elemental_raices": {"validado": true, "f_lc": ["lc_raices_brotan_1.ogg"], "f": ["derrumbe.wav"], "db": -8.0, "tono": 0.0},
	"elemental_beber": {"validado": true, "f": ["elemental_beber_loop.wav"], "db": 0.0, "tono": 0.0},
	# --- Elementos (sintetizados). Los busca for_element por etiqueta.
	"fuego":   {"f_lc": ["lc_fuego_0.ogg", "lc_fuego_1.ogg", "lc_fuego_2.ogg", "lc_fuego_3.ogg"], "f": ["elem_fuego.wav"],   "db": -8.0,  "tono": 0.10},
	"agua":    {"f_lc": ["lc_agua_0.ogg", "lc_agua_1.ogg", "lc_agua_2.ogg"], "f": ["elem_agua.wav"],    "db": -7.0,  "tono": 0.10},
	# 27/10: hielo y rayo GRABADOS (OpenGameArt, CC0: «Ice spells» de bart y «Electricity Game Sound Pack» de faxcorp; audio/LICENCIAS.md).
	"hielo":   {"f_lc": ["lc_hielo_0.ogg", "lc_hielo_1.ogg", "lc_hielo_2.ogg", "lc_hielo_3.ogg"], "f": ["oga_congelar_1.wav"], "db": -8.0, "tono": 0.08},
	"rayo":    {"f_lc": ["lc_rayo_0.ogg", "lc_rayo_1.ogg", "lc_rayo_2.ogg", "lc_rayo_3.ogg"], "f": ["oga_relampago_0.wav", "oga_relampago_1.wav"], "db": -10.0, "tono": 0.08},
	"viento":  {"f_lc": ["lc_viento_0.ogg", "lc_viento_1.ogg", "lc_viento_2.ogg", "lc_viento_3.ogg"], "f": ["elem_viento.wav"], "f_sn": ["sn_viento_0.ogg"],  "db": -11.0, "tono": 0.12},
	"tierra":  {"f_lc": ["lc_tierra_0.ogg", "lc_tierra_1.ogg", "lc_tierra_2.ogg", "lc_tierra_3.ogg"], "f": ["elem_tierra.wav"],  "db": -8.0,  "tono": 0.10},
	# 26/11: las elecciones de esta tanda son para IMPACTO; las señales generales anteriores quedan sin validar.
	"fuego_impacto": {"validado": true, "f_lc": ["lc_fuego_2.ogg"], "f": ["elem_fuego.wav"], "db": -15.0, "tono": 0.05},   # 30/11: caso 77, variante 2; 3 dB menos que la escucha
	"agua_impacto": {"validado": true, "f_lc": ["lc_agua_1.ogg"], "f": ["elem_agua.wav"], "db": -19.0, "tono": 0.05},
	"hielo_impacto": {"validado": true, "f_lc": ["lc_hielo_2.ogg"], "f": ["oga_congelar_1.wav"], "db": -8.0, "tono": 0.08},
	"rayo_impacto": {"validado": true, "f_lc": ["lc_rayo_0.ogg"], "f": ["oga_relampago_0.wav", "oga_relampago_1.wav"], "db": -10.0, "tono": 0.08},
	"viento_impacto": {"validado": true, "f_sn": ["sn_viento_impacto_a.wav"], "f": ["elem_viento.wav"], "db": -11.0, "tono": 0.12},
	"tierra_impacto": {"validado": true, "f_lc": ["lc_tierra_0.ogg"], "f": ["elem_tierra.wav"], "db": -8.0, "tono": 0.10},
	"tiempo":  {"f": ["elem_tiempo.wav"],  "db": -10.0, "tono": 0.05},

	# --- Magia del mundo (sintetizados).
	"prender": {"validado": true, "f": ["rev_prender.wav"], "db": 0.0, "tono": 0.12},   # 6/12 revisión SFX N01
	"congelar": {"validado": true, "f": ["oga_congelar_1.wav"], "db": -6.0, "tono": 0.06},   # 25/11: variante 2 aprobada en el comentario de Pablo
	"chispa":   {"f": ["chispa.wav"],   "db": -12.0, "tono": 0.14},
	"derrumbe": {"f": ["derrumbe.wav"], "f_sn": ["sn_derrumbe_0.ogg"], "db": -7.0,  "tono": 0.10},
	"rodar":    {"f": ["rodar.wav"],    "db": -8.0,  "tono": 0.08},
	"arco": {"validado": true, "f_lc": ["lc_arco_0.ogg"], "f": ["arco.wav"], "db": -5.6, "tono": 0.08},   # 22/12 (Pablo, lámina de estridentes): madera y aire
	"pira": {"validado": true, "f_lc": ["lc_pira_0.ogg"], "f": ["pira.wav"], "db": -9.9, "tono": 0.0},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): llamarada grabada, 5 dB más baja
	"dano": {"validado": true, "f": ["kenney_dano_0.ogg", "kenney_dano_1.ogg", "kenney_dano_2.ogg", "kenney_dano_3.ogg"], "f_sint": ["dano.wav"], "db": -3.7, "tono": 0.10},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): golpe de cuerpo con madera, cuatro tomas; antes sn_dano_0, con eco y 71 % en 2-6 kHz
	"muerte":   {"validado": true, "f": ["muerte.wav"], "f_sn": ["sn_muerte_sobria.wav"], "db": -8.0, "tono": 0.0},   # 25/11: caso 42, opción B aprobada; pantalla de muerte por play_ui

	# --- Foley (Kenney, CC0).
	"paso": {"f": ["paso_0.ogg", "paso_1.ogg", "paso_2.ogg",
			"paso_3.ogg", "paso_4.ogg", "paso_5.ogg"],
		"db": -14.0, "tono": 0.08},
	# 25/11: apertura variante 1 aprobada.
	"puerta_abre":   {"validado": true, "f": ["puerta_abre_0.ogg"],
		"db": -8.0, "tono": 0.05},   # 22/12: −3 dB, al reequilibrar el conjunto
	"puerta_cierra": {"validado": true, "f": ["puerta_cierra_1.ogg"],
		"db": -14.0, "tono": 0.05},   # 25/11: variante 2 aprobada, 3 dB más baja   # 22/12: −5 dB, era lo más fuerte de todo lo medido en partida
	"libro_abre":    {"validado": true, "f": ["libro_abre.ogg"], "f_sn": ["sn_libro_abre_0.ogg"],   "db": -7.0, "tono": 0.04},
	"libro_cierra":  {"validado": true, "f": ["libro_cierra.ogg"], "db": -7.0, "tono": 0.04},
	# 25/11 (Pablo): recortes cortos del tramo 50–55 s; un único sonido por hoja.
	"pagina":        {"validado": true, "f": ["fs_pagina_corta_0.wav", "fs_pagina_corta_1.wav", "fs_pagina_corta_2.wav"],
		"db": -6.0, "tono": 0.0},
	# 2/11 (tarea R): «f» = lo grabado nuevo, «f_sint» = lo que sonaba antes (con GRABADOS = false suena este). Ver docs/DIARIO.md 306 para el porqué de cada archivo.
	"clavar":        {"f": ["kenney_clavar_0.ogg", "kenney_clavar_1.ogg"], "f_sint": ["clavar.ogg"], "db": -10.0, "tono": 0.12},
	"creak":         {"f": ["creak.ogg"],  "db": -11.0, "tono": 0.08},

	# --- Grimorio (sintetizados a propósito).
	#
	# El trazo es tiza: no hay grabación de tiza en los packs, y el
	# ruido filtrado la clava. Y los dos avisos son MÚSICA, no foley —
	# dos notas que suben y una que baja— porque tienen que leerse como
	# "sí" y "no" sin que nadie lo explique.
	"trazo":    {"f": ["trazo.wav"],    "db": -16.0, "tono": 0.18},
	# 2/11 (tarea R): la pluma que suena MIENTRAS se arrastra el trazo (bucle; volumen por velocidad: `Spellbook`), y las hojas pasando para la animación de página (tarea L; sin uso aún).
	"pluma_bucle":   {"f": ["fs_pluma_pergamino.mp3"], "db": -30.0, "tono": 0.0},
	# 29/12/2026 (gamefeel del libro de hechizos, Pablo): la pluma al ESCRIBIR la runa aceptada en su hueco (los mismos recortes de 650 ms de la pluma que `conjuro_arcano`, más bajos:
	# aquí acompañan a `sello_ok`, no a la carga de un elemento) y el RASPADOR al borrar un glifo (`audio/gen_sfx_borrar.py`: la misma pluma, invertida y apagada; sutil a propósito).
	# Sin validar: se hicieron sin oírlos. `LibroRojo.SONIDO_ESCRIBIR` y `Grimorio.SONIDO_QUITAR_GLIFO` dicen quién los usa (y cómo volver a `trazo` y `pagina`).
	"pluma_escribe": {"f": ["fs_conjuro_escritura_0.wav", "fs_conjuro_escritura_1.wav", "fs_conjuro_escritura_2.wav"], "db": -17.0, "tono": 0.06},
	"borrar":        {"f": ["borrar_0.wav", "borrar_1.wav", "borrar_2.wav"], "db": -20.0, "tono": 0.08},
	"paginas_bucle": {"validado": true, "f": ["fs_paginas_50_55_loop.wav"], "db": -16.0, "tono": 0.0},
	"sello_ok": {"validado": true, "f": ["rev_sello_ok.wav"], "db": 0.0, "tono": 0.03},   # 6/12 revisión SFX S02
	# 25/11 (Pablo): escritura + carga del elemento; se conserva la clave como alias
	# para las llamadas existentes. Ya no selecciona los siete conjuros rechazados.
	"conjuro_arcano": {"validado": true, "f": ["fs_conjuro_escritura_0.wav", "fs_conjuro_escritura_1.wav", "fs_conjuro_escritura_2.wav"], "db": -13.0, "tono": 0.02},
	# 27/10: la DESCARGA de la fuente eléctrica (EmisorRayo3D): un chasquazo al soltar y chisporroteo mientras dura (antes no sonaba).
	"descarga_electrica": {"f": ["oga_relampago_1.wav"], "db": -10.0, "tono": 0.08},
	"chasquidos_electricos": {"f": ["oga_descarga_chasquidos.wav"], "db": -14.0, "tono": 0.0},
	# 2/11 (tercera tanda, C3): AMBIENTE POR ZONA (nucleo/ambiente_zona.gd; audio/gen_sfx_interfaz.py `ambiente_zonas`). Bucles planos en el bus «Mundo» a −18 dB; los pájaros son tres trinos sueltos.
	"amb_bosque":  {"f": ["amb_bosque_loop.wav"], "f_sn": ["sn_amb_bosque_1.ogg"],  "db": -18.0, "tono": 0.0},     # 25/11 (Pablo): fuera sn_amb_bosque_0 (pradera con insectos zumbando: sonaba a moscas); sn_amb_bosque_1 = viento en los árboles, sin zumbido
	"amb_cueva":   {"f": ["amb_cueva_loop.wav"], "f_sn": ["sn_amb_cueva_0.ogg"],   "db": -18.0, "tono": 0.0},
	"amb_sala":    {"f": ["amb_sala_loop.wav"],    "db": -18.0, "tono": 0.0},
	"amb_grillos": {"f": ["amb_grillos_loop.wav"], "f_sn": ["sn_amb_grillos_0.ogg"], "db": -18.0, "tono": 0.0},
	"amb_pajaros": {"validado": true, "f_sn": ["sn_amb_pajaros_0.ogg", "sn_amb_pajaros_1.ogg"], "f": ["amb_pajaros_0.wav", "amb_pajaros_1.wav", "amb_pajaros_2.wav"], "db": -18.0, "tono": 0.06},   # 22/12 (Pablo, lámina de estridentes): «trino que cae», pájaros grabados
	"pulso_resonante": {"f": ["pulso_resonante.wav"], "db": -10.0, "tono": 0.02},      # 26/10: sonido propio del pulso (audio/gen_sfx_pulso.py); lo usan Pulso3D y todo lo que responde
	"sello_no": {"validado": true, "f": ["rev_sello_no.wav"], "db": 0.0, "tono": 0.03},   # 6/12 revisión SFX S03

	# --- Piezas de puzle (16/10, Pipeline; audio/gen_sfx_puzles.py). Las llama PiezaPuzle3D al cambiar de estado; el Juego puede llamarlas
	# también con Sfx.play(nodo, "nombre"). «llenado» se toca con `Sfx.llenado(nodo, nivel)` para que el tono suba con el agua.
	"boton_clic":        {"f": ["boton_clic.wav"], "f_sn": ["sn_boton_clic_0.ogg"],        "db": -8.0,  "tono": 0.05},
	"placa_hunde": {"validado": true, "f_sn": ["sn_rev_placa_hunde.wav"], "f": ["rev_placa_hunde_respaldo.wav"], "db": 0.0, "tono": 0.06},   # 6/12 revisión SFX R12
	"compuerta_baja": {"validado": true, "f": ["rev_compuerta_baja.wav"], "db": 0.0, "tono": 0.05},   # 6/12 revisión SFX S10
	# 6/12: S10 eligió la piedra que desliza solo para puertas de PIEDRA; las de madera y reja conservan el sonido de antes con su nivel de antes.
	"compuerta_madera": {"validado": true, "f": ["kenney_compuerta_madera_0.ogg"], "f_sint": ["compuerta_baja.wav"], "db": -6.8, "tono": 0.05},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): hoja de madera grabada
	"reja_hierro": {"validado": true, "f": ["kenney_reja_hierro_0.ogg"], "f_sint": ["compuerta_baja.wav"], "db": -5.6, "tono": 0.05},   # 22/12 (Pablo, lámina de estridentes): hierro que cae
	"hielo_quiebra":     {"validado": true, "f": ["hielo_quiebra.wav"], "f_sn": ["sn_hielo_quiebra_0.ogg"], "db": -9.0, "tono": 0.08},   # 25/11: variante 1 aprobada
	"mecha": {"validado": true, "f": ["rev_mecha.wav"], "db": 0.0, "tono": 0.04},   # 6/12 revisión SFX N04
	"explosion":         {"validado": true, "f": ["explosion.wav"], "f_sn": ["sn_explosion_0.ogg"], "db": -6.0,  "tono": 0.06},
	"rueda_chirria":     {"f": ["rueda_chirria.wav"],     "db": -13.0, "tono": 0.1},
	"zumbido_electrico": {"f": ["zumbido_electrico.wav"], "f_sn": ["sn_zumbido_electrico_0.ogg"], "db": -12.0, "tono": 0.03},
	"llenado": {"validado": true, "f": ["rev_llenado.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX T02; T02 A; ya no sube de tono con el nivel (Sfx.llenado)

	# --- Fases del conjuro V2 (18/10, Pipeline; audio/gen_sfx_hechizos.py, diario 160/162). Las llama Lanzador3D._sonar_fase_v2: «<elemento>_carga» al
	# empezar el conjuro, y «<nombre derivado>_impacto» (x_mano · alto · abajo) al materializarse el volumen. «<elemento>_disparo» no lleva sonido
	# propio: sigue siendo el elem_* de arriba. Primera versión sintetizada: SE AFINA ESCUCHANDO (estos dB y el tono son un punto de partida).
	"fuego_carga":  {"validado": true, "f": ["fuego_carga_crepitar.wav"], "db": -9.0, "tono": 0.04},   # 26/11: crepitar A aprobado para carga
	# 26/11: misma fuente real A mientras se carga/apunta, en bucle; no se repite el recorte con fundidos de la carga breve.
	"fuego_carga_bucle": {"validado": true, "f": ["oga_fuego_crepita_loop.wav"], "db": -14.0, "tono": 0.0},
	# 26/11: bucles sostenidos 54–58 aprobados; tono fijo y nivel distinto del inicio de carga.
	"agua_carga_bucle": {"validado": true, "f": ["agua_carga_bucle.wav"], "db": -13.0, "tono": 0.0},
	"hielo_carga_bucle": {"validado": true, "f": ["hielo_carga.wav"], "f_sn": ["sn_hielo_carga_bucle.wav"], "db": -15.0, "tono": 0.0},
	"rayo_carga_bucle": {"validado": true, "f": ["oga_rayo_carga_bucle.wav"], "db": -13.0, "tono": 0.0},
	"viento_carga_bucle": {"validado": true, "f": ["viento_carga_bucle.wav"], "db": -22.0, "tono": 0.0},
	"tierra_carga_bucle": {"validado": true, "f": ["tierra_carga_bucle.wav"], "db": -12.0, "tono": 0.0},
	"agua_carga":   {"validado": true, "f": ["agua_carga_grave.wav"], "db": -9.0, "tono": 0.04},   # 26/11: tono ×0,92, sin cambiar nivel
	"hielo_carga":  {"validado": true, "f": ["hielo_carga.wav"], "f_sn": ["sn_hielo_carga_fisuras.wav"], "db": -11.0, "tono": 0.03},   # 26/11: carga A, fisuras, aprobada
	"rayo_carga":   {"validado": true, "f": ["oga_rayo_carga_chasquidos.wav"], "db": -9.0, "tono": 0.04},   # 26/11: carga A, chasquidos eléctricos, aprobada
	"viento_carga": {"validado": true, "f": ["viento_carga.wav"], "db": -22.0, "tono": 0.05},   # 26/11: carga mucho más sutil, 10 dB menos
	"tierra_carga": {"validado": true, "f": ["tierra_carga.wav"], "db": -8.0, "tono": 0.04},   # 26/11: aceptada sin ajustes
	"tiempo_carga": {"f": ["tiempo_carga.wav"], "db": -11.0, "tono": 0.02},
	"x_mano_impacto": {"f": ["x_mano_impacto.wav"], "db": -6.0, "tono": 0.06},
	"alto_impacto":   {"f": ["alto_impacto.wav"],   "db": -6.0, "tono": 0.06},
	"abajo_impacto":  {"f": ["abajo_impacto.wav"],  "db": -5.0, "tono": 0.06},

	# --- Reacciones del mundo (21/10, Pipeline; audio/gen_sfx_reacciones.py; PL2 de PLAN_EOW). Los elige `ReaccionesVfx3D` por el nombre de la reacción
	# (`Mundo3D.reaccion`); el Juego no los llama. «arde_bucle» se pide con `Sfx.bucle` (suena mientras algo arde). Primera versión sintetizada: SE AFINA ESCUCHANDO.
	"siseo_apagado":    {"f": ["siseo_apagado.wav"], "f_sn": ["sn_siseo_apagado_0.ogg"],    "db": -9.0,  "tono": 0.08},
	"chapoteo":         {"validado": true, "f_lc": ["lc_salpicadura_1.ogg"], "f": ["chapoteo.wav"], "db": -16.0, "tono": 0.10},   # 30/11: caso 81, variante 3
	"hundido_burbujas": {"f": ["hundido_burbujas.wav"], "f_sn": ["sn_hundido_burbujas_0.ogg"], "db": -8.0,  "tono": 0.05},
	"arde_bucle":       {"validado": true, "f": ["oga_fuego_crepita_loop.wav"], "db": -12.0, "tono": 0.0},   # 26/11: crepitar A mientras arde, sin prioridad de otra fuente
	"escudo_golpe":     {"validado": true, "f": ["escudo_madera_golpe_0.wav", "escudo_madera_golpe_1.wav"], "db": -8.0, "tono": 0.05},
	"burbuja_rota":     {"validado": true, "f": ["burbuja_rotura_sutil.wav"], "db": -6.0, "tono": 0.06},
	# 27/12: la tapadera del goblin (recortes de Kenney CC0 sin agudos; `herramientas/gen_sfx_tapadera.gd`): el golpe de tapa al caer, el bote, el repiqueteo del baile y la recogida.
	"tapadera_golpe": {"f": ["tapadera_golpe_0.wav", "tapadera_golpe_1.wav"], "db": -9.0, "tono": 0.04},
	"tapadera_bote":  {"f": ["tapadera_bote_0.wav"], "db": -11.0, "tono": 0.05},
	"tapadera_tic":   {"f": ["tapadera_tic_0.wav", "tapadera_tic_1.wav", "tapadera_tic_2.wav"], "db": -12.0, "tono": 0.0},
	"tapadera_para":  {"f": ["tapadera_para_0.wav", "tapadera_para_1.wav"], "db": -8.0, "tono": 0.05},
	"tapadera_coge":  {"f": ["tapadera_coge.wav"], "db": -11.0, "tono": 0.05},
	"escudo_roto":      {"validado": true, "f": ["madera_rotura.wav"], "db": -6.0, "tono": 0.06},   # 25/11: 26A aprobado para corte/caída de madera
	"aturdido": {"validado": true, "f": ["kenney_aturdido_0.ogg"], "f_sn": ["sn_aturdido_1.ogg"], "f_sint": ["aturdido.wav"], "db": -5.1, "tono": 0.05},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): madera hueca y kalimba que titubea; antes, un silbido de 1,9 kHz
	"empujado": {"validado": true, "f_lc": ["lc_empujado_0.ogg", "lc_empujado_1.ogg", "lc_empujado_2.ogg"], "f": ["empujado.wav"], "db": -10.3, "tono": 0.10},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): aire y golpe blando grabados, tres tomas
	# 28/10 (Juego, gamefeel lote 1; audio/gen_sfx_sensacion.py): la salida común de todo hechizo, el «no puedes» seco y el aviso de ataque de un enemigo (C3).
	"lanzar_salida":    {"f": ["lanzar_salida.wav"],    "db": -12.0, "tono": 0.06},
	"no_puedes":        {"validado": true, "f": ["ui_rechazo_sutil.wav"], "db": -20.0, "tono": 0.0},   # 25/11: opción C también en el mundo, muy sutil
	"no_puedes_ui":     {"validado": true, "f": ["ui_rechazo_sutil.wav"], "f_sint": ["ui_rechazo_sutil.wav"], "db": -12.0, "tono": 0.0},   # 25/11: opción C aprobada; síntesis sutil también en modo sin grabados
	"aviso_ataque": {"validado": true, "f_sn": ["sn_aviso_ataque_0.ogg"], "f": ["aviso_ataque.wav"], "db": -12.5, "tono": 0.03},   # 22/12 (Pablo, lámina de estridentes): tela que se tensa
	"tiempo_tic":       {"f": ["tiempo_tic.wav"], "f_sn": ["sn_tiempo_tic_0.ogg"],       "db": -10.0, "tono": 0.0},
	"reaccion_grande":  {"f": ["reaccion_grande.wav"], "f_sn": ["sn_reaccion_grande_0.ogg"],  "db": -7.0,  "tono": 0.04},
	"moneda":           {"f": ["kenney_monedas_0.ogg", "kenney_monedas_1.ogg"], "f_sn": ["sn_moneda_0.ogg", "sn_moneda_1.ogg"], "f_sint": ["moneda.wav"], "db": -14.0, "tono": 0.08},
	# 29/10 (gamefeel lote 3): la capa de combate (en bucle; la pone Sensacion3D.DirectorSensacion con su propio volumen) y el remate al limpiar la sala.
	"combate_loop":     {"f": ["combate_loop.wav"],     "db": -17.0, "tono": 0.0},
	# 22/12 (Pablo eligió la familia B, arpa y flauta): la melodía de sala o de grupo vencido, la corta de puzle y una nota del arpegio por enemigo. `audio/gen_sfx_resolucion.py`. Tono fijo: van afinadas entre sí.
	# 2/1/2027 (Pablo: «un sonido sutil y satisfactorio que anuncie un logro sin sobrecargar»): la resolución de sala y la de puzle son el mismo sonido que `nivel_completado` (kalimba), a su nivel.
	# Fuera la melodía de arpa y flauta (`resolucion_sala.ogg` y `resolucion_puzle.ogg` siguen en audio/). Las notas por enemigo quedan apagadas: `Logros3D.NOTA_POR_ENEMIGO`.
	"resolucion_sala": {"validado": true, "f_sn": ["sn_rev_nivel_completado.wav"], "f": ["rev_nivel_completado_respaldo.wav"], "db": 0.0, "tono": 0.0},
	"resolucion_puzle": {"validado": true, "f_sn": ["sn_rev_nivel_completado.wav"], "f": ["rev_nivel_completado_respaldo.wav"], "db": 0.0, "tono": 0.0},
	"nota_caida_0": {"validado": true, "f": ["nota_caida_0.ogg"], "db": -3.5, "tono": 0.0},
	"nota_caida_1": {"validado": true, "f": ["nota_caida_1.ogg"], "db": -3.5, "tono": 0.0},
	"nota_caida_2": {"validado": true, "f": ["nota_caida_2.ogg"], "db": -3.5, "tono": 0.0},
	"nota_caida_3": {"validado": true, "f": ["nota_caida_3.ogg"], "db": -3.5, "tono": 0.0},
	"nota_caida_4": {"validado": true, "f": ["nota_caida_4.ogg"], "db": -3.5, "tono": 0.0},
	"sala_limpia": {"validado": true, "f_sn": ["sn_rev_sala_limpia.wav"], "f": ["rev_sala_limpia_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX T01
	# 29/10 (gamefeel lote 4, Juego; audio/gen_sfx_sensacion.py). El cuerpo que encaja un golpe (`Combate3D.snd_golpe` por familia), la jugadora que lo encaja, el latido
	# de la vida baja (bucle, `Sensacion3D.DirectorSensacion`), la voltereta, el clic de «ya puedes otra vez», el proyectil contra el mundo y el aro de carga (bucle).
	# (golpe_carne, golpe_piedra, limo_golpe y limo_muere están en Sfx3D.CATALOGO: son del cuerpo del enemigo y llevan distancia, como su grito.)
	"dano_jugadora":    {"validado": true, "f": ["dano_jugadora.wav"], "f_sn": ["sn_dano_jugadora_0.ogg"], "db": -10.0, "tono": 0.08},   # 25/11: aceptado, 3 dB más bajo
	"latido":           {"f": ["latido.wav"],           "db": -8.0,  "tono": 0.0},
	"voltereta":        {"validado": true, "f": ["voltereta.wav"], "f_sn": ["sn_voltereta_1.ogg"], "db": -17.0, "tono": 0.0},   # 25/11: variante 2, 3 dB más discreta
	"recarga_lista":    {"validado": true, "f": ["recarga_lista.wav"], "f_sn": ["sn_recarga_lista_0.ogg"],    "db": -24.0, "tono": 0.03},   # 25/11: aviso muy sutil, 8 dB menos
	"golpe_mundo": {"validado": true, "f": ["rev_golpe_mundo.wav"], "db": 0.0, "tono": 0.1},   # 6/12 revisión SFX S20
	"carga_bucle":      {"f": ["carga_bucle.wav"], "f_sn": ["sn_carga_bucle_0.ogg"],      "db": -18.0, "tono": 0.0},
	"secado": {"validado": true, "f_lc": ["lc_secado_0.ogg"], "f": ["secado.wav"], "db": -12.4, "tono": 0.08},   # 22/12 (Pablo, lámina de estridentes): soplo suave
	"derretido": {"validado": true, "f": ["rev_derretido.wav"], "db": 0.0, "tono": 0.08},   # 6/12 revisión SFX N03

	# --- Respuesta positiva al jugador (21/10, Juego; audio/gen_sfx_logros.py; PLAN_EOW_VISUAL §4). Los elige `Logros3D.TABLA` por el nombre del logro
	# (`Mundo3D.logro`). Campanas sintetizadas, tono casi fijo (son música: un do-mi-sol desafinado al azar suena a error). SE AFINA ESCUCHANDO.
	"logro_pista": {"validado": true, "f": ["rev_logro_pista.wav"], "db": 0.0, "tono": 0.01},   # 6/12 revisión SFX S14
	"logro_acierto":   {"f": ["logro_acierto.wav"], "f_sn": ["sn_logro_acierto_0.ogg"],   "db": -9.0,  "tono": 0.01},
	"objetivo_cumplido": {"validado": true, "f": ["rev_objetivo_cumplido.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX P08
	"puzle_resuelto": {"validado": true, "f": ["puzle_resuelto.wav"], "f_sn": ["sn_puzle_resuelto_0.ogg"], "db": -8.0, "tono": 0.0},
	"mision_completada": {"validado": true, "f_sn": ["sn_rev_mision_completada.wav"], "f": ["rev_mision_completada_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX R08
	"logro_brillo": {"validado": true, "f_sn": ["sn_rev_logro_brillo.wav"], "f": ["rev_logro_brillo_respaldo.wav"], "db": 0.0, "tono": 0.01},   # 6/12 revisión SFX T03
	"logro_fanfarria": {"f": ["logro_fanfarria.wav"], "db": -7.0,  "tono": 0.0},
	"cofre_revelado": {"validado": true, "f": ["cofre_revelado.wav"], "f_sn": ["sn_cofre_revelado_0.ogg"], "db": -11.0, "tono": 0.0},

	# --- Interfaz (31/10, gamefeel tarea M; audio/gen_sfx_interfaz.py). Suenan por `Sfx.play_ui` (bus «Interfaz», sin posición). Son los cinco de `nucleo/sonidos.gd` (que queda como alias)
	# más los de la mochila. «pitch» (solo `play_ui`) es el tono base del archivo: `pocion_fin` es la poción +15 %. «moneda» (arriba) también se toca por `play_ui` al subir el oro.
	"bolsa":      {"validado": true, "f": ["kenney_bolsa_tela.ogg", "kenney_bolsa_1.ogg"], "f_sn": ["sn_bolsa_0.ogg"], "f_sint": ["bolsa.wav"], "db": -10.0, "tono": 0.04},
	"brasero_linde_paso": {"validado": true, "f_sn": ["sn_brasero_linde_paso_0.ogg"], "f": ["brasero_linde_paso.wav"], "db": -12.1, "tono": 0.0},   # 22/12 (Pablo, lámina de estridentes): nota de kalimba
	"brasero_linde_resuelto": {"validado": true, "f": ["rev_brasero_linde_resuelto.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N14
	"pocion":     {"validado": true, "f": ["pocion.wav"],     "db": -8.0,  "tono": 0.0},
	"pocion_fin": {"f": ["pocion.wav"],     "db": -8.0,  "tono": 0.0, "pitch": 1.15},
	"recoger":    {"validado": true, "f": ["kenney_recoger_0.ogg"], "f_sint": ["recoger.wav"], "db": -11.9382, "tono": 0.0},   # variante 1, −20 % de amplitud (bajada provisional)
	"golpe_ui":   {"f": ["golpe_ui.wav"],   "db": -8.0,  "tono": 0.0},
	"comprar":    {"validado": true, "f": ["kenney_comprar_0.ogg"], "f_sint": ["comprar.wav"], "db": -9.9382, "tono": 0.0},   # variante 1, −20 % de amplitud
	# Dos clics breves del mismo juego de muestras que ui_tick.
	"ui_cambiar": {"f": ["kenney_clic_2.ogg"], "db": -18.0, "tono": 0.0, "pitch": 0.93},
	"ui_volver":  {"f": ["kenney_clic_3.ogg"], "db": -21.0, "tono": 0.0, "pitch": 0.82},
	"ui_tick":    {"validado": true, "f": ["kenney_clic_1.ogg"], "f_sint": ["ui_tick.wav"], "db": -20.0, "tono": 0.0},   # clic 2 de la escucha (índice de archivo 1)
	"ui_equipar": {"validado": true, "f": ["kenney_equipar_1.ogg"], "f_sint": ["ui_equipar.wav"], "db": -12.0, "tono": 0.0},   # 25/11: variante 2 aprobada
	# 31/10 (gamefeel tarea U): el barrido al vaciar la página del grimorio y el tono suave de la vuelta tras morir (audio/gen_sfx_interfaz.py).
	"barrido":    {"f": ["barrido.wav"], "f_sn": ["sn_barrido_0.ogg"],    "db": -12.0, "tono": 0.04},
	"reaparecer": {"f_lc": ["lc_reaparecer_0.ogg"], "f": ["reaparecer.wav"], "db": -14.0, "tono": 0.0},
	# 31/10 (gamefeel U5): el chasquido seco de la tapa del cofre al abrirse.
	"cofre_tapa": {"f": ["kenney_cofre_tapa_0.ogg", "kenney_cofre_tapa_1.ogg", "kenney_cofre_tapa_2.ogg"], "f_sint": ["cofre_tapa.wav"], "db": -10.0, "tono": 0.05},
	# 1/11 (gamefeel tarea D): el ping de «has acertado la debilidad» y el golpe sordo de «resiste» (del mundo: `Sfx.play(enemigo, …)`, bus Master).
	"ping_debil":  {"f": ["ping_debil.wav"],  "db": -10.0, "tono": 0.02},
	"reaccion_tono": {"validado": true, "f": ["kenney_reaccion_tono_0.ogg"], "f_sn": ["sn_reaccion_tono_0.ogg"], "f_sint": ["ping_debil.wav"], "db": -9.9, "tono": 0.02},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): el toque de cada reacción (FeedbackReaccion3D); antes `ping_debil`, un pitido puro de 2,6 kHz que subía hasta 4,5
	"golpe_sordo": {"validado": true, "f": ["kenney_golpe_sordo_0.ogg", "kenney_golpe_sordo_1.ogg", "kenney_golpe_sordo_2.ogg"], "f_sint": ["golpe_sordo.wav"], "db": -8.3, "tono": 0.06},   # 22/12 (Pablo: fuera lo estridente y lo sintético; audio/gen_sfx_reemplazos_2026_12_22.py): grabado, tres tomas
	# 6/12 (revisión SFX, quinta tanda): los dos sonidos del aviso de ataque «tinta» (AvisoAtaque3D). P11 A «tensión oscura grave»
	# al salir un aviso de «solo rodar»; P12 B «aire mínimo» al abrirse la ventana de esquiva. Recortes de Leonardo Calvo (CC BY 4.0)
	# copiados tal cual de output/revision_sfx_2026-12-06/revision5 (versión a nivel propuesto: el nivel ya va en el archivo, db 0).
	"aviso_solo_rodar": {"validado": true, "f": ["lc_aviso_solo_rodar.wav"], "db": 17.0, "tono": 0.0},   # 7/12 (Pablo, láminas de escucha): +17.0 dB
	"aviso_ventana":    {"validado": true, "f": ["lc_aviso_ventana.wav"],    "db": 19.5, "tono": 0.0},   # 7/12 (Pablo, láminas de escucha): +19.5 dB
	# 1/11 (gamefeel tarea E2): el remate de la muerte por elemento, tras el grito (`Combate3D._muerte_elemental`). «pira_muerte» y «derrumbe_muerte» son los de siempre más bajos.
	"pira_muerte": {"validado": true, "f": ["rev_pira_muerte.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX S16
	"derrumbe_muerte": {"validado": true, "f": ["derrumbe_piedra_muerte.wav"], "db": -12.0, "tono": 0.0},   # 25/11: referencia de Pablo, recorte corto aprobado (2 s)
	"hielo_rompe":     {"f": ["hielo_rompe.wav"], "f_sn": ["sn_hielo_rompe_0.ogg"], "db": -9.0, "tono": 0.06},
	"chispazo":        {"f_lc": ["lc_chispazo_0.ogg", "lc_chispazo_1.ogg", "lc_chispazo_2.ogg"], "f": ["chispazo.wav"], "f_sn": ["sn_chispazo_0.ogg"],    "db": -11.0, "tono": 0.06},
	"salpicadura":     {"f_lc": ["lc_salpicadura_0.ogg", "lc_salpicadura_1.ogg", "lc_salpicadura_2.ogg"], "f": ["salpicadura.wav"], "f_sn": ["sn_salpicadura_0.ogg"], "db": -10.0, "tono": 0.08},
	# 13/11 (Pipeline, inventario de SFX; docs/INVENTARIO_SFX_2026-11-13.md): acciones que no sonaban. «f» es el respaldo que ya estaba en audio/ (suena en un clon sin el lote de Sonniss).
	# magma y naturaleza: el Lanzador pedía «magma_carga»/«magma» y «naturaleza_carga»/«naturaleza» y no existía ninguno (carga y disparo mudos). naturaleza suena a madera que rueda (elección de Pablo); sin el lote, toma el de tierra.
	"magma":        {"f_lc": ["lc_magma_0.ogg", "lc_magma_1.ogg", "lc_magma_2.ogg"], "f": ["elem_fuego.wav"],  "f_sn": ["sn_magma_0.ogg"], "db": -8.0, "tono": 0.08},
	"naturaleza":   {"f": ["elem_tierra.wav"], "f_sn": ["sn_naturaleza_0.ogg"], "db": -9.0, "tono": 0.10},
	"explosion_barril": {"f": ["explosion.wav"], "f_sn": ["sn_explosion_barril_0.ogg", "sn_explosion_barril_1.ogg"], "db": -5.0, "tono": 0.06},   # 13/11 (Pablo): el barril revienta con petardazo (Barril3D._explotar)
	"salto":        {"validado": true, "f": ["voltereta.wav"],   "f_sn": ["sn_salto_0.ogg"],     "db": -20.0, "tono": 0.10},      # 30/11: caso 79 aprobado
	"aterrizar":    {"validado": true, "f": ["golpe_sordo.wav"], "f_sn": ["sn_aterrizar_0.ogg"], "db": -16.0, "tono": 0.10},      # 30/11: caso 80 aprobado
	"flecha_clava": {"validado": true, "f": ["kenney_clavar_0.ogg", "kenney_clavar_1.ogg"], "f_sn": ["sn_flecha_clava_0.ogg"], "db": -6.0, "tono": 0.10},   # 30/11: caso 82, variante 1   # 7/12 (Pablo, láminas de escucha): +4 dB, con los avisos
	"trueno":       {"f_lc": ["lc_trueno_0.ogg", "lc_trueno_1.ogg", "lc_trueno_2.ogg"], "f": ["oga_relampago_0.wav"], "f_sn": ["sn_trueno_0.ogg"], "db": -8.0, "tono": 0.06},      # EstadoZona3D.caer_rayo (tormenta)
	"sintetizar":   {"f": ["pocion.wav"], "f_sn": ["sn_sintetizar_0.ogg"], "db": -10.0, "tono": 0.0},            # SintesisUI._sintetizar (play_ui)
	"tinta_sube": {"validado": true, "f_sn": ["sn_tinta_sube_0.ogg"], "f": ["logro_fanfarria.wav"], "db": -8.5, "tono": 0.0},   # 22/12 (Pablo, lámina de estridentes): kalimba que sube. Tinta._ganar: sube la tinta máxima (play_ui)
	"recoger_tinta": {"f": ["kenney_recoger_0.ogg"], "db": -12.2, "tono": 0.06},   # 22/12 (Pablo, lámina de estridentes): «no hace falta en cada gota; un sonido de recoger muy sutil». La recogida ya aprobada, una vez por tanda (Combate3D.Botin3D._coger)
	# 13/11 (Pablo): DISPARO DE UNA FLECHA por elemento. Si existe «<elemento>_flecha», el hechizo que viaja suena con él al salir en vez de con el del elemento
	# (`Lanzador3D._disparar`). Hoy solo el hielo; dar de alta «fuego_flecha», etc. basta para los demás.
	# 26/11: variantes 1 aprobadas para SALIDA de flechas que viajan (59–64), no para otras formas.
	"fuego_flecha": {"validado": true, "f_lc": ["lc_fuego_0.ogg"], "f": ["elem_fuego.wav"], "db": -8.0, "tono": 0.10},
	"agua_flecha": {"validado": true, "f_lc": ["lc_agua_0.ogg"], "f": ["elem_agua.wav"], "db": -7.0, "tono": 0.10},
	"hielo_flecha": {"validado": true, "f_lc": ["lc_hielo_flecha_0.ogg"], "f": ["oga_congelar_1.wav"], "db": -8.0, "tono": 0.06},
	"rayo_flecha": {"validado": true, "f_lc": ["lc_rayo_0.ogg"], "f": ["oga_relampago_0.wav", "oga_relampago_1.wav"], "db": -10.0, "tono": 0.08},
	"viento_flecha": {"validado": true, "f_lc": ["lc_viento_0.ogg"], "f": ["elem_viento.wav"], "db": -11.0, "tono": 0.12},
	"tierra_flecha": {"validado": true, "f_lc": ["lc_tierra_0.ogg"], "f": ["elem_tierra.wav"], "db": -8.0, "tono": 0.10},
	# 26/11: vuelo 65–70 aprobado; bucle discreto mientras el proyectil se desplaza.
	"fuego_vuelo": {"validado": true, "f": ["fuego_vuelo.wav"], "db": -22.0, "tono": 0.0},
	"agua_vuelo": {"validado": true, "f": ["agua_vuelo.wav"], "db": -23.0, "tono": 0.0},
	"hielo_vuelo": {"validado": true, "f_sn": ["sn_hielo_vuelo.wav"], "f": ["hielo_carga.wav"], "db": -25.0, "tono": 0.0},
	"rayo_vuelo": {"validado": true, "f": ["oga_rayo_vuelo.wav"], "db": -25.0, "tono": 0.0},
	"viento_vuelo": {"validado": true, "f": ["viento_vuelo.wav"], "db": -28.0, "tono": 0.0},
	"tierra_vuelo": {"validado": true, "f": ["tierra_vuelo.wav"], "db": -24.0, "tono": 0.0},
	# 6/12 (revisión SFX, cinco tandas): sonidos elegidos por Pablo, renderizados por audio/integrar_revision_sfx_2026_12_06.py
	# (nivel dentro del archivo: db 0). sn_rev_* = Sonniss (fuera de git) con respaldo rev_*_respaldo.wav.
	"mecanismo_asienta": {"validado": true, "f": ["rev_mecanismo_asienta.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX R12
	"compuerta_tope": {"validado": true, "f": ["rev_compuerta_tope.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX S10
	"aviso_arma": {"validado": true, "f_sn": ["sn_rev_aviso_arma.wav"], "f": ["rev_aviso_arma_respaldo.wav"], "db": 6.5, "tono": 0.0},   # 6/12 revisión SFX R03   # 7/12 (Pablo, láminas de escucha): +6.5 dB
	"aviso_arco": {"validado": true, "f_sn": ["sn_rev_aviso_arco.wav"], "f": ["rev_aviso_arco_respaldo.wav"], "db": 6.5, "tono": 0.0},   # 6/12 revisión SFX R04   # 7/12 (Pablo, láminas de escucha): +6.5 dB
	"aviso_naturaleza": {"validado": true, "f": ["lc_rev_aviso_naturaleza.wav"], "db": 7.0, "tono": 0.0},   # 6/12 revisión SFX R05   # 7/12 (Pablo, láminas de escucha): +7.0 dB
	"aviso_rayo": {"validado": true, "f": ["rev_aviso_rayo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX R05
	"guardia_sube": {"validado": true, "f": ["lc_rev_guardia_sube.wav"], "db": 15.5, "tono": 0.0},   # 6/12 revisión SFX P01   # 7/12 (Pablo, láminas de escucha): +15.5 dB
	"guardia_baja": {"validado": true, "f": ["lc_rev_guardia_baja.wav"], "db": 22.0, "tono": 0.0},   # 6/12 revisión SFX P01   # 7/12 (Pablo, láminas de escucha): +22.0 dB
	"guardia_perfecta": {"validado": true, "f": ["lc_rev_guardia_perfecta.wav"], "db": 10.5, "tono": 0.0},   # 6/12 revisión SFX P03   # 7/12 (Pablo, láminas de escucha): +10.5 dB
	"guardia_rota": {"validado": true, "f": ["lc_rev_guardia_rota.wav"], "db": 14.5, "tono": 0.0},   # 6/12 revisión SFX P04   # 7/12 (Pablo, láminas de escucha): +14.5 dB
	"infusion_fin": {"validado": true, "f": ["lc_rev_infusion_fin.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX P05
	"veneno_entra": {"validado": true, "f_sn": ["sn_rev_veneno_entra.wav"], "f": ["rev_veneno_entra_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX P06
	"veneno_lavado": {"validado": true, "f": ["rev_veneno_lavado.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX P07
	"nivel_completado": {"validado": true, "f_sn": ["sn_rev_nivel_completado.wav"], "f": ["rev_nivel_completado_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX P09
	"coger_agarre": {"validado": true, "f": ["rev_coger_agarre.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N07
	"coger_apoyo": {"validado": true, "f": ["rev_coger_apoyo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N07
	"losas_suben": {"validado": true, "f": ["rev_losas_suben.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N09
	"losas_asientan": {"validado": true, "f": ["rev_losas_asientan.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N09
	"flotador_entra": {"validado": true, "f": ["lc_rev_flotador_entra.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N10
	"pinchos_aviso": {"validado": true, "f": ["rev_pinchos_aviso.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H01
	"pinchos_salida": {"validado": true, "f": ["rev_pinchos_salida.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H01
	"prensa_baja": {"validado": true, "f": ["rev_prensa_baja.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H02
	"prensa_golpe": {"validado": true, "f": ["rev_prensa_golpe.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H02
	"mazo_inicia": {"validado": true, "f_sn": ["sn_rev_mazo_inicia.wav"], "f": ["rev_mazo_inicia_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H03
	"roca_choca": {"validado": true, "f": ["rev_roca_choca.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H04
	"balsa_flota": {"validado": true, "f": ["lc_rev_balsa_flota.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H05
	"balsa_atraca": {"validado": true, "f": ["rev_balsa_atraca.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H05
	"tinaja_rompe": {"validado": true, "f_sn": ["sn_rev_tinaja_rompe.wav"], "f": ["rev_tinaja_rompe_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H06
	"cuerda_rompe": {"validado": true, "f": ["rev_cuerda_rompe.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H07
	"nexo_cambia": {"validado": true, "f": ["rev_nexo_cambia.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H09
	"nivel_agua_toca": {"validado": true, "f": ["rev_nivel_agua_toca.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H10
	"tronco_cruje": {"validado": true, "f": ["rev_tronco_cruje.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H12
	"tronco_agua": {"validado": true, "f": ["lc_rev_tronco_agua.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H12
	"puente_raices_crece": {"validado": true, "f": ["lc_rev_puente_raices_crece.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H13
	"receptor_rearme": {"validado": true, "f": ["rev_receptor_rearme.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H14
	"panal_cae": {"validado": true, "f": ["rev_panal_cae.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H15
	"nido_sacude": {"validado": true, "f": ["rev_nido_sacude.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H16
	"mamoa_losa": {"validado": true, "f": ["rev_mamoa_losa.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H17
	"respiradero_sopla": {"validado": true, "f_sn": ["sn_rev_respiradero_sopla.wav"], "f": ["rev_respiradero_sopla_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H18
	"atril_presta": {"validado": true, "f": ["rev_atril_presta.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX H19
	"recipiente_cae": {"validado": true, "f": ["lc_rev_recipiente_cae.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX R15
	"bolsa_registrar": {"validado": true, "f_sn": ["sn_rev_bolsa_registrar.wav"], "f": ["rev_bolsa_registrar_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX R15
	"amb_cueva_espaciado": {"validado": true, "f_sn": ["sn_rev_amb_cueva_espaciado.wav"], "f": ["rev_amb_cueva_espaciado_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX S22
}

## El bus de la interfaz. Vive en `default_bus_layout.tres` (−6 dB, enviado a Master); si no está (pruebas sin el layout), `play_ui` lo crea al primer uso.
const BUS_INTERFAZ: String = "Interfaz"
static var VOLUMEN_BUS_INTERFAZ: float = -6.0     ## dB de partida del bus «Interfaz» cuando se crea en caliente (el .tres lleva el mismo)

## AFINADO EN VIVO (31/10, tarea S1): nombre -> dB que SOBRESCRIBE el del catálogo. Lo escribe el panel F3 del LabHechizos3D («dB:nombre»); vacío = suena como dice CATALOGO.
## `imprimir_ajustes()` vuelca lo cambiado en formato de catálogo para pegarlo. También lo consulta Sfx3D.
static var AJUSTES: Dictionary = {}


## Comparación para entradas SIN validar. Las aprobadas fijan su fuente mientras esté instalada.
static var GRABADOS: bool = true
## Pluma del trazo (tarea R): suena mientras se arrastra el trazo en el libro, con el volumen según la velocidad del gesto.
static var PLUMA_ACTIVA: bool = true
static var DB_PLUMA_MIN: float = -30.0        ## dB con el gesto parado
static var DB_PLUMA_MAX: float = -14.0        ## dB a velocidad normal de dibujo
static var VELOCIDAD_PLUMA: float = 900.0     ## px/s del ratón que cuentan como «velocidad normal»
static var SUAVIZADO_PLUMA: float = 0.05      ## s de suavizado del volumen


## 10/11 (Juego, gamefeel): true = las entradas con clave «f_sn» suenan con el foley del lote GDC 2026 de Sonniss (archivos `audio/sn_*.ogg`) SI ESTÁN en esta máquina.
## Esos archivos NO viajan en el repositorio (`.gitignore`): la licencia de Sonniss permite usarlos en el juego pero no publicarlos como archivos sueltos, y el repo es público.
## En un clon sin ellos suena «f». SONNISS permite comparar solo entradas sin validar; las aprobadas conservan su fuente. Cómo regenerarlos: audio/LICENCIAS.md.
static var SONNISS: bool = true
## 13/11 (Pipeline): true = las entradas con clave «f_lc» suenan con el «Magic Spell Full Pack» de Leonardo Calvo (CC BY 4.0; archivos `audio/lc_*.ogg`, que SÍ van en el
## repositorio). Manda sobre «f_sn» y sobre «f». Con false suena lo de antes: para comparar de oído. Cómo se generan: audio/procesa_magic_spell.py.
static var PACK_MAGIA: bool = true
static var _sn_hay: Dictionary = {}          ## archivo -> ¿está importado aquí? (se mira una vez)


## Entradas validadas: fuente aprobada instalada, independientemente de los selectores de comparación.
## Sin validar: «f_sint» si GRABADOS está apagado y la entrada la tiene; «f_sn» si la entrada la tiene,
## SONNISS está encendido y los archivos existen aquí; si no, «f».
## 13/11: antes que «f_sn» se mira «f_lc» (pack de magia, `PACK_MAGIA`).
static func archivos_de(cfg: Dictionary) -> Array:
	# Las decisiones de Pablo no dependen de conmutadores antiguos de comparación.
	# Solo se usa respaldo si faltan los archivos de la fuente instalada/licenciada.
	if bool(cfg.get("validado", false)):
		for clave in ["f_lc", "f_sn", "f"]:
			if cfg.has(clave) and _archivos_instalados(cfg[clave] as Array):
				return cfg[clave] as Array
	if not GRABADOS and cfg.has("f_sint"):
		return cfg["f_sint"] as Array
	if PACK_MAGIA and cfg.has("f_lc"):
		var primero_lc: String = String((cfg["f_lc"] as Array)[0])
		if not _sn_hay.has(primero_lc):
			_sn_hay[primero_lc] = ResourceLoader.exists(CARPETA + primero_lc)
		if bool(_sn_hay[primero_lc]):
			return cfg["f_lc"] as Array
	if SONNISS and cfg.has("f_sn"):
		var primero: String = String((cfg["f_sn"] as Array)[0])
		if not _sn_hay.has(primero):
			_sn_hay[primero] = ResourceLoader.exists(CARPETA + primero)
		if bool(_sn_hay[primero]):
			return cfg["f_sn"] as Array
	return cfg["f"] as Array

static func _archivos_instalados(lista: Array) -> bool:
	if lista.is_empty():
		return false
	for archivo in lista:
		var nombre: String = String(archivo)
		if not _sn_hay.has(nombre):
			_sn_hay[nombre] = ResourceLoader.exists(CARPETA + nombre)
		if not bool(_sn_hay[nombre]):
			return false
	return true


## Los dB con que suena `nombre`: el ajuste en vivo si lo hay, y si no el del catálogo (de Sfx; los de Sfx3D, su propio db). Un nombre desconocido: 0.
static func db_de(nombre: String) -> float:
	if AJUSTES.has(nombre):
		return float(AJUSTES[nombre])
	if CATALOGO.has(nombre):
		return float((CATALOGO[nombre] as Dictionary)["db"])
	return 0.0


## Lo que has cambiado respecto al catálogo, una línea por sonido en orden alfabético y listo para pegar: `"nombre": {"db": -12.0},`. Lo imprime y lo devuelve.
## Un ajuste igual al del catálogo no se lista. Si el bus «Interfaz» no está a su volumen de partida, lo dice al final.
static func imprimir_ajustes() -> String:
	var lineas: PackedStringArray = []
	lineas.append("# Sfx.AJUSTES · dB cambiados respecto a Sfx.CATALOGO (pega cada db en su entrada)")
	var nombres: Array = AJUSTES.keys()
	nombres.sort()
	var n: int = 0
	for nombre in nombres:
		var nuevo: float = float(AJUSTES[nombre])
		var viejo: float = float((CATALOGO[nombre] as Dictionary)["db"]) if CATALOGO.has(nombre) else (float(Sfx3D.CATALOGO[nombre]["db"]) if Sfx3D.CATALOGO.has(nombre) else 0.0)
		if is_equal_approx(nuevo, viejo):
			continue
		lineas.append("\"%s\": {\"db\": %s},   # antes %s" % [nombre, str(snappedf(nuevo, 0.01)), str(viejo)])
		n += 1
	if n == 0:
		lineas.append("# (ningún sonido cambiado)")
	if AudioServer.get_bus_index(BUS_INTERFAZ) >= 0 and not is_equal_approx(volumen_bus(BUS_INTERFAZ), VOLUMEN_BUS_INTERFAZ):
		lineas.append("# bus «%s»: %s dB (partida %s; en default_bus_layout.tres: bus/1/volume_db)" % [BUS_INTERFAZ, str(snappedf(volumen_bus(BUS_INTERFAZ), 0.01)), str(VOLUMEN_BUS_INTERFAZ)])
	var texto: String = "\n".join(lineas)
	print(texto)
	return texto


## Volumen (dB) de un bus por nombre; 0 si no existe.
static func volumen_bus(bus: String) -> float:
	var i: int = AudioServer.get_bus_index(bus)
	return AudioServer.get_bus_volume_db(i) if i >= 0 else 0.0


## Fija el volumen (dB) de un bus por nombre. «Interfaz» se crea si falta. Devuelve false si el bus no existe.
static func fijar_volumen_bus(bus: String, db: float) -> bool:
	if bus == BUS_INTERFAZ:
		_asegurar_bus_interfaz()
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		return false
	AudioServer.set_bus_volume_db(i, db)
	return true

## Registro de reproducciones para las PRUEBAS (headless no se oye nada): con `REGISTRAR = true` cada sonido que de verdad suena (tras la veda) suma 1 en `CONTEO[nombre]`
## y se anota en `ULTIMOS` ({nombre, db, tono}). Apagado por defecto: en el juego no cuesta nada.
static var REGISTRAR: bool = false
static var CONTEO: Dictionary = {}
static var ULTIMOS: Array = []

static func _anotar(nombre: String, db: float, tono: float) -> void:
	if not REGISTRAR:
		return
	CONTEO[nombre] = int(CONTEO.get(nombre, 0)) + 1
	ULTIMOS.append({"nombre": nombre, "db": db, "tono": tono})
	if ULTIMOS.size() > 200:
		ULTIMOS.pop_front()


static func vaciar_registro() -> void:
	CONTEO.clear()
	ULTIMOS.clear()


static func veces(nombre: String) -> int:
	return int(CONTEO.get(nombre, 0))

## EL ANTIRRÁFAGA, y hace más falta de lo que parece.
##
## Un hechizo con corro y altura son hasta 24 manifestaciones que nacen
## EN EL MISMO FOTOGRAMA. Sin esto son 24 copias del mismo sonido a la
## vez: no suena 24 veces más fuerte, suena a distorsión, porque ondas
## idénticas se suman en fase y saturan la salida.
##
## Con 70 ms de veda por sonido, un hechizo de 24 puntos suena una vez —
## que además es lo correcto: el jugador lanzó UN hechizo.
const VEDA_MS: int = 70

static var _ultima: Dictionary = {}

## 7/12 (mezcla A): distancia (u) más allá de la cual un sonido 3D de `play`/`bucle` ya no se oye. Antes no tenía tope (se oía a cualquier distancia);
## el volumen de cerca lo pone Voz3D (22/12: el del catálogo + REFUERZO; unit_size sigue en el de Godot). A 40 u ya va unos 12 dB por debajo. Sfx3D corta a 22 u con otra curva.
static var ALCANCE_3D: float = 40.0
const PODAR_VEDA_A: int = 400        ## 7/12: con más claves que esto, `_ultima` se poda de las viejas (cada emisor 3D deja la suya)


## 7/12 (mezcla A): cuántas copias del MISMO sonido suelto pueden sonar a la vez (`play`, `play_en`, `Sfx3D.play`). Con una más, se corta la más vieja:
## un área que da a ocho goblins suena con fuerza, pero no ocho impactos apilados. Los bucles no cuentan. 0 = sin tope.
static var MAX_VOCES_POR_SONIDO: int = 4
static var _voces: Dictionary = {}           ## nombre -> [reproductores vivos], de la más vieja a la más nueva


## Apunta `p` entre las voces de `nombre` y corta la más vieja si pasan de MAX_VOCES_POR_SONIDO.
static func tope_voces(nombre: String, p: Node) -> void:
	if MAX_VOCES_POR_SONIDO <= 0:
		return
	var vivas: Array = (_voces.get(nombre, []) as Array).filter(func(q: Variant) -> bool: return is_instance_valid(q) and not (q as Node).is_queued_for_deletion())
	while vivas.size() >= MAX_VOCES_POR_SONIDO:
		var vieja: Node = vivas.pop_front()
		parar(vieja, 0.05)
	vivas.append(p)
	_voces[nombre] = vivas


static func _podar_veda(ahora: int) -> void:
	if _ultima.size() <= PODAR_VEDA_A:
		return
	for k in _ultima.keys():
		if ahora - int(_ultima[k]) > 1000:
			_ultima.erase(k)


## Suena EN EL SITIO donde pasa la cosa, no en el centro de la pantalla.
## Un AudioStreamPlayer2D se atenúa y se reparte según dónde esté, así
## que la pira del otro lado del canal se oye lejos y a la derecha.
##
## Los reproductores cuelgan de la ESCENA y no del emisor, igual que las
## partículas y las luces: muchos de los sonidos que más importan ocurren
## justo cuando el objeto DESAPARECE —una roca que se desmorona, una
## flecha que se clava— y un hijo se va con su padre.
## `tono` > 0 fija el pitch_scale (16/10: el llenado sube con el nivel); 0 = el aleatorio de siempre. Quien llama sin él no nota nada.
## `db_extra` (6/12, revisión SFX H10/H19): dB sumados al del catálogo, para la versión suave de un mismo sonido. 0 = como siempre.
static func play(origen: Node, nombre: String, tono: float = 0.0, db_extra: float = 0.0) -> void:
	play_en(origen, nombre, Vector3.INF, tono, db_extra)


## Como `play`, pero EN `pos` (mundo) y no donde está `origen`: un proyectil que choca lejos de quien lo lanzó (29/10, gamefeel lote 4). `pos` = INF → donde está `origen`.
static func play_en(origen: Node, nombre: String, pos: Vector3, tono: float = 0.0, db_extra: float = 0.0) -> void:
	if not CATALOGO.has(nombre) or origen == null or not origen.is_inside_tree():
		return

	var ahora: int = Time.get_ticks_msec()
	# Dos proyectiles distintos pueden impactar en el mismo instante.
	var clave_veda: String = "%s|%d" % [nombre, origen.get_instance_id()] if origen is Node3D else nombre
	if ahora - int(_ultima.get(clave_veda, -9999)) < VEDA_MS:
		return
	_podar_veda(ahora)
	_ultima[clave_veda] = ahora

	var cfg: Dictionary = CATALOGO[nombre]
	var archivos: Array = archivos_de(cfg)
	var flujo: AudioStream = load(CARPETA + String(archivos.pick_random()))
	if flujo == null:
		return
	_anotar(nombre, db_de(nombre) + db_extra, tono)

	# M4: el origen puede ser un nodo 3D (Lanzador3D, Grimorio) o uno 2D (el libro, el 2D que aún queda). 3D → reproductor 3D.
	var p: Node = Voz3D.new() if origen is Node3D else AudioStreamPlayer2D.new()
	p.set("stream", flujo)
	p.set("volume_db", db_de(nombre) + db_extra)
	var v: float = float(cfg["tono"])
	p.set("pitch_scale", 1.0 if v <= 0.0 else randf_range(1.0 - v, 1.0 + v))
	if tono > 0.0:
		p.set("pitch_scale", tono)
	# RF10: silencio o tope de sonidos por fotograma. Va DESPUÉS de elegir archivo y tono (los mismos sorteos con sonido y sin él) y de anotarlo en el registro:
	# un sonido que no suena no cambia nada más.
	if not CalidadPresentacion.permite("sonido"):
		p.free()
		return

	# El grimorio detiene el árbol entero (get_tree().paused). Si el
	# reproductor se pausara con él, abrir el libro cortaría el sonido a
	# media nota y al cerrarlo seguiría donde lo dejó, que suena a error.
	p.process_mode = Node.PROCESS_MODE_ALWAYS

	# Sin ventana (escenarios de prueba) `current_scene` es null: se cuelga de la raíz.
	var padre: Node = origen.get_tree().current_scene
	if padre == null:
		padre = origen.get_tree().root
	padre.add_child(p)
	if pos != Vector3.INF and p is Node3D:
		p.set("global_position", pos)
	elif p is Node3D and origen.has_method("donde_suena"):
		# 22/12/2026: el Lanzador3D y lo que suena por él (grimorio, libro, «no puedes») nacía en (0,0,0), a más de 40 u de la jugadora: no se oía.
		p.set("global_position", origen.call("donde_suena"))
	else:
		p.set("global_position", origen.get("global_position"))
	if p is AudioStreamPlayer3D:
		(p as AudioStreamPlayer3D).bus = Sfx3D.bus_para(p as Node3D)
		(p as AudioStreamPlayer3D).max_distance = ALCANCE_3D
	else:
		p.set("bus", Sfx3D.BUS_MUNDO)      # 7/12 (mezcla A): el reproductor 2D iba a Master y el volumen «Mundo» del menú no le llegaba
	p.connect("finished", p.queue_free)
	tope_voces(nombre, p)
	p.call("play")


## Sonido de INTERFAZ (31/10, tarea M6): un `AudioStreamPlayer` plano (sin posición ni distancia) en el bus «Interfaz». No necesita origen, así que sirve desde un `CanvasLayer`
## o un `Control` (`play` falla con ellos en `global_position`). `db` = INF usa el del catálogo; `tono` > 0 fija el pitch (si no, el `pitch` base del catálogo × la variación aleatoria).
## Misma veda (VEDA_MS) por nombre que `play`. Sigue sonando con el árbol en pausa (menús).
static func play_ui(nombre: String, db: float = INF, tono: float = 0.0) -> void:
	_reproducir_ui(nombre, db, tono, 0.0)


## Ganancia exclusiva de los clics del menú. El libro y los avisos comparten ui_tick.
static func clic_menu(nombre: String, db: float = INF) -> void:
	_reproducir_ui(nombre, db, 0.0, 8.0)


static func _reproducir_ui(nombre: String, db: float, tono: float, ganancia_db: float) -> void:
	if not CATALOGO.has(nombre):
		return
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null or arbol.root == null:
		return
	var ahora: int = Time.get_ticks_msec()
	# Al reconstruir una lista puede entrar el ratón en otra casilla.
	# Evita ese segundo clic sin bloquear una confirmación tras un movimiento.
	if nombre == "ui_tick" and ahora - int(_ultima.get("clic_menu", -9999)) < VEDA_MS:
		return
	var clave := "clic_menu" if nombre in ["ui_cambiar", "ui_volver"] else nombre
	if ahora - int(_ultima.get(clave, -9999)) < VEDA_MS:
		return
	_ultima[clave] = ahora
	var cfg: Dictionary = CATALOGO[nombre]
	var flujo: AudioStream = load(CARPETA + String(archivos_de(cfg).pick_random()))
	if flujo == null:
		return
	var vol: float = db_de(nombre) if db == INF else db
	if bool(cfg.get("validado", false)):
		vol = minf(vol, db_de(nombre))      # un llamador antiguo no anula las bajadas aprobadas
	vol += ganancia_db
	var v: float = float(cfg["tono"])
	var pitch: float = float(cfg.get("pitch", 1.0)) * (1.0 if v <= 0.0 else randf_range(1.0 - v, 1.0 + v))
	if tono > 0.0:
		pitch = tono
	_anotar(nombre, vol, pitch)
	_asegurar_bus_interfaz()
	var p := AudioStreamPlayer.new()
	p.stream = flujo
	p.volume_db = vol
	p.pitch_scale = pitch
	p.bus = BUS_INTERFAZ
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	arbol.root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Crea el bus «Interfaz» (enviando a Master) si aún no existe.
static func _asegurar_bus_interfaz() -> void:
	if AudioServer.get_bus_index(BUS_INTERFAZ) >= 0:
		return
	AudioServer.add_bus()
	var i: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, BUS_INTERFAZ)
	AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, VOLUMEN_BUS_INTERFAZ)


## El flujo de `nombre` listo para sonar en bucle (un WAV importado trae el bucle apagado: se duplica y se activa sobre todo el audio). null si no está.
static func flujo_en_bucle(nombre: String) -> AudioStream:
	if not CATALOGO.has(nombre):
		return null
	var flujo: AudioStream = load(CARPETA + String(archivos_de(CATALOGO[nombre])[0]))
	if flujo is AudioStreamMP3 or flujo is AudioStreamOggVorbis:
		flujo = flujo.duplicate() as AudioStream
		flujo.set("loop", true)
	elif flujo is AudioStreamWAV:
		var w: AudioStreamWAV = (flujo as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		# 6/12: el final sale de la DURACIÓN, como en Sfx3D.bucle (24/11): los .wav se importan comprimidos (QOA) y el tamaño de `data`
		# no da las muestras: el bucle se cortaba antes de tiempo.
		w.loop_end = int(round(w.get_length() * float(w.mix_rate)))
		flujo = w
	return flujo


## Sonido en BUCLE que dura mientras alguien lo mantenga (la carga de un hechizo: suena mientras se apunta y se corta al disparar). Devuelve el reproductor
## para que quien lo pide le cambie el tono (`pitch_scale`) o el volumen con el tiempo y lo pare con `Sfx.parar`; null si no hay sonido o no hay árbol.
## Va a la raíz de la escena, como `play`, y NO se pausa con el grimorio por lo mismo. Un `AudioStreamWAV` importado trae el bucle apagado: se duplica
## el recurso (el original lo comparten todos) y se activa el bucle hacia delante sobre todo el audio.
static func bucle(origen: Node, nombre: String, tono: float = 1.0) -> Node:
	if not CATALOGO.has(nombre) or origen == null or not origen.is_inside_tree():
		return null
	var cfg: Dictionary = CATALOGO[nombre]
	var flujo: AudioStream = flujo_en_bucle(nombre)
	if flujo == null:
		return null
	_anotar(nombre, db_de(nombre), tono)
	var p: Node = Voz3D.new() if origen is Node3D else AudioStreamPlayer2D.new()
	p.set("stream", flujo)
	p.set("volume_db", db_de(nombre))
	p.set("pitch_scale", tono)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	var padre: Node = origen.get_tree().current_scene
	if padre == null:
		padre = origen.get_tree().root
	padre.add_child(p)
	# 22/12/2026: como en play_en, el lanzador dice dónde suena (no en el origen del mundo).
	p.set("global_position", origen.call("donde_suena") if p is Node3D and origen.has_method("donde_suena") else origen.get("global_position"))
	if p is AudioStreamPlayer3D:
		(p as AudioStreamPlayer3D).bus = Sfx3D.bus_para(p as Node3D)
		(p as AudioStreamPlayer3D).max_distance = ALCANCE_3D
	else:
		p.set("bus", Sfx3D.BUS_MUNDO)      # 7/12 (mezcla A): como en play_en
	# 7/12 (mezcla A): si quien lo pidió sale del árbol y no vuelve (se libera sin llamar a `parar`), el bucle se corta solo en vez de quedarse sonando.
	# Se guardan los id y no los nodos: una lambda que captura un nodo ya liberado da error en Godot.
	var id_p: int = p.get_instance_id()
	var id_o: int = origen.get_instance_id()
	origen.tree_exited.connect(func() -> void: _vigilar_bucle.call_deferred(id_p, id_o), CONNECT_ONE_SHOT)
	p.call("play")
	return p


## 7/12 (mezcla A): un fotograma después de que el dueño de un bucle salga del árbol: si no ha vuelto (se liberó), corta el bucle.
static func _vigilar_bucle(id_p: int, id_o: int) -> void:
	var p: Object = instance_from_id(id_p)
	if p == null or not is_instance_valid(p):
		return
	var o: Object = instance_from_id(id_o)
	if o == null or not is_instance_valid(o) or not (o as Node).is_inside_tree():
		parar(p as Node, 0.2)


## Corta un bucle de `Sfx.bucle` con un fundido (`fundido` s; 0 = de golpe) y libera el reproductor. Admite null y reproductores ya liberados.
static func parar(p: Node, fundido: float = 0.12) -> void:
	if p == null or not is_instance_valid(p):
		return
	if fundido <= 0.0 or not p.is_inside_tree():
		p.queue_free()
		return
	if p.has_meta("tween_bucle"):                       # el tono/volumen que subía quien lo pidió: se cancela, o pelearía con el fundido
		var viejo: Variant = p.get_meta("tween_bucle")
		if viejo is Tween and (viejo as Tween).is_valid():
			(viejo as Tween).kill()
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, fundido)
	tw.tween_callback(p.queue_free)


## El llenado de un pozo o una cuenca: `nivel` 0..1 (profundidad / profundidad máxima) sube el tono de 0,7 a 1,6, como cuando se llena
## un vaso. El antirráfaga (VEDA_MS) lo deja sonar a lo sumo cada 70 ms: llamarlo cada 0,3 s con el nivel actual va bien.
static func llenado(origen: Node, nivel: float) -> void:
	# 6/12 (revisión SFX R10/T02, Pablo): el llenado es el agua del vídeo de referencia, un flujo continuo: ya NO sube de tono
	# como un vaso (`nivel` se ignora). Suena en bucle mientras sigan llegando llamadas y se apaga LLENADO_SIGUE s después de la última
	# (quien llama lo hace cada 0,8 s mientras el agua sube), así se detiene al alcanzar el nivel sin sumar voces.
	if origen == null or not is_instance_valid(origen):
		return
	var id: int = origen.get_instance_id()
	var p: Node = _llenando[id] if is_instance_valid(_llenando.get(id)) else null      # se mira antes de asignarlo: tocar un nodo ya liberado da error
	if p == null:
		p = bucle(origen, "llenado")
		if p == null:
			return
		for k in _llenando.keys():                       # los que se fueron con su nivel antes de que su reloj los quitara
			if not is_instance_valid(_llenando[k]):
				_llenando.erase(k)
		_llenando[id] = p
		var t := Timer.new()
		t.name = "Sigue"
		t.one_shot = true
		t.timeout.connect(func() -> void:
			_llenando.erase(id)
			parar(p, 0.4))
		p.add_child(t)
	(p.get_node("Sigue") as Timer).start(LLENADO_SIGUE)


static var LLENADO_SIGUE: float = 1.2
static var _llenando: Dictionary = {}       ## id del origen -> el bucle de llenado que suena

