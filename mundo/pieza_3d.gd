@tool
class_name Pieza3D
extends Node3D

## UNA PIEZA DE DECORADO DEL NIVEL (6.10, camino A). Es lo que contiene un nivel horneado (`poc_25d/niveles/<nivel>.tscn`).
##
## En el EDITOR de Godot dibuja el modelo de la pieza (el mismo que usa la maqueta: árbol, roca, puesto, cartel…), así que se
## puede coger con los gizmos, moverla, girarla, escalarla, duplicarla (Ctrl+D) o borrarla. Para añadir una nueva: Añadir nodo →
## Pieza3D, y elegir el `id` de la lista del inspector.
##
## En el JUEGO no dibuja nada por sí misma: `PruebaTest2` lee todas las Pieza3D del nivel y las mete en sus lotes (MultiMesh)
## como siempre, y marca como bloqueadas las casillas de las que tengan `bloquea`. El origen del nodo es el centro de la base
## de la pieza (a ras de suelo, ver ALTO en prueba_test2.gd): la casilla que ocupa sale de su posición.

## Qué pieza es. Es el id que se pide en el mapa (p. ej. "arbol_redondo"); las sustituciones de modelo se aplican solas.
@export var id: String = "":
	set(v):
		id = v
		if is_inside_tree() and Engine.is_editor_hint():
			_reconstruir()
## ¿Impide el paso en la casilla donde está? (árboles, rocas, puestos, carteles: sí; hierba, setas, baldosas: no.)
@export var bloquea: bool = false

## 4/11 (diario 353): true = las pociones del juego (`pocion`, `pocion_grande`) se dibujan con los modelos de la alquimia de Meshy (entradas "pocion" y "pocion_grande" de SUSTITUTAS);
## false = como antes (`pocion` de magia.glb y `pocion_grande` sin modelo, que el botín sustituye por una esfera). Después hay que regenerar arte/piezas (generar_piezas_cli.gd).
const POCIONES_ALQUIMIA: bool = true

static var _bibliotecas: Array = []

var _visual: Node3D = null


## --- Tablas de piezas (una sola copia: las usa la maqueta, que las alias en prueba_test2.gd, y el editor) ---
const S: float = 2.3                       ## lado de una casilla (el de PruebaTest2.S)
const CARPETA_PIEZAS: String = "res://arte/meshy/piezas/"
## Lote 3 aprobado: originales conservados y respaldo automático si falta el pack.
## Las piezas de Cosmos siguen dentro de arte/lostcave (fuera de git).
const VISUALES_APROBADOS: Dictionary = {
	"setas_amarillas": "res://arte/meshy/revisados/setas_amarillas.glb",
	"caja": "res://arte/lostcave/visuales_aprobados/caja.glb",
	"caja_pequena": "res://arte/lostcave/visuales_aprobados/caja.glb",
	"barril": "res://arte/lostcave/visuales_aprobados/barril.glb"
}
## 13/12 (Pablo, revisión de reactivos: «la caja está girada»): el GLB aprobado de la caja viene TORCIDO 20° respecto de los ejes (medido con
## herramientas/medir_giro_modelos.gd: giro_y = 20,0, fiabilidad alta) y `visual_aprobado` no lo enderezaba (GIRO_MODELO solo vale para los de Meshy).
## Grados en Y que se le aplican a cada visual aprobado antes de medirlo, para que quede alineado con las casillas.
const GIRO_APROBADO: Dictionary = {"caja": 20.0, "caja_pequena": 20.0}

const BIBLIOTECAS: Array = ["res://arte/meshy/arboles_2.glb", "res://arte/meshy/mercado.glb",
	"res://arte/meshy/bosque.glb", "res://arte/meshy/objetos.glb", "res://arte/meshy/magia.glb",
	# 8/11 (Pantano): lo monta `arte/meshy/montar_pack_bioma.py pantano` con las piezas de `arte/meshy/entrada/` (un nodo por pieza, con el id por nombre). Sin el archivo no pasa nada.
	"res://arte/meshy/packs/pack_pantano.glb", "res://arte/meshy/packs/pack_ruinas.glb"]

const SUSTITUTAS: Dictionary = {
	"arbol_redondo": "arbol_redondo_2", "pino": "pino_2", "seto_seco": "arbusto_otono",
	"puesto": "puesto_mercado", "arco_puerta": "arco_ruina",
	"pocion": "pocion_alq_0" if POCIONES_ALQUIMIA else "", "pocion_grande": "pocion_alq_3" if POCIONES_ALQUIMIA else "",   # 4/11 (diario 353)
}

