class_name HechizoVivo
extends "res://magia/hechizo_vivo/hechizo_vivo_vuelo.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva la creación (`crear`, `preparar`, `prever`) y el ciclo de vida del nodo
## (`_physics_process`, `_process`, `_exit_tree`) y es el que se usa (`class_name HechizoVivo`).
##   magia/hechizo_vivo/hechizo_vivo_datos.gd      datos: constantes, señales, variables y la clase Linaje.
##   magia/hechizo_vivo/hechizo_vivo_base.gd       servicios comunes: retrasos, consultas de casillas, golpe, contacto y marcas de suelo.
##   magia/hechizo_vivo/hechizo_vivo_formas.gd     formas y blancos: forma de casillas y modelos, y consultas de lo que se mueve al apuntar.
##   magia/hechizo_vivo/hechizo_vivo_eventos.gd    eventos, momentos de los glifos y catálogo de acciones (área, hijos, pulso).
##   magia/hechizo_vivo/hechizo_vivo_zonas.gd      zonas con pulsos: plasma, gas y campo.
##   magia/hechizo_vivo/hechizo_vivo_materia.gd    materia: sólido, líquido, energía y solidez de cada tanda de casillas.
##   magia/hechizo_vivo/hechizo_vivo_haz.gd        haz: recorrido, cortes, choques y materialización.
##   magia/hechizo_vivo/hechizo_vivo_volumen.gd    volumen: casillas, camino, crecimiento, órbita, pilar y estallido.
##   magia/hechizo_vivo/hechizo_vivo_golpes.gd     golpes del proyectil en vuelo y cruces con zonas de otro hechizo.
##   magia/hechizo_vivo/hechizo_vivo_choque.gd     choques del proyectil: paredes, barreras, suelo, último tramo y rebotes.
##   magia/hechizo_vivo/hechizo_vivo_vuelo.gd      vuelo del proyectil: arranque, paso, búsqueda, sonido y fin.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## usa `ConstantesGuion.de(script)` / `ConstantesGuion.fuente(script)` (nucleo/constantes_guion.gd), que recorren toda la cadena.

