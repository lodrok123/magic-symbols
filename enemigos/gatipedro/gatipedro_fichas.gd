class_name GatipedroFichas
extends RefCounted
## Datos puros del Gatipedro (docs/conceptos/gatipedro/FICHA.md y Eventos_30fps.csv). Todo a 30 fotogramas por segundo; los fotogramas son
## inclusivos y empiezan en 1, como en el CSV. Los valores de juego son PROPUESTAS de prueba: se afinan aquí.

const FPS: int = 30
const RUTA_META: String = "res://arte/modelos/gatipedro_clips.json"     ## lo escribe quien hace el GLB; si no existe, reserva
static var ruta_meta: String = RUTA_META          ## se puede apuntar a otro fichero antes de la primera lectura

## secuencia -> {clip, total, bucle: [desde, hasta] o [], poses: [[nombre, inicio, fin, evento], ...]}.
## La marcha no trae fotogramas en el CSV: sus seis poses reparten por igual el ciclo (ver `marcha()`).
const SECUENCIAS: Dictionary = {
	"marcha": {"clip": "Marcha5", "total": 48, "bucle": [1, 48], "poses": [
		["Extiende", 1, 8, "extiende"], ["Planta", 9, 16, "planta"], ["Carga", 17, 24, "carga"],
		["Avanza", 25, 32, "avanza"], ["Recoge", 33, 40, "recoge"], ["Retrae", 41, 48, "retrae"]]},
	"dormido": {"clip": "Dormido", "total": 90, "bucle": [61, 90], "poses": [
		["Párpados pesados", 1, 15, "parpados"], ["Cabeceo", 16, 30, "cabeceo"], ["Extensión", 31, 45, "extension"],
		["Apoyo", 46, 60, "apoyo"], ["Inspiración", 61, 75, "inspiracion"], ["Espiración", 76, 90, "espiracion"]]},
	"sal": {"clip": "Sal", "total": 48, "bucle": [], "poses": [
		["Olfateo", 1, 8, "olfateo"], ["Lametón", 9, 12, "lameton"], ["Sobresalto", 13, 18, "sobresalto"],
		["Giro a la izquierda", 19, 28, "giro_izquierda"], ["Giro a la derecha", 29, 38, "giro_derecha"], ["Mueca", 39, 48, "mueca"]]},
	"ronroneo": {"clip": "Ronroneo", "total": 72, "bucle": [37, 72], "poses": [
		["Se relame", 1, 12, "relame"], ["Se sienta", 13, 24, "sienta"], ["Acomoda la cola", 25, 36, "cola"],
		["Inspira", 37, 48, "inspira"], ["Ronronea", 49, 60, "ronronea"], ["Espira", 61, 72, "espira"]]},
	"susto": {"clip": "Susto", "total": 36, "bucle": [], "poses": [
		["Paseo", 1, 4, "paseo"], ["Chispa", 5, 8, "chispa"], ["Compresión", 9, 12, "compresion"],
		["Salto vertical", 13, 23, "salto"], ["Aterrizaje", 24, 29, "aterrizaje"], ["Huida", 30, 36, "arranque"]]},
	"goteo": {"clip": "Goteo", "total": 60, "bucle": [31, 60], "poses": [
		["Fija la mirada", 1, 15, "fija"], ["Inclina la cabeza", 16, 30, "inclina"], ["Forma la gota", 31, 40, "forma_gota"],
		["Goteo", 41, 48, "gota_cae"], ["Impacto", 49, 54, "gota_impacto"], ["Resonancia", 55, 60, "resonancia"]]},
	"lenguetazo": {"clip": "Lenguetazo", "total": 18, "bucle": [], "poses": [
		["Apunta", 1, 4, "apunta"], ["Se agazapa", 5, 7, "agazapa"], ["Proyección", 8, 10, "proyeccion"],
		["Impacto", 11, 12, "contacto"], ["Retroceso", 13, 16, "retroceso"], ["Recuperación", 17, 18, "recuperacion"]]},
	"estornudo": {"clip": "Estornudo", "total": 45, "bucle": [], "poses": [
		["Cosquilleo", 1, 8, "cosquilleo"], ["Inspiración", 9, 18, "inspira"], ["Sacudida", 19, 23, "sacudida"],
		["Estornudo", 24, 32, "emite"], ["Extinción", 33, 38, "extingue"], ["Alivio", 39, 45, "alivio"]]},
	"pesadilla": {"clip": "Pesadilla", "total": 54, "bucle": [], "poses": [
		["Alerta", 1, 8, "alerta"], ["Cierra los ojos", 9, 16, "cierra_ojos"], ["Eriza el pelo", 17, 24, "eriza"],
		["Desdoblamiento", 25, 34, "desdobla"], ["Separación", 35, 42, "separa"], ["Fuga opuesta", 43, 54, "fuga"]]},
	# Los cuatro clips extra (sin lámina).
	"alerta": {"clip": "Alerta", "total": 60, "bucle": [1, 60], "poses": [["Reposo alerta", 1, 60, "alerta"]]},
	"despertar": {"clip": "Despertar", "total": 20, "bucle": [], "poses": [["Despertar brusco", 1, 20, "despertar"]]},
	"giro180": {"clip": "Giro180", "total": 18, "bucle": [], "poses": [["Media vuelta", 1, 18, "giro"]]},
	"capturado": {"clip": "Capturado", "total": 30, "bucle": [], "poses": [["Forcejeo", 1, 30, "capturado"]]},
}

