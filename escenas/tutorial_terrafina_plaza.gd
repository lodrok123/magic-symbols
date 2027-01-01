extends "res://escenas/terra_fina_plaza.gd"
## TUTORIAL, LA PLAZA (provisional): persecución del gatipedro por Terra Fina hasta la entrada de la cueva.
## Pasos: seguir → saltar → ir_hogar → rodar → ir_mercado → palanca → ir_tunel → recoger → bolsa → libro → tablones → entrar.
## Escena: escenas/TutorialTerraFinaPlaza.tscn. La plaza de siempre (PrototipoTerraFinaPlaza) no cambia.
## Todo en metros de la maqueta, como la plaza: (x, z).

const Tut := preload("res://escenas/tutorial_terrafina.gd")
const Valla := preload("res://objetos/valla_baja_3d.gd")

## EL RECORRIDO DEL GATO (x, z, salto en u), tramo a tramo. El primero es donde espera al salir de casa. Sirve luego para la persecución.
const RUTA_GATO: Dictionary = {
	"salida": [Vector3(-6.4, -6.4, 0.0)],
	"valla": [Vector3(-5.6, -2.6, 0.0), Vector3(-5.4, -1.4, 0.0), Vector3(-5.4, 0.8, 0.8), Vector3(-5.4, 2.6, 0.0)],
	"hogar": [Vector3(-5.4, 7.0, 0.0), Vector3(-7.2, 13.2, 0.0)],
	"mercado": [Vector3(-4.2, 10.2, 0.0), Vector3(4.2, 10.2, 0.0), Vector3(8.0, 13.0, 0.0)],
	"tunel": [Vector3(13.6, 13.0, 0.0), Vector3(16.0, 13.0, 0.9), Vector3(18.6, 11.4, 0.0)],
	"dentro": [Vector3(21.45, 10.8, 0.0), Vector3(21.45, 8.6, 0.0)],
}
## A cuánto (u) tiene que acercarse Mid para que el gato siga.
const CERCA := 2.4
## En la puerta de casa hay menos sitio: ahí espera a tenerla más cerca.
const CERCA_SALIDA := 1.6
## La valla: de baranda a muro, en el arranque de la escalera oeste (casilla 5,6).
const VALLA_Z := -0.4
const VALLA_X := Vector2(-7.6, -3.4)
## El puente alto, cerrado durante el tutorial: sin esto se llega abajo por la otra escalera sin saltar.
const CIERRE_PUENTE_X := -3.2
## La reja del mercado: x de la línea, el hueco que abre la palanca (z) y la palanca.
const REJA_X := 14.8
const REJA_HUECO := Vector2(11.0, 15.0)
const PALANCA := Vector2(13.5, 15.6)
## El círculo de sueño (u) y lo que avisa antes de caer (s).
const SUENO_RADIO := 1.15
const SUENO_AVISO := 1.8
## La boca del túnel respecto al centro de la casilla `ENTRADA_CUEVA` (metros de la maqueta).
const BOCA_DESDE_CASILLA := Vector2(1.21, -0.98)

var tutorial: Tut
var gato: Tut.Gato
var valla: Node3D
var _boca := Vector2.ZERO
var _cierre_boca: Array = []
var _cierre_reja: Array = []
var _portones: Array[Node3D] = []
var _mango: Node3D
var _tablones: MeshInstance3D
var _circulo: Node3D
var _circulo_centro := Vector3.ZERO
var _t_sueno := -1.0
var _rodo := false
var _espera_sueno := 0.0
var _libro_visto := false
var _bayas: Node3D


func _ready() -> void:
	tutorial = Tut.crear(self)
	super._ready()
	Tut.registrar_niveles()
	for nombre: String in ["PuertaCasaMid", "PuertaValle"]:
		var n := get_node_or_null(nombre)
		if n != null:
			remove_child(n)
			n.queue_free()
	var c := Terreno3D.centro_de(Tut.ENTRADA_CUEVA, ALTO)
	_boca = Vector2((c.x - ORIGEN.x) / ESCALA, (c.z - ORIGEN.z) / ESCALA) + BOCA_DESDE_CASILLA
	_montar_valla()
	_montar_cierre_puente()
	_montar_reja()
	_montar_entrada()
	_montar_gato()
	add_child(tutorial)
	tutorial.cambiar("seguir")


