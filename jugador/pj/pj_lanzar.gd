# Pj3D · lanzar y apuntar: cast points, casteo con el libro, paso mientras se apunta y conjuro UAL.
extends "res://jugador/pj/pj_acciones.gd"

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
