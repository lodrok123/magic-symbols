extends "res://presentacion/prueba_test2.gd"


## El GridMap es el suelo visible y el plano que lee el cargador común.
## Cada planta del GridMap equivale a medio escalón de Sumicio.
func _construir_suelo(_dibujar: bool = true) -> void:
	super._construir_suelo(false)


## 26/11: las juntas y los bordes de Sumicio (relieve, relieve de la junta, borde extendido y fundido, mezcla de hierba, tinte) viven en
## `presentacion/acabado_suelo.gd`, que leen TAMBIÉN todos los niveles de la maqueta (los del generador de mapas incluidos). Se afinan allí, con el porqué
## de cada valor; aquí solo quedan los nombres de siempre apuntando a ese script.
const RUGOSIDAD_SUMICIO := AcabadoSuelo.RUGOSIDAD
const RELIEVE_HIERBA_SUMICIO := AcabadoSuelo.RELIEVE_HIERBA
const RELIEVE_JUNTA_SUMICIO := AcabadoSuelo.RELIEVE_JUNTA
const BORDE_EXTIENDE_SUMICIO := AcabadoSuelo.BORDE_EXTIENDE
const BORDE_FUNDIDO_SUMICIO := AcabadoSuelo.BORDE_FUNDIDO
const BORDE_TINTE_SUMICIO := AcabadoSuelo.BORDE_TINTE
const BORDE_FUERZA_SUMICIO := AcabadoSuelo.BORDE_FUERZA
const MEZCLA_HIERBA_SUMICIO := AcabadoSuelo.MEZCLA_HIERBA


## 12/12/2026 · fase 1 del pueblo: humo, niebla, montes, color de pallozas, empedrado de granito y luz (interruptor `Aspecto.activo`).
const Aldea = preload("res://escenas/monte_sumicio_aldea.gd")
const Aspecto = preload("res://escenas/monte_sumicio_aspecto.gd")
## 12/12/2026: corrales con animales fuera de la empalizada, en la subida (y un jabalí manso que pasea).
const Corrales = preload("res://escenas/monte_sumicio_corrales.gd")
## 12/12/2026: la escalinata de la Torre (peldaños de granito) y las peñas del cerro.
const Escalinata = preload("res://escenas/monte_sumicio_escalinata.gd")


func _ready() -> void:
	Aspecto.antes_de_montar(self)
	super._ready()
	Aspecto.entorno(_env)


## Letra de suelo que pintó el GridMap en cada casilla (sin los marcadores encima).
var _letra_pintada: Dictionary = {}


func _leer_nivel_de(raiz: Node) -> void:
	super._leer_nivel_de(raiz)
	_letra_pintada.clear()
	var suelo := raiz.get_node_or_null("Suelo") as GridMap
	if suelo == null:
		return
	var alto: Dictionary = {}
	for u in suelo.get_used_cells():
		var c := Vector2i(u.x, u.z) - _origen
		if not alto.has(c) or int(alto[c]) < u.y:
			alto[c] = u.y
			_letra_pintada[c] = HorneadorNivel.letra_de_item(suelo.mesh_library, suelo.get_cell_item(u))


## Un marcador (inicio, entradas…) no cambia el color del suelo: manda lo pintado en el GridMap.
func _tipo_suelo(c: Vector2i) -> int:
	var l: String = _letra(c)
	if _letra_pintada.has(c) and not HorneadorNivel.LETRAS_SUELO.contains(l):
		match String(_letra_pintada[c]):
			"g":
				return 2
			"R":
				return 3
			_:
				return 0
	return super._tipo_suelo(c)


func _instanciar_nivel() -> void:
	var maqueta := $Maqueta
	var plano := _nivel_raiz as Node3D
	_nivel_raiz = null
	maqueta.add_child(plano)
	plano.position = _desplaza