const MEDIDA: Dictionary = {
	"arbol_redondo": 4.2, "pino": 4.6, "arbusto": 1.0, "arbusto_flores": 1.0, "matas": 0.45,
	"arbol_redondo_2": 4.2, "pino_2": 4.6, "arbusto_otono": 1.3, "puesto_mercado": 1.9, "arco_ruina": 3.4,
	"roca_cristal": 1.4, "roca_grande": 1.4, "piedras": 0.35, "tocon": 0.6, "tronco": 0.7, "setas": 0.35, "valla": 0.8, "cartel": 0.95,
	"arco_puerta": 3.4, "totem_runico": 1.8, "brasero": 1.4, "fogata": 0.6, "puesto": 1.9, "caja_pequena": 0.6,
	"placa_peso": 0.15, "juncos": 0.8, "barril": 0.8, "cofre": 0.6, "caja": 0.8,
	"baldosa_guardado": 0.12, "seto_seco": 1.3, "dummy": 1.4, "seta_reactiva": 0.8, "flor_reactiva": 0.9,
	"raiz_reactiva": 0.9, "portal_salida": 3.0, "pocion": 0.45, "pilar": 1.8,
	# 4/11 (diario 353): las pociones de la hoja de Meshy «Arcane Alchemy Treasure» (arte/meshy/piezas/pocion_alq_N.glb: 0 roja, 1 verde, 2 azul, 3 naranja).
	# `pocion` usa la 0 y `pocion_grande` la 3 (ver SUSTITUTAS); la 3 sale más grande a propósito. Los modelos miden ~0,265 y son casi tan anchos como altos.
	"pocion_alq_0": 0.45, "pocion_alq_1": 0.45, "pocion_alq_2": 0.45, "pocion_alq_3": 0.6, "pocion_grande": 0.6,
	"cristal_sanctuario": 1.4,   # 12/10: la fuente eléctrica (cristal azul de Meshy, pintado amarillo por objetos_3d.gd); su alto
	"tinaja_ruina": 1.5,      # ruinas_agua.glb (Meshy «Mossbound Relics»): la tinaja que vierte el agua
	# campamento_goblin.glb (Meshy «Tusks of the Red Fang»). Alturas en unidades; la puerta y la empalizada van por ancho (abajo).
	"tienda_goblin": 2.0, "torre_goblin": 3.2, "estandarte_goblin": 2.2,
	# 15/10: campamento.glb (campamento del guardabosques, 4 piezas). Mismo factor de escala para las cuatro (x4 sobre el GLB: la tienda, la mayor,
	# queda en 1,7 de alto y 2,65 de ancho) para que mantengan sus proporciones. Cada una lleva debajo su trozo plano de suelo del Meshy.
	"campamento_tienda": 1.7, "campamento_cazo": 1.35, "campamento_rocas": 0.8, "campamento_cofre": 0.57,
	# 15/10: praderas.glb (Meshy «Mossy Meadow Elements», una sola malla que separé en 4 nodos sin suelo). Mismo factor (×1,6 sobre el GLB).
	"rocas_pequenas": 0.33, "roca_musgosa": 0.5, "hierba_alta": 0.53, "hojas_caidas": 0.23,
	# 4/11: rocas estilizadas (pack LeLu, `arte/meshy/aprobacion3d/rocas_estilizadas/`): roca = lado mayor >= 1,1 m del pack, piedra = el resto. Alto en u (jugadora ~1).
	"roca_est_0": 1.4, "roca_est_1": 1.3, "roca_est_2": 1.3, "roca_est_3": 0.9, "roca_est_4": 1.5,
	"piedra_est_0": 0.5, "piedra_est_1": 0.4, "piedra_est_2": 0.32, "piedra_est_3": 0.28, "piedra_est_4": 0.26,
	# 3 variantes (musgo = bosque, neutra = los ids de arriba = cueva, magma = lava): ver `RocasEstilizadas`. Mismas alturas.
	"roca_est_musgo_0": 1.4, "roca_est_musgo_1": 1.3, "roca_est_musgo_2": 1.3, "roca_est_musgo_3": 0.9, "roca_est_musgo_4": 1.5, "piedra_est_musgo_0": 0.5, "piedra_est_musgo_1": 0.4, "piedra_est_musgo_2": 0.32, "piedra_est_musgo_3": 0.28, "piedra_est_musgo_4": 0.26,
	"roca_est_magma_0": 1.4, "roca_est_magma_1": 1.3, "roca_est_magma_2": 1.3, "roca_est_magma_3": 0.9, "roca_est_magma_4": 1.5, "piedra_est_magma_0": 0.5, "piedra_est_magma_1": 0.4, "piedra_est_magma_2": 0.32, "piedra_est_magma_3": 0.28, "piedra_est_magma_4": 0.26,
	# 15/10: bosque_flora.glb (Meshy «Woodland Flora Collection», una malla separada en 5 nodos sin suelo). Mismo factor ×1,6 (los troncos apilados ×1,9).
	"helecho": 0.5, "tronco_musgoso": 0.38, "canas": 0.54, "flores_blancas": 0.34, "troncos_apilados": 0.45,
	# 15/10: bosque_crafting.glb y bosque_tile.glb (Meshy «Enchanted Crafting» / «Enchanted Forest Tile»; cada hoja era una sola malla).
	# Las parejas que se cambian una por otra en el juego (seta azul ↔ quemada, tronco con ↔ sin resina) miden parecido para que el cambio no «salte»
	# (la seta azul es `seta_reactiva`, arriba: 0,8).
	# 20/10: las 43 piezas nuevas de aprobacion3d/ (Pipeline, diario 213). Los glb miden 0,03–0,57 en sus unidades: sin esta entrada saldrían a 1,0 de alto.
	# VALORES DE PARTIDA a ojo desde las proporciones medidas (los de ancho, en MEDIDA_ANCHO): se afinan viéndolas en el nivel. `arbusto_flores` ya estaba (1,0).
	"abedul_amarillo": 4.0, "arbol_viejo": 4.4, "sauce": 3.8, "arbusto_bayas": 0.9,
	"tocon_alto": 1.1, "tocon_hueco": 0.8, "tocon_seco": 0.5, "tronco_enredadera": 1.8, "valla_lianas": 0.9, "roca_hueca": 0.7,
	"hierba_espesa": 0.55, "helecho_ancho": 0.5, "flores_amarillas": 0.45, "flores_colores": 0.5, "planta_violeta": 0.55, "planta_agua": 0.5, "planta_hojas": 0.6,
	"setas_amarillas": 0.35, "bloque_hierba": 0.5, "cubo_hielo": 0.5,
	"bloque_runa_roja": 0.8, "bloque_runa_naranja": 0.8, "bloque_runa_verde": 0.8, "bloque_runa_azul": 0.8, "bloque_runa_amarilla": 0.8, "bloque_runa_cian": 0.8,
	"cartel_runa_roja": 1.2, "cartel_runa_naranja": 1.2, "cartel_runa_verde": 1.2, "cartel_runa_azul": 1.2, "cartel_runa_amarilla": 1.2, "cartel_runa_cian": 1.2,
	"seta_quemada": 0.57, "tronco_resina": 0.8, "tronco_sin_resina": 0.8, "raiz_mundo": 0.7, "cristal_elemental": 0.6, "paja": 0.45,
	# 23/10 · la Cueva (lo que se mide por alto; las paredes y la boca van por ancho, en MEDIDA_ANCHO). La jugadora mide ~1.
	"jarron": 0.6, "jarron_alto": 0.95, "setas_rojas": 0.7, "setas_azules": 0.7, "setas_marrones": 0.65,
	"estalagmitas_a": 1.5, "estalagmitas_b": 1.8, "puerta_llave_marco": 2.4, "puerta_llave_hoja": 2.1,
	# 23/10 · hoja «pulso» (docs/PLAN_PULSO_RESONANTE.md §4; PROMPTS_CUEVA D1). Altura del prompt, salvo el cristal (1,6 → 1,5) y la estatua (1,8 → 1,7):
	# el modelo sale más ancho que lo pedido (peana de rocas) y a la altura del prompt ocuparían 1,3 de planta. El bloque de enlace va por ancho (MEDIDA_ANCHO).
	"cristal_resonante": 1.5, "prisma_orientable": 1.2, "receptor_runico": 1.1, "estatua_piedra": 1.7, "columna_agrietada": 2.5,
	# 24/10 · tercera tanda (arte/meshy/PROMPTS_TERCERA_TANDA.md, hoja «ruinas_piedra»): alto del prompt. El labio de la cascada va por ancho.
	"pilar_cascada": 3.1, "pilar_cascada_ancho": 3.1, "rocas_salpicadura": 0.6, "musgo_colgante": 0.9, "helechos_cueva": 0.6,
	"geoda_resonante": 1.0, "estalagmita_resonante": 1.8, "estalagmita_rota": 0.7, "brasero_cueva": 0.9,
	"alga_cueva": 0.5, "basalto_suelto": 0.35, "esquirla_cristal": 0.3, "jarron_roto": 0.35,     # el alga salió de pie (se pidió tumbada): 0,5 de alto
	# 5/11 · «Hive and Nest» de Meshy (arte/meshy/piezas/colmena.glb y nido.glb, partidos con recibir_assets.py). La colmena trae su rama y cuatro abejas:
	# 0,85 de alto en total (la colmena sola queda en ~0,73 y 0,6 de ancho); se cuelga de la copa de un árbol poniéndola en el nivel con y > 0.
	# El nido (ramitas, tres huevos azules y una pluma) va en el suelo: 0,4 de alto, ~0,5 de ancho; ninguno bloquea (no están en ColisionPieza.MODO).
	"colmena": 0.85, "nido": 0.4,
	# 8/11 · el PANTANO (arte/meshy/PROMPTS_PANTANO.md; columna `medida` de assets_biomas.tsv = ALTO en u). Aún sin modelo: las entradas esperan a `pack_pantano.glb` (BIBLIOTECAS).
	# Las piezas que se miden por planta (pasarelas, muelle, barca, charca, isla, puente de cuerda) van en MEDIDA_ANCHO.
	"arbol_manglar": 3.5, "cipres_calvo": 4.2, "arbol_muerto": 3.0, "raices_arco": 2.0, "juncos_altos": 1.4, "flor_carnivora": 1.0,
	"seta_luminosa": 0.5, "setas_pantano": 0.5, "farolillo_pantano": 1.6, "pilote": 1.2, "lirio_pantano": 0.6, "hongo_estante": 0.6, "caldero_bruja": 1.0, "totem_pantano": 2.0,
	"jaula_colgante": 1.2, "lianas_colgantes": 2.4,
	# 8/11 · lamina Ancient Artifact Collection (pack_ruinas): anforas 0,9 u de alto (jarron_alto mide 0,95), idolos 0,8; la pila va por ancho.
	"anfora_asas_a": 0.9, "anfora_asas_b": 0.9, "idolo_a": 0.8, "idolo_b": 0.8,
	# 31/12 · hoja de Meshy «mecanismos_bosque» (doce piezas; las que van por planta, en MEDIDA_ANCHO). Valores de partida, sin ver en un nivel.
	"vasija_piedra_pico": 0.9, "anfora_pico": 0.9, "brasero_pared": 1.2, "pedestal_cuernos": 1.4,
	# 31/12 · hoja de Meshy «terrafina_casas»: por alto, a la escala de Terra Fina (maqueta / 2,2). Las anchas, en MEDIDA_ANCHO.
	"puerta_arco_ventanuco": 1.15, "puerta_arco_verde": 1.15, "porton_doble_trisquel": 1.65, "ventana_contras_verdes": 0.6,
	"barandilla_balaustres": 0.55, "mensula_voluta": 0.45, "estandarte_trisquel": 1.2,
	# 31/12 · hoja cueva_piezas: muros y atrezo de la Cueva de Terra Fina, por alto (la jugadora mide ~0,95; la casilla, 2,3).
	"cv_pared_recta": 3.0, "cv_pared_remate": 1.6, "cv_pilar_roca": 3.3, "cv_rincon": 3.0, "cv_talud": 1.1, "cv_repisa_musgo": 1.7,
	"cv_techo_estalactitas": 2.2, "cv_colada": 3.2, "cv_portico_mina": 3.4, "cv_pilar_trisquel": 2.2, "cv_vagoneta": 1.15, "cv_roca_zarpazo": 2.4,
	# 31/12 · hoja materiales_botin: botín suelto, por alto, para cuando se ponga de adorno (en el suelo, `BotinObjeto3D` lo reduce a 0,4 de lado mayor).
	"colmillo_goblin": 0.35, "pelaje_loberno": 0.4, "bejin": 0.4, "jiron_escudo": 0.5, "garra_canouro": 0.4, "baya_suelta": 0.3,
	"baba_limo": 0.35, "resina": 0.35, "corteza": 0.4, "carbon": 0.35, "zanahoria": 0.4,
}

