@abstract
# Reactivo3D · aspecto y cuerpo: materiales propios, tintes, quemado y disolución, luces, caja de acierto y cambio de modelo.
extends "res://objetos/reactivo/reactivo_papeles.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _boca_brasero() -> int
@abstract func _montar_combustion() -> void

const COLOR_ASTILLA: Color = Color(1.0, 0.86, 0.66)

const COLOR_HIELO: Color = Color(0.72, 0.9, 1.0)

const COLOR_ENREDO: Color = Color(0.55, 0.85, 0.45)

const COLOR_AL_ROJO: Color = Color(1.0, 0.55, 0.4)

## 24/10 (tercera tanda: el brasero de la Cueva, `brasero_cueva`). Cambia SOLO el modelo de un reactivo ya montado: el visual nuevo (hijo, con su transform de `PruebaTest2._pieza`) sustituye
## al viejo, se recogen otra vez sus materiales (para el tinte de apagado y el de arder) y, si el modelo es más bajo o más alto, `datos` = [alto de las llamas, escala, radio, alto del cuerpo]
## (como una fila de FUENTES) mueve la llama, la luz y la caja de acierto. Sigue siendo el mismo reactivo: papeles, luz, pulso de fuego, relés y flags no se tocan.
func cambiar_visual(nuevo: Node3D, datos: Array = []) -> void:
	if nuevo == null:
		return
	if visual != null and is_instance_valid(visual):
		if visual.get_parent() == self:
			remove_child(visual)
		preload("res://presentacion/soltar_materiales.gd").de(visual)
		visual.queue_free()
	_mats.clear()
	_sprites.clear()
	add_child(nuevo)
	move_child(nuevo, 0)
	visual = nuevo
	_recoger_materiales()
	if is_instance_valid(_feedback_materia):
		_feedback_materia.free()
		_feedback_materia = preload("res://presentacion/feedback_objeto_3d.gd").instalar(self,visual)
	if tiene_papel(P_INFLAMABLE): _montar_combustion()
	if datos.size() >= 4:
		datos_fuente = datos
		if _forma_cuerpo != null and _forma_cuerpo.shape is BoxShape3D:
			var caja: BoxShape3D = _forma_cuerpo.shape as BoxShape3D
			caja.size.y = float(datos[3])
			_forma_cuerpo.position.y = caja.size.y * 0.5
			_ajustar_cuerpo(caja, _forma_cuerpo)
		if is_lit and _luz != null and is_instance_valid(_luz):
			_luz.position.y = float(datos[0]) + 0.7
		if is_lit and is_instance_valid(_llama) and tiene_papel(P_FUENTE_FUEGO):
			_llama.boca_brasero = _boca_brasero()
			_llama.position.y = float(datos[0])
			_llama.definir(FuegoToy.Figura.PILAR, float(datos[2]), 1.15 * float(datos[1]), float(datos[2]))
	_pintar_tinte(0.0 if is_lit else 1.0)

func _alto_cuerpo() -> float:
	if not datos_fuente.is_empty() and FUENTES.has(tipo):
		return float(datos_fuente[3])
	if COMBUSTIBLES.has(tipo):
		return float((COMBUSTIBLES[tipo] as Array)[3])
	if FUENTES.has(tipo):
		return float((FUENTES[tipo] as Array)[3])
	match tipo:
		"totem":
			return ALTO_TOTEM
		"placa":
			return 0.3
		"puente":
			return 0.3
		"emisor_rayo":
			return 1.4
		"surtidor":
			return 2.0       # la tinaja mide 1,5 y su boca sube al inclinarse
		"cuenco":
			return 0.8       # el borde del cuenco queda a ~0,53 u; un poco más para que un tiro a la altura de la mano también lo acierte
	return 1.0

## 11/10 (Pablo): las cajas de acierto eran demasiado grandes (0,9 casillas para todo) y la de la telaraña no coincidía con la red.
## Ahora el cuerpo se ajusta a lo que se VE: el tamaño de la caja de los tipos de TIPOS_CUERPO_AJUSTADO es el de su visual (más
## MARGEN_CUERPO), sin pasar de lo que tenía ni bajar de MIN_CUERPO. La telaraña, además, usa el alto y el sitio exactos de la red.
## 20/10 (Pablo: «que las colisiones sean cercanas al modelo real y no a la cuadrícula»): ahora se ajustan TODOS los tipos salvo estos. La caja solo se
## ENCOGE (nunca pasa de lo que tenía): antes un barril de 0,8 u o una seta tenían una caja de acierto de 0,9 casillas (2,07 u).
##   · «placa»: la caja es el área que PISA el jugador (no el modelo, que es una lámina) · «puente»: va plegado y girado ·
##   · «surtidor»: su ANCHO_CUERPO/FONDO_CUERPO está medido a mano para que envuelva la tinaja aunque se incline.
const TIPOS_SIN_AJUSTE: Array = ["placa", "puente", "surtidor"]

const MARGEN_CUERPO: float = 0.1         ## cuánto sobresale el cuerpo de lo que se ve (u): que acertar no pida puntería de píxel