## UN HECHIZO EN MARCHA (HC2, 18/10; docs/HECHIZO_CLASE.md §2.1). Dueño: Juego.
##
## Ejecuta un `Hechizo` (la definición, datos puros): lo materializa en el mundo en el orden de siempre y lo deja vivir. El `Lanzador3D` solo conjura
## y lo crea con `HechizoVivo.crear(hechizo, origen, dir, lanzador)`; todo lo que antes hacían `_materializar_v2`, `_eventos_v2` y `_materia_*` vive aquí.
## **Su estado en marcha vive aquí, no en la definición** (el camino que recorre, a qué golpeó ya, qué le queda por hacer).
##
## HC2 es una MUDANZA: mismo resultado que antes (pruebas de materia, receta y lab a 0). Los servicios que siguen siendo del lanzador (trazar, golpear,
## marcar suelo, construir tierra, el registro de zonas y solideces, la señal `hechizo_v2`) se piden con `lanz.`
##
## Nace en el origen del cast point, se desplaza, rebota y persiste (`eventos`), y cada tanda de casillas se llena según el estado de la materia
## (`MATERIA_V2`). Cuando se han cumplido todos sus eventos retardados, se borra solo: lo que deja en el mundo (ZonaV2, SolidezV2, tierra, agua) tiene su propia vida.
##
## CUATRO REGLAS NUEVAS (24/10, decisión de Pablo tras la auditoría docs/ANALISIS_DIRECCION_24-10/05_auditoria_hechizo.md, D-1, D-6 y D-7):
##   · ᚠ en el PROYECTIL: con `copias` > 1 salen `copias` proyectiles (un HechizoVivo hermano cada uno), abiertos en abanico de `dispersion` grados EN TOTAL y separados `separacion` m
##     de lado. Antes salía UNO solo y el glifo cobraba tinta y recarga sin hacer nada. La tinta y la recarga se cobran una vez (en `lanzar_ahora`); cada copia cobra el mismo golpe.
##     Con las copias de un VOLUMEN quieto en número PAR, los centros caían justo en el borde entre dos casillas y se rasterizaban en la misma (ᚠ×1 daba 1 casilla en vez de 2): ahora el
##     reparto se desplaza medio paso (ver `eventos_de`).
##   · El PROYECTIL se para en una `SolidezV2` de otro hechizo igual que `Lanzador3D.trazar`: gasta un rebote si le quedan, y si la solidez refleja (barrera + rebote) se refleja una vez.
##     Nunca choca con la solidez de su propio lanzamiento (`linaje`): sin eso la flecha de «barrera + flecha» se autodestruiría contra el muro que ella misma levanta.
##   · ᚷ `crece` va en m/s DE RADIO (ESPEC §1.3), no en escala por segundo: el volumen nace a `escala_nace` × sus semiejes y crece hasta el 100 % en
##     (semieje − semieje × escala_nace) / crece segundos (`tiempo_crecimiento`). Mientras crece rasteriza casillas nuevas cada vez que su radio cruza una (antes solo había 8 fases fijas).
##     El proyectil con `crece` crece en vuelo (su radio de acierto `_radio_u` sube a `crece` m/s hasta el de `semiejes_vuelo`).
##
## CINCO REGLAS GENERALES DE COMBINAR GLIFOS (3/11/2026, decisión de Pablo «R1…R5»: no se hardcodean recetas; salen de condiciones por PROPIEDADES del Hechizo —solidez, velocidad, copias, retorna, crece, semiejes— para cualquier elemento):
##   · R1 · ᛇ sobre algo con FORMA = la forma viaja. Con solidez (`Hechizo.volumen_viaja`, ᛜ + ᛇ) NO sale una bola: el volumen entero recorre su ruta (`eventos_de`, a la velocidad de la flecha) y su SolidezV2 lo ACOMPAÑA
##     (`_solidez_sigue`: ocupa las casillas donde está y suelta las que deja); lo que encuentra se golpea (`_contacto` por tanda) y se empuja (`EMPUJE_MURO_K`). ᚲ + ᛇ sin solidez sigue siendo la bola de siempre.
##   · R2 · ᛃ sobre lo que viaja = el camino incluye la VUELTA. El proyectil ya volvía (`_fin_de_ida`); ahora el volumen que viaja también vuelve al lanzador (tramo de vuelta en `eventos_de`: vuelve a golpear, sin repetir su materia).
##   · R3 · ᛃ SIN flecha y con ᚠ (≥ 2 copias) = las copias ORBITAN el lanzador (`Hechizo.orbita`, `_materializar_orbita`): un orbe por copia, el radio lo abren los semiejes X/Z, la duración la dan persiste + permanencia; golpean lo
##     que tocan en su vuelta y, con ᚨ, un orbe sale disparado contra un enemigo vivo cercano. Sin copias, ᛃ sigue siendo el eco del impacto.
##   · R4 · ᚷ sobre un volumen que domina en altura (`Hechizo.columna`, ᛏ + ᚷ) = crece de ABAJO ARRIBA (antes la altura nacía entera): su altura sube con `crece` y ELEVA lo que haya dentro (`_avanzar_columna`: `elevar` del
##     jugador y los enemigos, el mismo contrato que `push`).
##   · R5 · ᚷ golpea AL CRECER: cada fase de crecimiento ya golpeaba las casillas NUEVAS que alcanza (`eventos_de` + `_vivir` + `tocados`: onda expansiva por casillas); y un volumen líquido que crece (`Hechizo.estalla`, ᛚ ᚷ…) ESTALLA al expirar
##     con daño en área de su tamaño final (`_estallar`, `Hechizo.radio_estallido`): lo que ya dibuja `AguaToy.area_al_impactar`.