const MEDIDA_ANCHO: Dictionary = {"fogata": S * 0.6, "puente": S * 1.05, "puente_runico": S * 1.3,      # 11/10: el puente de piedra rúnica: casilla de agua + un poco de cada orilla
	 "pasadero": S * 0.8, "placa_peso": S * 0.8,
	# 15/10: las tres losas de runas (se pisan; la runa va encima por código: RunaLosa3D). Mismo ancho que la baldosa de guardado.
	"losa_runas_llana": S * 0.85, "losa_runas_remaches": S * 0.85, "losa_runas_ovalo": S * 0.85,
	"cofre": 0.65,   # 15/10: cofre_anim.glb mide 0,79 de ancho; a 0,65 queda de alto ~0,8 (como barril y caja)
	# 23/10 · la Cueva (docs/PLAN_BOSQUE_EOW.md §6): el kit de paredes ocupa UNA casilla exacta de planta para que encaje en la rejilla;
	# el muro agrietado un poco menos (deja ver la junta con la pared); la boca de la cueva, dos casillas.
	# Algo más que una casilla (× 1,12): el modelo encaja por su lado MAYOR, así que el otro queda corto y entre dos paredes se abría un hueco.
	"cueva_pared": S * 1.12, "cueva_esquina_ext": S * 1.12, "cueva_esquina_int": S * 1.12, "cueva_pared_baja": S * 1.12, "muro_ruina": S,
	"muro_agrietado": S * 0.96, "boca_cueva": S * 2.0, "llave_pequena": 0.35,
	"labio_cascada": S,      # 24/10: el borde de la cornisa de la cascada, una casilla de largo
		# 23/10 · hoja «recompensas» (PROMPTS_CUEVA D2): por ancho del prompt (el alto sale de la proporción del modelo: 1,28 y 0,8). La placa, 1,8 × 1,8.
		"cofre_legendario": 1.6, "cofre_epico": 1.1, "cofre_raro": 0.95, "placa_presion_cueva": 1.8,
		"bloque_enlace": 1.0,    # 23/10: pulso. El prompt pedía un cubo de 1,0; el modelo es una losa (1,0 × 0,7 × 1,0), así que se mide por ancho
	"baldosa_guardado": S * 0.85,
	# Canales de ruinas (enderezados en el GLB). Mismo factor de escala los dos (el codo mide 0,439 de ancho frente a 0,493 del recto).
	# `canal_recto`: corre a lo largo de X, abierto por -X y +X (giro 90 = a lo largo de Z). `canal_codo`: abierto por -X y +Z,
	# cerrado por +X y -Z (giro 180 = abierto por +X y -Z; 90 = +Z y +X; 270 = -Z y -X).
	"canal_recto": S, "canal_codo": S * 0.89,
	# Campamento goblin: la puerta mide 1,6 casillas de ancho (cabe en una y se apoya en las empalizadas de los lados, ~1,8 de alto);
	# la empalizada, 1 casilla (~1,0 de alto). La tienda es más ancha que una casilla (~3 de ancho con 2,0 de alto).
	"puerta_goblin": S * 1.6, "empalizada_goblin": S,
	# 20/10: piezas nuevas anchas o planas (diario 213): se miden por ancho para conservar la proporción real. Valores de partida.
	"nenufar": 1.0, "nenufar_flor": 0.5, "laja_piedra": 1.4, "cuenco_piedra": 0.8, "hojas_monton": 0.9, "raices_musgo": 1.4, "raices_secas": 1.6,
	"ramas_suelo": 1.2, "tocon_roca": 1.6, "tronco_seco": 1.8,
	# 8/11 · LAMINA «Rustic Marshland» (Meshy): pasarela_recta, muro_curvo_piedra, muelle y cabana_palafito comparten UNA escala (x5,16: la recta mide 2,3 u); la cabana se subio de 2,1 a 2,6 de ancho.
	# 8/11 · el PANTANO, piezas por planta (lado mayor, columna `medida` de assets_biomas.tsv): tramos de pasarela y muelle = 1 casilla; barca 2,0; charca 1,6; isla 2,0; puente de cuerda 2 casillas (4,6).
	"pasarela_recta": 2.3, "muro_curvo_piedra": 1.76, "pasarela_codo": S, "pasarela_rota": S, "muelle": 2.14, "cabana_palafito": 2.6, "barca_rota": 2.0, "charca_burbujas": 1.6, "isla_hierba": 2.0, "puente_cuerda": S * 2.0, "pila_ofrenda": 1.2,
	# 31/12 · hoja «mecanismos_bosque»: la zarza, el tronco y los dos zarcillos (tumbados, largo en X) ocupan una casilla de ancho; los postes, los 1,8 de PROMPTS_PUENTE_ZARCILLOS.
	"zarza_barrera": S, "tronco_trenzado": S, "zarcillos_tejido": S, "zarcillos_extremo": S, "postes_zarcillo": 1.8,
	"jardinera_brote": 1.7, "tocon_raices": 1.9, "fuente_concha": 1.5,
	# 31/12 · hoja «terrafina_casas» (la jugadora mide 0,95).
	"balcon_aspas": 2.0, "jardinera_ventana": 0.75, "toldo_rayas_verde": 1.65, "toldo_rayas_rojo": 1.65, "tejadillo_teja": 1.5}

