# Puzle3D, capa 1 de 6 (la más baja): datos. Señal, tablas (SENALES, CONDICIONES, ACCIONES, CLAVES…), constantes, estado de la instancia y las clases simples (Pieza, BlancoBancal, BocaSurco).
extends Node

signal aviso_nuevo(texto: String)

const SENAL_DEFECTO: Dictionary = {
	"baba": "seca", "condensador": "lleno", "liquidos": "separado",
	"pulsador": "pulsado", "lengua": "suelta", "compuerta": "abierta", "nivel": "alcanzado", "molino": "girando", "nexo": "conduce", "barril": "explota",
	"logica": "activado",      # 16/12: pieza de lógica (objetos/logica_3d.gd)
	"puerta": "abierta", "totem": "activado", "tinaja": "agua_llega", "emisor": "descarga",
	"brasero": "encendido", "contador": "todos", "cuerda": "rota", "seto": "consumido",
	"vigia": "todos_derrotados", "cerrojo": "cerrado", "cofre": "abierto", "muro": "roto", "lava": "apagada", "seta": "recogida",
	"alga": "recogida", "basalto": "recogida",
	"cristal": "late", "receptor": "activado", "prisma": "gira", "pared_hueca": "abierta",
	"jarron": "roto", "caja": "roto", "salida": "usada",
	"columna": "cae", "estatuas": "completa", "estalagmita": "cae", "geoda": "explota", "bloque": "movido", "roca_empujable": "movido", "vagoneta": "movido", "aguja": "cambia",
	"guardian": "levanta", "puente": "tendido", "trampa_dragon": "escupe", "trampa_flechas": "dispara",
	"colmena": "cae_panal", "nube_veneno": "disipada", "respiradero": "exhala", "balsa": "atraca", "secuencia": "completa", "mural": "limpio", "nido": "suelta", "pnj": "leida", "nota": "leida", "musgo": "recogida", "helecho_cueva": "recogida", "seta_palida": "recogida",
	"flor": "recogida", "raiz": "recogida", "lavanda": "recogida", "bayas": "recogida", "helecho": "recogida", "flor_silvestre": "recogida",
	"tronco_resina": "recogida", "ramas": "recogida", "bejin": "recogida", "brote_chispa": "recogida", "cristal_escarcha": "recogida",      # 7/12: cinco recogibles con E
	"rebusca": "recogida",      # 10/12: el montón de rebusca (objetos del suelo sin planta propia; ver Recolectable3D)
	"nenufar": "recogida", "espadana": "recogida",      # 3/12: plantas del pantano (modelos del pack Stylescape HD)
	"bancal": "germino", "mamoa": "tapada", "dragon_jefe": "derrotado", "verraco": "derrotado", "coca": "calmada",
	"mecanismo": "golpea",
	"colgante": "tira",
	"torno": "arriba",      # 16/12: torno de dos marchas (TornoMarchas3D)
	"ascensor": "arriba",      # 20/12: ascensor de contrapeso (PlataformaContrapeso3D)
	"vena": "llena", "tintero": "escrito",      # 10/12: la sala de la vena recta
}

## Señal de usuario → [señal de Godot, cuántos argumentos trae, filtro]: un filtro `true`/`false` deja pasar solo ese valor del primer argumento.
const SENALES: Dictionary = {
	"baba": {"seca":["secada",0,null],"rota":["rota",0,null],"cambio":["cambio",0,null]},
	"condensador": {"lleno":["llenado",0,null],"cambio":["cambio",0,null]},
	"liquidos": {"separado":["separado",0,null],"cambio":["cambio",0,null]},
	"logica": {"activado": ["cambio", 1, true], "desactivado": ["cambio", 1, false], "fallo": ["fallo", 0, null], "avance": ["avance", 1, null]},      # 16/12
	"pulsador": {"pulsado": ["pulsado", 1, null], "soltado": ["soltado", 0, null]},
	"compuerta": {"abierta": ["cambio", 1, true], "cerrada": ["cambio", 1, false]},
	"lengua": {"suelta": ["cambio", 1, true], "echada": ["cambio", 1, false]},      # 25/12: objetos/lengua_cerrojo_3d.gd
	"nivel": {"alcanzado": ["nivel_alcanzado", 1, true], "perdido": ["nivel_alcanzado", 1, false]},
	"molino": {"girando": ["girando", 1, true], "parado": ["girando", 1, false]},
	"nexo": {"conduce": ["cambio", 1, true], "corta": ["cambio", 1, false]},
	"cable": {"conduce": ["cambio", 1, true], "corta": ["cambio", 1, false], "pulso": ["pulso", 0, null]},
	"brote": {"regado": ["regado", 0, null], "maduro": ["maduro", 0, null], "cosechado": ["cosechado", 1, null]},
	"barril": {"explota": ["explota", 2, null]},
	"puente_tablas": {"a_ras": ["cambia", 1, true], "cae": ["cambia", 1, false]},        # 15/12: puente de tablas que el agua levanta
	"mazo_colgado": {"golpea": ["golpea", 1, null], "caido": ["caido_ahora", 0, null]},        # 15/12: mazo colgado (tanda fisica_totk)
	"torno": {"arriba": ["arriba", 0, null], "abajo": ["abajo", 0, null], "lenta": ["marcha", 1, true], "rapida": ["marcha", 1, false], "cuna": ["cuna", 1, true]},        # 16/12: torno de dos marchas
	"ascensor": {"arriba": ["arriba", 0, null], "abajo": ["abajo", 0, null]},        # 20/12: ascensor de contrapeso
	"tinaja_fragil": {"derramada": ["derramada", 0, null]},
	"barril_almacen": {"abierto": ["apertura_cambiada", 1, true], "cerrado": ["apertura_cambiada", 1, false]},
	"caldera": {"abollada": ["danada", 0, null]},
	"puerta": {"abierta": ["cambio", 1, true], "cerrada": ["cambio", 1, false], "atascada": ["atasco", 1, true], "desatascada": ["atasco", 1, false]},      # 8/12: señales del atasco
	"totem": {"activado": ["activado", 2, null],
		# R2 (6/11): la naturaleza enreda el tótem y el hielo lo congela (señales de Reactivo3D); un puzle puede esperar a que lo liberen o descongelen.
		"enredado": ["enredado_cambio", 1, true], "liberado": ["enredado_cambio", 1, false], "congelado": ["congelado_cambio", 1, true], "descongelado": ["congelado_cambio", 1, false]},
	"tinaja": {"agua_llega": ["agua_llega", 0, null], "volcada": ["volcada", 1, null]},
	"emisor": {"descarga": ["descarga", 1, null]},
	"brasero": {"encendido": ["llama", 1, true], "apagado": ["llama", 1, false]},
	"contador": {"todos": ["todos", 1, true], "no_todos": ["todos", 1, false]},
	"cuerda": {"rota": ["rota", 0, null]},
	"seto": {"consumido": ["consumido", 1, null]},
	"vigia": {"todos_derrotados": ["todos_derrotados", 0, null]},
	"cerrojo": {"cerrado": ["cambio", 1, true], "abierto": ["cambio", 1, false]},
	"cofre": {"aparecido": ["aparecido", 0, null], "abierto": ["abierto", 0, null], "roto": ["reventado", 0, null]},
	"muro": {"roto": ["roto", 0, null], "calienta": ["calienta", 0, null], "se_enfria": ["se_enfria", 0, null]},
	"lava": {"enfriada": ["enfriada", 1, null], "apagada": ["apagada", 0, null]},
	"seta": {"recogida": ["recogido", 1, null]},
	"alga": {"recogida": ["recogido", 1, null]},
	"basalto": {"recogida": ["recogido", 1, null]},
	"cristal": {"late": ["late", 1, null]},
	"receptor": {"activado": ["activado", 0, null], "apagado": ["apagado", 0, null]},
	"prisma": {"gira": ["gira", 1, null], "emite": ["emite", 1, null]},
	"pared_hueca": {"abierta": ["abierto", 0, null], "eco": ["eco", 1, null]},
	"jarron": {"roto": ["roto", 0, null]},
	"caja": {"roto": ["roto", 0, null]},
	"salida": {"usada": ["usada", 1, null]},
	"columna": {"cae": ["roto", 0, null]},
	"estalagmita": {"cae": ["cae", 0, null]},
	"geoda": {"explota": ["explota", 2, null]},
	"bloque": {"movido": ["movido", 1, null], "reaparece": ["reaparecio", 0, null], "colgado": ["cuelga", 0, null]},     # 16/12: `colgado`, el atado cae al vacío
	"roca_empujable": {"movido": ["movido", 1, null], "reaparece": ["reaparecio", 0, null], "colgado": ["cuelga", 0, null]},
	"vagoneta": {"movido": ["movido", 1, null], "choca": ["choca", 1, null], "reaparece": ["reaparecio", 0, null]},
	"aguja": {"cambia": ["cambia", 1, null]},
	"estatuas": {"completa": ["completa", 0, null], "falla": ["falla", 0, null], "acierta": ["acierta", 2, null]},
	"guardian": {"levanta": ["levanta", 1, null]},
	"puente": {"tendido": ["completo", 0, null], "apagado": ["completo", 0, null], "reavivado": ["reavivado", 0, null]},      # 8/12: `apagado` (= `tendido`) y `reavivado` del puente en llamas
	"mamoa": {"tapada": ["tapada", 0, null], "destapada": ["destapada", 0, null], "agrietada": ["agrietada", 0, null]},
	"trampa_dragon": {"escupe": ["escupe", 0, null], "calla": ["calla", 0, null], "apagada": ["apagada", 0, null]},
	"trampa_flechas": {"dispara": ["dispara", 0, null], "apagada": ["apagada", 0, null]},
	"dragon_jefe": {"derrotado": ["derrotado", 0, null], "presentado": ["presentado", 0, null], "aliento": ["aliento_empieza", 0, null], "aturdido": ["aturdido", 0, null], "expuesto": ["expuesto", 0, null]},
	# X2 de PLAN_COMBATE (22/11): el Verraco (enemigos/verraco_3d.gd).
	"verraco": {"derrotado": ["derrotado", 0, null], "embiste": ["embiste", 0, null], "choca": ["choca", 1, null], "frena": ["frena", 0, null], "expuesto": ["expuesto", 0, null], "agrietada": ["se_agrieta", 0, null]},
	# 27/11: la Coca de Redondela, serpiente de agua que no muere, se calma (enemigos/coca_3d.gd).
	"coca": {"calmada": ["calmada", 0, null], "emerge": ["emerge", 1, null], "chorro": ["chorro", 0, null], "varada": ["varada", 0, null],
		"fase2": ["fase_dos", 0, null], "fase3": ["fase_tres", 0, null]},      # 28/11: al bajar de 2/3 y de 1/3 de vida
	"colmena": {"cae_panal": ["panal_cae", 0, null], "arde": ["arde", 0, null]},
	"nube_veneno": {"disipada": ["disipada", 0, null]},
	"respiradero": {"exhala": ["exhala", 0, null], "apagado": ["apagado", 0, null], "prende": ["prende", 0, null], "se_apaga_llama": ["se_apaga_llama", 0, null]},
	"mecanismo": {"golpea": ["golpea", 0, null], "atascada": ["atasco_cambio", 1, true], "libre": ["atasco_cambio", 1, false]},
	"colgante": {"tira": ["tira", 0, null], "suelta": ["suelta", 0, null], "rota": ["rota", 0, null], "primera_vez": ["primera_vez", 0, null], "equilibrada": ["equilibrio", 1, true], "desequilibrada": ["equilibrio", 1, false]},        # R9: `primera_vez` sale una vez por partida (con flag=)
	"balsa": {"atraca": ["atraca", 0, null], "flota": ["a_flote", 1, true], "se_hunde": ["a_flote", 1, false], "cargada": ["carga_cambia", 1, true], "descargada": ["carga_cambia", 1, false], "suelta_roca": ["roca_descargada", 1, null]},
	"secuencia": {"completa": ["completa", 0, null], "falla": ["falla", 0, null], "acierta": ["acierta", 2, null]},
	"mural": {"limpio": ["limpio", 0, null]},
	"nido": {"suelta": ["suelta", 0, null]},
	"pnj": {"leida": ["leida", 0, null]}, "nota": {"leida": ["leida", 0, null]},      # 19/12: Habla3D
	"bancal": {"germino": ["germino", 0, null]},
	"musgo": {"recogida": ["recogido", 1, null]},
	"helecho_cueva": {"recogida": ["recogido", 1, null]},
	"seta_palida": {"recogida": ["recogido", 1, null]},
	"flor": {"recogida": ["recogido", 1, null]}, "raiz": {"recogida": ["recogido", 1, null]}, "lavanda": {"recogida": ["recogido", 1, null]},
	"bayas": {"recogida": ["recogido", 1, null]}, "helecho": {"recogida": ["recogido", 1, null]}, "flor_silvestre": {"recogida": ["recogido", 1, null]},
	"tronco_resina": {"recogida": ["recogido", 1, null]}, "ramas": {"recogida": ["recogido", 1, null]}, "bejin": {"recogida": ["recogido", 1, null]},
	"brote_chispa": {"recogida": ["recogido", 1, null]}, "cristal_escarcha": {"recogida": ["recogido", 1, null]},
	"rebusca": {"recogida": ["recogido", 1, null]},
	"nenufar": {"recogida": ["recogido", 1, null]}, "espadana": {"recogida": ["recogido", 1, null]},
	"vena": {"llena": ["llena", 0, null]}, "tintero": {"escrito": ["escrito", 0, null]},      # 10/12: la sala de la vena recta
}