## Crea el hechizo vivo de una definición, lo materializa y devuelve el nodo (`casillas` = cuántas casillas ocupó; 0 = no se lanzó).
## `linaje` y `ya_golpeados` los pasa `crear_hijo` (los límites son del lanzamiento entero y un hijo no repite el golpe de su padre); `a_mano` = no avanza solo (pruebas).
## `copia` (24/10): qué proyectil de los `copias` del hechizo es éste. El que llama pasa 0 y `crear` lanza los demás (hermanos con el mismo linaje); solo el hechizo lanzado (profundidad 0)
## se multiplica, un hijo de `crear_hijo` no (ya lleva su propio abanico). `casillas` del devuelto suma las de todos los hermanos.
## 10/12 (HAZ SOSTENIDO): `haz_estado` no vacío = este HechizoVivo es un PASO de un haz que se sostiene (`Lanzador3D._avanzar_haz_sostenido`): vuelve a materializar el haz con el largo nuevo,
## sin repetir golpes ni marcas de las casillas ya cubiertas, sin sonido de impacto, sin temblor ni hitstop y sin los momentos del hechizo (al_nacer…: ya los dio el primero).
## 30/12/2026: `salto` no vacío = este es un toque SALTADO por el Rebote ({celda, eje, y, quedan, vistos}): llega ya colocado y sin temblor ni hitstop.
static func crear(hechizo: Hechizo, origen: Vector3, dir: Vector3, lanzador: Lanzador3D, linaje_: Linaje = null, ya_golpeados: Dictionary = {}, a_mano: bool = false, copia: int = 0, haz_estado: Dictionary = {}, salto: Dictionary = {}) -> HechizoVivo:
	# 7/12/2026 (Pablo, D02): TOQUE BÁSICO: el hechizo nace en la casilla de delante de quien lo lanza (`Lanzador3D.ajustar_toque`), centrado en ella. Solo el lanzado (profundidad 0, copia 0): lo que ya
	# llega ajustado (un hermano, un hijo, un salto) no se vuelve a mover.
	var toque: Dictionary = salto
	if salto.is_empty() and hechizo != null and hechizo.toque and hechizo.profundidad == 0 and copia == 0 and lanzador != null:
		var del_toque: Dictionary = lanzador.ajustar_toque(hechizo, origen, dir)
		toque = {"celda": del_toque["celda"], "eje": GlifoSuelo.paso_de(del_toque["dir"]), "y": origen.y, "quedan": hechizo.rebotes, "vistos": {}}
		origen = del_toque["origen"]
		dir = del_toque["dir"]
	var nuevo: HechizoVivo = preparar(hechizo, lanzador)
	nuevo.linaje = linaje_ if linaje_ != null else Linaje.new()
	nuevo.linaje.vivos += 1
	nuevo._contado = true
	nuevo.golpeados = ya_golpeados.duplicate()
	nuevo.manual = a_mano
	nuevo._haz_estado = haz_estado
	lanzador.add_child(nuevo)
	nuevo.set_physics_process(not a_mano)
	if not salto.is_empty():
		nuevo._juice_impacto = true
	if int(toque.get("quedan", 0)) > 0:
		nuevo._preparar_salto(toque)        # antes de materializar: se mira a quién había ANTES de que el toque lo mate o lo gaste
	var n_proyectiles: int = copias_de_proyectil(hechizo)
	if hechizo.proyectil:                      # 3/11 (R1): el volumen sólido que viaja (ᛜ + ᛇ) no es un proyectil: lo recorre `_materializar`
		var salida: Dictionary = salida_de_copia(hechizo, copia, n_proyectiles, dir)
		nuevo.casillas = nuevo._iniciar_proyectil(origen, salida["dir"], salida["desvio"])
	else:
		nuevo.casillas = nuevo._materializar(origen, dir)
	nuevo._nacido = true
	if nuevo.casillas == 0 and not nuevo.proyectil and hechizo.resuena > 0.0 and not nuevo._rechazado:
		nuevo._pulso_sin_volumen(origen)
	if nuevo.casillas > 0 and haz_estado.is_empty():
		# 28/11 (vídeo de Pablo en PtNuevos1: «tiembla la pantalla y me desplaza»): el retroceso, el hitstop y el temblor son de lo que lanza la JUGADORA. Una trampa de pared (dragón, flechas) lanza por
		# su Lanzador con `linaje.ajeno`: sin este filtro cada chorro del dragón (uno cada 0,8 s, desde cualquier punto del nivel) la empujaba 1,6 u/s, la congelaba 3 fotogramas y sacudía su cámara.
		if salto.is_empty() and copia == 0 and hechizo.profundidad == 0 and not nuevo.linaje.ajeno:
			Sensacion3D.juice_hechizo(hechizo.nivel_potencia, false, lanzador, dir, hechizo.haz)      # E1 (6/11): temblor e hitstop de la salida según su potencia; solo el hechizo lanzado, no sus hijos ni copias
		nuevo.disparar_evento("al_nacer", origen, dir)
		nuevo._arrancar_momentos(origen, dir)
		nuevo._programar_extincion(origen, dir)
	nuevo._revisar_fin()
	if copia == 0 and haz_estado.is_empty():
		for i in range(1, n_proyectiles):
			if nuevo.linaje.vivos >= Hechizo.MAX_VIVOS:
				break                                                    # el tope de hechizos vivos es del lanzamiento entero (las copias también cuentan)
			var hermano: HechizoVivo = crear(hechizo, origen, dir, lanzador, nuevo.linaje, ya_golpeados, a_mano, i)
			nuevo.casillas += hermano.casillas
	return nuevo