## Clip del lince que hace de cada clip nuevo mientras no exista `gatipedro.glb` (las duraciones mandan las de la ficha).
const CLIPS_RESERVA: Dictionary = {
	"Marcha5": "Walk", "Dormido": "Idle_2_HeadLow", "Sal": "Idle_HitReact2", "Ronroneo": "Idle_2", "Susto": "Gallop_Jump",
	"Goteo": "Idle_2_HeadLow", "Lenguetazo": "Attack", "Estornudo": "Idle_HitReact1", "Pesadilla": "Idle_2", "Alerta": "Idle",
	"Despertar": "Idle_HitReact1", "Giro180": "Walk", "Capturado": "Idle_HitReact1",
}

# --- La marcha de cinco apoyos: avance por ciclo (reserva) ---
const AVANCE_CICLO: float = 0.7                  ## u que avanza por ciclo si no hay clips_meta.json (≈ 0,44 u/s con 48 fotogramas)
const REPARTO_AVANCE: Array = [0.05, 0.05, 0.30, 0.40, 0.15, 0.05]   ## parte del ciclo que se avanza en cada una de las seis poses

# --- Miedo ---
## Bandas: el tope de cada una. 0 curiosidad · 1 alerta y retroceso · 2 defensa · 3 engaño o huida · 4 pánico.
const BANDAS_MIEDO: Array = [20.0, 40.0, 65.0, 85.0, 100.0]
const BANDA_CURIOSA: int = 0
const BANDA_ALERTA: int = 1
const BANDA_DEFENSA: int = 2
const BANDA_HUIDA: int = 3
const BANDA_PANICO: int = 4
const SUMAS_MIEDO: Dictionary = {
	"detectar_mid": 10.0, "mid_deprisa": 15.0, "mid_glifo": 10.0, "llama_pequena": 30.0, "sal": 35.0,
	"muro_fuego": 60.0, "impacto_directo": 90.0, "acorralado": 20.0,
}
const BAJADA_A_SALVO: float = 5.0                ## por segundo
const BAJADA_ESCONDIDO: float = 12.0             ## por segundo (no se suman)

# --- Orden de interrupción (gana el número mayor) ---
const PRIORIDADES: Dictionary = {
	"captura": 100, "fuego": 95, "sal": 90, "susto": 85, "pesadilla": 80, "huida": 75, "estornudo": 65, "lenguetazo": 60, "goteo": 50,
	"alimentacion": 30, "ronroneo": 20, "despertar": 11, "sueno": 10, "giro": 5,
}

