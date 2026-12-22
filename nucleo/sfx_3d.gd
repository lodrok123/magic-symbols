class_name Sfx3D
extends RefCounted
## SONIDO EN EL MUNDO 3D (hermano de `Sfx`, que solo sirve para el 2D: usa AudioStreamPlayer2D y un Node2D).
##
## Dos usos, los dos con la misma idea que Sfx —quien suena llama a una línea y no sabe qué archivo hay detrás—:
##   · `Sfx3D.play(self, "goblin_grito")`        un sonido suelto en la posición de `self` (pasos, grito, maullido, voz).
##   · `var p = Sfx3D.ambiente(self, "fuego")`   un bucle colgado de `self` que dura lo que dure la cosa; `Sfx3D.parar(p)` lo apaga
##                                              con un fundido corto (la llama que se apaga no corta en seco).
##
## Por qué existe aparte: Sfx.play pide un Node2D y el mundo 3D no tiene ninguno (el libro de hechizos busca el «jugador» 2D
## por grupo). Aquí el reproductor es un AudioStreamPlayer3D, que atenúa y reparte izquierda/derecha según dónde esté el sonido
## respecto al AudioListener3D (Jugador3D pone uno en los pies del jugador y lo gira como la cámara; sin él, el oyente sería la
## cámara, que está lejos y haría sonar todo bajito).
##
## Los archivos son los de `audio/` (los genera tools/gen_sonidos_ambiente.py; ver audio/LICENCIAS.md). Si un archivo aún no está
## importado (hay que abrir el editor una vez), el sonido simplemente no suena: nunca falla.

const CARPETA: String = "res://audio/"
const VEDA_MS: int = 70                  ## como en Sfx: el mismo sonido del mismo emisor no se repite antes
const UNIDAD: float = 4.0                ## hasta aquí (u) suena a todo volumen; después baja
const ALCANCE: float = 22.0              ## más allá no se oye (u; la casilla mide 2,3)

