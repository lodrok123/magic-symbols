## ReaccionesSuelo3D · qué le hace cada elemento al ESTADO del suelo (mojada, helada, quemada) cuando impacta (21/10, Juego). Sin nodos, sin hechizos.
##
## Por qué existe: los impactos de agua, hielo y fuego sobre una casilla de SUELO solo pintaban la imagen de estado de la maqueta
## (`_img_estado`, `_impacto_en_suelo`); `Terreno3D.estados` no se enteraba, así que las condiciones de puzle
## `casilla(x,y).mojada|helada|quemada` no se cumplían nunca jugando (diario 240). Aquí el Juego escribe el estado, con
## la tabla `EstadosSuelo3D.TRANSICIONES` (que es la regla de `_impacto_en_suelo` hecha datos). B2 (21/10): la imagen de la maqueta se retiró;
## el suelo, la hierba y el agua se dibujan leyendo ESTE estado (`Mundo3D.textura_estados()`), así que ya no hay dos fuentes que pudieran contradecirse.
##
## UN SOLO PUNTO DE ENTRADA: `Mundo3D.aplicar_accion` reparte cada acción al agua (`ReaccionesAgua3D`) y a esto. Lo llama `Lanzador3D.al_impactar`,
## por donde pasa todo impacto de un hechizo (su casilla, un muro o un corro). Ningún hechizo escribe estados por su cuenta.
##
## QUÉ CASILLAS. Las mismas tres ramas que `PruebaTest2._al_impactar` (la maqueta, del Pipeline, no se toca):
##   agua    no hace nada aquí: el hielo sobre agua lo pone `Terreno3D.poner_helada` y el agua de la simulación se lleva su propia lógica;
##   hierba  no hace nada AQUÍ al impactar: lo suyo (prender, brotar, apagar) es un autómata de la maqueta (`_hf`); su resultado «quemada» se
##           copia después con `sincronizar_hierba`, que sigue a la maqueta fotograma a fotograma (así, si el agua apaga la hierba, el estado no
##           se queda con un «quemada» que ya no se ve);
##   suelo   `EstadosSuelo3D.aplicar`. Una casilla bloqueada (algo encima) no recibe nada, como en la maqueta.
## La clasificación la contesta quien conoce la maqueta (`Lanzador3D.configurar` pone `clasificar`); sin ella, un respaldo por letras.
class_name ReaccionesSuelo3D
extends RefCounted

## Qué acción del estado es cada elemento. Agua, hielo y fuego son los canales de siempre (`_impacto_en_suelo`). 6/11 (bloque B3) el viento «sopla» (limpia), la tierra deja «escombro» y el
## rayo «descarga» (electrifica lo mojado): cada una tiene sus filas en `EstadosSuelo3D.TRANSICIONES`.
const ACCION_DE: Dictionary = {"agua": "agua", "hielo": "frio", "fuego": "calor", "viento": "sopla", "tierra": "escombro", "rayo": "descarga", "magma": "magma", "naturaleza": "brota"}
## 6/11 (R1) MAGMA y NATURALEZA. Magma = «calor» y, si la casilla está mojada o es agua, deja COSTRA (escombro 6 s + vapor); prende hierba y madera como el fuego (`REACCION_MATERIAL`, `puede_prender`).
## Naturaleza = «brota»: en tierra/arena MOJADA germina (material → hierba, sigue mojada); en hierba brota (autómata de la maqueta, `prever_hierba`); en roca, agua o tierra seca no hace nada.
## Cada una es una FILA de `EstadosSuelo3D.TRANSICIONES` (acciones «magma» y «brota»), no un `if`.