## Giro (grados, sobre Y) que se le da al modelo suelto para que mire como espera el juego (+Z local = hacia donde apunta el marcador).
## 11/10 puse 180 al cristal de la fuente eléctrica creyendo que su canal azul salía por -Z: era al revés (visto desde arriba, el canal
## de venas sale por +Z, que es hacia donde el juego electrifica el agua: `_celda_frente_fuente`). Con 180 las venas se alejaban del canal.
## Se deja a 0 (sin giro); la entrada sigue aquí por si otro modelo suelto necesita girarse.
## 4/11 (Pipeline, diario 356): ahora vale para TODAS las piezas (sueltas y de biblioteca, en `crear_visual` y en `PruebaTest2._pieza`). Medido con
## `herramientas/medir_giro_modelos.gd` (tabla en docs/GIRO_MODELOS_2026-11-04.tsv): muchos modelos de Meshy salen torcidos en Y (la caja del Bosque 02,
## ~-20°) y, con las piezas ya a 0/90/180/270, se veían en diagonal. El valor es el giro en Y que alinea su contorno con los ejes (el del rectángulo
## de área mínima de su casco XZ); se aplica al modelo ANTES de medir su caja (`_normalizar`), así que el centro y el tamaño salen del modelo ya recto.
## Solo van las piezas de contorno claro (cajas, losas, carteles, troncos, puertas…); lo redondo (rocas, arbustos, árboles) no tiene giro que corregir.
## Las piezas de la Cueva (cueva_pared, esquinas) quedan fuera: se orientan con GIRO_CUEVA. `valla` (-7°) queda fuera a propósito: enderezada, prueba_colisiones_proporcion
## la da por «falta» (su contorno de colisión sale 0,11 u más estrecho que el modelo; el margen es 0,10). Si un modelo nuevo sale torcido, se mide y se añade aquí.
const GIRO_MODELO: Dictionary = {
	"cristal_sanctuario": 0.0,
	"caja": -20.0, "caja_cristal": 17.0, "caja_pequena": 12.0, "cofre_epico": 12.0, "cofre_epico_tapa": 12.0,
	"bloque_enlace": 44.0, "cubo_hielo": -44.0, "bloque_hierba": -20.0, "losa_runas_llana": -23.0, "placa_presion_cueva": -13.0,
	"labio_cascada": 43.0, "musgo_colgante": 36.0, "puerta_llave_marco": -37.0, "puerta_llave_hoja": -37.0,
	"troncos_apilados": 32.0, "tronco_seco": -15.0, "tronco": -15.0, "tronco_musgoso": -16.0,
	"puesto": -12.0, "valla_lianas": -12.0, "valla": -7.0, "muro_ruina": 9.0, "totem_runico": -7.0,
	"dummy": -38.0,
	# Carteles (poste + tablón en T): el rectángulo mínimo del casco entero sale ambiguo (±20°); aquí va el ángulo del TABLÓN, medido por PCA de los vértices altos.
	"cartel": -6.0, "cartel_runa_naranja": -11.0, "cartel_runa_cian": -11.0, "cartel_runa_roja": -11.0, "cartel_runa_amarilla": -11.0,
	"cartel_runa_verde": -11.0, "cartel_runa_azul": -11.0}

const PLANAS: Dictionary = {"placa_peso": 0.05, "baldosa_guardado": 0.04, "pasadero": 0.10,
	"losa_runas_llana": 0.08, "losa_runas_remaches": 0.08, "losa_runas_ovalo": 0.08,
	"nenufar": 0.05, "nenufar_flor": 0.12, "laja_piedra": 0.10,
	"placa_presion_cueva": 0.2}       # 23/10: PROMPTS_CUEVA D2 (0,2 de alto; el modelo sale a 0,28 y se hunde el resto)       # 20/10: grosor de las piezas nuevas planas (diario 213; partida)


func _ready() -> void:
	if Engine.is_editor_hint():
		_reconstruir()


func _reconstruir() -> void:
	if _visual != null and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	if id == "":
		return
	_visual = crear_visual(id)
	if _visual == null:
		# Sin modelo (id desconocido o falta la biblioteca): una caja magenta con el id, para que la pieza se vea y se pueda coger.
		_visual = Node3D.new()
		var caja := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.8, 0.8, 0.8)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.1, 0.8, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.material = m
		caja.mesh = bm
		caja.position.y = 0.4
		_visual.add_child(caja)
		var rotulo := Label3D.new()
		rotulo.text = id
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.pixel_size = 0.006
		rotulo.position.y = 1.1
		_visual.add_child(rotulo)
		push_warning("Pieza3D: no hay modelo para '%s' (¿id mal escrito o falta la biblioteca .glb?)" % id)
	_visual.name = "visual"
	add_child(_visual)      # sin owner: no se guarda en el .tscn, se vuelve a crear al abrirlo


## La lista de ids del inspector: todas las piezas con medida conocida.
func _validate_property(propiedad: Dictionary) -> void:
	if propiedad.name == "id":
		propiedad.hint = PROPERTY_HINT_ENUM_SUGGESTION
		var ids: Array = (_constantes().get("MEDIDA", {}) as Dictionary).keys()
		ids.sort()
		propiedad.hint_string = ",".join(PackedStringArray(ids))


## --- Modelo de la pieza (mismo recorrido que prueba_test2.gd: _pieza / _normalizar) ---

## Las tablas de arriba, en un diccionario (el editor no depende de prueba_test2.gd: si ese script no compila, las piezas se ven igual).
static func _constantes() -> Dictionary:
	return {"CARPETA_PIEZAS": CARPETA_PIEZAS, "BIBLIOTECAS": BIBLIOTECAS, "SUSTITUTAS": SUSTITUTAS, "MEDIDA": MEDIDA,
		"MEDIDA_ANCHO": MEDIDA_ANCHO, "PLANAS": PLANAS}


## Abre TODAS las bibliotecas y las deja en `_bibliotecas` (para las herramientas que las recorren enteras). El juego ya no lo usa: ver `preparar_indice`.
static func _cargar_bibliotecas() -> void:
	if not _bibliotecas.is_empty():
		return
	for r in rutas_bibliotecas():
		var b: Node3D = biblioteca(String(r))
		if b != null:
			_bibliotecas.append(b)


## 29/11: BIBLIOTECAS BAJO DEMANDA. Antes, la primera pieza que se pedía (y cada montaje de la maqueta) leía e instanciaba los 217 GLB sueltos (250 MB) y las 7 bibliotecas
## grandes, los usara el nivel o no (2,5-3 s en frío). Ahora un ÍNDICE «id de pieza → primer archivo que la trae» (en el orden de búsqueda de siempre: sueltas por nombre y
## luego `BIBLIOTECAS`) dice qué archivo abrir, y `nodo_de` abre solo ese. El índice se guarda en `RUTA_INDICE` con una FIRMA (archivos, fechas y tamaños): si cambia un GLB
## se rehace solo, leyéndolo todo una vez como antes. Hay GLB sueltos con varias piezas dentro (bosque_flora, praderas, lamina_1…): no vale fiarse del nombre del archivo.
## Lo abierto se queda abierto hasta cerrar el juego (igual que `_bibliotecas` antes) y lo comparten el editor, las piezas de puzle y la maqueta.
const RUTA_INDICE: String = "user://indice_piezas.json"
static var _indice: Dictionary = {}              ## id -> ruta de la primera biblioteca en la que `find_child(id)` da un Node3D
static var _indice_firma: String = ""            ## la firma con la que se hizo `_indice` ("" = sin índice todavía)
static var _abiertas: Dictionary = {}            ## ruta -> Node3D instanciado (null si no carga)


## Las bibliotecas que existen, en orden de búsqueda.
static func rutas_bibliotecas() -> Array:
	var rutas: Array = []
	if DirAccess.dir_exists_absolute(CARPETA_PIEZAS):
		var sueltas: Array = []
		for f in DirAccess.get_files_at(CARPETA_PIEZAS):
			var nombre: String = String(f).trim_suffix(".import").trim_suffix(".remap")
			if nombre.get_extension().to_lower() == "glb" and not sueltas.has(CARPETA_PIEZAS + nombre):
				sueltas.append(CARPETA_PIEZAS + nombre)
		sueltas.sort()
		rutas.append_array(sueltas)
	for r in BIBLIOTECAS:
		if ResourceLoader.exists(String(r)):
			rutas.append(String(r))
	return rutas