# --- Necesidades (iniciales y ritmos por segundo) ---
const HAMBRE_INICIAL: float = 40.0
const SOMNOLENCIA_INICIAL: float = 20.0
const MIEDO_INICIAL: float = 0.0
const AGUA_INICIAL: float = 60.0
const ONIRICA_INICIAL: float = 0.0
const HAMBRE_POR_S: float = 0.6
const SOMNOLENCIA_POR_S: float = 0.4             ## despierto
const SOMNOLENCIA_DORMIDO_POR_S: float = -0.5     ## una siesta larga (de 75 a 15 son dos minutos)
const SOMNOLENCIA_RONRONEO_POR_S: float = 4.0
const AGUA_RECARGA_POR_S: float = 8.0            ## pisando agua o suelo mojado
const HAMBRE_SACIADO: float = 15.0               ## por debajo ronronea (zona segura)
const HAMBRE_ACECHO: float = 50.0                ## desde aquí busca a Mid (la acecha y le gotea)
const MIEDO_MAX_ACECHO: float = 21.0             ## por debajo de este miedo acecha
const GOTEO_MIEDO_MAXIMO: float = 41.0
const GOTEO_FUERA_S: float = 1.0                 ## Mid fuera del radio más de esto: se corta
const GOTEO_MAXIMO_BUCLE: float = 5.0            ## s desde los que la vuelta en curso es la última (acaba en GOTEO_MAXIMO)

# --- Somnolencia de Mid ---
const MID_BOSTEZA: float = 25.0
const MID_LENTA: float = 50.0
const MID_LENTA_X: float = 0.75
const MID_PARPADOS: float = 75.0
const MID_DUERME: float = 100.0
const MID_AL_DESPERTAR: float = 40.0
const MID_DECAE_POR_S: float = 10.0

# --- Lengüetazo y estornudo (geometría) ---
const LENGUETAZO_MEDIO_ANCHO: float = 0.45       ## u del eje dentro de las que alcanza
const LENGUETAZO_CALOR_CASILLAS: int = 1         ## fuego así de cerca del recorrido: miedo
const ESTORNUDO_MOJA_MID_S: float = 4.0

# --- Falsa pesadilla ---
const PESADILLA_SEPARACION_GRADOS: float = 90.0  ## las dos huidas, como mínimo así de separadas
const PESADILLA_VEL: float = 2.6
const PESADILLA_ALFA: float = 0.96                ## opacidad de la copia mientras dura…
const PESADILLA_ATENUA_S: float = 1.0            ## …y en el último segundo se desvanece

# --- Sal ---
const LENGUA_APOYO_U: float = 0.55               ## cuánto adelanta la punta de la lengua al andar

const SAL_PROBAR_DIST: float = 7.0               ## solo se acerca a probar sal nueva con Mid así de cerca (o a la vista)
const DIST_FRENAZO_SAL: float = 1.3              ## huyendo, sal conocida así de cerca: frenazo
const FRENAZO_S: float = 0.33                    ## lo que dura (las poses de la mueca)
const T_ACORRALADO_ESTORNUDO: float = 0.6        ## plantado antes de estornudar la sal (la ventana para verlo acorralado)
const FUGA_S: float = 4.0                        ## s corriendo hacia la salida que acaba de abrir

# --- Histéresis (27/12: nada puede alternar fotograma a fotograma) ---
const HIST_VISTA: float = 1.0                    ## u de margen para dejar de verla
const HIST_PARADA: float = 1.0                   ## u de más para pararse a mirar (arranca a DIST_SIN_PARADA)
const HIST_RETROCESO: float = 0.6
const HIST_ACECHO: float = 0.6
const HIST_ACORRALADO: float = 0.5
const HUIDA_MINIMA_S: float = 0.8                ## no se calma antes
const VIGILA_MINIMA_S: float = 0.5               ## no vuelve a huir de verla antes
const RUMBO_MINIMO_S: float = 0.3                ## el rumbo de huida elegido se mantiene al menos esto
const ATASCO_U: float = 0.9                   ## huyendo, si en ATASCO_S no sale de este radio, está en un callejón
const ATASCO_S: float = 0.8
const PLANTADO_S: float = 1.0                 ## cada cuánto vuelve a mirar si ya hay salida
const BLOQUEO_S: float = 0.5                     ## sin por dónde tirar: plantado esto antes de volver a probar

