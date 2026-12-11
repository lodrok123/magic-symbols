extends "res://presentacion/prueba_test2.gd"
## LABORATORIO DE ALTURAS (8/12/2026). Concepto: docs/CONCEPTO_ALTURAS_2026-12-08.md. Decisión de Pablo: acabado C («shader y piezas»).
## Mapa mundo/datos_nivel/mapas/LabAlturas.txt: foso seco (−1), poza (−1 con agua), suelo (0), terraza de +1 y de +2. Al oeste se sube
## 0 → +1 → +2; al este el suelo da directamente a la pared de +2. Las alturas no van en letras: las fija este guion.
## Las terrazas se dibujan con el código de Terra Fina (`TerraFina3D._montar_terrazas`, tapa con el material del suelo). Encima:
##   ANTES   = lo de hoy: el muro plano de la terraza y el labio de BordePiedras3D.
##   DESPUÉS = ParedAltura3D (presentacion/pared_altura_3d.gd): roca del bioma con normales, silueta quebrada, labio, falda, sombra al pie y piezas.
## TECLAS: Ctrl+F1 antes / después · el resto, las del juego (WASD, salto, libro). Arranca en DESPUÉS.
## Tres escenas, una por estilo: LabAlturasBosque, LabAlturasCueva y LabAlturasRuinas (tools\probar_lab_alturas.cmd bosque|cueva|ruinas).

## [x0, y0, x1, y1, niveles] (casillas, ambos extremos incluidos)
const PISOS: Array = [[2, 1, 15, 3, 2], [2, 4, 8, 5, 1]]
const INICIO_NUEVO: bool = true

static var g_nuevo: bool = INICIO_NUEVO
var _pared: ParedAltura3D = null
var _terrazas: MeshInstance3D = null
var _mat_nada: ShaderMaterial = null
var _mat_muro_antes: Material = null
var _montadas: bool = false
var _contorno_previo: bool = true      ## ContornoAltura.activo al entrar al lab (se restaura al salir)
var _contorno_montado: bool = true     ## con qué valor de ContornoAltura.activo está dibujado ahora (terrazas y pared)
var _rotulo_lab: Label = null


func _ready() -> void:
	super._ready()
	get_tree().create_timer(0.4).timeout.connect(montar_alturas)


func _exit_tree() -> void:
	ContornoAltura.activo = _contorno_previo
	Jugador3D.tope_niveles_nivel = 0
	super._exit_tree()


## Fija las alturas, dibuja las terrazas y la pared nueva. Se puede llamar más de una vez (solo monta la primera).
func montar_alturas() -> void:
	if _montadas or not is_inside_tree():
		return
	_montadas = true
	_contorno_previo = ContornoAltura.activo
	ContornoAltura.activo = g_nuevo          # ANTES = lo de hoy de verdad (sin contorno); DESPUÉS = contorno suavizado
	_contorno_montado = g_nuevo
	Jugador3D.tope_niveles_nivel = 2
	for p in PISOS:
		for y in range(int(p[1]), int(p[3]) + 1):
			for x in range(int(p[0]), int(p[2]) + 1):
				Terreno3D.fijar_altura(Vector2i(x, y), int(p[4]))
	_montar_terrazas_lab()
	_mat_nada = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\nvoid fragment() { ALBEDO = vec3(0.0); }\n"
	_mat_nada.shader = sh
	_pared = ParedAltura3D.new()
	_pared.name = "ParedAlturaLab"
	add_child(_pared)
	_construir_pared()
	_montar_rotulo()
	aplicar_modo(g_nuevo)


## Dibuja la malla «Terrazas» con el código de Terra Fina (quita la anterior si hay). Con ContornoAltura.activo, tapa y muro siguen el contorno.
func _montar_terrazas_lab() -> void:
	var vieja := get_node_or_null("Terrazas")
	if vieja != null:
		remove_child(vieja)
		vieja.free()
	# Sin añadirlo al árbol: dentro, TerraFina3D arranca SU nivel (titán, suelo del escenario) y lo tapa todo.
	var tf := TerraFina3D.new()
	tf.m = self
	tf.call("_montar_terrazas", _mapa, S, ContornoAltura.activo)
	tf.free()
	_terrazas = get_node_or_null("Terrazas") as MeshInstance3D
	_mat_muro_antes = null
	if _terrazas != null and _terrazas.mesh != null and _terrazas.mesh.get_surface_count() > 1:
		_mat_muro_antes = _terrazas.mesh.surface_get_material(1)


func _construir_pared() -> void:
	_pared.construir(bordes_de_altura(), estilo if estilo in ParedAltura3D.BIOMAS else "bosque", _mat_suelo, ALTO, Terreno3D.ALTO_NIVEL, S)


## Cada borde donde una casilla con altura da a una vecina más baja (sin contar el borde del mapa ni los muros «#»).
func bordes_de_altura() -> Array:
	var bordes: Array = []
	var dirs: Array = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	for c in Terreno3D.alturas.keys():
		var n: int = Terreno3D.altura_en(c)
		if n <= 0:
			continue
		for v in dirs:
			var vec: Vector2i = (c as Vector2i) + (v as Vector2i)
			if not _en_mapa(vec) or _letra(vec) == "#":
				continue
			var nv: int = Terreno3D.altura_en(vec)
			if nv >= n:
				continue
			bordes.append({"c": c, "v": v, "y_alto": Terreno3D.alto_suelo + float(n) * Terreno3D.ALTO_NIVEL,
				"y_bajo": Terreno3D.alto_suelo + float(nv) * Terreno3D.ALTO_NIVEL})
	return bordes


func aplicar_modo(nuevo: bool) -> void:
	g_nuevo = nuevo
	# ANTES enseña lo de hoy de verdad: sin contorno ni en la tapa ni en la pared. Si cambia, se rehacen las dos mallas.
	if _montadas and nuevo != _contorno_montado:
		ContornoAltura.activo = nuevo
		_contorno_montado = nuevo
		_montar_terrazas_lab()
		if _pared != null:
			_construir_pared()
	if _pared != null:
		_pared.visible = nuevo
	if _terrazas != null and _terrazas.mesh != null and _terrazas.mesh.get_surface_count() > 1:
		_terrazas.set_surface_override_material(1, _mat_nada if nuevo else null)
	var labio: Node3D = get_node_or_null("BordesTerraza") as Node3D
	if labio != null:
		labio.visible = not nuevo
	if _rotulo_lab != null:
		_rotulo_lab.text = "LAB DE ALTURAS · %s · %s\nCtrl+F1: antes / después" % [estilo.to_upper(), "DESPUÉS (acabado C)" if nuevo else "ANTES (como hoy)"]


func _process(delta: float) -> void:
	super._process(delta)
	# El labio viejo lo rehace la maqueta cada 0,5 s si cambian las alturas: se vuelve a esconder.
	if g_nuevo and _montadas:
		var labio: Node3D = get_node_or_null("BordesTerraza") as Node3D
		if labio != null and labio.visible:
			labio.visible = false


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).ctrl_pressed and (ev as InputEventKey).keycode == KEY_F1:
		aplicar_modo(not g_nuevo)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(ev)


func _montar_rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "RotuloLabAlturas"
	capa.layer = 50
	add_child(capa)
	_rotulo_lab = Label.new()
	_rotulo_lab.position = Vector2(16, 12)
	_rotulo_lab.add_theme_font_size_override("font_size", 18)
	_rotulo_lab.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_rotulo_lab.add_theme_constant_override("outline_size", 6)
	capa.add_child(_rotulo_lab)