## R1 · LEGIBLE (Pablo, 6/11): un impacto NO pinta todo el escenario. Máximo de casillas que marca UN impacto por elemento, las más cercanas al punto primero (`casillas_de_impacto`).
## Un impacto sin radio (lo habitual: un proyectil) marca una sola. Los topes GLOBALES por estado están en `EstadosSuelo3D.MAX_CASILLAS_VIVAS`.
const MAX_BROTES_HECHIZO: int = 6
const MAX_CASILLAS_POR_IMPACTO: Dictionary = {"agua": 9, "hielo": 9, "fuego": 4, "magma": 4, "naturaleza": MAX_BROTES_HECHIZO, "rayo": 4, "viento": 9, "tierra": 4}
## B3: acciones que también alcanzan a la casilla de HIERBA (el resto es del autómata de la maqueta). El escombro es solo un estado: no toca la hierba, pero la tierra cae también sobre ella.
const ACCIONES_EN_HIERBA: PackedStringArray = ["escombro"]
## Fases de la hierba de la maqueta (`PruebaTest2.Fase`; no tiene class_name, como en bosque_01_3d.gd).
const FASE_ARDIENDO: int = 3
const FASE_CENIZAS: int = 4
## El shader del suelo pinta «quemado» cuando el canal R pasa de 0,5 (`smoothstep(0.5 - dureza, 0.5 + dureza, e.r)`): la hierba cuenta como
## quemada exactamente desde que se VE quemada, ni antes ni después.
const UMBRAL_QUEMADA: float = 0.5
## 27/10: s que una casilla de HIERBA queda «mojada» tras el agua (= `Hierba3D.MOJADA_S` y `PruebaTest2.T_MOJADA_S`: lo que la hierba se ve mojada y tarda en poder prender).
const HIERBA_MOJADA_S: float = 8.0

## Callable(c: Vector2i) -> String: «agua» | «hierba» | «suelo» | «» (no recibe nada). Lo pone Lanzador3D.configurar.
static var clasificar: Callable = Callable()

## 28/10 · A2: Callable(elemento: String, c: Vector2i) -> String con lo que ese elemento le haría a la HIERBA de la casilla (la regla de la maqueta, `prever_hierba`). Lo pone Lanzador3D.configurar.
static var prever_hierba: Callable = Callable()

## Casillas cuyo «quemada» puso `sincronizar_hierba` (solo esas puede quitar: lo que ponga otro no lo toca).
static var _hierba_mia: Dictionary = {}


## De qué clase es la casilla para los estados del suelo.
static func clase_de(c: Vector2i) -> String:
	if clasificar.is_valid():
		return String(clasificar.call(c))
	# Respaldo sin maqueta (pruebas con un terreno suelto): por letras, sin saber de hierba.
	if not Terreno3D.hay_mundo():
		return ""
	var l: String = Terreno3D.letra_de(c)
	if l == "~" or l == "b":
		return "agua"
	if Terreno3D.bloqueada(c):
		return ""
	return "suelo"


## R1: las casillas que marca un impacto de `elemento` en `punto` con `radio` (m; 0 = solo la del punto): las que caen dentro del radio, de la más cercana a la más lejana, hasta
## `MAX_CASILLAS_POR_IMPACTO`. La previsión debe pedir ESTA lista (y no su propio círculo) para no prometer casillas que el tope recorta.
static func casillas_de_impacto(elemento: String, punto: Vector3, radio: float = 0.0) -> Array:
	var centro: Vector2i = Terreno3D.celda_de(punto)
	var res: Array = []
	if not Terreno3D.en_mapa(centro):
		return res
	var tope: int = int(MAX_CASILLAS_POR_IMPACTO.get(elemento, 1))
	if radio <= 0.0 or tope <= 1:
		return [centro]
	var lado: float = maxf(Terreno3D.centro_de(Vector2i(1, 0)).distance_to(Terreno3D.centro_de(Vector2i(0, 0))), 0.01)
	var n: int = int(ceil(radio / lado))
	var cand: Array = []
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var q: Vector2i = centro + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(q):
				continue
			var p: Vector3 = Terreno3D.centro_de(q)
			var d: float = Vector2(p.x - punto.x, p.z - punto.z).length()
			if q == centro or d <= radio:
				cand.append([d if q != centro else -1.0, q])
	cand.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	for i in range(mini(tope, cand.size())):
		res.append(cand[i][1])
	return res