## 14/11 (Pablo: «las colisiones son por casilla; ponlas TODAS por malla, hay muchos muros invisibles»): Monte Sumicio usa la solidez por
## COLISIÓN REAL, como los bosques. Antes se quedaba en casillas porque la fuente medía a la altura fija del suelo base y aquí el suelo está a
## 2-3 u (ahora mide en el suelo de cada casilla: Terreno3D.FuenteNodos.suelo_de). Los cuerpos los pone la maqueta (montar) y la vegetación.
## Lo que se bloqueó mientras mandaban las casillas (bordes del mapa, muros y muebles de los interiores, cofres) pasa a la fuente nueva
## conservando su forma: con un nodo apuntado (`bloquear(c, nodo)`), choca con ese nodo; sin él, la casilla entera, como antes.
func _activar_solidez_por_nodos() -> void:
	var antes := Terreno3D.fuente
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or Terreno3D.mundo_s != self:
		return
	var n: int = Lanzador3D.activar_fuente_nodos(self)
	var nueva := Terreno3D.fuente
	var fijos: Dictionary = antes.get("_fijos") if antes != null else {}
	var sin_sellar: Dictionary = antes.get("contorno_sin_sellado") if antes != null else {}
	var con_forma := 0
	var sin_forma: Dictionary = {}
	for c in _bloqueadas.keys():
		var lista: Array = fijos.get(c, [])
		var puestos := 0
		for r in lista:
			var nodo := (r as WeakRef).get_ref() as Node3D
			if nodo != null and nodo.is_inside_tree():
				nueva.bloquear(c, nodo)
				puestos += 1
		if puestos == 0:
			nueva.bloquear_completa(c)
			sin_forma[_tipo_de_bloqueo(c)] = int(sin_forma.get(_tipo_de_bloqueo(c), 0)) + 1
		else:
			con_forma += 1
			if sin_sellar.has(c):
				nueva.contorno_sin_sellado[c] = true
	# 22/12/2026: el mensaje de antes («2658 bloqueos, 3 con forma») parecía decir que casi todo chocaba como casilla entera sin objeto; son vacío, borde e interior.
	print("Solidez por colisión: %d casillas tocadas por piezas · %d bloqueos de antes: %d con la forma de su objeto, %d vacío fuera de lo pintado, %d borde del mapa, %d muro de interior, %d otros" % [
		n, _bloqueadas.size(), con_forma, int(sin_forma.get("vacio", 0)), int(sin_forma.get("borde", 0)), int(sin_forma.get("interior", 0)), int(sin_forma.get("otro", 0))])


## Solo para el mensaje de consola: de qué es un bloqueo de casilla entera (vacío fuera de lo pintado, borde del mapa, muro de una sala de interior, otro).
func _tipo_de_bloqueo(c: Vector2i) -> String:
	if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c):
		return "vacio"
	for sala in $Interiores.get_children():
		if sala.has_method("contiene") and sala.contiene(c):
			return "interior"
	if c.x <= 0 or c.y <= 0 or c.x >= _lado - 1 or c.y >= _lado - 1:
		return "borde"
	return "otro"


func _antes_de_cargar_partida() -> void:
	$Maqueta.montar()
	_retirar_base_visual_torre()
	_vestir_suelo()
	Aspecto.vestir(self, $Maqueta)
	Escalinata.montar(self)
	Corrales.montar(self)
	var jugador := get_node("Jugador3D") as Jugador3D
	var inicio := jugador.position
	inicio.y = Terreno3D.y_pies(Terreno3D.celda_de(inicio))
	jugador.position = inicio
	jugador.pj.position = inicio
	jugador.puntos_inicio = inicio
	var oficios := preload("res://escenas/monte_sumicio_oficios.gd").new()
	oficios.name = "Oficios"
	add_child(oficios)
	oficios.montar(jugador)
	var aldea := Aldea.new()
	aldea.name = "Zocalos"
	add_child(aldea)
	aldea.montar($Maqueta)
	if Escalinata.activo and Aspecto.activo and not OS.get_cmdline_user_args().has("sumicio-clasico"):
		var cumbre:=preload("res://escenas/monte_sumicio_cumbre.gd").new()
		cumbre.name="Cumbre"
		$AspectoSumicio.add_child(cumbre)
		cumbre.montar.call_deferred(self)