## 30/12/2026 · REBOTE en el toque: cuando el toque nace (tras su `retardo`), si en su casilla había a quién dar, `Hechizo.TOQUE_SALTO_S` después sale otro igual en el blanco más cercano sin tocar.
func _preparar_salto(toque: Dictionary) -> void:
	_despues(h.retardo, func() -> void:
		var ids: Array[int] = []
		if lanz != null:
			ids = lanz.tocables_en(toque["celda"], h.elemento)
		if ids.is_empty():
			return
		for id in ids:                      # lo que hay ahora queda tocado aunque el golpe lo mate antes de saltar
			(toque["vistos"] as Dictionary)[id] = true
		_despues(Hechizo.TOQUE_SALTO_S, func() -> void: _saltar(toque)))

## El salto se calcula en su momento (los enemigos se mueven). Sin la espera de la Carga (ya la pagó el primero), con el mismo linaje: el tope de la llama y `MAX_VIVOS` son del lanzamiento entero.
func _saltar(toque: Dictionary) -> void:
	if linaje.vivos >= Hechizo.MAX_VIVOS:
		return
	var sig: Dictionary = lanz.siguiente_toque(h, toque["celda"], toque["eje"], toque["vistos"], float(toque["y"]))
	if sig.is_empty():
		return
	var otro: Hechizo = h.copiar()
	otro.retardo = 0.0
	HechizoVivo.crear(otro, sig["origen"], sig["dir"], lanz, linaje, {}, manual, 0, {},
		{"celda": sig["celda"], "eje": GlifoSuelo.paso_de(sig["dir"]), "y": toque["y"], "quedan": int(toque["quedan"]) - 1, "vistos": toque["vistos"]})

func _exit_tree() -> void:
	_parar_sonido_vuelo()
	if _contado and linaje != null:
		linaje.vivos -= 1
		_contado = false