## Aplica un impacto al estado del suelo. Devuelve lo que devolvió `EstadosSuelo3D.aplicar` ({cambio, efecto}) de la primera casilla que cambió (o la primera) más `casillas` (cuántas cambiaron),
## o {} si no tocaba nada. Con `radio` marca hasta `MAX_CASILLAS_POR_IMPACTO` casillas (`casillas_de_impacto`). Un chorro que dura (`duracion` > 0) no es un impacto por casilla y no hace nada.
static func aplicar(a: AccionElemental) -> Dictionary:
	if EstadosSuelo3D.interacciones and not a.toca_suelo:
		return {}
	var accion: String = String(ACCION_DE.get(a.elemento, ""))
	if accion == "" or a.duracion > 0.0:
		return {}
	var primera: Dictionary = {}
	var cambiaron: int = 0
	var origen := Terreno3D.celda_de(a.punto)
	var arrastra := accion=="sopla" and Terreno3D.estados.tiene(origen,EstadosSuelo3D.ASCUAS) and clase_de(origen)=="suelo" and Terreno3D.altura_en(origen)==0 and not Terreno3D.estados.tiene(origen,EstadosSuelo3D.HELADA)
	for c in casillas_de_impacto(a.elemento, a.punto, a.radio):
		var r: Dictionary = _aplicar_celda(accion, c, a.factor_sintesis)
		if r.is_empty():
			continue
		if bool(r.get("cambio", false)):
			cambiaron += 1
			if primera.is_empty() or not bool(primera.get("cambio", false)):
				primera = r
		elif primera.is_empty():
			primera = r
	if not primera.is_empty():
		primera = primera.duplicate()
		primera["casillas"] = cambiaron
		# Una sola brasa al final del impacto. Nunca vuelve a entrar en el barrido.
		var plano := Vector2(a.direccion.x,a.direccion.z)
		if arrastra and plano.is_finite() and not plano.is_zero_approx():
			var paso := Vector2i(int(signf(plano.x)),0) if absf(plano.x)>=absf(plano.y) else Vector2i(0,int(signf(plano.y)))
			var destino := origen+paso
			var e := Terreno3D.estados
			if Terreno3D.en_mapa(destino) and clase_de(destino)=="suelo" and Terreno3D.altura_en(destino)==0 and not Terreno3D.bloqueada(destino):
				if e.tiene(destino,EstadosSuelo3D.MOJADA) or e.tiene(destino,EstadosSuelo3D.HELADA) or e.tiene(destino,EstadosSuelo3D.ZARZAS) or e.tiene(destino,EstadosSuelo3D.ESCOMBRO):
					e.aplicar(destino,"calor")
				else:
					e.mantener(destino,EstadosSuelo3D.ASCUAS)
				primera["brasa"] = destino
	return primera


## Para puzles y bancos que encadenan runas en un mismo punto. Cada paso
## consulta la misma previsión que la interfaz antes de modificar el suelo.
static func encadenar(c: Vector2i, fuentes: Array, direccion: Vector3 = Vector3.ZERO) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = []
	if not Terreno3D.en_mapa(c):
		return pasos
	for fuente in fuentes:
		var elemento := Materia.via(Materia.de(fuente))
		if not ACCION_DE.has(elemento):
			continue
		var aviso := prever(elemento,c)
		var accion := AccionElemental.nueva(elemento,Terreno3D.centro_de(c))
		accion.direccion = direccion
		var resultado := aplicar(accion)
		pasos.append({"elemento":elemento,"reaccion":aviso.get("reaccion",""),"cambio":resultado.get("cambio",false)})
	return pasos


static func _aplicar_celda(accion: String, c: Vector2i, factor := 1.0) -> Dictionary:
	if not Terreno3D.en_mapa(c):
		return {}
	# H4 (DISENO_FUTURO §0b): agua y hielo solo existen a nivel 0; en altura el hechizo golpea el bloque, no el suelo de debajo. El fuego sí llega.
	if accion != "calor" and accion != "magma" and Terreno3D.altura_en(c) >= 1:
		return {}
	var clase: String = clase_de(c)
	if clase == "agua" and accion == "magma":
		return Terreno3D.estados.aplicar(c, accion, factor)
	if clase == "hierba" and accion == "agua":
		# 27/10: el agua sobre HIERBA también deja la casilla «mojada» para las reglas (`casilla(x,y).mojada`). Solo eso: la hierba no entra en
		# la tabla de transiciones (el fuego de la hierba es del autómata de la maqueta y su escarcha de Hierba3D), y dura lo mismo que la
		# hierba se ve mojada y no prende (HIERBA_MOJADA_S), no los 20 s del suelo desnudo.
		var lavo: bool = Terreno3D.estados.poner(c, EstadosSuelo3D.PEGAJOSA, false)      # 2/12/2026: el agua lava la baba también sobre hierba (aquí no pasa por la tabla de transiciones)
		var cambio: bool = Terreno3D.estados.poner(c, EstadosSuelo3D.MOJADA, true, 1.0, HIERBA_MOJADA_S * factor)
		return {"cambio": cambio or lavo, "efecto": ""}
	if clase != "suelo" and not (clase == "hierba" and ACCIONES_EN_HIERBA.has(accion)):
		return {}
	return Terreno3D.estados.aplicar(c, accion, factor)