func _retirar_base_visual_torre() -> void:
	# El mapa ya se leyó. Estas dos columnas de tierra taparían el hueco de la Bajada.
	var centro: Vector2i = $Interiores/TorreVerde.centro + _origen
	var suelo: GridMap = $Maqueta.suelo
	for u in suelo.get_used_cells():
		if u.x == centro.x + 2 and u.z in [centro.y, centro.y + 1]:
			suelo.set_cell_item(u, -1)


## 2/12/2026 (Pablo, tras ver la pared del hueco de la Bajada con la arena pintada: «sí, los laterales»): los LADOS de los bloques de hierba y de tierra
## del GridMap llevan la misma textura del terreno que su cara de arriba (presentacion/hierba_terreno.gd, tierra_terreno.gd), con su tinte. Antes:
## hierba_arriba.png en los de hierba y path_arriba.png (arena) en los de tierra. El empedrado no cambia. `false` = los laterales de siempre.
const LATERALES_TERRENO: bool = true

## Devuelve la biblioteca que queda en el GridMap. Trabaja sobre una COPIA en memoria: suelo_monte_sumicio.tres no se toca.
func _laterales_del_terreno(suelo: GridMap) -> MeshLibrary:
	var lib: MeshLibrary = suelo.mesh_library
	if not LATERALES_TERRENO or lib == null:
		return lib
	var nueva: MeshLibrary = lib.duplicate() as MeshLibrary
	var hechas: Dictionary = {}       # malla original -> copia con el material nuevo (HIERBA y HIERBA_MEDIA comparten malla)
	for id in nueva.get_item_list():
		var nombre: String = nueva.get_item_name(id)
		var capa: GDScript = HierbaTerreno if nombre.begins_with("HIERBA") else (TierraTerreno if nombre.begins_with("TIERRA") else null)
		var malla: BoxMesh = lib.get_item_mesh(id) as BoxMesh
		if capa == null or malla == null or not capa.activa(estilo):
			continue
		if not hechas.has(malla):
			var mat: StandardMaterial3D = malla.material as StandardMaterial3D
			if mat == null:
				continue
			mat = mat.duplicate() as StandardMaterial3D
			mat.albedo_texture = load(capa.COLOR) as Texture2D
			# el tinte de la receta es un multiplicador en lineal; el color del material se guarda en sRGB
			var c: Color = mat.albedo_color.srgb_to_linear()
			var t: Vector3 = capa.TINTE
			mat.albedo_color = Color(c.r * t.x, c.g * t.y, c.b * t.z, c.a).linear_to_srgb()
			var copia: BoxMesh = malla.duplicate() as BoxMesh
			copia.material = mat
			hechas[malla] = copia
		nueva.set_item_mesh(id, hechas[malla])
	if hechas.is_empty():
		return lib
	suelo.mesh_library = nueva
	return nueva