## Punto de la maqueta con la altura que pisa Mid ahí.
func suelo(x: float, z: float) -> Vector3:
	var p := punto_maqueta(x, z)
	p.y += Terreno3D.relieve_terreno_en(p)
	return p


func en_maqueta(p: Vector3) -> Vector2:
	return Vector2((p.x - ORIGEN.x) / ESCALA, (p.z - ORIGEN.z) / ESCALA)


func _puntos(tramo: String) -> Array:
	var r: Array = []
	for v: Vector3 in RUTA_GATO[tramo]:
		var q := Vector2(v.x, v.y)
		if tramo == "dentro":
			q += _boca - Vector2(21.45, 9.2)
		r.append([suelo(q.x, q.y), v.z])
	return r


## ---- Montaje ----

func _montar_valla() -> void:
	valla = Valla.new()
	valla.name = "VallaBaja"
	add_child(valla)
	var a := suelo(VALLA_X.x, VALLA_Z)
	var b := suelo(VALLA_X.y, VALLA_Z)
	valla.call("montar", a, b)


## Barrera (solo para Mid) de `a` a `b`; devuelve lo apuntado para poder quitarlo.
func _barrera_quitable(a: Vector2, b: Vector2, r: float = 0.0) -> Array:
	var antes: Dictionary = {}
	for c in Terreno3D.jambas:
		antes[c] = (Terreno3D.jambas[c] as Array).size()
	_barrera(a, b, r)
	var puestos: Array = []
	for c in Terreno3D.jambas:
		var lista: Array = Terreno3D.jambas[c]
		for i in range(int(antes.get(c, 0)), lista.size()):
			puestos.append([c, lista[i]])
	return puestos


func _quitar_barrera(puestos: Array) -> void:
	for d: Array in puestos:
		if Terreno3D.jambas.has(d[0]):
			(Terreno3D.jambas[d[0]] as Array).erase(d[1])
	puestos.clear()


## Una pila de cajas (dos alturas) de `a` a `b`.
func _cajas(a: Vector2, b: Vector2) -> void:
	var paquete := load("res://arte/piezas/caja.tscn") as PackedScene
	var k := 0.45
	var paso := 1.02 * k
	var pa := suelo(a.x, a.y)
	var pb := suelo(b.x, b.y)
	var n := maxi(1, ceili(pa.distance_to(pb) / paso))
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p := a.lerp(b, t)
		for piso in 2:
			var caja := paquete.instantiate() as Node3D
			Valla.quitar_choques(caja)
			caja.scale = Vector3.ONE * k
			caja.rotation.y = 0.08 * float((i + piso) % 3 - 1)
			add_child(caja)
			caja.position = suelo(p.x, p.y) + Vector3.UP * (0.8 * k * float(piso))


func _montar_cierre_puente() -> void:
	var a := Vector2(CIERRE_PUENTE_X, -5.0 - PRETIL - 0.3)
	var b := Vector2(CIERRE_PUENTE_X, -5.0 + PRETIL + 0.3)
	_barrera(a, b, 0.0)
	_cajas(Vector2(CIERRE_PUENTE_X, -6.6), Vector2(CIERRE_PUENTE_X, -3.4))


func _montar_reja() -> void:
	_barrera(Vector2(REJA_X, PIE_TALUD_Z - METE), Vector2(REJA_X, REJA_HUECO.x), 0.0)
	_barrera(Vector2(REJA_X, REJA_HUECO.y), Vector2(REJA_X, BARANDA_SUR_Z + METE), 0.0)
	_cierre_reja = _barrera_quitable(Vector2(REJA_X, REJA_HUECO.x), Vector2(REJA_X, REJA_HUECO.y))
	_cajas(Vector2(REJA_X, 9.6), Vector2(REJA_X, REJA_HUECO.x))
	_cajas(Vector2(REJA_X, REJA_HUECO.y), Vector2(REJA_X, 19.0))
	var hoja := load("res://arte/piezas/cancela_madera.tscn") as PackedScene
	var ancho := (REJA_HUECO.y - REJA_HUECO.x) * 0.5
	for i in 2:
		var h := hoja.instantiate() as Node3D
		Valla.quitar_choques(h)
		h.scale = Vector3.ONE * (ancho * ESCALA / 2.31)
		h.rotation.y = PI * 0.5
		add_child(h)
		h.position = suelo(REJA_X, REJA_HUECO.x + ancho * (float(i) + 0.5))
		_portones.append(h)
	var palanca := Node3D.new()
	palanca.name = "Palanca"
	add_child(palanca)
	palanca.position = suelo(PALANCA.x, PALANCA.y)
	palanca.add_child((load("res://arte/meshy/fisica/palanca_base.gltf") as PackedScene).instantiate())
	_mango = (load("res://arte/meshy/fisica/palanca_mango.gltf") as PackedScene).instantiate() as Node3D
	_mango.position = Vector3(0.0, 0.5, 0.0)
	_mango.rotation.z = 0.6
	palanca.add_child(_mango)
	_barrera(PALANCA, PALANCA, 0.35)