## Deja el índice listo: el de memoria si la firma no ha cambiado, el guardado si vale o, si no, uno nuevo (abre todas las bibliotecas una vez).
## `revisar` vuelve a mirar los archivos aunque ya haya índice (la maqueta lo pide una vez por montaje; mirar las 224 fechas cuesta unos 30 ms, demasiado para cada pieza).
static func preparar_indice(revisar: bool = false) -> void:
	if _indice_firma != "" and not revisar:
		return
	var rutas: Array = rutas_bibliotecas()
	var firma: String = _firma(rutas)
	if _indice_firma == firma:
		return
	var guardado: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_INDICE)) if FileAccess.file_exists(RUTA_INDICE) else null
	if guardado is Dictionary and String((guardado as Dictionary).get("firma", "")) == firma and (guardado as Dictionary).get("piezas") is Dictionary:
		_indice = (guardado as Dictionary)["piezas"]
		_indice_firma = firma
		return
	_indexar(rutas, firma)


## Lo que identifica al conjunto de bibliotecas: cada archivo con la fecha y el tamaño de su GLB, y el ejecutable (en un juego exportado los GLB van en el paquete y no tienen fecha).
static func _firma(rutas: Array) -> String:
	var partes: PackedStringArray = PackedStringArray()
	partes.append("v1|%d" % FileAccess.get_modified_time(OS.get_executable_path()))
	for r in rutas:
		var f: FileAccess = FileAccess.open(String(r), FileAccess.READ) if FileAccess.file_exists(String(r)) else null
		partes.append("%s|%d|%d" % [String(r), FileAccess.get_modified_time(String(r)), f.get_length() if f != null else 0])
	return "\n".join(partes).md5_text()


static func _indexar(rutas: Array, firma: String) -> void:
	var indice: Dictionary = {}
	for r in rutas:
		var ya_abierta: bool = _abiertas.has(String(r))
		var b: Node3D = biblioteca(String(r))
		if b != null:
			_apuntar(b, String(r), indice, {})
		# 22/12: las que solo se abren para mirarlas se cierran. La primera partida en cada equipo se quedaba con las 224 en memoria (unos 450 MB) hasta cerrar el juego.
		if not ya_abierta:
			_abiertas.erase(String(r))
			if b != null:
				b.free()
	_indice = indice
	_indice_firma = firma
	var f: FileAccess = FileAccess.open(RUTA_INDICE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"firma": firma, "piezas": indice}))
	print("Índice de piezas rehecho: ", indice.size(), " piezas en ", rutas.size(), " bibliotecas")


## Lo que encontraría `find_child` en esta biblioteca: por cada nombre, el PRIMER nodo que lo lleva (en su mismo orden de recorrido), y solo si es un Node3D.
## `vistos` son los nombres ya mirados en esta biblioteca; en `indice` gana la primera biblioteca que llega con cada nombre.
static func _apuntar(n: Node, ruta: String, indice: Dictionary, vistos: Dictionary) -> void:
	for h in n.get_children():
		var nombre: String = String(h.name)
		if not vistos.has(nombre):
			vistos[nombre] = true
			if h is Node3D and not indice.has(nombre):
				indice[nombre] = ruta
		_apuntar(h, ruta, indice, vistos)


static func _cerrar_bibliotecas() -> void:
	_bibliotecas.clear()
	for plantilla in _abiertas.values():
		if is_instance_valid(plantilla) and plantilla.get_parent() == null:
			plantilla.free()
	_abiertas.clear()


## La biblioteca de `ruta`, instanciada (se abre la primera vez que se pide y se queda abierta). null si no carga.
static func biblioteca(ruta: String) -> Node3D:
	if _abiertas.has(ruta):
		return _abiertas[ruta]
	var escena: PackedScene = load(ruta) as PackedScene if ResourceLoader.exists(ruta) else null
	var b: Node3D = escena.instantiate() as Node3D if escena != null else null
	# Las plantillas se instancian sin padre. La raíz se cierra una sola
	# vez, después de las escenas que comparten estas bibliotecas.
	if _abiertas.is_empty():
		var arbol := Engine.get_main_loop() as SceneTree
		if arbol != null and arbol.root != null and not arbol.root.tree_exiting.is_connected(_cerrar_bibliotecas):
			arbol.root.tree_exiting.connect(_cerrar_bibliotecas, CONNECT_ONE_SHOT)
	_abiertas[ruta] = b
	return b


## 29/11: la escena de un modelo de pieza (GLB suelto, variante del pack, visual aprobado), que se queda en memoria hasta cerrar el juego. Sin esto, al cambiar de nivel nadie
## la sujetaba: Godot la soltaba con el nivel viejo y el nuevo volvía a leerla del disco y a subirla a la gráfica (unos 30 ms por árbol del pack). `RETENER_ESCENAS = false` = como antes.
const RETENER_ESCENAS: bool = true
static var _escenas: Dictionary = {}             ## ruta -> PackedScene

static func escena(ruta: String) -> PackedScene:
	if _escenas.has(ruta):
		return _escenas[ruta]
	var ps: PackedScene = load(ruta) as PackedScene
	if RETENER_ESCENAS and ps != null:
		_escenas[ruta] = ps
	return ps


## La biblioteca que trae la pieza `id` ("" si ninguna).
static func ruta_de_pieza(id: String) -> String:
	preparar_indice()
	return String(_indice.get(id, ""))


## El nodo de la pieza `id` dentro de su biblioteca (para duplicarlo; no se toca), o null si ninguna la trae.
static func nodo_de(id: String) -> Node3D:
	var n: Node3D = _nodo_del_indice(id)
	if n == null and _indice.has(id):
		# El índice dice que está y el archivo no la trae: no vale (no debería pasar: la firma mira fecha y tamaño). Se rehace y se mira otra vez.
		_indexar(rutas_bibliotecas(), _indice_firma)
		n = _nodo_del_indice(id)
	return n


static func _nodo_del_indice(id: String) -> Node3D:
	var ruta: String = ruta_de_pieza(id)
	if ruta == "":
		return null
	var b: Node3D = biblioteca(ruta)
	return b.find_child(id, true, false) as Node3D if b != null else null


static func _hay(id: String) -> bool:
	return nodo_de(id) != null


## El id que se usa de verdad (la sustituta si existe en alguna biblioteca), igual que `_id_real` de la maqueta.
static func id_real(id: String) -> String:
	var nuevo: String = String(SUSTITUTAS.get(id, ""))
	if nuevo != "" and _hay(nuevo):
		# Una regenerada suelta con el id viejo gana a la sustituta (las sueltas van primero en el índice: si alguna la trae, es la que sale).
		if _hay(id) and ruta_de_pieza(id).begins_with(CARPETA_PIEZAS):
			return id
		return nuevo
	return id


## Grados de giro en Y que se le dan al modelo `id` para enderezarlo (GIRO_MODELO); 0 si no esta en la tabla.
static func giro_de(id: String) -> float:
	return float(GIRO_MODELO.get(id, 0.0)) if giro_activo else 0.0


## Solo para herramientas (hoja_giro_modelos.gd, medir_giro_modelos.gd): false = ver los modelos tal como vienen de Meshy, sin enderezar.
static var giro_activo: bool = true


## Copia del modelo de la pieza, a su medida y con la base en y = 0 centrada. null si ninguna biblioteca la tiene.
static func visual_aprobado(id: String) -> Node3D:
	var ruta: String = String(VISUALES_APROBADOS.get(id,""))
	if ruta == "" or not ResourceLoader.exists(ruta): return null
	var ps: PackedScene = escena(ruta)
	if ps == null: return null
	var aprobado_n: Node3D = ps.instantiate() as Node3D
	if giro_activo and GIRO_APROBADO.has(id):
		aprobado_n.rotation.y = deg_to_rad(float(GIRO_APROBADO[id]))
	return _normalizar(aprobado_n,id)