## 28/10 · A2 (previsión): qué le haría un impacto de `elemento` a la casilla `c`, SIN aplicar nada. Devuelve {} si no pasaría nada, o {reaccion, extra}:
##   hierba  prende · arde · brota · apaga · abanica (`prever_hierba` de la maqueta)    suelo  hiela · moja · seca · derrite (la fila de `EstadosSuelo3D.TRANSICIONES` que `aplicar` usaría)
##   agua    hiela (el hielo sobre agua con fondo) · derrite (el fuego sobre agua helada) · evapora (el fuego sobre agua)
## Son las mismas reglas que `aplicar` y la simulación del agua (`ReaccionesAgua3D`). B3 (6/11): suelo también devuelve «limpia» (viento sobre electrificada o quemada; «seca» si era mojada), «escombro» (tierra; también sobre
## hierba, nunca en agua), «electrifica» (rayo sobre casilla mojada) y «vapor» (agua sobre lo quemado); lo que no cambia nada no devuelve nada. B4: el material de la casilla ya está dentro de `fila_para`.
## `solo_hierba`: el impacto del VFX de un proyectil que se para (el agua no marca casillas) solo alcanza a la hierba de la maqueta (`_al_impactar`), no escribe estados del suelo.
static func prever(elemento: String, c: Vector2i, solo_hierba: bool = false) -> Dictionary:
	if not Terreno3D.en_mapa(c):
		return {}
	var accion: String = String(ACCION_DE.get(elemento, ""))
	var clase: String = clase_de(c)
	if solo_hierba and clase != "hierba":
		return {}                                           # el impacto que dibuja el VFX (un proyectil que se para) solo llega a la hierba de la maqueta; los estados los escribe `marcar_celda`
	if clase == "hierba":
		if prever_hierba.is_valid():
			var r: String = String(prever_hierba.call(elemento, c))
			if r != "":
				return {"reaccion": r, "extra": {"clase": "hierba"}}
		if accion == "agua" and not Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA):
			return {"reaccion": "moja", "extra": {"clase": "hierba"}}
		if solo_hierba or not ACCIONES_EN_HIERBA.has(accion):
			return {}                                           # B3: salvo el escombro, lo de la hierba es del autómata de la maqueta (arriba)
	if accion == "":
		return {}
	if accion != "calor" and accion != "magma" and Terreno3D.altura_en(c) >= 1:
		return {}                                           # H4: agua y hielo solo a nivel 0
	if clase == "agua":
		if accion == "magma":
			var fm: Dictionary = Terreno3D.estados.fila_para(c, accion)
			if not fm.is_empty() and Terreno3D.estados.cambiaria(c, fm):
				return {"reaccion": "costra", "extra": {"clase": "agua", "efecto": String(fm["efecto"])}}
			return {}
		var sim: AguaSim3D = Terreno3D.agua_sim
		var honda: bool = sim != null and sim.profundidad_casilla(c) > 0.05
		match elemento:
			"hielo":
				if honda and not Terreno3D.helada(c):
					return {"reaccion": "hiela", "extra": {"clase": "agua"}}
			"fuego":
				if Terreno3D.helada(c):
					return {"reaccion": "derrite", "extra": {"clase": "agua"}}
				if honda:
					return {"reaccion": "evapora", "extra": {"clase": "agua"}}
		return {}
	if clase != "suelo" and clase != "hierba":
		return {}
	var e: EstadosSuelo3D = Terreno3D.estados
	var fila: Dictionary = e.fila_para(c, accion)
	if fila.is_empty():
		return {}
	var pone: Array = fila["pone"]
	var quita: Array = fila["quita"]
	var real: Array = []                                    # B3: lo que de verdad quitaría (el viento solo quita lo que la casilla tiene)
	for q in quita:
		if e.tiene(c, String(q)):
			real.append(q)
	var nombre: String = ""
	if String(fila.get("rotulo", "")) != "" and e.cambiaria(c, fila):
		nombre = String(fila["rotulo"])                     # B3: la fila lo nombra ella misma (el agua sobre lo quemado: «Vapor»)
	elif pone.has(EstadosSuelo3D.HELADA) and not e.tiene(c, EstadosSuelo3D.HELADA):
		nombre = "hiela"
	elif pone.has(EstadosSuelo3D.MOJADA) and not quita.has(EstadosSuelo3D.HELADA):
		nombre = "moja" if not e.tiene(c, EstadosSuelo3D.MOJADA) else ""
	elif quita.has(EstadosSuelo3D.HELADA) and pone.has(EstadosSuelo3D.MOJADA):
		nombre = "derrite"
	elif real.has(EstadosSuelo3D.MOJADA) and (pone.is_empty() or pone == [EstadosSuelo3D.VAPOR]):
		nombre = "seca"                                     # el calor (deja vapor) y el viento (no deja nada) secan
	elif not real.is_empty() and pone.is_empty():
		nombre = "limpia"                                   # B3: el viento quita lo electrificado o lo quemado
	elif pone.has(EstadosSuelo3D.ESCOMBRO) and not e.tiene(c, EstadosSuelo3D.ESCOMBRO):
		nombre = "escombro"
	elif pone.has(EstadosSuelo3D.ELECTRIFICADA) and not e.tiene(c, EstadosSuelo3D.ELECTRIFICADA):
		nombre = "electrifica"                              # B3: el rayo sobre lo mojado
	if nombre == "":
		return {}
	return {"reaccion": nombre, "extra": {"clase": clase, "efecto": String(fila["efecto"])}}