const CONDICIONES: Dictionary = {
	"baba": {"seca":["esta_seca",true],"rota":["esta_rota",true]},
	"condensador": {"lleno":["esta_lleno",true]},
	"liquidos": {"separado":["esta_separado",true]},
	"bancal": {"germinado": ["germinado", true], "pendiente": ["germinado", false]},
	"compuerta": {"abierta": ["abierta", true], "cerrada": ["abierta", false], "crujiendo": ["crujiendo", true], "soga_entera": ["soga_entera", true]},      # 25/12: tablas y guillotina
	"lengua": {"suelta": ["suelta", true], "echada": ["suelta", false]},
	"puerta": {"abierta": ["abierta", true], "cerrada": ["abierta", false], "atascada": ["atascada", true]},      # 8/12: `atascada` = la tierra de su casilla la sujeta al cerrar (`abierta` sigue siendo true: se pasa)
	"nivel": {"alcanzado": ["alcanzado", true], "perdido": ["alcanzado", false]},
	"nexo": {"conduce": ["conduce", true], "corta": ["conduce", false]},
	"cable": {"conduce": ["conduce", true], "corta": ["conduce", false]},
	"molino": {"girando": ["activo", true], "parado": ["activo", false]},
	"brasas": {"encendidas": ["encendidas", true], "apagadas": ["apagadas", true]},      # 25/12: cocinas de Gondemunde
	"pasarela_raices": {"quemadas": ["quemadas", true], "entera": ["entera", true], "caida": ["alguna_caida", true]},      # 25/12: Torre de Hedra
	"barril": {"explotado": ["explotado", true], "encendido": ["encendido", true], "entero": ["explotado", false]},
	"puente_tablas": {"a_ras": ["a_ras", true], "colgando": ["a_ras", false]},
	"mazo_colgado": {"caido": ["caido", true], "colgado": ["caido", false]},
	"torno": {"arriba": ["en_lo_alto", true], "abajo": ["en_lo_alto", false], "lenta": ["lenta", true], "rapida": ["lenta", false], "calzado": ["puesta_cuna", true]},
	"ascensor": {"arriba": ["en_lo_alto", true], "abajo": ["en_el_suelo", true]},
	"tinaja_fragil": {"rota": ["rota", true], "entera": ["rota", false]},
	"tinaja": {"mira_n": ["lado", "n"], "mira_e": ["lado", "e"], "mira_s": ["lado", "s"], "mira_o": ["lado", "o"]},      # 15/12: hacia dónde vierte (tinaja con `vuelca=si`)
	"barril_almacen": {"abierto": ["abierto", true], "cerrado": ["abierto", false]},
	"caldera": {"abollada": ["abollada", true], "entera": ["abollada", false]},
	"logica": {"activo": ["activo", true], "inactivo": ["activo", false]},      # 16/12
	"pulsador": {"activo": ["activo", true], "libre": ["activo", false]},
	"brasero": {"encendido": ["is_lit", true], "apagado": ["is_lit", false]},
	"contador": {"todos": ["completo", true], "no_todos": ["completo", false]},
	"cuerda": {"rota": ["rota_ya", true], "entera": ["rota_ya", false], "ardiendo": ["is_lit", true]},
	"seto": {"ardiendo": ["is_lit", true], "consumido": ["consumido", true]},        # 7/12: `consumido` lo resuelve `_cumple` aparte (el nodo ya no existe)
	"vigia": {"todos": ["completo", true], "quedan": ["completo", false]},
	"cerrojo": {"cerrado": ["cerrado", true], "abierto": ["cerrado", false]},
	"cofre": {"oculto": ["es_oculto", true], "cerrado": ["es_cerrado", true], "abierto": ["es_abierto", true], "roto": ["es_roto", true]},
	"muro": {"roto": ["roto_ya", true], "entero": ["roto_ya", false], "caliente": ["caliente", true], "fria": ["caliente", false]},
	"lava": {"activa": ["is_lit", true], "apagada": ["is_lit", false]},
	"seta": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"alga": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"basalto": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"receptor": {"activo": ["activo", true], "libre": ["activo", false]},
	"pared_hueca": {"abierta": ["abierta", true], "cerrada": ["abierta", false]},
	"jarron": {"roto": ["roto_ya", true], "entero": ["roto_ya", false]},
	"caja": {"roto": ["roto_ya", true], "entero": ["roto_ya", false]},
	"columna": {"caida": ["roto_ya", true], "en_pie": ["roto_ya", false]},
	"estalagmita": {"caida": ["caida_ya", true], "en_pie": ["caida_ya", false]},
	"geoda": {"explotada": ["explotada", true], "intacta": ["explotada", false]},
	"bloque": {"quieto": ["moviendo", false], "en_marcha": ["moviendo", true], "colgado": ["colgado", true]},
	"roca_empujable": {"quieto": ["moviendo", false], "en_marcha": ["moviendo", true], "colgado": ["colgado", true]},
	"vagoneta": {"quieto": ["moviendo", false], "en_marcha": ["moviendo", true]},
	"aguja": {"en_a": ["en_b", false], "en_b": ["en_b", true]},
	"estatuas": {"completa": ["hecha", true], "pendiente": ["hecha", false]},
	"puente": {"tendido": ["tendido", true], "plegado": ["tendido", false], "apagado": ["tendido", true], "ardiendo": ["tendido", false]},      # 8/12: el puente en llamas (`arde=si`) está «tendido» cuando se apaga
	"mamoa": {"abierta": ["abierta", true], "tapada": ["abierta", false], "agrietada": ["esta_agrietada", true]},
	"trampa_dragon": {"activa": ["activa", true], "apagada": ["activa", false]},
	"trampa_flechas": {"activa": ["activa", true], "apagada": ["activa", false]},
	"colmena": {"colgada": ["colgada", true], "vacia": ["colgada", false]},
	"respiradero": {"activo": ["activo", true], "apagado": ["activo", false], "ardiendo": ["ardiendo", true]},
	"mecanismo": {"atascada": ["atascada_ya", true], "libre": ["atascada_ya", false], "activa": ["activa", true], "apagada": ["activa", false], "golpeando": ["golpeando", true]},
	"colgante": {"tirando": ["tirando", true], "floja": ["tirando", false], "rota": ["rota_ya", true], "hecho": ["hecho", true], "equilibrada": ["equilibrada", true]},
	"goblin": {"ardiendo": ["quemando", true], "apagado": ["quemando", false], "ciego": ["cegado", true], "derrotado": ["muerto", true]},      # 8/12: los resuelve `_cumple` aparte (ver `_estado_goblin`): `quemando` es un reloj, no un bool
	"hondero": {"ardiendo": ["quemando", true], "apagado": ["quemando", false], "ciego": ["cegado", true], "derrotado": ["muerto", true]},      # 28/12: como el goblin
	"balsa": {"atracada": ["atracada", true], "en_ruta": ["atracada", false], "a_flote": ["flota", true], "hundida": ["flota", false], "cargada": ["cargada", true], "vacia": ["cargada", false], "con_roca": ["lleva_roca", true], "sin_roca": ["lleva_roca", false]},
	"secuencia": {"completa": ["hecha", true], "pendiente": ["hecha", false]},
	"mural": {"limpio": ["limpio_ya", true], "tapado": ["limpio_ya", false]},
	"musgo": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"helecho_cueva": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"seta_palida": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"flor": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "raiz": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"lavanda": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "bayas": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"helecho": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "flor_silvestre": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"tronco_resina": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "ramas": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"bejin": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "brote_chispa": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"cristal_escarcha": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"rebusca": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"nenufar": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]}, "espadana": {"recogida": ["recogido_ya", true], "en_suelo": ["recogido_ya", false]},
	"vena": {"llena": ["llena_ya", true], "seca": ["llena_ya", false]}, "tintero": {"escrito": ["escrito_ya", true]},      # 10/12: la sala de la vena recta
}