## Costuras como en EoW: la cara de arriba de cada bloque del GridMap lleva el shader común del suelo
## (texturas en coordenadas de mundo + tiras «joint» con ruido entre tipos), así la unión hierba/camino
## no sigue la arista de la casilla. Los lados conservan el material de la loseta.
func _vestir_suelo() -> void:
	if _mat_suelo == null:
		return
	# 14/11 (Pablo: «¿puedes subir la normal del suelo?»): más relieve que en el resto de niveles (0,5). La tecla B sigue ciclando 0 · 0,5 · 1.
	# 26/11: los mismos ajustes que lleva ya la maqueta para todo nivel (`_aplicar_juntas_entremezcladas`); se repiten aquí por si esa pasada se apagó.
	_rugosidad = AcabadoSuelo.aplicar(_mat_suelo, "sumicio", _rugosidad)
	# El tipo «piedra» de Sumicio es el empedrado (las losas claras del bosque no van aquí).
	if ResourceLoader.exists(SUELO + "empedrado_sumicio.png"):
		_mat_suelo.set_shader_parameter("t_piedra", _tex(SUELO + "empedrado_sumicio.png"))
	Aspecto.suelo(_mat_suelo)
	Aldea.suelo(_mat_suelo,$Maqueta.casas())
	# Las rampas laterales del GridMap quedan debajo de los nuevos sillares.
	if Escalinata.activo and Aspecto.activo and not OS.get_cmdline_user_args().has("sumicio-clasico"):
		_mat_suelo.shader.code=_mat_suelo.shader.code.replace("vec2 aldea=pm.xz;", "vec2 aldea=pm.xz; if(abs(pm.x-24.15)<1.17 && pm.z>18.4 && pm.z<27.6){discard;}")
	# Una malla aparte con la cara de arriba de cada columna (la biblioteca del GridMap no se toca).
	var suelo: GridMap = $Maqueta.suelo
	var lib := _laterales_del_terreno(suelo)
	var tope: Dictionary = {}
	for u in suelo.get_used_cells():
		var item := suelo.get_cell_item(u)
		var caja := lib.get_item_mesh(item) as BoxMesh
		if caja == null:
			continue
		# Con la orientación de la casilla: una loseta girada desplaza su altura en otro eje.
		var giro := suelo.get_basis_with_orthogonal_index(suelo.get_cell_item_orientation(u))
		var y := suelo.map_to_local(u).y + (giro * lib.get_item_mesh_transform(item).origin).y + absf((giro * caja.size).y) * 0.5
		var c := Vector2i(u.x, u.z)
		if not tope.has(c) or float(tope[c]) < y:
			tope[c] = y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var m := suelo.cell_size.x * 0.5
	for c in tope:
		var p := suelo.map_to_local(Vector3i(c.x, 0, c.y))
		p.y = float(tope[c]) + 0.02
		var a := p + Vector3(-m, 0, -m)
		var b := p + Vector3(m, 0, -m)
		var d := p + Vector3(m, 0, m)
		var e := p + Vector3(-m, 0, m)
		for v in [a, b, d, a, d, e]:
			st.add_vertex(v)
	var tapas := MeshInstance3D.new()
	tapas.name = "TapasEoW"
	tapas.mesh = st.commit()
	tapas.material_override = _mat_suelo
	tapas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suelo.add_child(tapas)
	# Las rampas llevan el mismo shader, así las costuras siguen por la pendiente.
	var pendientes := suelo.get_parent().get_node_or_null("Pendientes") as PendientesSuelo3D
	if pendientes:
		pendientes.material_juego = _mat_suelo
		pendientes.construir()     # ya con el nivel en su sitio: las rampas se apuntan en Terreno3D para los pies

# Sólo el exterior del Monte. Los planos de las casas, la torre y los guiones conservan su propia cámara.
func _colocar_camara() -> void:
	super._colocar_camara()
	if _camara==null or _jugador==null or not is_inside_tree():return
	if _guion_activo or not Escalinata.activo or not Aspecto.activo or OS.get_cmdline_user_args().has("sumicio-clasico"):
		_camara.projection=Camera3D.PROJECTION_ORTHOGONAL
		return
	diorama_fuerza=.012
	var z:=_foco.z
	var eje:=lerpf(24.15,26.45,smoothstep(29.,41.,z))-4.6*smoothstep(53.,68.,z)
	var centro:=1.-smoothstep(1.79,6.62,absf(_foco.x-eje))
	var abierto:=smoothstep(15.7,29.7,z)*centro
	var perspectiva:=abierto*(1.-.46*smoothstep(39.,53.,z))
	var angulo:=clampf(lerpf(46.,17.,perspectiva)+INCLINACION-_incl,15.,74.)
	var adelante:=lerpf(3.,12.25,perspectiva)
	var distancia:=lerpf(7.7,7.36,perspectiva)*clampf(_tam_camara/6.,.67,1.67)
	var eje_cam:=Basis(Vector3.UP,deg_to_rad(_giro_cam))
	var ojo:=_foco+eje_cam*Vector3(0,sin(deg_to_rad(angulo)),cos(deg_to_rad(angulo)))*distancia
	var mira:=eje_cam*Vector3(0,-sin(deg_to_rad(angulo-adelante)),-cos(deg_to_rad(angulo-adelante)))
	_camara.projection=Camera3D.PROJECTION_PERSPECTIVE
	_camara.fov=lerpf(45.,62.5,perspectiva)
	_camara.near=.08
	_camara.far=270.
	_camara.transform=Transform3D(Basis.looking_at(mira,Vector3.UP),ojo)