const MIN_CUERPO: float = 0.8            ## lado mínimo de la caja (u)

const PUNTO_BAJO_TECHO: float = 0.05     ## cuánto por debajo de lo más alto del visual queda el punto de activación (u)

const TIPOS_PUNTO_ALTO: Array = ["totem", "fogata", "brasero", "emisor_rayo"]

func _ajustar_cuerpo(caja: BoxShape3D, forma: CollisionShape3D) -> void:
	if TIPOS_SIN_AJUSTE.has(tipo):
		return
	var ab: AABB = _aabb_visual()
	if ab.size.x < 0.05 or ab.size.z < 0.05:
		return          # sin malla que medir (sprites…): se queda la caja de siempre
	var c: Vector3 = ab.get_center()
	if tipo == "telarana":
		# la red es una lámina: la caja la envuelve entera (alto y sitio exactos, sin el tope de una casilla)
		caja.size = Vector3(maxf(ab.size.x + MARGEN_CUERPO, MIN_CUERPO), ab.size.y + MARGEN_CUERPO, maxf(ab.size.z + MARGEN_CUERPO, MIN_CUERPO))
		forma.position = c
		return
	caja.size.x = clampf(ab.size.x + MARGEN_CUERPO, MIN_CUERPO, caja.size.x)
	caja.size.z = clampf(ab.size.z + MARGEN_CUERPO, MIN_CUERPO, caja.size.z)
	forma.position.x = c.x
	forma.position.z = c.z
	if TIPOS_PUNTO_ALTO.has(tipo):
		# La columna llega hasta el punto de activación (12/10): un disparo a cualquier altura por debajo lo acierta.
		caja.size.y = maxf(caja.size.y, ab.end.y + MARGEN_CUERPO * 0.5)
		forma.position.y = caja.size.y * 0.5