## Acción → cuántos argumentos admite como máximo.
const ACCIONES: Dictionary = {
	"logica": {"reiniciar": 0},      # 16/12
	"pulsador": {"pulsar": 0},
	"compuerta": {"abrir": 0, "cerrar": 0, "alternar": 0},
	"lengua": {"fijar": 0},
	"puerta": {"abrir": 0, "cerrar": 0, "alternar": 0},
	"barril": {"encender": 0, "apagar": 0},
	"mazo_colgado": {"soltar": 0},
	"torno": {"cambiar_marcha": 0},
	"tinaja_fragil": {"romper": 0},
	"barril_almacen": {"abrir": 0, "cerrar": 0},
	"caldera": {"abollar": 0, "poner_calor": 1},
	"nexo": {"mojar": 0, "secar": 0},
	"cable": {"unir": 0, "cortar": 0},
	"brote": {"regar": 0},
	"tinaja": {"mojar": 0, "abrir_cauce": 2, "apagar_fuente": 0},
	"manantial": {"abrir_cauce": 2, "apagar_fuente": 0, "helar": 1},
	"cuenca": {"helar": 1},
	"brasero": {"encender": 0, "apagar": 0},
	"seto": {"encender": 0},
	"cuerda": {"quemar": 0},
	"cerrojo": {"abrir": 0, "cerrar": 0},
	"cofre": {"abrir": 0, "aparecer": 0},
	"muro": {"romper": 0, "calentar": 0},
	"lava": {"enfriar": 0},
	"seta": {"recoger": 0},
	"alga": {"recoger": 0},
	"basalto": {"recoger": 0},
	"musgo": {"recoger": 0},
	"helecho_cueva": {"recoger": 0},
	"seta_palida": {"recoger": 0},
	"flor": {"recoger": 0}, "raiz": {"recoger": 0}, "lavanda": {"recoger": 0}, "bayas": {"recoger": 0}, "helecho": {"recoger": 0}, "flor_silvestre": {"recoger": 0},
	"tronco_resina": {"recoger": 0}, "ramas": {"recoger": 0}, "bejin": {"recoger": 0}, "brote_chispa": {"recoger": 0}, "cristal_escarcha": {"recoger": 0},
	"rebusca": {"recoger": 0},
	"nenufar": {"recoger": 0}, "espadana": {"recoger": 0},
	"cristal": {"latir": 0},
	"receptor": {"activar": 0, "apagar": 0},
	"prisma": {"girar": 0},
	"vagoneta": {"rodar": 0},
	"aguja": {"cambiar": 0},
	"pared_hueca": {"abrir": 0},
	"emisor": {"pulso": 1},
	"jarron": {"romper": 0},
	"caja": {"romper": 0},
	"salida": {"usar": 0},
	"columna": {"romper": 0},
	"guardian": {"levantar": 0},
	"puente": {"tender": 0},
	"mamoa": {"tapar": 0, "destapar": 0},
	"trampa_dragon": {"apagar": 1, "encender": 0},
	"trampa_flechas": {"apagar": 1, "encender": 0},
	"respiradero": {"apagar": 1, "encender": 0},
	"mecanismo": {"apagar": 1, "encender": 0},
	"mural": {"limpiar": 0},
	"colgante": {"soltar": 0, "llenar": 0, "quemar": 0, "verter": 0, "vaciar": 0},
	"vena": {"llenar": 0}, "tintero": {"usar": 0},      # 10/12: la sala de la vena recta (`llenar` ya lo despacha `_ejecutar` con el de los pesos colgantes; `usar` con el de la salida)
}

## Otros nombres de un tipo de pieza (se normalizan al leer la línea: la pieza queda con el tipo de la derecha, así que condiciones, acciones y señales son las suyas). 18/11: `seta_veneno` = `respiradero`.
const ALIAS_TIPO: Dictionary = {"seta_veneno": "respiradero", "jabali_madera": "verraco", "jabali_piedra": "verraco"}

## 18/12/2026 (Pablo: «crea dos variantes del verraco una con madera y otra con piedra. Así distingues versiones»): las VARIANTES fijan claves de su tipo.
## `; pieza j jabali_madera x y` = `verraco … barda=madera` (débil al fuego) · `jabali_piedra` = `barda=piedra` (débil a la tierra). Una línea que pida otra cosa avisa.
const VARIANTE_CLAVES: Dictionary = {"jabali_madera": {"barda": "madera"}, "jabali_piedra": {"barda": "piedra"}}