## El Túnel de los custodios: se le quitan los tablones a la maqueta (pasan a una malla aparte, que se aparta con E), se viste la boca con el
## arco de ladrillo y dos montones de sillares de la plaza, y se abren las barreras de ese rincón.
func _montar_entrada() -> void:
	var bajo := _raiz_tf.find_child("MourindadeBaja", true, false) as Node3D
	var plaza := _raiz_tf.find_child("MourindadePlaza", true, false) as Node3D
	var tablas := recortar(bajo, _raiz_tf, AABB(Vector3(20.0, -0.1, 9.08), Vector3(3.0, 3.16, 0.42)), true)
	_tablones = MeshInstance3D.new()
	_tablones.name = "TablonesDelTunel"
	_tablones.mesh = tablas
	_raiz_tf.add_child(_tablones)
	var negro := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.7)
	negro.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.012, 0.01, 0.014)
	negro.material_override = m
	negro.position = Vector3(_boca.x, 1.35, _boca.y - 0.1)
	_raiz_tf.add_child(negro)
	var arco := (load("res://arte/piezas/arco_moura_ladrillo.tscn") as PackedScene).instantiate() as Node3D
	arco.name = "ArcoEntrada"
	arco.position = Vector3(_boca.x, 0.0, _boca.y + 0.35)
	_raiz_tf.add_child(arco)
	var sillares := recortar(plaza, _raiz_tf, AABB(Vector3(-17.4, 4.72, -8.7), Vector3(2.8, 2.0, 1.8)), false)
	if sillares.get_surface_count() > 0:
		var centro := sillares.get_aabb()
		var pie := Vector3(centro.get_center().x, centro.position.y, centro.get_center().z)
		for d: Array in [[-2.5, -0.6, 0.0], [2.6, 0.7, PI]]:
			var monton := Node3D.new()
			monton.name = "SillaresEntrada"
			monton.position = Vector3(_boca.x + d[0], 0.0, _boca.y + d[1])
			monton.rotation.y = d[2]
			var malla := MeshInstance3D.new()
			malla.mesh = sillares
			malla.position = -pie
			monton.add_child(malla)
			_raiz_tf.add_child(monton)
			_barrera(Vector2(monton.position.x - 0.6, monton.position.z), Vector2(monton.position.x + 0.6, monton.position.z), 0.0)
	# Las barreras: fuera las del rincón (boca tapiada y extremo) y puestas las de la entrada.
	for c in Terreno3D.jambas:
		var lista: Array = Terreno3D.jambas[c]
		for i in range(lista.size() - 1, -1, -1):
			var h: Vector3 = lista[i]
			var p := en_maqueta(Vector3(h.x, 0.0, h.y))
			if p.x > 18.5 and p.y > PIE_TALUD_Z + 0.5 and p.y < _boca.y + 2.4:
				lista.remove_at(i)
	var fin := EXTREMO_BAJO_X + METE
	_barrera(Vector2(_boca.x - 1.7, PIE_TALUD_Z), Vector2(_boca.x - 1.7, _boca.y - 0.6), 0.0)      # el rincón se abre al oeste
	_barrera(Vector2(_boca.x - 1.7, _boca.y - 1.0), Vector2(_boca.x + 1.75, _boca.y - 1.0), 0.0)
	_barrera(Vector2(_boca.x + 1.75, _boca.y - 1.0), Vector2(_boca.x + 1.75, _boca.y + 2.8), 0.0)
	_barrera(Vector2(fin, _boca.y + 2.8), Vector2(_boca.x + 1.75, _boca.y + 2.8), 0.0)
	for lado: float in [-1.0, 1.0]:
		var pilar := Vector2(_boca.x + lado * 1.4, _boca.y + 0.35)
		_barrera(pilar, pilar, 0.15)
	_cierre_boca = _barrera_quitable(Vector2(_boca.x - 1.1, _boca.y + 0.55), Vector2(_boca.x + 1.1, _boca.y + 0.55))