static func crear_visual(id_pedido: String, usar_aprobados: bool = true) -> Node3D:
	if TablaDecorado.es_externa(id_pedido):
		return visual_decorado(id_pedido)      # 26/11: pieza de la tabla de decorado por bioma (pack Pure Nature o Lost Cave)
	if usar_aprobados:
		# 26/11: vegetación que Pablo eligió sustituir por la del pack Pure Nature (TablaVariantes; docs/fab_ue/candidatos_vegetacion.json).
		# Se normaliza con el MEDIDA de la pieza que sustituye: sale a su mismo tamaño. "" = la original (o el pack no está en esta máquina).
		var variante: Node3D = null if _sin_variantes else visual_variante(id_pedido, TablaVariantes.elegir(id_pedido))
		if variante != null:
			return variante
		var aprobado: Node3D = visual_aprobado(id_pedido)
		if aprobado != null: return aprobado
	var id: String = id_real(id_pedido)
	# 12/10: un modelo suelto con el mismo nombre que el id (`meshy/piezas/<id>.glb`) se usa directamente, sin depender del nombre
	# del nodo raíz que deje el importador.
	var suelto: String = CARPETA_PIEZAS + id + ".glb"
	if ResourceLoader.exists(suelto):
		var escena_suelta: PackedScene = escena(suelto)
		if escena_suelta != null:
			var suelto_n: Node3D = escena_suelta.instantiate() as Node3D
			suelto_n.rotation.y = deg_to_rad(giro_de(id))
			return _normalizar(suelto_n, id)
	var n: Node3D = nodo_de(id)
	if n != null:
		var copia: Node3D = n.duplicate() as Node3D
		copia.transform = Transform3D.IDENTITY
		copia.rotation.y = deg_to_rad(giro_de(id))       # 4/11: enderezar el modelo (GIRO_MODELO), antes de medirlo en _normalizar
		return _normalizar(copia, id)
	return null


## 15/10: cambia el aspecto de una pieza YA colocada por el de otra (seta azul → quemada, tronco con resina → sin resina) sin tocar su
## colocación ni su colisión. `pieza` es la raíz de la pieza (la escena de `arte/piezas/` o el nodo que devuelve la maqueta): se sustituye su
## hijo `modelo` (o, si no lo tiene, la propia pieza se queda y se le añade). Devuelve false si no existe el modelo nuevo.
## Guarda el id en el metadato `id_visual` para saber qué aspecto lleva. El tamaño del nuevo sale de su propio MEDIDA.
static func cambiar_visual(pieza: Node3D, id_nuevo: String) -> bool:
	if pieza == null:
		return false
	var nuevo: Node3D = crear_visual(id_nuevo)
	if nuevo == null:
		return false
	var viejo: Node = pieza.get_node_or_null("modelo")
	var tf: Transform3D = Transform3D.IDENTITY
	if viejo is Node3D:
		tf = (viejo as Node3D).transform
		pieza.remove_child(viejo)
		viejo.queue_free()
	nuevo.name = "modelo"
	nuevo.transform = tf * nuevo.transform
	pieza.add_child(nuevo)
	pieza.set_meta("id_visual", id_nuevo)
	return true


## --- Colisión de la pieza (6.10, para la fuente de solidez por nodos del Lanzador) ---

## Colisión de la pieza: MEDIDA SOBRE EL MODELO (20/10). Antes: un cilindro fijo de 0,38 para los árboles y una caja del 80 % del
## AABB para el resto; la caja rellenaba el hueco de los arcos y las puertas (muros invisibles) y el cilindro no seguía el tronco.
## Ahora los cascos salen de `ColisionPieza` (franja de paso del personaje, un casco por cada trozo que de verdad esté ahí).
static var _formas: Dictionary = {}
static var _cascos: Dictionary = {}


## Cascos convexos medidos de la pieza `id_pedido` (nubes de puntos en su espacio local, base en y = 0, sin escala).
## Modo según `ColisionPieza.MODO`; una pieza que no está en la tabla se mide como «contorno» (alguien la ha pedido sólida
## en un nivel). Vacía si no hay modelo o es más baja que `ColisionPieza.ALTO_MIN_SOLIDO` (se pisa).
static func cascos_colision(id_pedido: String) -> Array:
	var id: String = id_real(id_pedido)
	if _cascos.has(id):
		return _cascos[id]
	var lista: Array = []
	var vis: Node3D = crear_visual(id)
	if vis != null:
		var modo: String = ColisionPieza.modo(id)
		lista = ColisionPieza.cascos(vis, "contorno" if modo == "ninguna" else modo, ColisionPieza.banda_min(id))
		vis.free()
	_cascos[id] = lista
	return lista


## Los cuerpos de colisión de la pieza, listos para colgar de un StaticBody3D: un CollisionShape3D por casco, con la
## escala `k` ya aplicada a los puntos (un StaticBody con escala no uniforme deforma la colisión).
static func formas_colision(id_pedido: String, k: float = 1.0) -> Array:
	var res: Array = []
	for nube in cascos_colision(id_pedido):
		var pts := PackedVector3Array()
		for p in (nube as PackedVector3Array):
			pts.append(p * k)
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = sh
		res.append(cs)
	return res


## Resumen en caja/cilindro de esos cascos, para quien solo sabe de cajas (la maqueta hasta que use `formas_colision`), en su
## espacio local (base en y = 0, sin escala): {"cilindro": bool, "radio", "tam" (caja), "alto", "centro", "cascos": n}.
## OJO: una caja que envuelve dos pilares sigue tapando el paso entre ellos; para arcos y puertas hay que usar `formas_colision`.
static func forma_colision(id_pedido: String) -> Dictionary:
	var id: String = id_real(id_pedido)
	if _formas.has(id):
		return _formas[id]
	var lista: Array = cascos_colision(id)
	var f: Dictionary = {}
	if lista.is_empty():
		# sin cuerpo medido (pieza baja que se pisa o sin modelo): un metro cúbico, como cuando no hay modelo
		f = {"cilindro": false, "tam": Vector3(1.0, 1.0, 1.0), "alto": 1.0, "centro": Vector3(0.0, 0.5, 0.0), "cascos": 0}
	else:
		f = ColisionPieza.caja_de(lista)
		if ColisionPieza.modo(id) == "tronco" or ColisionPieza.modo(id) == "tronco_bajo":
			var r: float = maxf((f["tam"] as Vector3).x, (f["tam"] as Vector3).z) * 0.5
			f["cilindro"] = true
			f["radio"] = r
	_formas[id] = f
	return f


## 26/11: el visual de una pieza de la TABLA DE DECORADO POR BIOMA (`presentacion/tabla_decorado_bioma.gd`) que viene de un pack:
##   · `pn_…` (Pure Nature): su versión del juego (arte/pure_nature/juego/, material del juego: arde, se moja, se hiela) escalada a la medida de su
##     fila de la tabla ({"alto": u} o {"planta": u}), centrada en planta y con la base en y = 0. Los árboles y arbustos entierran lo de debajo de su origen.
##   · `lost_…` (Lost Cave): su escena, que ya viene a su medida.
## null si la escena no está en esta máquina (pack sin generar).
const TablaDecorado = preload("res://presentacion/tabla_decorado_bioma.gd")


static func visual_decorado(id: String) -> Node3D:
	var ruta: String = TablaDecorado.ruta_de(id)
	if ruta == "" or not ResourceLoader.exists(ruta):
		return null
	var ps: PackedScene = escena(ruta)
	if ps == null:
		return null
	var v: Node3D = ps.instantiate() as Node3D
	if id.begins_with("lost_"):
		return v
	var medida: Dictionary = TablaDecorado.medida_de(id)
	if medida.is_empty():
		medida = {"alto": 1.0}
	var caja: AABB = TablaVariantes.caja_visible("arbol", v) if TablaDecorado.entierra(id) else TablaVariantes.caja(v)
	return _normalizar_a(v, caja, medida)