## Claves de cada tipo de pieza y qué valor admiten: «f» número, «b» sí/no, «celdas» lista de casillas, «fijo» número o sí, «s:a|b» una de esas palabras.
const CLAVES: Dictionary = {
	"logica": {"modo": "s:y|o|no|reloj|orden", "entradas": "expr", "minimo": "f", "memoria": "b", "flag": "flag", "dura": "f", "demora": "f"},      # 16/12: Logica3D
	"pulsador": {"salida": "id", "goblins": "b", "eco": "b", "modo": "s:magia|agua|presencia|palanca", "rearme": "f", "modelo": "s:cueva", "peso": "f", "bandeja": "celdas", "balanza": "b", "pista": "receta", "pisada": "b", "ruido": "f", "vaso": "s:sano|rajado"},      # 29/12: `vaso=` (modo agua): el agua es el reloj del rearme; la rajada se ve en seco · 15/12: `ruido=<casillas>` a las que se oye la campana (6; 0 = muda) · 8/12: `pisada=si` = solo la pisada la pulsa (la tierra encima no)
	"compuerta": {"minimo": "f", "memoria": "b", "demora": "f", "abierta": "b", "abre_con": "s:fuego|agua|hielo|rayo|explosion", "cierra_con": "s:fuego|agua|hielo|rayo", "estrecha": "b", "vertical": "b", "modelo": "s:muro|esclusa|tablas|guillotina", "caudal": "f", "tarda": "f", "aguante": "f", "presion": "f"},
	"lengua": {"tipo": "s:pez|cuenco", "reja": "id", "dura": "f", "pide": "f", "cabe": "f", "fuga": "f", "resto": "f", "flag": "flag"},      # 25/12: cerrojo de reja
	"nivel": {"objetivo": "f", "banda": "f", "invertido": "b"},
	"molino": {"umbral": "f", "vertical": "b", "hechizo": "b", "atasco": "b", "vapor": "b", "cuenco": "s:n|e|s|o", "partes": "b", "vacia": "b"},        # RF04: `partes=si`: el agua solo empuja en las palas
	"brasas": {"celdas": "celdas"},      # 25/12: brasas que se apagan con agua (objetos/brasas_suelo_3d.gd)
	"pasarela_raices": {"celdas": "celdas", "raices": "celdas", "flag": "flag"},      # 25/12: objetos/pasarela_raices_3d.gd
	"adorno_go": {"modelo": "s:go_perol|go_colgador_peroles|go_cajon_lena|go_horno_roto|escalones|as_farol_poste", "luz": "b", "giro": "f", "dx": "f", "dz": "f"},      # 25/12: atrezo modelado de Gondemunde (arte/gondemunde)
	"barril": {"tam": "s:normal|pequeno"},
	"puente_tablas": {"celdas": "celdas", "margen": "f"},        # 15/12: `celdas` desde la orilla del anclaje; se pisa con el agua a `margen` u del borde (0,15)
	"mazo_colgado": {"arde": "b"},        # 15/12: `arde=no`: el fuego no suelta el amarre
	"torno": {"molino": "id", "pide": "f", "ayuda": "f", "lado": "s:n|e|s|o"},        # 16/12: torno de dos marchas
	"ascensor": {"plato": "celdas", "pide": "f", "niveles": "f", "cornisa": "celdas", "vel": "f"},        # 20/12: ascensor de contrapeso (PlataformaContrapeso3D)
	"tinaja_fragil": {"vierte": "s:n|e|s|o", "volumen": "f", "modelo": "s:cuba"},
	"barril_almacen": {"flag": "flag", "giro": "f"},
	"caldera": {"flag": "flag", "giro": "f", "niebla": "b"},      # 15/12: `niebla=si` = su vapor es una pantalla que corta la vista
	"nexo": {},
	"cable": {"hasta": "celdas", "cortado": "b"},
	"brote": {"planta": "s:bayas|flor|lavanda|helecho|flor_silvestre", "crece": "f"},        # R8: brote que se riega y da UNA cosecha (objetos/brote_regable_3d.gd)        # RF08: cable de dos contactos (la casilla de la pieza y `hasta=x,y`)
	"puerta": {"modelo": "s:llave|reja", "giro": "f", "cuerda": "s:directa", "llave": "flag", "gasta": "b", "abierto": "flag", "flag": "flag", "atasca": "b", "resuelve": "flag"},      # 8/12: `atasca=si`: la tierra en su casilla la atasca al cerrar
	"emisor": {},
	"cuenca": {"celdas": "celdas", "nivel": "f", "fijo": "fijo", "fondo": "f", "bordes": "b", "estable": "b", "tau": "f", "brocal": "b", "lleno_si": "expr", "lleno": "f"},
	"manantial": {"caudal": "f", "volumen": "f", "rampa": "b", "inicia": "b", "celdas": "celdas", "sin_piedra": "b", "bloque": "celdas", "terraza": "f", "pilares": "b", "espuma": "f"},
	"tinaja": {"canal": "celdas", "vuelca": "b"},      # 15/12: `vuelca=si` = la tierra la gira; `canal=` lleva entonces UNA casilla de entrada por cada lado con cauce
	"totem": {},
	"brasero": {"rele": "id", "espera": "f", "dura": "f", "luz": "f", "modelo": "s:cueva|pie|pared|juego|olla", "por_hierba": "b", "solo_mecha": "b", "encendido": "b", "ruta": "celdas", "vel": "f", "sombra": "s:n|e|s|o", "figuras": "celdas", "molde": "celdas", "flag": "flag"},
	# 27/10: todo el kit de la Cueva se puede poner de adorno desde el mapa (estalagmitas, pared baja, boca, llave, bloque de enlace, rocas y raíces con musgo)
	"decorado": {"modelo": "decorado:geoda_resonante|estalagmita_resonante|estalagmita_rota|rocas_salpicadura|helechos_cueva|musgo_colgante|estalagmitas_a|estalagmitas_b|cueva_pared_baja|boca_cueva|llave_pequena|bloque_enlace|roca_musgosa|raices_musgo", "giro": "f", "escala": "f", "dx": "f", "dy": "f", "dz": "f", "bajo": "b", "pretil": "b", "solido": "b", "rendija": "b"},      # 12/12: `bajo=si` = murete: cierra el paso a pie, los hechizos pasan por encima; 29/12: `rendija=si` = aspillera (dos jambas a `dx` y `-dx`)
	# 27/11: sala muestrario de piezas de un pack (objetos/muestrario_piezas_3d.gd): x,y = esquina de arriba a la izquierda; `ancho` y `alto` en casillas
	"muestrario": {"pack": "s:ss|lc|kit", "grupo": "nombre", "ancho": "f", "alto": "f", "luz": "b", "celdas": "celdas"},
	# 10/12: el rostro de Giamonios (objetos/rostro_giamonios_3d.gd); `dx` en casillas
	"rostro": {"lado": "s:n|e|s|o", "escala": "f", "agua": "b", "dx": "f"},
	# 10/12: la sala de la vena recta (objetos/vena_savia_3d.gd y objetos/tintero_savia_3d.gd)
	"vena": {"largo": "f", "dir": "s:e|o|n|s", "llena": "b"},
	"tintero": {"vena": "id", "glifo": "glifo", "abierto": "flag"},
	"seto": {"mojable": "b", "rebrota": "nombre", "ventana": "f"},        # 7/12: `rebrota=<grupo>` raíces que rebrotan si su grupo no arde entero a la vez (Reactivo3D.rebrote_familia)
	"contador": {"de": "celdas", "minimo": "f", "modelo": "s:placa|totem", "solido": "b"},
	"cuerda": {"sostiene": "id", "tendida": "celdas"},      # 26/12: `tendida=` una mecha por el suelo (objetos/cuerda_mecha_3d.gd)
	"vigia": {"de": "celdas", "flag": "flag", "puesto": "b", "carga": "b", "sale": "b", "relevo": "flag","debil": "s:fuego|agua|tierra|viento|rayo|hielo", "resiste": "s:fuego|agua|tierra|viento|rayo|hielo"},
	"cerrojo": {"celdas": "celdas", "sala": "celdas", "hasta": "flag"},
	# 5/12: el atril de préstamo (objetos/atril_prestamo_3d.gd): presta una página (`pagina`), restringe los sellos de la sala (`permite`), empieza solo al entrar en `sala` (`auto`) y acaba con la flag `hasta` o al salir.
	"atril": {"pagina": "pagina_atril", "permite": "sellos", "auto": "b", "sala": "celdas", "hasta": "flag"},
	"cofre": {"aparece_si": "expr", "abierto": "flag", "modelo": "s:legendario|epico|raro", "abre_si": "expr", "glifo": "glifo", "sello": "sello", "da": "da", "gasta": "b", "reto": "flag", "reto_en": "celdas", "cera": "f", "papel": "texto", "titulo": "texto", "lectura": "flag", "fragil": "b"},
	"muro": {"golpes": "f", "termica": "b", "calor": "f", "modelo": "s:muro_agrietado|roca_est_1", "flag": "flag"},
	"lava": {"celdas": "celdas", "vuelve": "f"},
	"seta": {"variante": "s:roja|azul|marron", "rebrota": "f", "madura": "b", "riego": "f"},
	"zona_recolectables": {"bioma": "s:bosque|ruinas|cueva|pantano", "min": "f", "max": "f", "rebrota": "f", "sitios": "celdas"},      # 1/12: recolectables AL AZAR (mundo/recolectables_azar.gd): se sortea al cargar
	"alga": {"coge_si": "expr", "rebrota": "f"},
	"basalto": {"coge_si": "expr", "rebrota": "f"},
	"musgo": {"coge_si": "expr", "rebrota": "f"},
	"helecho_cueva": {"coge_si": "expr", "rebrota": "f"},
	"seta_palida": {"coge_si": "expr", "rebrota": "f"},
	"flor": {"coge_si": "expr", "rebrota": "f"}, "raiz": {"coge_si": "expr", "rebrota": "f"}, "lavanda": {"coge_si": "expr", "rebrota": "f"},
	"bayas": {"coge_si": "expr", "rebrota": "f"}, "helecho": {"coge_si": "expr", "rebrota": "f"}, "flor_silvestre": {"coge_si": "expr", "rebrota": "f"},
	"tronco_resina": {"coge_si": "expr", "rebrota": "f"}, "ramas": {"coge_si": "expr", "rebrota": "f"}, "bejin": {"coge_si": "expr", "rebrota": "f"},
	"brote_chispa": {"coge_si": "expr", "rebrota": "f"}, "cristal_escarcha": {"coge_si": "expr", "rebrota": "f"},
	"rebusca": {"coge_si": "expr", "rebrota": "f", "bioma": "s:bosque|ruinas|cueva|pantano"},      # 10/12: montón de rebusca; `bioma=` elige el loot de suelo
	"nenufar": {"coge_si": "expr", "rebrota": "f"}, "espadana": {"coge_si": "expr", "rebrota": "f"},
	"colmena": {"arbol": "s:si|no", "solido": "b", "vacia": "b"},
	"baba": {"seca":"b"},
	"condensador": {"agua":"f","capacidad":"f"},
	"liquidos": {"agua":"f","aceite":"f","salmuera":"f"},
	"bancal": {"flag": "flag", "modelo": "s:tocon|surco", "dir": "s:n|e|s|o"},
	"nube_veneno": {"vida": "f", "radio": "f"},
	"respiradero": {"cada": "f", "vida": "f", "radio": "f", "crece": "f", "dir": "s:n|e|s|o", "desfase": "f", "agua": "b", "quema": "f", "arde": "f"},
	"mecanismo": {"tipo": "s:pinchos|pendulo|prensa|roca", "dir": "s:n|e|s|o", "cada": "f", "desfase": "f", "largo": "f", "dura": "f"},
	"balsa": {"ruta": "celdas", "cofre": "id", "calado": "f", "vel": "f", "carga": "b", "roca": "s:mediana|pequena"},        # 15/12: `carga=si`: la tierra la carga (cala más) y el agua la descarga
	"viga_baja": {"limite": "f", "eje": "s:x|z"},        # 15/12: solo pasa la balsa que cala `limite` o más (0,26); `eje=z`: la viga va de norte a sur
	"vado": {"limite": "f"},        # 15/12: solo pasa la balsa que cala `limite` o menos (0,24)
	"colgante": {"alto": "b", "tipo": "s:cesta|cubo|contrapeso|balanza", "pide": "f", "en": "celdas", "agua": "f", "gotea": "f", "fuga": "f", "arde": "b", "lado": "s:n|e|s|o", "flag": "flag", "dosis": "f", "molino": "id", "ayuda": "f", "chorro": "f", "justa": "f", "pesa": "f"},      # 18/12: chorro= (cubo o tinaja de la balanza que llena el haz de agua sostenido) · justa=/pesa= (la balanza justa)        # 15/12: molino= un molino que tira de la misma cuerda mientras gira (suma `ayuda`, 1) · R9: flag= guarda la carga y calza al tirar; dosis= hechizos de agua para llenar el cubo
	"secuencia": {"de": "celdas", "flag": "flag", "muescas": "b"},
	"mural": {"de": "celdas", "flag": "flag"},
	"nido": {},
	"pnj": {"quien": "s:guardia|vecino", "nombre": "texto", "dice": "texto", "si": "flag", "luego": "texto", "mira": "s:n|e|s|o"},      # 19/12: persona que habla con E (objetos/habla_3d.gd)
	"nota": {"texto": "texto", "titulo": "texto", "flag": "flag", "nido": "b"},      # 19/12: papel que se lee con E; `nido=si`, en un nido de un árbol (objetos/habla_3d.gd)
	"arbol": {"modelo": "s:arbol_redondo|arbol_redondo_2|pino|pino_2", "talable": "b", "rebrota": "f"},      # 15/12: `rebrota=<s>` del riego del tocón al árbol nuevo (90; 0 = no rebrota)
	"cristal": {"cada": "f", "alcance": "f"},
	"veta": {"celdas": "celdas", "enlaces": "celdas", "aturde": "f", "mineral": "b"},
	"columna": {"golpes": "f", "cae": "s:n|e|s|o", "puente": "id", "largo": "f", "flag": "flag", "jefe": "b", "sima": "b"},
	"estalagmita": {"cae": "s:n|e|s|o", "flag": "flag"},
	"geoda": {"flag": "flag", "escala": "f", "cerca": "f"},
	"bloque": {"material": "s:piedra|hielo", "conductor": "b", "atado": "b"},     # 16/12: `atado=si`: con cuerda, se empuja al vacío y cuelga        # RF08: `conductor=si`: parado, su casilla lleva la corriente
	"roca_empujable": {"tam": "s:mediana|pequena", "variante": "s:musgo|neutra|magma", "forma": "f", "atado": "b", "aspecto": "s:carro", "atascado": "b", "vuelve_plato": "b"},
	"vagoneta": {"rieles": "celdas", "sentido": "s:n|e|s|o"},
	"aguja": {"a": "s:n|e|s|o", "b": "s:n|e|s|o", "tronco": "s:n|e|s|o"},
	"estatuas": {"celdas": "celdas", "secuencia": "secuencia", "flag": "flag"},
	"receptor": {"elemento": "s:fuego|agua|hielo|rayo|tierra|viento", "flag": "flag", "rearme": "f"},
	"prisma": {"dir": "s:n|e|s|o"},
	"pared_hueca": {"flag": "flag", "mira": "s:n|e|s|o"},
	"jarron": {"botin": "botin", "cantidad": "f", "alto": "b", "celdas": "celdas", "modelo": "s:caja|jarron|anfora_asas_a|anfora_asas_b", "contenido": "s:resina|agua|baba|humo"},
	"caja": {"botin": "botin", "cantidad": "f", "pequena": "b", "celdas": "celdas"},
	"salida": {"a": "destino", "escena": "nombre", "entrada": "nombre", "modelo": "nombre", "celdas": "celdas", "modo": "s:pisar|usar", "marca": "b", "rotulo":"nombre", "alcance": "f"},
	"entrada": {"mira": "s:n|e|s|o"},
	"guardian": {"en": "celdas", "cada": "f", "elemento": "s:fuego|agua|hielo|tierra|rayo|viento", "cerca": "f", "roto": "b"},
	"puente": {"celdas": "celdas", "estilo": "s:losas|raices|zarcillos|barro|levadizo", "tendido_si": "expr", "dir": "s:n|e|s|o", "arde": "b", "reaviva": "f", "cuerda_a": "id", "cuerda_b": "id"},
	"limo": {"elemento": "s:fuego|agua|hielo|rayo|tierra|viento|sonido|naturaleza", "grande": "b", "coraza": "s:barro|brasa"},
	"golem": {"quieto": "b"},
	"gatopedro": {"hambre": "f", "somnolencia": "f", "agua": "f", "onirica": "f", "miedo": "f", "dormido": "b", "nombre": "nombre", "paseo": "f"},
	# 27/12: la sal que espanta al Gatipedro (objetos/sal_3d.gd) y su jaula (objetos/jaula_gato_3d.gd).
	"sal": {"forma": "s:cuenco|ranura", "dir": "s:n|e|s|o"},
	"jaula": {"dir": "s:n|e|s|o"},
	"goblin_escudo": {"quieto": "b", "material": "s:madera|metal", "caliente": "b"},      # 27/12: `material=metal` = espadachín con la tapadera (no arde) · `caliente=si` = la tapadera nace y se mantiene al rojo
	"goblin": {"quieto": "b", "ardiendo": "b", "arquero": "b", "escudo": "s:no|madera|metal"},      # 8/12: goblin guerrero plano; `ardiendo=si` nace ardiendo (Combate3D.arde_siempre) · 27/12: `arquero=si` = el arquero · 30/12: `escudo=` (de serie NO: es pieza de puzle, no sigue a `GUERREROS_SIEMPRE`)
	"hondero": {"quieto": "b", "puestos": "celdas"},      # 28/12: goblin hondero (enemigos/hondero_ia.gd); `puestos=` las casillas desde las que tira, con su cobertura debajo
	# B1 de PLAN_COMBATE (22/11): guerrero con coraza de elemento (`CorazaElemento3D`); de serie, de barro (la rompe la tierra).
	"goblin_coraza": {"quieto": "b", "coraza": "s:barro|brasa"},
	"chaman": {"quieto": "b"},
	"druida": {"quieto": "b"},              # 27/12: goblin del veneno (Druida3D)
	"asesino": {"quieto": "b"},             # 1/12: goblin asesino (Combate3D.invocar_asesino)
	"loberno": {"quieto": "b"},             # 5/12: loberno que SALTA (Combate3D.invocar_loberno, enemigos/loberno_salto.gd)
	"elemental_jefe": {"quieto": "b", "epiteto": "nombre", "nombre": "nombre", "secuencia": "b", "aparicion": "s:suelo|muerte|dormido|sentado", "cierra": "celdas", "fila": "f", "radio": "f"},       # 1/12: el elemental del bosque como JEFE (Combate3D.invocar_elemental_jefe, enemigos/elemental_jefe.gd)
	"mamoa": {"agrietada": "b", "tapada": "b"},
	"mouro": {"mamoa": "id", "quieto": "b"},
	"compana": {"animas": "f", "camino": "celdas"},
	"trampa_dragon": {"mira": "s:n|e|s|o", "ciclo": "par", "desfase": "f", "alcance": "f", "elemento": "s:fuego|agua|hielo|rayo|tierra|viento", "agua": "b", "cerca": "f"},
	"trampa_flechas": {"mira": "s:n|e|s|o", "cada": "f", "desfase": "f", "alcance": "f", "vel": "f", "elemento": "s:fuego|ninguno|agua|hielo|rayo|tierra|viento", "agua": "b", "cerca": "f", "exenta": "b"},
	# 21/11 (Pablo): dragón jefe placeholder (objetos/dragon_jefe_3d.gd): presentación con rótulo y aliento que barre, se bloquea con barrera.
	"dragon_jefe": {"mira": "s:n|e|s|o", "alcance": "f", "cerca": "f", "vida": "f", "nombre": "nombre", "epiteto": "nombre"},
	# X2 de PLAN_COMBATE (22/11): el Verraco, élite de granito que embiste (enemigos/verraco_3d.gd).
	"verraco": {"mira": "s:n|e|s|o", "vida": "f", "barda": "s:madera|piedra"},      # 30/11: barda de piedra (débil a tierra) por defecto o de madera (débil a fuego)
	# 27/11: la Coca (enemigos/coca_3d.gd): `pozas` son las casillas de agua por las que emerge, `bajio` la poza poco profunda de la orilla (una casilla).
	"coca": {"pozas": "celdas", "bajio": "celdas", "vida": "f", "huecos": "celdas", "inunda": "celdas", "huecos3": "celdas", "modo": "s:sin_agua", "cano": "celdas"},      # 28/11: `inunda` = casillas `c` que se llenan en la fase 2; `huecos3` = casillas `c` que se abren como huecos en la fase 3      # 28/11: `huecos` = casillas de agua en el suelo por las que saca la cola (opcional)
}