## Los triángulos de las mallas de `raiz` que caen ENTEROS en `caja` (coordenadas de `marco`), juntos en una malla. Con `quitar`, además
## se borran de la maqueta (solo en esta copia: las mallas cargadas no se tocan).
static func recortar(raiz: Node3D, marco: Node3D, caja: AABB, quitar: bool) -> ArrayMesh:
	var salida := ArrayMesh.new()
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var t := marco.global_transform.affine_inverse() * mi.global_transform
		if not (t * mi.mesh.get_aabb()).intersects(caja):
			continue
		var resto := ArrayMesh.new()
		var cambiada := false
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var dentro := PackedInt32Array()
			var fuera := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var tri: PackedInt32Array = idx.slice(i, i + 3)
				if caja.has_point(v[tri[0]]) and caja.has_point(v[tri[1]]) and caja.has_point(v[tri[2]]):
					dentro.append_array(tri)
				elif quitar:
					fuera.append_array(tri)
			var mat := mi.mesh.surface_get_material(s)
			if not dentro.is_empty():
				salida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _parte(a, dentro, v, t.basis))
				salida.surface_set_material(salida.get_surface_count() - 1, mat)
				cambiada = true
			if quitar:
				var queda: Array = a.duplicate()
				queda[Mesh.ARRAY_INDEX] = fuera if not fuera.is_empty() else PackedInt32Array([0, 0, 0])
				resto.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, queda)
				resto.surface_set_material(s, mat)
		if quitar and cambiada:
			mi.mesh = resto
	return salida


static func _parte(a: Array, indices: PackedInt32Array, v: PackedVector3Array, base: Basis) -> Array:
	var nuevo: Dictionary = {}
	var verts := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colores := PackedColorArray()
	var idx := PackedInt32Array()
	var n0: Variant = a[Mesh.ARRAY_NORMAL]
	var u0: Variant = a[Mesh.ARRAY_TEX_UV]
	var c0: Variant = a[Mesh.ARRAY_COLOR]
	var giro := base.orthonormalized()
	for i in indices:
		if not nuevo.has(i):
			nuevo[i] = verts.size()
			verts.append(v[i])
			if n0 != null:
				normales.append(giro * (n0 as PackedVector3Array)[i])
			if u0 != null:
				uvs.append((u0 as PackedVector2Array)[i])
			if c0 != null:
				colores.append((c0 as PackedColorArray)[i])
		idx.append(nuevo[i])
	var r: Array = []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = verts
	if n0 != null:
		r[Mesh.ARRAY_NORMAL] = normales
	if u0 != null:
		r[Mesh.ARRAY_TEX_UV] = uvs
	if c0 != null:
		r[Mesh.ARRAY_COLOR] = colores
	r[Mesh.ARRAY_INDEX] = idx
	return r


func _montar_gato() -> void:
	gato = Tut.Gato.new()
	add_child(gato)
	gato.suelo = func(p: Vector3) -> Vector3:
		return Vector3(p.x, ALTO + Terreno3D.relieve_terreno_en(p), p.z)
	var v: Vector3 = RUTA_GATO["salida"][0]
	if gato.montar(self, suelo(v.x, v.y)):
		_bayas = Tut.bayas()
		gato.llevar(_bayas)
		gato.pj.mirar(Vector3(-0.4, 0.0, 1.0).normalized(), 1.0)


## ---- Los pasos ----