## nombre -> archivos (se elige uno al azar, sin repetir el anterior), db, variación de tono (±) y `base` de tono.
## Los db están ESTIMADOS (no medidos en el juego): suben o bajan aquí, en un solo sitio.
const CATALOGO: Dictionary = {
	"lesma_neutra_salto": {"f": ["lesmas/neutra_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_neutra_caida": {"f": ["lesmas/neutra_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_neutra_carga": {"f": ["lesmas/neutra_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_neutra_golpe": {"f": ["lesmas/neutra_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_fuego_salto": {"f": ["lesmas/fuego_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_fuego_caida": {"f": ["lesmas/fuego_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_fuego_carga": {"f": ["lesmas/fuego_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_fuego_golpe": {"f": ["lesmas/fuego_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_agua_salto": {"f": ["lesmas/agua_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_agua_caida": {"f": ["lesmas/agua_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_agua_carga": {"f": ["lesmas/agua_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_agua_golpe": {"f": ["lesmas/agua_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_tierra_salto": {"f": ["lesmas/tierra_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_tierra_caida": {"f": ["lesmas/tierra_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_tierra_carga": {"f": ["lesmas/tierra_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_tierra_golpe": {"f": ["lesmas/tierra_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_viento_salto": {"f": ["lesmas/viento_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_viento_caida": {"f": ["lesmas/viento_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_viento_carga": {"f": ["lesmas/viento_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_viento_golpe": {"f": ["lesmas/viento_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_hielo_salto": {"f": ["lesmas/hielo_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_hielo_caida": {"f": ["lesmas/hielo_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_hielo_carga": {"f": ["lesmas/hielo_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_hielo_golpe": {"f": ["lesmas/hielo_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_rayo_salto": {"f": ["lesmas/rayo_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_rayo_caida": {"f": ["lesmas/rayo_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_rayo_carga": {"f": ["lesmas/rayo_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_rayo_golpe": {"f": ["lesmas/rayo_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_sonido_salto": {"f": ["lesmas/sonido_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_sonido_caida": {"f": ["lesmas/sonido_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_sonido_carga": {"f": ["lesmas/sonido_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_sonido_golpe": {"f": ["lesmas/sonido_golpe.res"], "db": -6.0, "tono": 0.04},
	"lesma_naturaleza_salto": {"f": ["lesmas/naturaleza_salto.res"], "db": -11.0, "tono": 0.065},
	"lesma_naturaleza_caida": {"f": ["lesmas/naturaleza_caida.res"], "db": -12.0, "tono": 0.07},
	"lesma_naturaleza_carga": {"f": ["lesmas/naturaleza_carga.res"], "db": -10.0, "tono": 0.025},
	"lesma_naturaleza_golpe": {"f": ["lesmas/naturaleza_golpe.res"], "db": -6.0, "tono": 0.04},

	"elemental_presentacion_raices": {"validado": true, "f_lc": ["lc_elemental_presentacion_raices.wav"], "f": ["derrumbe.wav"], "db": 0.0, "tono": 0.0},
	"elemental_presentacion_peso": {"validado": true, "f": ["elemental_presentacion_peso.wav"], "db": 0.0, "tono": 0.0},
	# 1/12: aprobaciones EB; derivados con nivel/tono ya aplicados.
	"elemental_paso": {"validado": true, "f": ["elemental_paso.wav"], "db": 0.0, "tono": 0.0, "unidad": 4.0, "alcance": 16.0},
	"elemental_conjuro": {"validado": true, "f_sn": ["sn_elemental_conjuro.wav"], "f": ["creak.ogg"], "db": 0.0, "tono": 0.0},
	"elemental_enredadera_brote": {"validado": true, "f_lc": ["lc_elemental_enredadera_brote.wav"], "f": ["derrumbe.wav"], "db": 0.0, "tono": 0.0},
	"elemental_enredadera_fin": {"validado": true, "f": ["elemental_enredadera_fin.wav"], "db": 0.0, "tono": 0.0},
	"elemental_crecer": {"validado": true, "f_lc": ["lc_elemental_crecer.wav"], "f": ["creak.ogg"], "db": 0.0, "tono": 0.0},
	"elemental_furia": {"validado": true, "f_sn": ["sn_elemental_furia.wav"], "f": ["derrumbe.wav"], "db": 0.0, "tono": 0.0},
	"elemental_golpe_suelo": {"validado": true, "f_sn": ["sn_impacto_suelo_0.ogg"], "f": ["derrumbe.wav"], "db": -2.0, "tono": 0.0},   # 7/12 (Pablo, láminas de escucha): +4 dB, con los avisos
	"elemental_muere": {"validado": true, "f_sn": ["sn_jefe_rugido_0.ogg"], "f": ["derrumbe.wav"], "db": -6.0, "tono": 0.0, "base": 0.75},
	# 26/11: finales 71–76 aprobados; hielo B. Una vez al terminar la persistencia.
	"fuego_fin": {"validado": true, "f": ["fuego_fin.wav"], "db": -22.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	"agua_fin": {"validado": true, "f": ["agua_fin.wav"], "db": -23.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	"hielo_fin": {"validado": true, "f_sn": ["sn_hielo_fin.wav"], "f": ["hielo_rompe.wav"], "db": -19.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	"rayo_fin": {"validado": true, "f": ["oga_rayo_fin.wav"], "db": -25.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	"viento_fin": {"validado": true, "f": ["viento_fin.wav"], "db": -28.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	"tierra_fin": {"validado": true, "f": ["tierra_fin.wav"], "db": -22.0, "tono": 0.0, "unidad": 2.0, "alcance": 16.0},
	# 27/10: PISADAS GRABADAS (OpenGameArt, CC0, «Different steps on wood, stone, leaves, gravel and mud» de kdd; ver audio/LICENCIAS.md): hojas
	# en la hierba, barro y grava en la tierra, piedra y grava en la roca y madera en los puentes. Pocas tomas por suelo: la variación la pone el
	# tono (±10 %). Volumen bajo a propósito (Pablo: «muy fuerte, un sonido sutil»): se ajusta de oído aquí. Las sintetizadas suaves
	# (paso_suave_*, tools/gen_pasos_suaves.py) siguen en audio/ por si se prefieren.
	"paso_hierba": {"validado": true, "f": ["oga_paso_hojas_0.ogg"], "db": -8.5, "tono": 0.10, "unidad": 3.0, "alcance": 10.0},   # 25/11: variante 1 aprobada
	"paso_tierra": {"validado": true, "f": ["oga_paso_barro_0.ogg"], "db": -8.5, "tono": 0.10, "unidad": 3.0, "alcance": 10.0},   # 25/11: variante 1 aprobada
	"paso_roca": {"validado": true, "f": ["oga_paso_grava_0.ogg"], "db": -8.5, "tono": 0.10, "unidad": 3.0, "alcance": 10.0},   # 25/11: variante 2 aprobada
	# 22/12 (Voz3D): de −16 a −8,5 para que las cuatro pisadas suenen igual que hasta ahora en partida (antes el motor las subía 13 dB).
	# 25/11: variante 2 de madera aprobada.
	"paso_madera": {"validado": true, "f": ["oga_paso_madera_1.ogg"], "db": -8.5, "tono": 0.08,
		"unidad": 3.0, "alcance": 10.0},
	# 10/11: «f_sn» = voces de criatura del lote GDC 2026 de Sonniss (subidas de tono al cocerlas: de orco a goblin). Solo suenan si los archivos están en esta máquina (`Sfx.archivos_de`).
	"goblin_grito": {"validado": true, "f": ["goblin_grito_0.ogg", "goblin_grito_1.ogg", "goblin_grito_2.ogg"], "f_sn": ["sn_goblin_grito_2.ogg"],
		"db": -9.0, "tono": 0.10},   # 25/11: alerta variante 3 aprobada, 3 dB más baja
	# Al morir: los mismos gritos, más graves y más cortos de oído (tono 0,8) para que no se confunda con el aviso.
	"goblin_muere": {"validado": true, "f": ["goblin_grito_0.ogg", "goblin_grito_1.ogg", "goblin_grito_2.ogg"], "f_sn": ["sn_goblin_muere_corto_0.wav", "sn_goblin_muere_corto_1.wav", "sn_goblin_muere_corto_2.wav"],
		"db": -18.0, "tono": 0.05, "base": 0.8},   # 25/11: solo la primera mitad de cada variante, mismo nivel
	# 29/10 (gamefeel lote 4, audio/gen_sfx_sensacion.py): el CUERPO que encaja un hechizo (`Combate3D.snd_golpe`: carne, piedra del gólem, chapoteo del limo) y el limo
	# que revienta. Aquí y no en Sfx porque son del enemigo: con distancia y veda por emisor (tres goblins golpeados a la vez suenan tres veces).
	# 2/11 (tarea R): «f» grabado (Kenney Impact, CC0), «f_sint» lo sintetizado de antes (suena con Sfx.GRABADOS = false).
	"golpe_carne":  {"validado": true, "f": ["kenney_golpe_carne_0.ogg", "kenney_golpe_carne_1.ogg", "kenney_golpe_carne_2.ogg"], "f_sn": ["sn_golpe_carne_0.ogg", "sn_golpe_carne_1.ogg", "sn_golpe_carne_2.ogg", "sn_golpe_carne_3.ogg"], "f_sint": ["golpe_carne_0.wav", "golpe_carne_1.wav"], "db": -5.0, "tono": 0.12},   # 7/12 (Pablo, láminas de escucha): +4 dB, con los avisos
	"golpe_piedra": {"validado": true, "f": ["kenney_golpe_piedra_0.ogg", "kenney_golpe_piedra_1.ogg"], "f_sint": ["golpe_piedra.wav"], "db": -8.0, "tono": 0.08},   # 25/11: variantes 1 y 2 aprobadas para impacto de roca sobre gólem
	# Pasos de los enemigos (tarea R): el gólem pesa (concreto, tono ×0,6, fuerte); el goblin es ligero (hierba y madera, tono ×1,2). Los dispara el propio enemigo al andar (`PasosEnemigo3D`).
	"paso_golem":   {"validado": true, "f": ["kenney_paso_golem_0.ogg"], "db": -4.0, "tono": 0.06, "base": 0.6, "unidad": 4.0, "alcance": 16.0},
	"paso_goblin":  {"validado": true, "f": ["kenney_paso_goblin_0.ogg"], "db": -14.0, "tono": 0.08, "base": 1.2, "unidad": 3.0, "alcance": 11.0},   # 25/11: variante 1 aprobada
	"limo_golpe":   {"validado": true, "f": ["limo_golpe.wav"], "f_sn": ["sn_limo_golpe_0.ogg"], "db": -9.0, "tono": 0.12},
	"limo_muere":   {"validado": true, "f": ["limo_muere.wav"], "f_sn": ["sn_limo_muere_0.ogg"], "db": -7.0, "tono": 0.06},
	# 25/11: variante 3 de maullido aprobada.
	"gato_maullido": {"validado": true, "f": ["oga_gato_maullido_2.ogg"], "f_sint": ["gato_maullido_0.ogg", "gato_maullido_1.ogg"],
		"db": -9.0, "tono": 0.08},
	"conversacion_voz": {"validado": true, "f_sn": ["sn_conversacion_voz_0.ogg"], "f": ["conversacion_voz_0.ogg", "conversacion_voz_1.ogg", "conversacion_voz_2.ogg"],
		"db": -10.5, "tono": 0.06},   # 22/12 (Pablo, lámina de estridentes): frase corta de actriz
	# 13/11 (Pipeline, inventario de SFX): estos cuatro se pedían por `Sfx3D.play` y solo estaban en `Sfx.CATALOGO`, así que NO SONABAN: el mazazo y la muerte del gólem
	# («derrumbe»), el «Piedra» del gólem y la runa del ritual del chamán («escudo_golpe») y el «ding» de la esquiva perfecta («sello_ok»). Mismos archivos y dB que en Sfx.
	"derrumbe":     {"f": ["derrumbe.wav"], "f_sn": ["sn_derrumbe_0.ogg"], "db": -7.0, "tono": 0.10},
	# 7/12 (revisión SFX, G6): mismos archivos que las entradas VALIDADAS de Sfx (antes conservaban el sonido viejo, sin validar, 9 dB más fuerte el escudo).
	"escudo_golpe": {"validado": true, "f": ["escudo_madera_golpe_0.wav", "escudo_madera_golpe_1.wav"], "db": -8.0, "tono": 0.05},
	"sello_ok":     {"validado": true, "f": ["rev_sello_ok.wav"], "db": 0.0, "tono": 0.03},   # S02
	# 13/11: acciones de enemigos que no sonaban. «f» = respaldo sin el lote de Sonniss. «maza_impacto» es el arma del goblin al conectar (`Combate3D._conectar`); los rugidos, el aviso del gólem
	# (`snd_alerta`) y el del Elemental del bosque al ver a la jugadora; «limo_divide», el limo que se parte.
	"maza_impacto": {"validado": true, "f": ["kenney_golpe_carne_0.ogg"], "f_sn": ["sn_maza_impacto_0.ogg"], "db": -6.0, "tono": 0.10},   # 7/12 (Pablo, láminas de escucha): +4 dB, con los avisos
	# 13/11 (elección de Pablo): el loberno ladra al ver a la jugadora y gruñe al morir (antes, voces de goblin); los puños del gólem y del Elemental contra el suelo
	# (cuatro tomas); el arquero tensa el arco antes de soltar.
	"loberno_ladrido": {"validado": true, "f": ["goblin_grito_0.ogg", "goblin_grito_1.ogg", "goblin_grito_2.ogg"], "f_sn": ["sn_loberno_ladrido_2.ogg"], "db": -6.0, "tono": 0.08},
	"loberno_muere":   {"validado": true, "f": ["goblin_grito_0.ogg"], "f_sn": ["sn_loberno_muere_0.ogg"], "db": -5.0, "tono": 0.05},
	"impacto_suelo":   {"f": ["derrumbe.wav"], "f_sn": ["sn_impacto_suelo_0.ogg", "sn_impacto_suelo_1.ogg", "sn_impacto_suelo_2.ogg", "sn_impacto_suelo_3.ogg"], "db": -6.0, "tono": 0.08},
	"arco_carga":      {"f": ["creak.ogg"], "f_sn": ["sn_arco_carga_0.ogg"], "db": -12.0, "tono": 0.08},
	"golem_rugido": {"validado": true, "f": ["derrumbe.wav"], "f_sn": ["sn_golem_rugido_0.ogg"], "db": -8.0, "tono": 0.06, "base": 0.8},
	"jefe_rugido":  {"f": ["derrumbe.wav"], "f_sn": ["sn_jefe_rugido_0.ogg"], "db": -6.0, "tono": 0.04},
	# 7/12 (revisión SFX, G4): el bufido del verraco al ponerse en pose de embestida. PROVISIONAL, sin escuchar: el rugido del gólem más agudo (×1,3).
	"verraco_carga": {"f": ["derrumbe.wav"], "f_sn": ["sn_golem_rugido_0.ogg"], "db": -8.0, "tono": 0.06, "base": 1.3},
	"limo_divide":  {"validado": true, "f": ["limo_golpe.wav"], "f_sn": ["sn_limo_divide_0.ogg"], "db": -9.0, "tono": 0.10},
	# 13/11 (pack de magia de Leonardo Calvo, CC BY 4.0): el chamán suelta la bola de veneno, la bola revienta en el suelo y las raíces del Elemental brotan. Antes no sonaban.
	"veneno_bola":   {"validado": true, "f": ["limo_golpe.wav"], "f_lc": ["lc_veneno_bola_0.ogg"], "db": -9.0, "tono": 0.08},   # 30/11: caso 78, variante 1   # 7/12 (Pablo, láminas de escucha): +4 dB, con los avisos
	"veneno_charco": {"validado": true, "f": ["limo_muere.wav"], "f_lc": ["lc_veneno_bola_1.ogg"], "db": -12.0, "tono": 0.03, "base": 0.85},   # 25/11: caso 21 variante 2 destinada al impacto; 3 dB menos, conserva tono grave
	"raices_brotan": {"validado": true, "f": ["derrumbe.wav"], "f_lc": ["lc_raices_brotan_1.ogg"], "db": -8.0, "tono": 0.06},
	"arco": {"validado": true, "f_lc": ["lc_arco_0.ogg"], "f": ["arco.wav"], "db": -5.6, "tono": 0.08},   # 22/12 (Pablo, lámina de estridentes): madera y aire. El arquero suelta la flecha (y la trampa de flechas)
	# 24/11 (Pablo: «sonido metálico al circular»): la VAGONETA (Vagoneta3D). «junta» = el traqueteo de la rueda al pasar cada junta de raíl (una por casilla);
	# «choque» = el golpe de hierro al chocar rodando; «chirrido» queda solo en curvas. Junta seca propia, choque Kenney (CC0).
	# 25/11: junta seca y corta, sin cola de campana.
	"vagoneta_junta":    {"validado": true, "f": ["vagoneta_junta_0.wav", "vagoneta_junta_1.wav", "vagoneta_junta_2.wav"], "db": -13.0, "tono": 0.06, "unidad": 3.0, "alcance": 14.0},
	"vagoneta_choque":   {"f": ["kenney_vagoneta_choque_0.ogg", "kenney_vagoneta_choque_1.ogg"], "db": -5.0, "tono": 0.06},
	"vagoneta_chirrido": {"validado": true, "f": ["rev_vagoneta_chirrido.wav"], "db": 6.0, "tono": 0.12, "unidad": 3.0, "alcance": 14.0},   # 6/12 revisión SFX R14; db +6: la llamada (Vagoneta3D) resta 6
	# 6/12 (revisión SFX, cinco tandas): sonidos elegidos por Pablo, renderizados por audio/integrar_revision_sfx_2026_12_06.py
	# (nivel dentro del archivo: db 0). sn_rev_* = Sonniss (fuera de git) con respaldo rev_*_respaldo.wav.
	"esquiva_perfecta": {"validado": true, "f": ["lc_rev_esquiva_perfecta.wav"], "db": 6.5, "tono": 0.0},   # 6/12 revisión SFX R02   # 7/12 (Pablo, láminas de escucha): +6.5 dB
	"chaman_barrera": {"validado": true, "f": ["lc_rev_chaman_barrera.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX S06
	"veneno_flecha_sale": {"validado": true, "f_sn": ["sn_rev_veneno_flecha_sale.wav"], "f": ["rev_veneno_flecha_sale_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N11
	"chaman_cura": {"validado": true, "f_sn": ["sn_rev_chaman_cura.wav"], "f": ["rev_chaman_cura_respaldo.wav"], "db": 0.0, "tono": 0.0},   # 6/12 revisión SFX N12; N12 A a −18 dB (el «muuuy suave» de Pablo; nivel por confirmar, MS en Decide Pablo)
}

## Bucles: nombre -> archivo, db, y las distancias (más cerrado que los sonidos sueltos: son muchos a la vez).
const AMBIENTES: Dictionary = {
	# 27/10: fuego y agua GRABADOS (OpenGameArt, CC0: «Fire Crackling» de AntumDeluge y el «flowing water» de «30 CC0 SFX loops» de rubberduck).
	# Los sintetizados de antes (fuego_loop, agua_loop) siguen en audio/.
	"fuego": {"f": "oga_fuego_crepita_loop.wav", "db": -6.0, "unidad": 2.0, "alcance": 13.0, "alto": 0.5},
	"agua": {"f": "agua_flujo_referencia_loop.wav", "db": -10.0, "unidad": 3.0, "alcance": 14.0, "alto": 0.3},   # 29/11: referencia de Pablo enlazada; nivel de fuente equiparado al anterior
	"agua_cae": {"f": "agua_cae_loop.ogg", "db": -18.0, "unidad": 3.0, "alcance": 16.0, "alto": 0.4},   # 15/10 (Pablo): el chorro de la tinaja al caer   # 7/12 (Pablo, láminas de escucha): muy molesto, -12.0 dB
	"murmullo": {"f": "conversacion_murmullo_loop.ogg", "db": -10.0, "unidad": 3.0, "alcance": 12.0, "alto": 1.2},
	# 25/11: arrastre granular de grava/piedra aprobado por Pablo; nivel sutil.
	# 2/11 (tarea R): el ronroneo del gato quieto cerca de la jugadora (OpenGameArt «cat purr meow», CC0).
	"gato_ronroneo": {"f": "oga_gato_ronroneo_loop.wav", "db": -14.0, "unidad": 2.0, "alcance": 8.0, "alto": 0.3},
	"arrastre": {"f": "arrastre_piedra_loop.wav", "db": -23.0, "unidad": 2.0, "alcance": 10.0, "alto": 0.2},
	# 25/11: traqueteo seco de ruedas/ejes con roce continuo, sin silbido tonal.
	# Vagoneta3D le cambia el tono y el volumen con la velocidad.
	"vagoneta_rueda": {"f": "vagoneta_rueda_loop.wav", "db": -9.0, "unidad": 3.0, "alcance": 14.0, "alto": 0.3},
	# 6/12 (revisión SFX): bucles elegidos por Pablo (roca de trampa H04 B, eje del molino H08 A).
	"roca_rueda": {"f": "rev_roca_rueda.wav", "db": 0.0, "unidad": 2.0, "alcance": 10.0, "alto": 0.3},   # 6/12 revisión SFX H04
	"molino_eje": {"f": "sn_rev_molino_eje.wav", "f_respaldo": "rev_molino_eje_respaldo.wav", "db": 0.0, "unidad": 2.0, "alcance": 10.0, "alto": 0.3},   # 6/12 revisión SFX H08
}

## OCLUSIÓN (1/11, tarea O): todo AudioStreamPlayer3D de Sfx3D va al bus «Mundo» (0 dB) si hay línea de vista con el oyente, o al bus «Ocluido»
## (−6 dB y filtro paso bajo) si un sólido del nivel se interpone. Los buses viven en default_bus_layout.tres; si faltan (pruebas sin el layout) se crean.
const BUS_MUNDO: String = "Mundo"
const BUS_OCLUIDO: String = "Ocluido"
static var OCLUSION_ACTIVA: bool = true
static var CORTE_OCLUSION: float = 900.0           ## Hz del filtro paso bajo del bus «Ocluido»
static var T_REEVALUAR_OCLUSION: float = 0.25      ## s entre comprobaciones de un bucle (cambia de bus en caliente, sin cortar)
static var VOLUMEN_BUS_MUNDO: float = 0.0
static var VOLUMEN_BUS_OCLUIDO: float = -6.0
static var ALTO_OIDO: float = 0.6                  ## u sobre el suelo del oyente desde donde sale el rayo

static var _flujos: Dictionary = {}       ## archivo -> AudioStream (solo los que cargaron)
static var _ultima: Dictionary = {}       ## "nombre|emisor" -> ms del último disparo
static var _ultimo_var: Dictionary = {}   ## nombre -> índice del último archivo usado


## El audio, cargado una vez. Null si no está (aún sin importar): no se guarda el fallo para reintentarlo.
static func _flujo(archivo: String) -> AudioStream:
	if _flujos.has(archivo):
		return _flujos[archivo]
	var ruta: String = CARPETA + archivo
	if not ResourceLoader.exists(ruta):
		return null
	var s: AudioStream = load(ruta) as AudioStream
	if s != null:
		_flujos[archivo] = s
	return s


## Un sonido suelto en la posición de `origen`. `db_extra` lo sube o baja para este disparo.
## `tono_mult` (29/10) multiplica el tono (1 = el del catálogo): un golpe a la debilidad suena más grave.
static func play(origen: Node3D, nombre: String, db_extra: float = 0.0, tono_mult: float = 1.0) -> void:
	if origen == null or not is_instance_valid(origen) or not origen.is_inside_tree() or not CATALOGO.has(nombre):
		return
	var cfg: Dictionary = CATALOGO[nombre]
	var ahora: int = Time.get_ticks_msec()
	var clave: String = "%s|%d" % [nombre, origen.get_instance_id()]
	if ahora - int(_ultima.get(clave, -9999)) < VEDA_MS:
		return
	if _ultima.size() > Sfx.PODAR_VEDA_A:          # 7/12 (mezcla A): cada emisor deja su clave; se podan las de hace más de 1 s
		for k in _ultima.keys():
			if ahora - int(_ultima[k]) > 1000:
				_ultima.erase(k)
	_ultima[clave] = ahora
	var lista: Array = Sfx.archivos_de(cfg)
	var i: int = randi() % lista.size()
	if lista.size() > 1 and i == int(_ultimo_var.get(nombre, -1)):
		i = (i + 1 + randi() % (lista.size() - 1)) % lista.size()      # nunca el mismo dos veces seguidas
	_ultimo_var[nombre] = i
	var s: AudioStream = _flujo(String(lista[i]))
	if s == null:
		return
	Sfx._anotar(nombre, float(Sfx.AJUSTES.get(nombre, cfg.get("db", -6.0))) + db_extra, 0.0)      # para las pruebas (solo cuenta con Sfx.REGISTRAR)
	var p: AudioStreamPlayer3D = Sfx.Voz3D.new()
	p.stream = s
	p.volume_db = float(Sfx.AJUSTES.get(nombre, cfg.get("db", -6.0))) + db_extra      # S1: el ajuste en vivo (Sfx.AJUSTES) manda sobre el catálogo
	var t: float = float(cfg.get("tono", 0.0))
	p.pitch_scale = float(cfg.get("base", 1.0)) * (1.0 + randf_range(-t, t)) * tono_mult
	p.unit_size = float(cfg.get("unidad", UNIDAD))
	p.max_distance = float(cfg.get("alcance", ALCANCE))
	# Cuelga de la raíz y no del emisor: el goblin que muere se libera a los 1,4 s y se llevaría el grito con él.
	origen.get_tree().root.add_child(p)
	p.global_position = origen.global_position + Vector3(0.0, 0.6, 0.0)
	p.bus = bus_para(p)
	p.finished.connect(p.queue_free)
	Sfx.tope_voces(nombre, p)
	p.play()


## El audio de un ambiente (clave de AMBIENTES) con el bucle activado, o null si no está. Es una COPIA: el bucle se activa en ella
## sin tocar el recurso importado (que otros usos, p. ej. un `Sfx`, esperan como one-shot).
static func bucle(nombre: String) -> AudioStream:
	if not AMBIENTES.has(nombre):
		return null
	var base: AudioStream = _flujo(String((AMBIENTES[nombre] as Dictionary)["f"]))
	if base == null and (AMBIENTES[nombre] as Dictionary).has("f_respaldo"):
		base = _flujo(String((AMBIENTES[nombre] as Dictionary)["f_respaldo"]))     # 6/12: el sn_* no está en esta máquina (fuera de git)
	if base == null:
		return null
	var s: AudioStream = base.duplicate() as AudioStream
	if s is AudioStreamWAV:
		# 27/10: un .wav no tiene `loop` (eso es del .ogg): se activa el bucle hacia delante sobre todo el audio, como `Sfx.bucle`.
		var w: AudioStreamWAV = s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		# 24/11: el final del bucle, en muestras, sale de la DURACIÓN. Antes salía del tamaño de `data` (bytes / 2 / canales), que solo vale sin comprimir: los .wav
		# se importan en QOA (compress/mode=2) y daba un final mucho más corto; como cada bucle arranca en un punto al azar, si caía después de ese final no
		# sonaba (la rodadura de la vagoneta sonaba unas veces sí y otras no).
		w.loop_end = int(round(w.get_length() * float(w.mix_rate)))
	else:
		s.set("loop", true)
	return s


## Un bucle colgado de `origen` (se libera con él). Devuelve el reproductor para `parar`, o null si el sonido no existe.
## Cada bucle arranca en un punto al azar: si no, ocho braseros encendidos a la vez sonarían en fase y se oirían como uno solo.
static func ambiente(origen: Node3D, nombre: String) -> AudioStreamPlayer3D:
	if origen == null or not is_instance_valid(origen) or not AMBIENTES.has(nombre):
		return null
	var cfg: Dictionary = AMBIENTES[nombre]
	var s: AudioStream = bucle(nombre)
	if s == null:
		return null
	var p: AudioStreamPlayer3D = Sfx.Voz3D.new()
	p.stream = s
	p.volume_db = float(Sfx.AJUSTES.get(nombre, cfg.get("db", -8.0)))
	p.unit_size = float(cfg.get("unidad", UNIDAD))
	p.max_distance = float(cfg.get("alcance", ALCANCE))
	p.position = Vector3(0.0, float(cfg.get("alto", 0.5)), 0.0)
	p.add_to_group("sfx_ambiente")             # 17/12 (plan de capacidades F4): Capacidades3D baja los ambientes en combate
	p.tree_entered.connect(_arrancar.bind(p), CONNECT_ONE_SHOT)
	origen.add_child(p)
	return p


static func _arrancar(p: AudioStreamPlayer3D) -> void:
	if is_instance_valid(p) and p.stream != null:
		p.bus = bus_para(p)
		var t := Timer.new()                       # reevalúa la oclusión mientras dure el bucle (el temporizador muere con él)
		t.wait_time = maxf(T_REEVALUAR_OCLUSION, 0.05)
		t.timeout.connect(_reevaluar.bind(p))
		p.add_child(t)
		t.start()
		p.play.call_deferred(randf() * maxf(p.stream.get_length(), 0.1))


static func _reevaluar(p: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	var b: String = bus_para(p)
	if String(p.bus) != b:
		p.bus = b                                  # cambio en caliente: no reinicia ni corta el bucle
	for h in p.get_children():
		if h is Timer:
			(h as Timer).wait_time = maxf(T_REEVALUAR_OCLUSION, 0.05)


## El bus (nombre) que le toca a un reproductor ya dentro del árbol: «Mundo» con línea de vista, «Ocluido» si un sólido (capa Terreno3D.CAPA_SOLIDO, la de
## la colisión del nivel contra la que choca la jugadora) se interpone entre el oyente y él. Con OCLUSION_ACTIVA = false, siempre «Mundo».
static func bus_para(p: Node3D) -> StringName:
	_asegurar_buses()
	if not OCLUSION_ACTIVA or p == null or not p.is_inside_tree():
		return BUS_MUNDO
	var oyente: Variant = _pos_oyente(p)
	if oyente == null:
		return BUS_MUNDO
	var mundo: World3D = p.get_world_3d()
	if mundo == null:
		return BUS_MUNDO
	var q := PhysicsRayQueryParameters3D.create(oyente as Vector3, p.global_position, Terreno3D.CAPA_SOLIDO)
	q.collide_with_areas = false
	return BUS_OCLUIDO if not mundo.direct_space_state.intersect_ray(q).is_empty() else BUS_MUNDO


## Dónde está el oído (AudioListener3D activo, y si no, la cámara) con un poco de altura sobre los pies; null si no hay ninguno.
static func _pos_oyente(p: Node3D) -> Variant:
	var vp: Viewport = p.get_viewport()
	if vp == null:
		return null
	var o: Node3D = null
	if vp.has_method("get_audio_listener_3d"):
		o = vp.call("get_audio_listener_3d") as Node3D
	if o == null:
		o = vp.get_camera_3d()
	if o == null:
		return null
	return o.global_position + Vector3(0.0, ALTO_OIDO, 0.0)


## Crea «Mundo» y «Ocluido» si el layout no los trae, y deja el corte del filtro de «Ocluido» en CORTE_OCLUSION.
## 7/12 (mezcla A): «Ocluido» va a «Mundo» (no a Master), para que el deslizador «Mundo» del menú baje también lo que suena tras una pared;
## y Master lleva un limitador (LIMITE_MASTER_DB) para que muchos golpes a la vez no saturen.
static func _asegurar_buses() -> void:
	for par in [[BUS_MUNDO, VOLUMEN_BUS_MUNDO], [BUS_OCLUIDO, VOLUMEN_BUS_OCLUIDO]]:
		if AudioServer.get_bus_index(par[0]) >= 0:
			continue
		AudioServer.add_bus()
		var n: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(n, par[0])
		AudioServer.set_bus_send(n, "Master")
		AudioServer.set_bus_volume_db(n, par[1])
		if par[0] == BUS_OCLUIDO:
			var f := AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(n, f)
	var io: int = AudioServer.get_bus_index(BUS_OCLUIDO)
	if io >= 0 and AudioServer.get_bus_index(BUS_MUNDO) >= 0 and AudioServer.get_bus_send(io) != BUS_MUNDO:
		AudioServer.set_bus_send(io, BUS_MUNDO)
	_asegurar_limitador()
	var i: int = AudioServer.get_bus_index(BUS_OCLUIDO)
	if i >= 0 and AudioServer.get_bus_effect_count(i) > 0:
		var ef: AudioEffect = AudioServer.get_bus_effect(i, 0)
		if ef is AudioEffectLowPassFilter and not is_equal_approx((ef as AudioEffectLowPassFilter).cutoff_hz, CORTE_OCLUSION):
			(ef as AudioEffectLowPassFilter).cutoff_hz = CORTE_OCLUSION


static var LIMITE_MASTER_DB: float = -0.5   ## 7/12 (mezcla A): techo del limitador de Master (dBFS); nada pasa de aquí aunque suenen muchos golpes a la vez

## 7/12 (mezcla A): pone un AudioEffectHardLimiter en Master si no lo hay (el layout ya lo trae; esto cubre un layout viejo).
static func _asegurar_limitador() -> void:
	var m: int = AudioServer.get_bus_index("Master")
	if m < 0:
		return
	for k in range(AudioServer.get_bus_effect_count(m)):
		var ef: AudioEffect = AudioServer.get_bus_effect(m, k)
		if ef is AudioEffectHardLimiter:
			(ef as AudioEffectHardLimiter).ceiling_db = LIMITE_MASTER_DB
			return
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = LIMITE_MASTER_DB
	AudioServer.add_bus_effect(m, lim)


## Apaga un bucle con un fundido de medio segundo y lo libera. Acepta null o un reproductor ya liberado.
static func parar(p: AudioStreamPlayer3D) -> void:
	if p == null or not is_instance_valid(p):
		return
	if not p.is_inside_tree():
		p.queue_free()
		return
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, 0.5)
	tw.tween_callback(p.queue_free)