static func prever(hechizo: Hechizo, lanzador: Lanzador3D, origen: Vector3, dir: Vector3, espera_s: float = 0.0) -> Dictionary:
	var res: Dictionary = {"golpes": [], "suelo": [], "fines": [], "causas": [], "rebotes": 0, "caminos": [], "volumenes": [], "cruces": []}     # B5: cruces = lo que haría el proyectil al pasar por zonas de otro hechizo · caminos (28/10, apuntado): los puntos del vuelo de cada copia, para dibujarlo
	if hechizo == null or lanzador == null or lanzador.mundo == null or not lanzador.is_inside_tree():
		return res
	var saltos: Array[Dictionary] = []                 # 30/12/2026: los toques del Rebote que se prevén además del primero
	if hechizo.toque and hechizo.profundidad == 0:
		var cadena: Array[Dictionary] = lanzador.cadena_de_toque(hechizo, origen, dir)      # 7/12/2026 (Pablo, D02): se prevé donde nacerá, igual que `crear`
		origen = cadena[0]["origen"]
		dir = cadena[0]["dir"]
		saltos = cadena.slice(1)
	var copias: int = copias_de_proyectil(hechizo)
	for i in range(copias if hechizo.proyectil else 1):
		var v := HechizoVivo.new()
		v.lanz = lanzador
		v.h = hechizo
		v.g = hechizo.geo()
		v.elemento = hechizo.elemento
		v.estado = hechizo.estado_materia if MATERIA_V2.has(hechizo.estado_materia) else ESTADO_RESERVA_V2
		v.data = hechizo.fuente
		v.seco = true
		v.prevision = {"golpes": [], "suelo": [], "fin": Vector3.INF, "causa": "", "rebotes": 0, "cruces": []}
		v.linaje = Linaje.new()
		if hechizo.proyectil:
			var salida: Dictionary = salida_de_copia(hechizo, i, copias, dir)
			v._iniciar_proyectil(origen, salida["dir"], salida["desvio"])
			var camino: PackedVector3Array = [v.p]
			var pasos: int = 0
			# En una esquina un paso largo puede cambiar la cara de choque.
			# Repetir la física desde la suelta, sin la cámara lenta de apuntado.
			var preciso := hechizo.rebotes > 0 or hechizo.busca > 0.0
			var dt := 1.0 / Engine.physics_ticks_per_second if preciso else PASO_SECO_S
			var limite := ceili(Hechizo.LIM_VIDA_S / dt) + 2 if preciso else PASOS_MAX_SECO
			var contactos := PackedVector3Array()
			if hechizo.busca > 0.0:
				v._prever_moviles(espera_s + hechizo.retardo, dt)
			while v.activo and not v.volviendo and pasos < limite:
				if preciso:
					for farol in v._vias:
						v._vias[farol].avanzar(dt)
					for enemigo in v._antes_del_tiro:
						enemigo.avanzar(dt)
					v._paso_vuelo(dt)
					for enemigo in v._despues_del_tiro:
						enemigo.avanzar(dt)
				else:
					v.paso(dt)
				pasos += 1
				var choque := contactos.size() < v.rebotes_vistos.size()
				if choque:
					contactos.append(v.rebotes_vistos.back()[0])
				# Aligerar la cinta sin saltarse ninguna esquina.
				if not v.activo and hechizo.busca > 0.0 and v.prevision["causa"] == "golpe" and camino[-1] != v._p_previa:
					camino.append(v._p_previa)
				if not preciso or choque or pasos % 3 == 0 or not v.activo or v.volviendo:
					camino.append(v.p)
			if preciso:
				if not res.has("contactos"):
					res["contactos"] = []
				res["contactos"].append(contactos)
			if v.activo and v.prevision["fin"] == Vector3.INF:
				v.prevision["fin"] = v.p                                # volvía (`retorna`) o no acabó: se queda donde llegó la ida
				v.prevision["causa"] = "retorna" if v.volviendo else "tiempo"
			if v.prevision["fin"] != Vector3.INF and camino[camino.size() - 1] != v.prevision["fin"] and v._sitio_logico == Vector3.INF and not (hechizo.busca > 0.0 and v.prevision["causa"] == "golpe"):      # 13/12/2026: con último tramo el camino ya acaba en el modelo (el `fin` lógico queda atrás, en el borde)
				camino.append(v.prevision["fin"])
			(res["caminos"] as Array).append(camino)
		elif hechizo.haz:
			v._materializar_haz(origen, dir)
			(res["caminos"] as Array).append_array(v.prevision.get("hazes", []) as Array)
		else:
			v._materializar(origen, dir)
			for t in saltos:
				v._materializar(t["origen"], t["dir"])
		(res["golpes"] as Array).append_array(v.prevision["golpes"] as Array)
		(res["volumenes"] as Array).append_array(v.prevision.get("volumenes", []) as Array)
		(res["suelo"] as Array).append_array(v.prevision["suelo"] as Array)
		(res["cruces"] as Array).append_array(v.prevision["cruces"] as Array)
		if v.prevision["fin"] != Vector3.INF:
			(res["fines"] as Array).append(v.prevision["fin"])
			(res["causas"] as Array).append(String(v.prevision["causa"]))
		res["rebotes"] = int(res["rebotes"]) + int(v.prevision["rebotes"])
		v.free()
	return res

## Un HechizoVivo montado pero sin nacer ni colgar del árbol: lo que `crear` usa y lo que las pruebas piden para mirar `eventos` o `camino` sin lanzar.
static func preparar(hechizo: Hechizo, lanzador: Lanzador3D) -> HechizoVivo:
	var v := HechizoVivo.new()
	v.lanz = lanzador
	v.h = hechizo
	v.g = hechizo.geo()
	v.elemento = hechizo.elemento
	v.estado = hechizo.estado_materia if MATERIA_V2.has(hechizo.estado_materia) else ESTADO_RESERVA_V2
	# 5. dura `persiste` × calidad: lo vean los estados en una COPIA (el .tres es compartido).
	v.data = hechizo.fuente
	if v.data != null and v.data.persiste > 0.0:
		v.data = hechizo.fuente.duplicate()
		v.data.persiste = hechizo.persiste
	return v

func _physics_process(delta: float) -> void:
	_paso_vuelo(delta)
	avanzar_volumen(delta)                                 # 3/11 (R3/R4): orbes y pilar que alza; un proyectil no pasa por aquí

func _process(delta: float) -> void:
	reloj_vida += delta