# --- Coste (lo caro se repite a intervalos) ---
const PERCEPCION_S: float = 0.1                  ## búsqueda de salida (acorralado)
const CACHE_RUTA_S: float = 0.5                  ## ruta por casillas y jaula más cercana

# --- Hambre, alimentación y agua ---
const ALIMENTO_DIST_MID: float = 3.0             ## Mid dormida así de cerca: va a alimentarse
const ALIMENTO_PASO: float = 1.3                 ## «a un paso»
const ALIMENTO_S: float = 2.5
const ALIMENTO_MINIMO_S: float = 0.8             ## comido menos que esto (la despertaron), no aprovecha
const ALIMENTO_HAMBRE: float = -60.0
const ALIMENTO_ONIRICA: float = 50.0
const CONFIADO_S: float = 30.0                   ## s tras comer en los que tener a Mid cerca no le alarma
const VEL_ALIMENTO: float = 1.2
const AGUA_SEDIENTO: float = 30.0
const AGUA_HARTO: float = 90.0
const AGUA_BEBIENDO_POR_S: float = 20.0

# --- Rastro ---
const RASTRO_LENGUA_S: float = 8.0
const RASTRO_HUELLA_S: float = 6.0               ## en seco (casi no se ven)
const RASTRO_MOJADA_S: float = 11.0              ## al salir del agua: nítidas y duran más
const RASTRO_CADA_U: float = 0.45                ## fuera de la marcha, una huella cada tanto
const RASTRO_PASOS_MOJADOS: int = 6
const SOMNOLENCIA_DORMIR: float = 70.0
const SOMNOLENCIA_DESPIERTA: float = 15.0        ## por debajo se despierta solo
const SOMNOLENCIA_AL_DESPERTAR: float = 30.0     ## lo que pierde si lo despiertan
const MIEDO_MAX_DORMIR: float = 20.0
const MIEDO_AL_DESPERTAR: float = 25.0           ## suelo de miedo al despertar de golpe (alerta)

# --- Percepción y distancias (u; la casilla mide 2,3) ---
const DIST_ESPACIO: float = 2.5                  ## curioso: no deja que Mid se le eche encima
const DIST_RETROCESO: float = 4.5                ## alerta: retrocede si Mid está más cerca
const DIST_ACORRALADO: float = 3.0               ## con Mid más cerca y sin rumbo para alejarse, está acorralado
const PASO_JUNTO_A_MID: float = 2.4              ## huyendo, correr en el sitio: no cuenta como camino una casilla más cerca de Mid que esto
## MS-1140 (31/12): para darlo por ACORRALADO, Mid solo tapa lo que ocupa de verdad: la casilla cuyo centro le queda a menos de esto. Con 1,5 u tapa un pasillo o un hueco de una casilla,
## pero en un rincón abierto no cierra de lejos las dos salidas (las dos a la vez quedan como poco a 1,63 u de ella): solo la pared, el agua, la sal seca y lo sólido cierran casillas.
const PASO_TAPADO: float = 1.5
const HIST_TAPADO: float = 0.2                   ## ya acorralado, se suelta con este margen (sin parpadeo en el borde)
const DIST_APARTARSE: float = 2.4                ## tranquilo: si Mid se le viene encima, desde aquí se hace a un lado (sin susto ni huida)
const VEL_APARTARSE_MAX: float = 2.4             ## u/s como mucho al apartarse (Mid andando 1,6)
const DIST_SALIDA: float = 5.75                  ## salir es llegar a una casilla así de lejos de ella…
const PASOS_SALIDA: int = 6                      ## …en estos pasos de casilla como mucho
const DIST_AMENAZA: float = 6.0                 ## más lejos (o sin verla) está a salvo
const DIST_ESCONDIDO: float = 5.0                ## sin línea de visión y más lejos que esto: escondido
const VEL_MID_DEPRISA: float = 2.0               ## u/s de acercamiento que cuenta como «deprisa» (andar 1,1; correr 3,0)
const VEL_MID_TELEPORTE: float = 12.0            ## por encima no es correr: es que la han recolocado
const T_OLVIDO_ENCUENTRO: float = 6.0            ## s sin verla tras los que un nuevo encuentro vuelve a sumar
const DIST_LLAMA_CERCA: float = 2.8
const DIST_LLAMA_LEJOS: float = 5.75
const CASILLAS_MURO_FUEGO: int = 3               ## casillas ardiendo cerca que ya son fuego intenso
const DIST_OIDO_CARRERA: float = 5.0             ## dormido: Mid corriendo dentro de esto lo despierta
const DIST_OIDO_PASO: float = 3.0                ## dormido: Mid andando dentro de esto mueve una oreja
const DIST_OIDO_HECHIZO: float = 8.0
const RUIDO_FRACCION_INTENSA: float = 0.6        ## un ruido del mundo es intenso dentro de esta fracción de su alcance