## 26/11: el visual de la variante `ruta` (TablaVariantes: vegetación del pack Pure Nature) para la pieza `id`, normalizado como la pieza
## que sustituye (su MEDIDA: sale a su mismo tamaño). null si `ruta` es "" o no existe (entonces se usa la original).
static func visual_variante(id: String, ruta: String) -> Node3D:
	if ruta == "":
		return null
	var ps: PackedScene = escena(ruta)
	if ps == null:
		return null
	var v: Node3D = ps.instantiate() as Node3D
	var cv: AABB = _caja(v, Transform3D.IDENTITY)
	# árboles y arbustos del pack: lo de debajo de su origen (raíces, base del tronco) va enterrado, como en Unreal
	if TablaVariantes.entierra(id):
		return _normalizar(v, id, TablaVariantes.caja_visible(id, v))
	# pieza NUEVA (no existía en el juego): su tamaño viene de TablaVariantes.MEDIDAS (el de la pieza que se dio como referencia)
	if TablaVariantes.MEDIDAS.has(id):
		return _normalizar_a(v, cv, TablaVariantes.MEDIDAS[id])
	# una variante PLANA (el musgo de agua) no se puede igualar por la altura: se iguala a lo que ocupa en planta el original
	if cv.size.y < maxf(cv.size.x, cv.size.z) * 0.15:
		return _normalizar_planta(v, id, cv)
	return _normalizar(v, id)


## 26/11: escala `modelo` (caja `caja`) a una medida {"alto": u} o {"planta": u}, centrado en planta y con la base en y = 0.
static func _normalizar_a(modelo: Node3D, caja: AABB, medida: Dictionary) -> Node3D:
	var f: float = 1.0
	if medida.has("alto"):
		f = float(medida["alto"]) / maxf(caja.size.y, 0.0001)
	else:
		f = float(medida.get("planta", 1.0)) / maxf(maxf(caja.size.x, caja.size.z), 0.0001)
	var raiz := Node3D.new()
	raiz.add_child(modelo)
	modelo.scale *= f
	modelo.position = -Vector3(caja.position.x + caja.size.x * 0.5, caja.position.y, caja.position.z + caja.size.z * 0.5) * f
	# una pieza casi sin grosor (el musgo de agua) se levanta un poco: la maqueta entierra los adornos HUNDIR (0,03) y quedaba bajo el suelo
	if caja.size.y * f < ALZAR_PLANA:
		modelo.position.y += ALZAR_PLANA
	return raiz


## 26/11: lo que se levanta una pieza nueva casi plana para no quedar enterrada ni pelearse con el suelo.
const ALZAR_PLANA: float = 0.05


## 26/11: el visual de `id` SIN las variantes del pack (la pieza original). Para medirla y para las pruebas.
static var _sin_variantes: bool = false


static func crear_visual_original(id: String) -> Node3D:
	_sin_variantes = true
	var v: Node3D = crear_visual(id)
	_sin_variantes = false
	return v


## 26/11: lo que ocupa en planta (ancho mayor) el visual ORIGINAL de `id`, medido una vez. Para las variantes planas de TablaVariantes.
static var _planta_original: Dictionary = {}


static func _normalizar_planta(modelo: Node3D, id: String, caja: AABB) -> Node3D:
	if not _planta_original.has(id):
		var orig: Node3D = crear_visual_original(id)
		var co: AABB = _caja(orig, Transform3D.IDENTITY) if orig != null else AABB()
		_planta_original[id] = maxf(co.size.x, co.size.z) if orig != null else 1.0
		if orig != null:
			orig.free()
	var f: float = float(_planta_original[id]) / maxf(maxf(caja.size.x, caja.size.z), 0.0001)
	var raiz := Node3D.new()
	raiz.add_child(modelo)
	modelo.scale *= f
	modelo.position = -Vector3(caja.position.x + caja.size.x * 0.5, caja.position.y, caja.position.z + caja.size.z * 0.5) * f
	return raiz


## `caja_fija` (26/11): la caja que se iguala, si no es la de todas las mallas (las variantes del pack con raíces bajo su origen).
static func _normalizar(modelo: Node3D, id: String, caja_fija: AABB = AABB()) -> Node3D:
	var t: Dictionary = _constantes()
	# 15/10: un modelo animado (el cofre) llega en la pose de reposo del GLB, que no es la del clip «cerrado» (la tapa asoma por detrás).
	# Se mide con «cerrado» aplicado: así el tamaño y el centro salen de la pieza tal como se ve en el nivel, no de la tapa suelta.
	var anim: Node = modelo.find_child("AnimationPlayer", true, false)
	if anim is AnimationPlayer and (anim as AnimationPlayer).has_animation("cerrado"):
		(anim as AnimationPlayer).play("cerrado")
		(anim as AnimationPlayer).advance(0.0)
	var caja: AABB = caja_fija if caja_fija.size.y > 0.0 else _caja(modelo, Transform3D.IDENTITY)
	var raiz := Node3D.new()
	raiz.add_child(modelo)
	if caja.size.y <= 0.0001:
		return raiz
	var f: float = 1.0
	var ancho: Dictionary = t.get("MEDIDA_ANCHO", {})
	if ancho.has(id):
		f = float(ancho[id]) / maxf(caja.size.x, caja.size.z)
	else:
		f = float((t.get("MEDIDA", {}) as Dictionary).get(id, 1.0)) / caja.size.y
	modelo.scale *= f
	var cx: float = caja.position.x + caja.size.x * 0.5
	var cz: float = caja.position.z + caja.size.z * 0.5
	modelo.position = -Vector3(cx, caja.position.y, cz) * f
	var planas: Dictionary = t.get("PLANAS", {})
	if planas.has(id):
		var grosor: float = float(planas[id])
		var alto_final: float = caja.size.y * f
		if alto_final > grosor:
			modelo.position.y -= alto_final - grosor
	return raiz


static func _caja(n: Node, acum: Transform3D) -> AABB:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	var res := AABB()
	var vacia: bool = true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		res = t * (n as MeshInstance3D).mesh.get_aabb()
		vacia = false
	for h in n.get_children():
		var sub: AABB = _caja(h, t)
		if sub.size != Vector3.ZERO:
			res = sub if vacia else res.merge(sub)
			vacia = false
	return res


## --- 13/10: visuales compartidos por el juego y la vista previa del editor (para que se vean IGUAL en los dos) ---

## Tinte amarillo del cristal (fuente eléctrica `e`): material propio por malla, con un brillo suave. Lo aplican el
## Reactivo3D del juego (objetos_3d.gd) y el marcador `e` en el editor. Antes solo el juego: en el editor salía azul.
## 10/10: ya no pinta la malla entera de amarillo plano (tapaba el musgo y la piedra del modelo): conserva la textura
## original y solo pasa a amarillo los píxeles de tono azul/cian; el resto del albedo queda como venía.
const CODIGO_TINTE_AMARILLO: String = """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tono_desde = 0.45;     // el azul del cristal cae en 0.50-0.60 (cian a azul); el musgo (0.15-0.25) y la piedra no
uniform float tono_hasta = 0.72;
uniform float tono_destino = 0.125;  // amarillo cálido
uniform float emision = 0.55;
vec3 a_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 a_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	vec3 hsv = a_hsv(pow(t, vec3(1.0 / 2.2)));          // el tono se mide en sRGB, como se ve
	float k = smoothstep(tono_desde - 0.04, tono_desde, hsv.x) * (1.0 - smoothstep(tono_hasta, tono_hasta + 0.04, hsv.x));
	k *= smoothstep(0.05, 0.16, hsv.y);                 // solo los grises casi sin color (piedra clara, reflejos blancos) no cambian
	vec3 amarillo = pow(a_rgb(vec3(tono_destino, clamp(hsv.y * 1.8, 0.0, 0.85), hsv.z)), vec3(2.2));
	ALBEDO = mix(t, amarillo, k);
	EMISSION = amarillo * k * emision;
	ROUGHNESS = 0.6;
}
"""
static var _sombreador_amarillo: Shader = null