## C3: pieza del cofre, cuánto de cerca hay que estar para abrirlo con E (la casilla mide 2,3; igual que el Bosque), cada cuánto miran su estado
## las piezas lógicas (vigía, cerrojo, cofre) y los avisos de un vigía que no encuentra enemigos.
const ESCENA_COFRE: String = "res://arte/piezas/cofre.tscn"

## 30/11: la cámara viaja al cofre que aparece fuera de pantalla (un solo punto: `ViajeCamaraCofre.aparecer_con_aviso`; interruptor `ViajeCamaraCofre.activo`).
const ViajeCamaraCofre = preload("res://presentacion/viaje_camara_cofre.gd")

## 23/10: cofres de la Cueva (hoja D2). `modelo=legendario|epico` en un cofre usa su escena (misma API: cuerpo + tapa con la bisagra en el origen de la tapa).
const ESCENAS_COFRE_CUEVA: Dictionary = {"legendario": "res://arte/piezas/cofre_legendario.tscn", "epico": "res://arte/piezas/cofre_epico.tscn", "raro": "res://arte/piezas/cofre_raro.tscn"}

const ALCANCE_COFRE: float = 2.7

## 24/10: un glifo ganado en un cofre (`glifo=`) se apunta en la flag `global.glifo.<id>`; al montarse OTRO nivel, `Lanzador3D.aplicar_progresion` vuelve a fijar el repertorio de su kit y el glifo se perdía
## (ᚱ de la Cueva no llegaba al Bosque): Puzle3D lo vuelve a desbloquear al montar (`_restaurar_glifos`), venga el glifo del nivel que venga.
const FLAG_GLIFO_GANADO: String = "global.glifo."