# --- Captura ---
const DIST_CAPTURA: float = 1.9                  ## «a un paso»
const T_VULNERABLE_SAL: float = 1.0

# --- Habilidades (segunda tanda: las cifras ya están) ---
const DIST_ACECHO: float = 2.5
const GOTEO_RADIO: float = 2.5
const GOTEO_PREPARACION: float = 1.0
const GOTEO_POR_GOTA: float = 1.0
const GOTEO_MAXIMO: float = 6.0
const GOTEO_RECARGA: float = 8.0
const GOTEO_COSTE_AGUA: float = 8.0
const GOTEO_SOMNOLENCIA_MID: float = 20.0
const LENGUETAZO_ALCANCE: float = 2.0
const LENGUETAZO_CORTE: float = 0.4
const LENGUETAZO_RECARGA: float = 4.0
const ESTORNUDO_ALCANCE: float = 3.0
const ESTORNUDO_CONO_GRADOS: float = 35.0
const ESTORNUDO_COSTE_AGUA: float = 30.0
const ESTORNUDO_MIEDO_MAXIMO: float = 65.0
const ESTORNUDO_SIN_IMPACTO_S: float = 3.0       ## «sin impacto reciente»
const ESTORNUDO_RECARGA: float = 6.0
const PESADILLA_MIEDO_MINIMO: float = 65.0
const PESADILLA_COSTE_ONIRICA: float = 50.0
const PESADILLA_COPIA_S: float = 4.0
const PESADILLA_RECARGA: float = 15.0
const PESADILLA_RUTAS: int = 2
const SOMNOLENCIA_MID_UMBRALES: Array = [25, 50, 75, 100]
const SUENO_MID_S: float = 2.0

static var _meta: Dictionary = {}
static var _meta_leida: bool = false


## La punta del cuerno respecto al hueso `Head` según el meta (`punta_cuerno` o `cuerno.punta_local_a_Head_blender`); null si no viene.
static func punta_cuerno() -> Variant:
	if not FileAccess.file_exists(ruta_meta):
		return null
	var raiz: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_meta))
	if not (raiz is Dictionary):
		return null
	var v: Variant = (raiz as Dictionary).get("punta_cuerno")
	if not (v is Array) and (raiz as Dictionary).get("cuerno") is Dictionary:
		v = ((raiz as Dictionary)["cuerno"] as Dictionary).get("punta_local_a_Head_blender")
	if v is Array and (v as Array).size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return null


static func banda_de(miedo: float) -> int:
	for i in range(BANDAS_MIEDO.size()):
		if miedo <= float(BANDAS_MIEDO[i]):
			return i
	return BANDA_PANICO


static func prioridad(accion: String) -> int:
	return int(PRIORIDADES.get(accion, 0))


## La ficha de una secuencia con sus poses como diccionarios {n, nombre, ini, fin, ev}. La marcha toma su duración de clips_meta.json si está.
static func secuencia(nombre: String) -> Dictionary:
	if not SECUENCIAS.has(nombre):
		return {}
	var s: Dictionary = SECUENCIAS[nombre]
	var total: int = int(s["total"])
	var bucle: Array = (s["bucle"] as Array).duplicate()
	var crudas: Array = s["poses"]
	var poses: Array = []
	if nombre == "marcha":
		total = int(marcha()["total"])
		bucle = [1, total]
	for i in range(crudas.size()):
		var p: Array = crudas[i]
		var ini: int = int(p[1])
		var fin: int = int(p[2])
		if nombre == "marcha":
			ini = total * i / crudas.size() + 1
			fin = total * (i + 1) / crudas.size()
		poses.append({"n": i + 1, "nombre": String(p[0]), "ini": ini, "fin": fin, "ev": String(p[3])})
	return {"clip": String(s["clip"]), "total": total, "bucle": bucle, "poses": poses}