static func tinte_amarillo(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		var mi := nodo as MeshInstance3D
		var tex: Texture2D = null
		var activo: Material = mi.get_active_material(0)
		if activo is BaseMaterial3D:
			tex = (activo as BaseMaterial3D).albedo_texture
		elif activo is ShaderMaterial:
			# En el juego el Reactivo3D ya cambió el material por el de Ocluso3D (círculo de transparencia): ahí la
			# textura va en el parámetro `tex_albedo`. Sin esto, el juego caía al tinte plano y salía todo amarillo.
			tex = (activo as ShaderMaterial).get_shader_parameter("tex_albedo") as Texture2D
		if tex != null:
			if _sombreador_amarillo == null:
				_sombreador_amarillo = Shader.new()
				_sombreador_amarillo.code = CODIGO_TINTE_AMARILLO
			var sm := ShaderMaterial.new()
			sm.shader = _sombreador_amarillo
			sm.set_shader_parameter("albedo_tex", tex)
			mi.material_override = sm
		else:
			# sin textura que conservar: el tinte plano de antes
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.86, 0.3)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.88, 0.35)
			m.emission_energy_multiplier = 0.45
			mi.material_override = m
	for h in nodo.get_children():
		tinte_amarillo(h)


## Telaraña (Pablo, 7/10, Tripo). Cada GLB trae DOS piezas lado a lado, que se separan por el signo de x:
##   telarana_red.glb:  x < 0 la red sana (blanca) · x > 0 la red ardiendo (brasas naranjas).
##   telarana_base.glb: x < 0 el tronco seco sobre la roca con musgo · x > 0 un tronco fino suelto.
## Antes vivía solo en prueba_test2.gd y el marcador `r` del editor era una caja.
const TELARANA_RED: String = "res://arte/meshy/telarana/telarana_red.glb"
const TELARANA_BASE: String = "res://arte/meshy/telarana/telarana_base.glb"
const TELARANA_ESCALA_RED: float = 3.9       ## la red sana mide 0,5 → 1,95 u: cubre la casilla entre los dos troncos
const TELARANA_ESCALA_BASE: float = 2.1      ## el tronco grande mide 1,0 → 2,1 u
const TELARANA_ALTO_RED: float = 1.15        ## la red sube 1,15 sobre el suelo
static var _tel_mallas: Dictionary = {}      ## "sana" | "ardiendo" | "tronco" | "palo" -> [Mesh, AABB de la parte]
static var _tel_probado: bool = false


static func telarana_cargar() -> bool:
	if _tel_probado:
		return not _tel_mallas.is_empty()
	_tel_probado = true
	var partes: Dictionary = {}
	for par in [[TELARANA_RED, "sana", "ardiendo"], [TELARANA_BASE, "tronco", "palo"]]:
		var malla: Mesh = _malla_de_glb(String(par[0]))
		if malla == null:
			return false
		partes[par[1]] = _mitad_malla(malla, true)
		partes[par[2]] = _mitad_malla(malla, false)
	_tel_mallas = partes
	return true


## Una parte de la telaraña centrada en x/z, apoyada en y = 0 (si `al_suelo`) y escalada.
static func telarana_parte(clave: String, escala_parte: float, al_suelo: bool) -> MeshInstance3D:
	var d: Array = _tel_mallas[clave]
	var m := MeshInstance3D.new()
	m.name = clave
	m.mesh = d[0] as Mesh
	var caja: AABB = d[1]
	var cen: Vector3 = caja.get_center()
	var y0: float = caja.position.y if al_suelo else 0.0
	m.scale = Vector3.ONE * escala_parte
	m.position = Vector3(-cen.x, -y0 if al_suelo else -cen.y, -cen.z) * escala_parte
	return m


## Los dos troncos de la telaraña, a los lados de la red, en coordenadas de la casilla (los usa el juego y el editor).
static func telarana_troncos() -> Array:
	var tronco: MeshInstance3D = telarana_parte("tronco", TELARANA_ESCALA_BASE, true)
	tronco.position += Vector3(-S * 0.42, 0.0, -0.15)
	var palo: MeshInstance3D = telarana_parte("palo", TELARANA_ESCALA_BASE * 1.25, true)
	palo.position += Vector3(S * 0.43, 0.0, -0.1)
	return [tronco, palo]


## La telaraña entera (red sana + troncos) tal como la pone el juego: para la vista previa del marcador `r`.
static func visual_telarana() -> Node3D:
	if not telarana_cargar():
		return null
	var raiz := Node3D.new()
	var sana: MeshInstance3D = telarana_parte("sana", TELARANA_ESCALA_RED, false)
	sana.position.y += TELARANA_ALTO_RED
	raiz.add_child(sana)
	for t in telarana_troncos():
		raiz.add_child(t as Node3D)
	return raiz


static func _malla_de_glb(ruta: String) -> Mesh:
	if not ResourceLoader.exists(ruta):
		return null
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null:
		return null
	var raiz: Node = ps.instantiate()
	var mi: MeshInstance3D = raiz as MeshInstance3D
	if mi == null:
		var l: Array = raiz.find_children("*", "MeshInstance3D", true, false)
		mi = l[0] as MeshInstance3D if not l.is_empty() else null
	var m: Mesh = mi.mesh if mi != null else null
	raiz.free()
	return m


## [Mesh, AABB de la parte]: los triángulos de `malla` cuyo centro tiene x < 0 (`izquierda`) o x >= 0. Conserva UV y material.
static func _mitad_malla(malla: Mesh, izquierda: bool) -> Array:
	var res := ArrayMesh.new()
	var caja := AABB()
	var hay: bool = false
	for si in range(malla.get_surface_count()):
		var arr: Array = malla.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var nuevo := PackedInt32Array()
		var t: int = 0
		while t + 2 < idx.size():
			var mx: float = (v[idx[t]].x + v[idx[t + 1]].x + v[idx[t + 2]].x) / 3.0
			if (mx < 0.0) == izquierda:
				for k in range(3):
					nuevo.append(idx[t + k])
					caja = AABB(v[idx[t + k]], Vector3.ZERO) if not hay else caja.expand(v[idx[t + k]])
					hay = true
			t += 3
		arr[Mesh.ARRAY_INDEX] = nuevo
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		res.surface_set_material(res.get_surface_count() - 1, malla.surface_get_material(si))
	# 11/10: la malla conserva TODOS los vértices (solo cambian los índices), así que su AABB salía con las dos mitades juntas (el
	# doble de ancho y descentrado). Con el de la parte, lo que se mide sobre ella (cuerpo de colisión) es lo que se ve.
	res.custom_aabb = caja
	res.set_meta("aabb_parte", caja)       # get_aabb() devuelve el de todos los vértices; quien mida la parte lee esto
	return [res, caja]


## Modelo de un personaje (goblin, elemental, NPC, jugador) para la vista previa de su marcador: el mismo GLB y el mismo alto
## que le da el juego (PruebaTest2._personaje: PJ_* y ALTO_PJ; Pj3D.MODELO_DE), con los pies en y = 0. Sin animar.
static func visual_personaje(opciones: Array, altos: Dictionary, modelos: Dictionary) -> Node3D:
	for o in opciones:
		var id: String = String(o)
		var ruta: String = "res://arte/modelos/%s.glb" % String(modelos.get(id, id))
		if not ResourceLoader.exists(ruta):
			continue
		var ps: PackedScene = load(ruta) as PackedScene
		if ps == null:
			continue
		var m: Node3D = ps.instantiate() as Node3D
		var caja: AABB = _caja(m, Transform3D.IDENTITY)
		var raiz := Node3D.new()
		raiz.add_child(m)
		if caja.size.y > 0.0001:
			var f: float = float(altos.get(id, 1.0)) / caja.size.y
			m.scale *= f
			m.position.y = -caja.position.y * f
		return raiz
	return null