const MOTAS_APERTURA: int = 34                   ## motas del color de la calidad al abrirse un cofre épico o legendario

const TXT_COFRE_SELLADO: String = "El cofre está sellado: sus vetas están apagadas"

const CADA_LOGICA: float = 0.1

const CADA_COFRE: float = 0.2

const T_VIGIA_SIN_ENEMIGOS: float = 3.0

## C1: el «id» con el que se nombran las flags en las reglas (cuando=flag.x, si=flag.x, hace=flag.poner(x)).
const ID_FLAG: String = "flag"

const ID_ZONA: String = "zona"                   ## F4: `hace=zona.poner(tormenta,60)`: los estados dinámicos del mundo (EstadoZona3D)

const ACCIONES_ZONA: Array = ["poner", "quitar"]

const ACCIONES_FLAG: Array = ["poner", "quitar"]

## RESPUESTA POSITIVA (PLAN_EOW_VISUAL §4): las piezas lógicas avisan de un LOGRO con un nombre del catálogo cerrado `Mundo3D.LOGROS`; qué se ve y suena lo decide
## `Logros3D`. Quién emite qué (cada uno UNA vez por suceso real, nunca al montar ni al recargar algo que ya estaba hecho):
##   paso_puzle     un contador SUBE sin llegar a su mínimo (2 de 3 braseros)      puzle_resuelto  un contador COMPLETA, o una regla ABRE una compuerta/puerta que estaba cerrada
##   sala_limpia    el vigía ve caer al último enemigo                              puerta_abierta  un cerrojo pasa de cerrado a abierto
##   cofre_aparece  el cofre pasa de oculto a cerrado CON efecto                    cofre_abierto   el cofre acaba de abrirse (animación terminada)
## `nivel_completado` no lo emite Puzle3D: lo emite cada nivel al terminarlo (salida o cofre final, `Mundo3D.avisar_logro`). Una cascada del mismo fotograma (un contador completa y su regla
## abre la puerta) cuenta como UN suceso: el mismo nombre no se repite en VENTANA_LOGRO fotogramas.
const VENTANA_LOGRO: int = 2

## Mientras sea true no se avisa de ningún logro: lo pone quien CARGA una partida con el nivel ya montado (las flags que llegan reabren puertas sin que el jugador haya hecho nada).
static var silencio_logros: bool = false

static var _logro_en: Dictionary = {}                    ## nombre -> fotograma del último aviso

## C2: condición de casilla `casilla(x,y).<estado>`: los estados de EstadosSuelo3D (B1) y «agua» (Terreno3D.es_agua).
const TERMINO_CASILLA: String = "casilla"