## Caja (en el espacio local del reactivo) de las mallas visibles del visual.
func _aabb_visual() -> AABB:
	var res := AABB()
	if visual == null:
		return res
	var hay: bool = false
	var pila: Array = [[visual, visual.transform]]
	while not pila.is_empty():
		var par: Array = pila.pop_back()
		var n: Node3D = par[0]
		var t: Transform3D = par[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m: Mesh = (n as MeshInstance3D).mesh
			var ab: AABB = t * (m.get_meta("aabb_parte") as AABB if m.has_meta("aabb_parte") else m.get_aabb())
			res = ab if not hay else res.merge(ab)
			hay = true
		for h in n.get_children():
			if h is Node3D and (h as Node3D).visible:
				pila.append([h, t * (h as Node3D).transform])
	return res


## --- Contrato con los hechizos (Lanzador3D) ---

## Una sacudida corta del modelo y unos trocitos que saltan (la respuesta de lo que cambia sin arder).
func _feedback_visual(pieza: String, color: Color, cuantas: int) -> void:
	if visual == null or not is_inside_tree():
		return
	var fb = preload("res://presentacion/feedback_objeto_3d.gd")
	fb.sacudir(visual, 0.05)
	if get_parent() is Node3D:
		fb.rafaga(get_parent(), global_position + Vector3.UP * 0.6, pieza, color, cuantas, 1.6)

## Tinte según el estado de más prioridad: congelado/escarcha (azul claro) · enredado (verde) · al rojo (rojizo) · ninguno (el color de siempre). No pisa a lo helado ni a lo que arde.
func _tinte_estado() -> void:
	if estado == EstadoObj.ARDIENDO or helada:
		return
	if _congelado_s > 0.0 or _escarcha_s > 0.0:
		_pintar_tinte(1.0, COLOR_HIELO)
	elif _enredado_s > 0.0:
		_pintar_tinte(1.0, COLOR_ENREDO)
	elif _caliente_s > 0.0:
		_pintar_tinte(1.0, COLOR_AL_ROJO)
	elif astillado:
		_pintar_tinte(1.0, COLOR_ASTILLA)
	else:
		_pintar_tinte(0.0)

## A4: avisa de una reacción con nombre (catálogo de Mundo3D.REACCIONES) en el centro de esta pieza. Qué se ve y suena lo decide el Pipeline.
func _reaccionar(nombre: String) -> void:
	var p: Vector3 = global_position if is_inside_tree() else position
	Mundo3D.avisar_reaccion(nombre, p + Vector3(0.0, 0.5, 0.0), self)

## ¿Toca un cuerpo de radio `radio` situado en `p` (mundo) la caja de este objeto? Mide en horizontal con el radio de quien toca, y en vertical
## con el alto de la caja (un cuerpo por encima o por debajo no la toca). Sin caja (aún no está en el árbol) no toca nada.
func toca_punto(p: Vector3, radio: float = 0.0) -> bool:
	if _forma_cuerpo == null or not is_instance_valid(_forma_cuerpo) or not (_forma_cuerpo.shape is BoxShape3D):
		return false
	var caja: Vector3 = (_forma_cuerpo.shape as BoxShape3D).size
	var l: Vector3 = _forma_cuerpo.global_transform.affine_inverse() * p
	return absf(l.x) <= caja.x * 0.5 + radio and absf(l.z) <= caja.z * 0.5 + radio and absf(l.y) <= caja.y * 0.5 + radio

## 22/12/2026 (se distinguía poco entre los helechos): el seto seco, más pajizo y con hojas ocres en las ramas y a sus pies (`objetos/hojarasca_seto_3d.gd`).
const PAJIZO: Color = Color(1.12, 1.02, 0.8)      ## multiplica el color del modelo

const HOJARASCA = preload("res://objetos/hojarasca_seto_3d.gd")

var _hojarasca: MeshInstance3D = null

func _montar_hojarasca() -> void:
	if visual == null or not HOJARASCA.ACTIVA or not is_inside_tree():
		return
	for m in _mats:
		m[1] = (m[1] as Color) * PAJIZO
	_pintar_tinte(0.0)
	_hojarasca = HOJARASCA.new()
	add_child(_hojarasca)
	_hojarasca.call("preparar", visual, celda.x * 7 + celda.y * 13)


## --- Materiales: cada objeto trae sus copias, para tintar uno sin tocar a los demás ---

func _recoger_materiales() -> void:
	if visual == null:
		return
	var mallas: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D: mallas.append(visual)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var originales: Array[Material] = []
		for s in mi.mesh.get_surface_count(): originales.append(mi.get_active_material(s))
		mi.material_override = null   # si queda puesto, tapa las copias de superficie y su disolución
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = originales[s]
			if mat is StandardMaterial3D:
				var copia: Material = (mat as StandardMaterial3D).duplicate() as Material
				copia = Ocluso3D.convertir(copia)      # con el círculo de transparencia del jugador (si está activo)
				Ocluso3D.poner_caja(copia, mi.mesh)    # V6: la altura de la malla, para que el frente del quemado suba por ella
				mi.set_surface_override_material(s, copia)
				_mats.append([copia, Ocluso3D.color_de(copia)])
			elif Ocluso3D.es_comun(mat):
				var copia: Material = mat.duplicate()
				mi.set_surface_override_material(s,copia)
				_mats.append([copia,Ocluso3D.color_de(copia)])
			else:
				mi.set_surface_override_material(s,mat)
	for n in visual.find_children("*", "SpriteBase3D", true, false):
		_sprites.append([n, (n as SpriteBase3D).modulate])
	if visual is SpriteBase3D:
		_sprites.append([visual, (visual as SpriteBase3D).modulate])

## Tinta todo hacia `hacia` (multiplicando el color original): k = 0 sano … 1 el tinte.
func _pintar_tinte(k: float, hacia: Color = APAGADO) -> void:
	for m in _mats:
		Ocluso3D.poner_color(m[0] as Material, (m[1] as Color).lerp((m[1] as Color) * hacia, k))
	for s in _sprites:
		(s[0] as SpriteBase3D).modulate = (s[1] as Color).lerp((s[1] as Color) * hacia, k)

func _pintar_emision(c: Color, energia: float) -> void:
	for m in _mats:
		Ocluso3D.poner_emision(m[0] as Material, c, energia * mult_emision)

## Lleva el chamuscado (combustibles) o el brillo (tótem) a `destino` en FUNDIDO s.
func _animar_k(destino: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_poner_k, _k, destino, FUNDIDO)

func _poner_k(k: float) -> void:
	_k = k
	if tipo == "totem":
		_pintar_emision(COLOR_ELEMENTO.get(elemento, Color.WHITE), 1.2 * k)
	elif _hay_comun():
		_poner_quemado(k)
	else:
		_pintar_tinte(k, CHAMUSCADO)

## V6: ¿hay algún material común de Ocluso3D en este objeto (y el interruptor está puesto)? Si no, todo se dibuja como antes de V6.
func _hay_comun() -> bool:
	if not Ocluso3D.usar_quemado_disolver:
		return false
	for m in _mats:
		if Ocluso3D.es_comun(m[0] as Material):
			return true
	return false

## `quemado` 0..1 en los materiales comunes; lo que no lo es (sprites, materiales transparentes) conserva el tinte uniforme de antes.
func _poner_quemado(v: float) -> void:
	_quemado_v = v
	if _hojarasca != null:
		_hojarasca.call("tostar", v)
	for m in _mats:
		if Ocluso3D.es_comun(m[0] as Material):
			Ocluso3D.poner_quemado(m[0] as Material, v)
		else:
			Ocluso3D.poner_color(m[0] as Material, (m[1] as Color).lerp((m[1] as Color) * CHAMUSCADO, v))
	for s in _sprites:
		(s[0] as SpriteBase3D).modulate = (s[1] as Color).lerp((s[1] as Color) * CHAMUSCADO, v)

func _poner_disolver(v: float) -> void:
	_disolver_v = v
	if _hojarasca != null:
		_hojarasca.visible = v < 0.35
	for m in _mats:
		Ocluso3D.poner_disolver(m[0] as Material, v)

func _crear_luz(c: Color, energia: float, rango: float, p: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energia
	l.omni_range = rango
	l.position = p
	l.shadow_enabled = false
	add_child(l)
	return l