## El hielo de una casilla de SUELO caduca (20 s, `EstadosSuelo3D.DURA["helada"]`; el Lanzador oye `caducado` y llama a `_derretir`): la maqueta quita el canal «helado» y deja la casilla mojada, y el
## estado hace lo mismo. Solo quita la escarcha (el hielo que congeló la simulación se deshiela por su cuenta).
static func derretir(c: Vector2i) -> void:
	if clase_de(c) != "suelo":
		return
	var e: EstadosSuelo3D = Terreno3D.estados
	if e.es_escarcha(c):
		e.poner(c, EstadosSuelo3D.HELADA, false)
	e.poner(c, EstadosSuelo3D.MOJADA, true)


## «quemada» de la hierba: sigue al autómata de la maqueta (`_hf`: fase por casilla) y a su AVANCE visual (`EstadosSuelo3D.avance`, que la
## maqueta sube mientras arde: el círculo quemado que crece). Una casilla es `quemada` mientras su hierba está ARDIENDO o hecha CENIZAS y el
## círculo quemado ya se ve (avance ≥ UMBRAL_QUEMADA). Si el agua la apaga (la maqueta la deja FINA otra vez y borra el avance), el estado
## se quita en el mismo fotograma. Barato: solo recorre las casillas de hierba que no son finas, y nada si no hay ninguna. Lo llama
## `Lanzador3D._process`.
static func sincronizar_hierba(m: Object) -> void:
	if m == null:
		return
	var hf: Variant = m.get("_hf")
	if not (hf is Dictionary):
		return
	var fases: Dictionary = hf
	if fases.is_empty() and _hierba_mia.is_empty():
		return
	var e: EstadosSuelo3D = Terreno3D.estados
	var vistas: Dictionary = {}
	for k in fases:
		var c: Vector2i = k
		var f: int = int((fases[k] as Dictionary).get("fase", 0))
		if f != FASE_ARDIENDO and f != FASE_CENIZAS:
			continue
		if e.avance(c, EstadosSuelo3D.QUEMADA) < UMBRAL_QUEMADA:
			continue
		vistas[c] = true
		if not _hierba_mia.has(c) and e.poner(c, EstadosSuelo3D.QUEMADA, true):
			_hierba_mia[c] = true
			if m is Node and (m as Node).is_inside_tree():
				preload("res://mundo/quimica_entorno_3d.gd").hierba_arde((m as Node).get_tree(), c)       # 22/12: el incendio asa las setas y prende el gas que toca
	for k in _hierba_mia.keys():
		if not vistas.has(k):
			e.poner(k as Vector2i, EstadosSuelo3D.QUEMADA, false)
			_hierba_mia.erase(k)


## Cambio de nivel: olvida lo que había puesto (los estados se vacían con `Terreno3D.estados.limpiar`).
static func reiniciar() -> void:
	_hierba_mia.clear()