## F1: condición `tener.<objeto>` = hay al menos uno en la bolsa (`Estado.cuenta`). Palabra reservada, como `flag`.
const TERMINO_TENER: String = "tener"

const ESTADOS_CASILLA: Array = ["mojada", "helada", "quemada", "electrificada", "segada", "agua", "roca", "escombro", "vapor", "barro", "arcilla", "ascuas", "ventisca", "zarzas"]        # 15/12: las cinco últimas solo existen con EstadosSuelo3D.interacciones

## Piezas que ya pone la maqueta por letra: la casilla de la pieza tiene que llevar esa letra.
const LETRA_MAQUETA: Dictionary = {"tinaja": "u", "totem": "i", "emisor": "e", "brasero": "T", "seto": "z"}

## Trampas de pared (5/11): van en una casilla de MURO y miran a una casilla de suelo.
const TRAMPAS_PARED: Array = ["trampa_dragon", "trampa_flechas"]

## Piezas que necesitan la simulación de agua (`agua_fisica = true` en la escena).
const NECESITAN_AGUA: Array = ["cuenca", "manantial", "nivel", "compuerta", "molino", "balsa"]

const NECESITAN_CAUCE: Array = ["cuenca", "manantial", "nivel", "compuerta", "molino", "balsa"]

## Una pieza declarada: su ficha (y su nodo, si es de las que lo tienen; `cuenca` y `manantial` son solo datos).
class Pieza extends RefCounted:
	var id: String = ""
	var tipo: String = ""
	var celda: Vector2i = Vector2i.ZERO
	var p: Dictionary = {}                       ## las claves que escribió Pablo (ya convertidas)
	var exprs: Dictionary = {}                   ## C3: las claves de tipo «expr» (aparece_si=) ya leídas como expresión (misma forma que `si_expr`); `p` guarda su texto
	var nodo: Node = null
	var nodos: Array = []                        ## las piezas que crea una línea con `celdas=` (jarrones, cajas): `nodo` es la primera
	var n: int = 0                               ## línea del .txt
	var activa: bool = false                     ## manantial: ya está echando agua

## Registra la germinación del suelo de una casilla y la recuerda entre visitas.
## 23/11: con `modelo=tocon` (`con_tocon`) lleva un tocón encima: `tronco_seco` mientras está pendiente y `tronco_musgoso` al germinar (cambio de malla con un pop de escala y esporas).
## El tocón NO bloquea la casilla (ver `_montar_tocon`): el agua tiene que poder llegar a ella.
## 23/11 (PUENTE DE ZARCILLOS): con `modelo=surco` (`con_surco`) la casilla lleva una PIEDRA CON HUECO (ocupa ~¾ de la casilla, del lado −`dir`) y, en el borde de +`dir`, un NUDO de zarcillos dormido.
## `dir` = hacia dónde sale el puente (n|e|s|o, por defecto s): el mismo que el del puente. Piedra y nudo son provisionales (ver las constantes `MODELO_*`). Ninguna lleva colisión (el agua tiene que mojar la casilla).
## SECUENCIA al germinar (el agua la pone el motor, no el modelo): el agua SUBE en el hueco (T_AGUA) → un HILO de agua baja por el surco hasta el nudo (T_HILO) → el NUDO SE ABRE: pasa del verde oliva apagado al
## verde lima con un pop de escala, se desenrolla girando (cada espira con su giro y su escala) y suelta esporas. La flag y `germinado` se ponen AL INSTANTE (sobreviven a recargar); la SEÑAL `germino`, en cambio,
## se emite cuando el nudo EMPIEZA a abrirse (T_AGUA + T_HILO ≈ 0,9 s después): así la regla `cuando=<bancal>.germino hace=<puente>.tender` arranca el puente justo cuando el nudo está despierto, sin
## que el puente tenga que esperar nada. (Con `modelo=tocon` o sin modelo, `germino` sigue saliendo al instante.) Ya germinado al cargar: agua en el hueco, hilo y nudo abierto, sin animación.
## 13/12 (Pablo, revisión de reactivos, bancal de tocón: «deberían ser animables con agua y quemables con fuego en función del estado»): el blanco de hechizos del
## tocón. Solo recibe: AGUA sobre el tocón seco lo hace germinar; FUEGO sobre el tocón vivo lo quema y vuelve a raíces secas. No bloquea la casilla.
class BlancoBancal extends Area3D:
	var bancal: Node = null
	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if rune_data != null and bancal != null and is_instance_valid(bancal):
			bancal.call("al_hechizo", Materia.via(Materia.de(hechizo if hechizo != null else rune_data)))
	func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		if rune_data == null or bancal == null or not is_instance_valid(bancal):
			return false
		return bool(bancal.call("reacciona_a_via", Materia.via(Materia.de(hechizo if hechizo != null else rune_data))))
	func carried_element() -> RuneData:
		return null
	func nivel_altura() -> int:
		return 1

## La boca intercepta solo el agua. El resto de hechizos y la jugadora
## conservan el paso libre por esta casilla.
class BocaSurco extends BlancoBancal:
	func acepta_proyectil(elemento: String) -> bool:
		return elemento == "agua" and is_instance_valid(bancal) and not bancal.get("germinado")

var mundo: Variant = null                       ## la maqueta ya montada

var nivel: String = ""

var avisos: Array = []                           ## String: lo que no se pudo leer o montar, con su línea

var _piezas: Dictionary = {}                     ## id -> Pieza

var _orden: Array = []                           ## las piezas en el orden del .txt

var _reglas: Array = []                          ## Dictionary: {nombre, cuando_id, senal, si_id, si_cond, acciones, n, veces, ignoradas}

var _hielos: Dictionary = {}                     ## Vector2i -> s que le quedan a un hielo puesto por una regla

var _azar: Array = []                            ## 1/12: lo que sortearon TODAS las `zona_recolectables` en esta carga: {celda, tipo, nodo, zona}

var _azar_n: int = 0                             ## contador de `rec_azar_N` (único en todo el nivel)

var _flags_al_montar: Array = []                 ## reglas `cuando=flag.…` cuya flag ya estaba puesta al montar: saltan una vez al acabar `iniciar`

var _iniciado: bool = false

var listo: bool = false                         ## `iniciar` terminó: todas las piezas montadas y las reglas conectadas (Niveles espera a esto antes de colocar a la jugadora en una entrada)

var _hud: Label = null

static var REINTENTAR: bool = true               ## interruptor

var _jugador_reintentar: Jugador3D = null

var reintentos: int = 0                           ## veces que se ha reiniciado (pruebas)

const RUTA_PIEZAS_ARTE: String = "res://arte/piezas/"

## 24/11: las piezas del pack Stylized Lost Cave (`lost_*`) viven aparte, fuera de git (arte/lostcave/LEEME.md).
const RUTA_PIEZAS_LOSTCAVE: String = "res://arte/lostcave/piezas/"

const RUTA_PIEZAS_STYLESCAPE: String = "res://arte/stylescape/piezas/"

const MUESTRARIO = preload("res://objetos/muestrario_piezas_3d.gd")

const MECANISMO_RUINAS = preload("res://objetos/trampa_mecanica_ruinas.gd")      # 2/12: pieza `mecanismo`

const RecAzar = preload("res://mundo/recolectables_azar.gd")        # 1/12: la tabla y el sorteo de los recolectables al azar

## 24/10 (Pablo: «la cascada de C2 sin el puente de ruinas»): el canal `-` de la Cueva sigue siendo canal para la simulación (el agua corre por su cajón y cae al
## pozo), pero su PIEZA de ruinas (la losa con barandillas de musgo, que en la cueva se leía como un puente) no se dibuja en `celdas`: el agua corre a ras de suelo,
## saliendo de la pared. Las piezas van por lotes (un MultiMesh por trozo del mapa): se anula la copia de esa casilla (escala 0) sin tocar las demás.
## Se apunta en `piedras_ocultas` (casilla -> true) para que las pruebas lo vean sin leer el MultiMesh (sin GPU no se puede).
static var piedras_ocultas: Dictionary = {}

## 13/12 (Pablo: «que las colisiones que pone el juego sean coherentes con su forma»): `solido=si` en un `decorado` o un `contador`. La pieza frena a la JUGADORA por la PLANTA REAL
## de su modelo a la altura del cuerpo: las casillas finas (0,1 u) que cubre de verdad, no un casco convexo (el arco de los mouros es una U: con cascos se cerraba el hueco de
## delante). Van como puntos a `Terreno3D.jambas` (los mismos de las jambas de las puertas del pack, MS-174). La casilla sigue libre para enemigos, rutas, agua y hechizos: no
## cambia ningún puzle. Vale aunque la pieza caiga entre dos casillas. Lo que no pasa de `ColisionPieza.ALTO_MIN_SOLIDO` se pisa, como en las demás piezas.
const BASE_SOLIDO: float = 0.14          ## un pelo por encima de `ColisionPieza.BANDA_MIN`: los umbrales y las peanas de 0,12 no cuentan