func paso_tutorial(delta: float) -> void:
	var jug := Tut.jugador_de(self)
	if jug == null or get("_velo") != null or gato == null or gato.pj == null:
		return
	_quitar_salidas_de_serie()
	if not Tut.pagina_escrita() and not get_tree().paused and tutorial.paso == "seguir":
		Tut.escribir_pagina(Tut.lanzador_de(self))      # quien empieza en la plaza también lleva su página
	var m := en_maqueta(jug.position)
	if not gato.andando() and gato.pj.visible and not get_tree().paused:
		var hacia := Vector3(jug.position.x - gato.pj.position.x, 0.0, jug.position.z - gato.pj.position.z)
		if hacia.length() > 0.2:
			gato.pj.mirar(hacia.normalized(), minf(1.0, delta * 6.0))
	var cerca: bool = not gato.andando() and Vector2(jug.position.x - gato.pj.position.x, jug.position.z - gato.pj.position.z).length() < (CERCA_SALIDA if tutorial.paso == "seguir" else CERCA)
	match tutorial.paso:
		"seguir":
			tutorial.aviso("¡Ahí está! Sigue al gatipedro.")
			if cerca:
				gato.ir(_puntos("valla"))
				tutorial.cambiar("saltar")
		"saltar":
			tutorial.aviso("Salta la valla: anda hacia ella y pulsa %s." % Tut.tecla("saltar"))
			if m.y > VALLA_Z + 1.0 and jug.en_suelo and absf(m.x + 5.4) < 2.4:
				tutorial.cambiar("ir_hogar")
		"ir_hogar":
			tutorial.aviso("Bien. Sigue al gatipedro.")
			if cerca:
				gato.ir(_puntos("hogar"))
				_espera_sueno = 0.0
				tutorial.cambiar("rodar")
		"rodar":
			_paso_rodar(jug, delta, cerca)
		"ir_mercado":
			tutorial.aviso("¡Libre! Sigue al gatipedro por el puente.")
			if cerca:
				gato.ir(_puntos("tunel"))
				tutorial.cambiar("palanca")
		"palanca":
			tutorial.aviso("El paso está cerrado. Tira de la palanca: %s." % Tut.tecla("interactuar"))
			if m.distance_to(PALANCA) < 2.0:
				tutorial.mostrar_pista("Tirar de la palanca")
				if tutorial.pulsa_interactuar():
					_abrir_reja()
					tutorial.cambiar("ir_tunel")
			else:
				tutorial.ocultar_pista()
		"ir_tunel":
			tutorial.aviso("La reja está abierta. Alcánzalo en el túnel.")
			if cerca:
				gato.soltar(suelo(17.6, 11.6) + Vector3.UP * 0.05)
				tutorial.cambiar("recoger")
		"recoger":
			tutorial.aviso("Ha soltado las bayas. Recógelas: %s." % Tut.tecla("interactuar"))
			if Vector2(jug.position.x - _bayas.global_position.x, jug.position.z - _bayas.global_position.z).length() < 1.2:
				tutorial.mostrar_pista("Recoger las bayas")
				if tutorial.pulsa_interactuar():
					_bayas.visible = false
					Estado.i().agregar("baya", 3)
					Sfx.play(self, "logro_acierto")
					tutorial.cambiar("bolsa")
			else:
				tutorial.ocultar_pista()
		"bolsa":
			tutorial.aviso("Lo que recoges va a la Bolsa. Ábrela: %s." % Tut.tecla("mochila"))
			var menu: MenuPestanas = Tut.lanzador_de(self).menu
			if menu != null and menu.abierta and menu.pestana == 0:
				set_meta("libro_permitido", true)
				_libro_visto = false
				tutorial.cambiar("libro")
		"libro":
			var lz := Tut.lanzador_de(self)
			if lz.menu != null and lz.menu.abierta:
				tutorial.aviso("")
			elif lz.libro_nuevo_abierto():
				_libro_visto = true
				tutorial.aviso("Tu página: fuego y flecha. Ciérralo con %s." % Tut.tecla("libro"))
			else:
				tutorial.aviso("Ahora abre el libro: %s." % Tut.tecla("libro"))
				if _libro_visto:
					remove_meta("libro_permitido")
					tutorial.cambiar("tablones")
		"tablones":
			tutorial.aviso("El gatipedro rasca los tablones del Túnel de los custodios. Apártalos.")
			if m.distance_to(_boca + Vector2(0.0, 1.4)) < 2.2:
				tutorial.mostrar_pista("Apartar los tablones")
				if tutorial.pulsa_interactuar():
					_abrir_boca()
					gato.ir(_puntos("dentro"))
					gato.llegado.connect(func() -> void: gato.pj.visible = false, CONNECT_ONE_SHOT)
					tutorial.cambiar("entrar")
			else:
				tutorial.ocultar_pista()
		"entrar":
			tutorial.aviso("Se ha colado dentro. Entra tras él en la cueva.")
			if absf(m.x - _boca.x) < 1.2 and m.y < _boca.y + 0.5:
				Tut.escribir_pagina(Tut.lanzador_de(self))
				tutorial.va_a_la_cueva = true
				if Niveles.ir_a(self, Tut.DESTINO_CUEVA):
					tutorial.cambiar("fin")
					Comun.sin_resumen()
				else:
					tutorial.va_a_la_cueva = false