## {total (fotogramas), curva (avance acumulado 0..1, muestras a intervalos iguales), avance (u por ciclo, en unidades del mundo)}.
## Lee `clips_meta.json` si existe; admite la entrada «Marcha5» en la raíz o bajo «clips», con «fotogramas»/«frames»/«total», una curva
## «curva_avance»/«avance» y, si viene, «avance_total»/«distancia». Lo que falte, de reserva.
static func marcha() -> Dictionary:
	if _meta_leida:
		return _meta
	_meta_leida = true
	var total: int = int((SECUENCIAS["marcha"] as Dictionary)["total"])
	var curva: PackedFloat32Array = PackedFloat32Array()
	var avance: float = AVANCE_CICLO
	var del_modelo: bool = false       # la distancia viene de Blender, ya pasada a unidades del juego (con el gato a `escala_ref`)
	var escala_ref: float = 0.0        # `u_juego_por_u_modelo` del meta: la escala del gato con la que está medida la distancia
	if FileAccess.file_exists(ruta_meta):
		var raiz: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_meta))
		if raiz is Dictionary:
			var d: Dictionary = raiz
			if d.get("clips") is Dictionary:
				d = d["clips"]
			if d.get("Marcha5") is Dictionary:
				var m: Dictionary = d["Marcha5"]
				for clave in ["fotogramas", "frames", "total"]:
					if m.has(clave) and (m[clave] is float or m[clave] is int) and int(m[clave]) >= 6:
						total = int(m[clave])
						break
				for clave in ["curva_avance", "avance"]:
					if m.get(clave) is Array and (m[clave] as Array).size() >= 2:
						curva = _normalizar(m[clave])
						break
				# `paso_u_juego` ya viene en unidades del mundo (con el gato a escala 1); `paso_u_modelo`, en las de Blender.
				for clave in ["paso_u_juego", "avance_total", "distancia"]:
					if m.has(clave) and (m[clave] is float or m[clave] is int) and float(m[clave]) > 0.01:
						avance = float(m[clave])
						del_modelo = true
						break
				var u: Variant = (raiz as Dictionary).get("u_juego_por_u_modelo")
				if u is float:
					escala_ref = float(u)
				if not del_modelo and m.get("paso_u_modelo") is float and u is float:
					avance = float(m["paso_u_modelo"]) * float(u)
					del_modelo = true
				# Con tantas muestras como fotogramas, el último repite el primero: el ciclo dura un fotograma menos.
				if curva.size() == total:
					total -= 1
	if curva.is_empty():
		var suma: float = 0.0
		curva.append(0.0)
		for parte in REPARTO_AVANCE:
			suma += float(parte)
			curva.append(suma)
	_meta = {"total": total, "curva": curva, "avance": avance, "del_modelo": del_modelo, "escala_ref": escala_ref}
	return _meta


static func _normalizar(valores: Array) -> PackedFloat32Array:
	var r: PackedFloat32Array = PackedFloat32Array()
	var v0: float = float(valores[0])
	var rango: float = float(valores[valores.size() - 1]) - v0
	if rango <= 0.0001:
		return r
	var mayor: float = 0.0
	for v in valores:
		mayor = maxf(mayor, clampf((float(v) - v0) / rango, 0.0, 1.0))    # la curva nunca retrocede
		r.append(mayor)
	return r


## Avance acumulado (u) a los `t` s de marcha, contando los ciclos enteros.
static func avance_marcha(t: float) -> float:
	var m: Dictionary = marcha()
	var ciclo: float = float(int(m["total"])) / FPS
	var curva: PackedFloat32Array = m["curva"]
	var vueltas: float = floorf(t / ciclo)
	var x: float = (t / ciclo - vueltas) * float(curva.size() - 1)
	var i: int = clampi(int(x), 0, curva.size() - 2)
	return (vueltas + lerpf(curva[i], curva[i + 1], x - float(i))) * float(m["avance"])