## El musgo de estas piezas sale verde brillante, fuera de la paleta azul de la Cueva: se multiplica el albedo de sus materiales por un tinte azulado (rojo y verde abajo, azul casi igual), así el
## verde pasa a verde-azulado oscuro y la piedra azul apenas cambia. Por material (copia propia de cada superficie), como el apagado del cristal (`BrilloPulso3D`), no con una luz.
const TINTE_MUSGO: Color = Color(0.48, 0.70, 0.95)

## La lámina de agua de la tapa de una terraza (`_levantar_terraza`). Sin luz (unshaded) como la cortina: la Cueva está casi a oscuras y el agua tiene que leerse. El flujo va hacia +Z (el sur, el labio).
const CODIGO_TAPA_TERRAZA: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec3 color_hondo : source_color = vec3(0.12, 0.50, 0.85);     // los de la cortina de AguaRender3D (CODIGO_CORTINA): sin cambio de tono en la unión
uniform vec3 color_claro : source_color = vec3(0.78, 0.95, 1.0);
uniform float vel_caida = 2.4;       // los valores de AguaRender3D (VEL_CAIDA, CAIDA_VETA2…), para que casen con la cortina
uniform float veta2_fuerza = 0.7;
uniform float veta2_vel = 1.5;
uniform float veta3_fuerza = 0.55;
uniform float veta3_vel = 0.8;
uniform float alfa_base = 0.34;
uniform float alfa_veta = 0.50;
uniform float y_labio = 0.0;         // y del mundo del labio y z (hacia el sur) donde empieza la cortina: la lámina sigue el dibujo de la cortina por detrás de ellos
uniform float z_labio = 0.0;
uniform float alto_delantal = 0.10;
uniform float delantal = 0.0;     // 1 = es el delantal vertical: se desvanece de arriba (UV.y 0) a abajo (UV.y 1)

varying vec3 v_pos;

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// El mismo hash entero que la cortina de AguaRender3D: el de `sin` pierde precisión en la GPU y sale a cuadros.
const float HASH_CUANTO = 256.0;
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p * HASH_CUANTO + 0.5)));
	uint h = q.x * 1597334673u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h = h ^ (h >> 16u);
	return float(h >> 8u) * (1.0 / 16777216.0);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// 7.ª pasada (Pablo: «las vetas se cortan a media altura»): ESTA lámina es la MISMA agua que la cortina del renderizador (CODIGO_CORTINA de AguaRender3D), con su misma fórmula, sus mismos
	// ruidos, velocidades, colores y alfas. La cortina usa el eje horizontal `a` (x del mundo aquí: la cascada corre de norte a sur) y la y del mundo, que baja con el tiempo; aquí la y
	// equivalente es la del labio más lo que falta para llegar a él (z_labio − z): el agua que viene por la cornisa es la que luego cae, y el dibujo sigue sin saltos por el labio.
	float a = v_pos.x;
	float y = delantal > 0.5 ? v_pos.y : y_labio + (z_labio - v_pos.z);
	float v1 = smoothstep(0.58, 0.78, ruido(vec2(a * 7.0, y * 0.40 + TIME * vel_caida)));
	float v2 = smoothstep(0.62, 0.80, ruido(vec2(a * 12.0 + 3.7, y * 0.65 + TIME * vel_caida * veta2_vel))) * veta2_fuerza;
	float v3 = smoothstep(0.56, 0.80, ruido(vec2(a * 3.5 + 11.3, y * 0.28 + TIME * vel_caida * veta3_vel))) * veta3_fuerza;
	float vetas = clamp(max(v1, max(v2, v3)) * 0.75 + (v1 + v2 + v3) * 0.15, 0.0, 1.0);
	ALBEDO = mix(color_hondo, color_claro, clamp(vetas * 0.9 + 0.10, 0.0, 1.0));            // 0,10 = el `t * 0,10` de la cortina en lo más alto (t = 1; sin aclarado del labio en la Cueva)
	float alfa = clamp(alfa_base + vetas * alfa_veta, 0.0, 1.0);
	if (delantal > 0.5) {
		// El delantal se apaga hacia abajo (u de 0 a 1 en `alto_delantal` u bajo el labio) mientras la cortina aparece: a1 = 1 − (1−A)^(1−u); la cortina pone a2 = 1 − (1−A)^u y entre las dos suman A justo.
		float u = clamp((y_labio - v_pos.y) / alto_delantal, 0.0, 1.0);
		alfa = 1.0 - pow(1.0 - min(alfa, 0.98), max(1.0 - u, 0.0001));
	}
	ALPHA = alfa;
}
"""

## Opacidad de la cortina de la Cueva (la del renderizador, `CORTINA_ALFA_BASE` 0,34 y `CORTINA_ALFA_VETA` 0,50 en el Bosque) y de la lámina de la cornisa: bastante más opaca, para que a través
## del agua no se vea la junta entre la roca de la terraza y la pared del pozo. Máx. 1,0 en las vetas.
const ALTO_DELANTAL: float = 0.10        ## alto del delantal de la lámina bajo el labio = tramo en el que la cortina del renderizador aparece (se cruzan)

const ALFA_BASE_CUEVA: float = 0.62

const ALFA_VETA_CUEVA: float = 0.38

const PILAR_SOBRE_TERRAZA: float = 1.5      ## cuánto sobresale un pilar por encima del fondo del canal (u)

const ESPUMA_ATRAS: float = 0.45             ## cuánto se mete la espuma bajo el labio (hacia la roca), para tapar el borde claro de la superficie del pozo (la «pastilla»)

const ESPUMA_SOBRE: float = 0.12            ## y cuánto sube sobre la superficie del pozo

const ESPUMA_LARGO: float = 1.3            ## hasta dónde llega la franja de espuma por el pozo, desde la cortina (u)

## La espuma al pie de una cortina (`_levantar_terraza`): una franja blanca OPACA pegada a la caída, hecha de burbujas que respiran, y aros que se abren por el pozo. UV.x a lo ancho, UV.y = 0 en la cortina y 1 al fondo.
const CODIGO_ESPUMA_PIE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

varying vec3 v_pos;

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

const float HASH_CUANTO = 256.0;
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p * HASH_CUANTO + 0.5)));
	uint h = q.x * 1597334673u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h = h ^ (h >> 16u);
	return float(h >> 8u) * (1.0 / 16777216.0);
}

// x = distancia al borde de la burbuja más cercana, y = su id.
vec2 voronoi(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash(ip + g), hash(ip + g + 7.7));
			o = 0.5 + 0.45 * sin(TIME * (0.8 + o * 1.4) + 6.2831 * o);
			float d = length(g + o - fp);
			if (d < d1) {
				d1 = d;
				id = hash(ip + g + 3.1);
			}
		}
	}
	return vec2(d1, id);
}

void fragment() {
	float d = UV.y;
	float lateral = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	// Franja sólida junto a la caída y burbujas que se ralean hacia fuera.
	vec2 v = voronoi(v_pos.xz * 4.2);
	float burbuja = 1.0 - smoothstep(0.20, 0.34, v.x);
	float solida = 1.0 - smoothstep(0.10, 0.34, d + (v.y - 0.5) * 0.18);
	float ralo = (1.0 - smoothstep(0.25, 1.0, d)) * (0.35 + 0.65 * v.y);
	float espuma = clamp(solida + burbuja * ralo * 1.4, 0.0, 1.0);
	// Aros que salen de la caída y se abren por el pozo.
	float r = fract(d * 2.2 - TIME * 0.45);
	float aro = smoothstep(0.0, 0.05, r) * (1.0 - smoothstep(0.05, 0.14, r)) * (1.0 - smoothstep(0.1, 0.9, d));
	float a = clamp(espuma + aro * 0.55, 0.0, 1.0) * lateral;
	ALBEDO = mix(vec3(0.78, 0.92, 1.0), vec3(1.0), espuma);
	ALPHA = a * (1.0 - smoothstep(0.82, 1.0, d));
}
"""

## 15/12 (pruebas de física): circuitos de placas. Un pulsador con `salida=<compuerta>` entra en el circuito de esa compuerta, que abre cuando hay
## `minimo` entradas activas (por defecto, todas). `memoria=si` la deja abierta; `demora=<s>` retrasa el cierre. Sin `salida`, nada cambia.
var _circuitos: Array = []