func _quitar_salidas_de_serie() -> void:
	for nombre: String in ["a_casa", "a_valle"]:
		var s := find_child(nombre, true, false)
		if s != null:
			s.get_parent().remove_child(s)
			s.queue_free()


func _abrir_reja() -> void:
	_quitar_barrera(_cierre_reja)
	Sfx.play(self, "logro_acierto")
	var t := create_tween()
	t.tween_property(_mango, "rotation:z", -0.6, 0.25)
	for h in _portones:
		t.parallel().tween_property(h, "position:y", h.position.y - 1.2, 0.8)
	t.tween_callback(func() -> void:
		for h in _portones:
			h.visible = false)


func _abrir_boca() -> void:
	_quitar_barrera(_cierre_boca)
	Sfx.play(self, "logro_acierto")
	var t := create_tween()
	t.tween_property(_tablones, "position:y", -3.2, 0.8)
	t.tween_callback(func() -> void: _tablones.visible = false)


## El círculo de sueño: aviso en el suelo bajo Mid; se pasa rodando y saliendo. Si no, no hace daño y lo repite.
func _paso_rodar(jug: Jugador3D, delta: float, cerca: bool) -> void:
	tutorial.aviso("El gatipedro suelta sueño. Cuando salga el círculo, rueda fuera: %s mientras andas." % Tut.tecla("voltereta"))
	if _t_sueno < 0.0:
		_espera_sueno -= delta
		if cerca and _espera_sueno <= 0.0 and jug.en_suelo:
			_empezar_sueno(jug)
		return
	_t_sueno += delta
	_rodo = _rodo or jug._t_roll > 0.0
	var k := clampf(_t_sueno / SUENO_AVISO, 0.0, 1.0)
	(_circulo.get_node("Relleno") as Node3D).scale = Vector3(k, 1.0, k)
	if k < 1.0 or jug._t_roll > 0.0:
		return
	var fuera := Vector2(jug.position.x - _circulo_centro.x, jug.position.z - _circulo_centro.z).length() > SUENO_RADIO
	_circulo.queue_free()
	_circulo = null
	_t_sueno = -1.0
	if fuera and _rodo:
		Sfx.play(self, "logro_acierto")
		gato.ir(_puntos("mercado"))
		tutorial.cambiar("ir_mercado")
	else:
		_espera_sueno = 1.2


func _empezar_sueno(jug: Jugador3D) -> void:
	_t_sueno = 0.0
	_rodo = false
	_circulo_centro = jug.position
	_circulo = Node3D.new()
	_circulo.name = "CirculoSueno"
	add_child(_circulo)
	_circulo.position = _circulo_centro + Vector3.UP * 0.06
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = SUENO_RADIO - 0.08
	toro.outer_radius = SUENO_RADIO
	toro.rings = 48
	aro.mesh = toro
	aro.scale.y = 0.2
	aro.material_override = _material_sueno(0.95)
	_circulo.add_child(aro)
	var disco := MeshInstance3D.new()
	disco.name = "Relleno"
	var cil := CylinderMesh.new()
	cil.top_radius = SUENO_RADIO
	cil.bottom_radius = SUENO_RADIO
	cil.height = 0.01
	cil.radial_segments = 48
	disco.mesh = cil
	disco.material_override = _material_sueno(0.42)
	disco.scale = Vector3(0.01, 1.0, 0.01)
	_circulo.add_child(disco)
	var z := Label3D.new()
	z.text = "z z Z"
	z.font_size = 72
	z.pixel_size = 0.005
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.modulate = Color(0.8, 0.7, 1.0)
	z.position = Vector3(0.0, 2.0, 0.0)
	_circulo.add_child(z)
	gato.actuacion.reproducir("ronroneo")
	Sfx.play(self, "gato_maullido")


func _material_sueno(alfa: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.62, 0.42, 1.0, alfa)
	return m
