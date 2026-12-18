extends Node3D
## Conjunto completo: soportes, poleas, cuerda continua, cargas y bloqueo.
## Puede instanciarse en un nivel sin el laboratorio. Las acciones públicas
## sirven tanto a reglas de puzle como a la botonera de revisión.

signal cambio(abierto: bool)
signal equilibrio_alcanzado

const Sistema = preload("res://objetos/mecanismos/sistema_poleas.gd")
const EstadoCarga = preload("res://nucleo/materiales/estado_material.gd")
const AGUA_CARGA = preload("res://nucleo/water_rune.tres")
const CALOR_CARGA = preload("res://nucleo/fire_rune.tres")
const MATERIALES_CARGA: PackedStringArray = Materia.MATERIALES
# Masa relativa de una piedra seca = 1. Cada platillo contiene un lote homogéneo.
const VOLUMEN_CARGA := 1.0 / 2600.0
var lotes: Array[EstadoCarga] = []
const Circuito = preload("res://objetos/mecanismos/circuito_tuberia.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const Assets = preload("res://objetos/mecanismos/assets_conjuntos.gd")

@export_enum("contrapeso", "agua", "balanza") var tipo: String = "contrapeso"
@export var modelos: bool = true

const RADIO: float = 0.24
const TECHO: float = 4.5
const X_A: float = -1.74
const X_B: float = 1.74
const ALTO_CARGA: float = 1.6

var sistema = Sistema.new()
var circuito = Circuito.new()
var abierto: bool = false
var alineada: bool = false
var carga_izquierda: int = 0
var carga_derecha: int = 0
var puntos_cuerda: PackedVector3Array = PackedVector3Array()
var _a: Node3D
var _b: Node3D
var _cuerda: MeshInstance3D
var _poleas: Array = []
var _agua_cubo: MeshInstance3D
var _agua_deposito: MeshInstance3D
var _chorro: MeshInstance3D
var _fuga: MeshInstance3D
var _rebose: MeshInstance3D
var _retencion: MeshInstance3D
var _agua_tubos: Array = []
var _rueda_valvula: Node3D
var _piedras_a: Array = []
var _piedras_b: Array = []
var _ultima_posicion: float = -1.0
var _hierro: Material
var _piedra: Material
var _madera: Material
var _liq: Material
var _recipiente_cubo: Assets.Recipiente
var _recipiente_deposito: Assets.Recipiente
var _aguas_surco: Array = []
var _toma_desague: Vector3 = Vector3.ZERO
var _enganche_b: float = ALTO_CARGA


func _ready() -> void:
	# 8/12: materiales comunes de ruinas (piedra clara, madera, hierro mate); el hierro metálico puro salía negro en la revisión.
	_hierro = Geo.comun("hierro")
	_piedra = Geo.comun("piedra")
	_madera = Geo.comun("madera")
	_liq = AcueductoMeshy.material_agua()
	_enganche_b = 2.5 if modelos and tipo != "balanza" else ALTO_CARGA
	_montar()
	reiniciar()


func _montar() -> void:
	for x in [-1.5, 1.5]:
		# Los postes quedan FUERA de la carga y del hueco de paso de la reja.
		var poste_x: float = -2.45 if x < 0.0 else 3.0
		var pilar: Node3D = Assets.pieza(self, "pilar_guia", TECHO + 0.35, 1) if modelos else null
		if pilar != null:
			pilar.position = Vector3(poste_x, 0, -1.5)
		else:
			Geo.caja(self, Vector3(0.25, TECHO + 0.35, 0.25), Vector3(poste_x, (TECHO + 0.35) * 0.5, -1.5), _madera)
			Geo.caja(self, Vector3(0.65, 0.18, 0.9), Vector3(poste_x, 0.09, -1.5), _piedra)
		Geo.tubo(self, Vector3(x, TECHO, -1.55), Vector3(x, TECHO, 0.22), 0.065, _hierro)
		Geo.tubo(self, Vector3(poste_x, TECHO - 0.8, -1.5), Vector3(x, TECHO + 0.1, -0.8), 0.055, _hierro)
		_poleas.append(Geo.polea(self, Vector3(x, TECHO, 0), RADIO, _hierro, modelos))
	Geo.caja(self, Vector3(5.8, 0.22, 0.28), Vector3(0.275, TECHO + 0.3, -1.5), _madera)     # travesaño: viga de madera, no una barra negra
	_cuerda = MeshInstance3D.new()
	_cuerda.name = "CuerdaContinua"
	_cuerda.material_override = Geo.material(PesoColgante3D.COLOR_CUERDA)
	add_child(_cuerda)
	_a = Node3D.new()
	_a.name = "CargaA"
	add_child(_a)
	_b = StaticBody3D.new()
	_b.name = "CargaB"
	add_child(_b)
	if tipo == "balanza":
		_platillo(_a, _piedras_a)
		_platillo(_b, _piedras_b)
		# La aguja central lee el desnivel; no hay una tercera cuerda fantasma.
		Geo.caja(self, Vector3(0.09, 2.3, 0.12), Vector3(0, 1.15, -0.2), _madera)     # aguja central: poste de madera
		var marca: Material = Geo.comun("bronce")
		for x in [X_A, X_B]:
			Geo.caja(self, Vector3(1.3, 0.045, 0.12), Vector3(x, 0.87, -0.58), marca)
	else:
		_montar_reja()
		if tipo == "agua":
			_cubo()
			_hidraulica()
		else:
			var bloque: Node3D = Assets.pieza(_a, "bloque_encaje", 0.8, 1) if modelos else null
			if bloque == null:
				Geo.caja(_a, Vector3(0.65, 0.8, 0.65), Vector3(0, 0.4, 0), _piedra)
			_retencion = Geo.tubo(self, Vector3(X_A, 1.62, 0), Vector3(X_A - 0.45, 0.2, 0.2), 0.022, _madera)
			Geo.caja(self, Vector3(0.25, 0.25, 0.25), Vector3(X_A - 0.45, 0.12, 0.2), _hierro)
	for carga in ([_a, _b] if tipo == "balanza" else [_a]):
		Geo.tubo(carga, Vector3(0, 0.72, 0), Vector3(0, ALTO_CARGA, 0), 0.04, _hierro)


func _montar_reja() -> void:
	var modelo: Node3D = PiezaPuzle3D.crear("reja", {"modelos": modelos})
	modelo.set("sonido", false)
	add_child(modelo)
	modelo.position = Vector3(X_B, 0.12, 0)
	var limites := AABB(Vector3(-0.85, 0, -0.11), Vector3(1.7, 1.15, 0.22))
	var hoja: Node3D = modelo.find_child("hoja", true, false) as Node3D
	if hoja != null:
		hoja.reparent(_b, false)
		hoja.position = Vector3.ZERO
		# Marco y hoja conservan la MISMA escala uniforme. Aplastar solo la
		# hoja estropeaba el asset y desacoplaba la colisión del modelo.
		limites = hoja.transform * Pulsador3D.aabb_de(hoja)
		# La hoja sube 1,50 m y el marco mide 2,40: sin esto asomaba por encima del dintel. Un cajón de piedra la guarda.
		Geo.cajon_rastrillo(self, modelo.position, Geo.ALTO_MARCO_REJA, limites.end.y + sistema.recorrido + 0.02)
	else:
		Geo.caja(_b, Vector3(1.7, 1.15, 0.16), Vector3(0, 0.575, 0), _hierro)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = limites.size
	col.shape = box
	col.position = limites.get_center()
	_b.add_child(col)
	# Tirante hasta el MISMO punto que utiliza la geometría de la cuerda.
	var cima: float = limites.end.y
	Geo.caja(_b, Vector3(0.07, maxf(_enganche_b - cima, 0.07), 0.07), Vector3(0, (_enganche_b + cima) * 0.5, 0), _hierro)


func _platillo(p: Node3D, piedras: Array) -> void:
	var plataforma: Node3D = Assets.pieza(p, "balsa", 1.15) if modelos else null
	if plataforma != null:
		plataforma.position.y = 0.045 - (plataforma.get_meta("caja") as AABB).size.y
	else:
		Geo.caja(p, Vector3(1.15, 0.09, 1.0), Vector3.ZERO, _madera)
	for dx in [-0.5, 0.5]:
		for dz in [-0.4, 0.4]:
			Geo.tubo(p, Vector3(dx, 0.05, dz), Vector3(0, ALTO_CARGA, 0), 0.018, _madera)
	for i in range(3):
		var roca: Node3D = Assets.pieza(p, "bloque_prensa", 0.3) if modelos else null
		if roca == null:
			roca = Geo.caja(p, Vector3(0.3, 0.28, 0.4), Vector3.ZERO, _piedra)
			roca.position.y = 0.19
		else:
			roca.position.y = 0.05
		roca.position.x = (i - 1) * 0.32
		roca.rotation.y = float(i) * 0.17
		piedras.append(roca)


func _cubo() -> void:
	if modelos:
		_montar_cubo_modelado()
		return
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		var duela := Geo.caja(_a, Vector3(0.19, 0.7, 0.06), Vector3(cos(a) * 0.46, 0.35, sin(a) * 0.46), _madera)
		duela.rotation.y = PI * 0.5 - a
	Geo.caja(_a, Vector3(0.85, 0.06, 0.85), Vector3(0, 0.03, 0), _madera)
	for h in [0.12, 0.6]:
		var aro := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.46
		torus.outer_radius = 0.49
		aro.mesh = torus
		aro.material_override = _hierro
		aro.position.y = h
		_a.add_child(aro)
	Geo.tubo(_a, Vector3(-0.4, 0.6, 0), Vector3(0, ALTO_CARGA, 0), 0.025, _hierro)
	Geo.tubo(_a, Vector3(0.4, 0.6, 0), Vector3(0, ALTO_CARGA, 0), 0.025, _hierro)
	_agua_cubo = Geo.tubo(_a, Vector3.ZERO, Vector3.UP, 0.415, _liq)
	_chorro = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.045, _liq)
	_fuga = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.025, _liq)
	_rebose = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.035, _liq)


func _hidraulica() -> void:
	if modelos:
		_hidraulica_modelos()
		return
	var ruta := PackedVector3Array([Vector3(-3.1, 3.8, 0.3), Vector3(-2.6, 3.8, 0.3), Vector3(-2.6, 3.3, 0.3), Vector3(X_A, 3.3, 0.3)])
	circuito.configurar(ruta)
	var cobre: Material = Geo.material(Color(0.52, 0.3, 0.17), true)
	for i in range(1, ruta.size()):
		Geo.tuberia(self, ruta[i - 1], ruta[i], circuito.radio, cobre)
		var agua := Geo.tubo(self, ruta[i - 1], ruta[i], circuito.radio * 0.78, _liq)
		_agua_tubos.append(agua)
		# Juntas de unión visibles en cada extremo del tramo.
		var d: Vector3 = (ruta[i] - ruta[i - 1]).normalized()
		Geo.tubo(self, ruta[i] - d * 0.05, ruta[i] + d * 0.025, circuito.radio + 0.055, cobre)
	# Depósito elevado abierto: el agua empieza AQUÍ, con una salida conectada.
	Geo.caja(self, Vector3(1.25, 0.14, 1.3), Vector3(-3.5, 3.72, 0.3), _piedra)
	for dx in [-0.64, 0.64]:
		Geo.caja(self, Vector3(0.1, 0.75, 1.3), Vector3(-3.5 + dx, 4.125, 0.3), _piedra)
	for dz in [-0.64, 0.64]:
		Geo.caja(self, Vector3(1.3, 0.75, 0.1), Vector3(-3.5, 4.125, 0.3 + dz), _piedra)
	for dx in [-0.45, 0.45]:
		Geo.caja(self, Vector3(0.16, 3.7, 0.2), Vector3(-3.5 + dx, 1.85, -0.1), _madera)
	_agua_deposito = Geo.caja(self, Vector3(1.16, 1, 1.16), Vector3.ZERO, _liq)
	_rueda_valvula = Node3D.new()
	add_child(_rueda_valvula)
	_rueda_valvula.position = Vector3(-2.85, 3.8, 0.52)
	Geo.caja(_rueda_valvula, Vector3(0.35, 0.06, 0.06), Vector3.ZERO, cobre)
	Geo.tubo(self, Vector3(X_A + 0.28, 0.1, 0.3), Vector3(X_A + 0.28, 0.02, 0.3), 0.13, _hierro)


func soltar() -> void:
	sistema.retenido = false


func poner_valvula(si: bool) -> void:
	circuito.valvula = si


func poner_desague(si: bool) -> void:
	circuito.desague = si


func cargar_izquierda(cantidad: int) -> void:
	carga_izquierda = clampi(cantidad, 0, 3)


func cargar_derecha(cantidad: int) -> void:
	carga_derecha = clampi(cantidad, 0, 3)


func masa_carga(lado: int) -> float:
	return lotes[lado].masa() * (carga_izquierda if lado == 0 else carga_derecha)


func cambiar_carga(lado: int) -> void:
	var indice := (MATERIALES_CARGA.find(lotes[lado].id) + 1) % MATERIALES_CARGA.size()
	lotes[lado] = EstadoCarga.new(MATERIALES_CARGA[indice], VOLUMEN_CARGA)
	_tenir_carga(lado)


func humedecer_carga(lado: int, mojar: bool) -> void:
	var lote := lotes[lado]
	if (carga_izquierda if lado == 0 else carga_derecha) == 0:
		return
	if lote.ajustar_humedad(AGUA_CARGA if mojar else CALOR_CARGA):
		_tenir_carga(lado)


func _tenir_carga(lado: int) -> void:
	var lote := lotes[lado]
	var base := Color(String(EstadoCarga.Catalogo.DATOS[lote.id].color))
	var tono := Geo.material(base.lerp(Color("2479bd"), lote.humedad * 0.65))
	var piezas: Array = _piedras_a if lado == 0 else _piedras_b
	for pieza in piezas:
		if pieza is MeshInstance3D:
			pieza.material_override = tono
		for malla in pieza.find_children("*", "MeshInstance3D", true, false):
			malla.material_override = tono


func reiniciar() -> void:
	sistema.reiniciar()
	sistema.retenido = tipo == "contrapeso"
	sistema.masa_a = 3.4 if tipo == "contrapeso" else 0.8
	sistema.masa_b = 2.0
	circuito.reiniciar()
	carga_izquierda = 0
	carga_derecha = 0
	if tipo == "balanza":
		lotes.clear()
		for lado in range(2):
			lotes.append(EstadoCarga.new("piedra", VOLUMEN_CARGA))
			_tenir_carga(lado)
		sistema.posicion = sistema.recorrido * 0.5
	_ultima_posicion = -1.0
	actualizar(0.0)


func _physics_process(delta: float) -> void:
	actualizar(delta)


func actualizar(delta: float) -> void:
	if tipo == "agua":
		circuito.avanzar(delta)
		sistema.masa_a = 0.8 + circuito.receptor * 5.0
	elif tipo == "balanza":
		sistema.masa_a = 0.8 + masa_carga(0)
		sistema.masa_b = 0.8 + masa_carga(1)
	sistema.avanzar(delta)
	_a.position = Vector3(X_A, sistema.altura_a(), 0)
	_b.position = Vector3(X_B, sistema.altura_b(), 0)
	var nuevo: bool = sistema.posicion > 1.3
	if nuevo != abierto:
		abierto = nuevo
		cambio.emit(abierto)
	var encajada: bool = tipo == "balanza" and not sistema.retenido and carga_izquierda > 0 and carga_derecha > 0 and is_equal_approx(sistema.masa_a, sistema.masa_b) and absf(sistema.posicion - sistema.recorrido * 0.5) < 0.06 and absf(sistema.velocidad) < 0.05
	if encajada and not alineada:
		equilibrio_alcanzado.emit()
	alineada = encajada
	if _retencion != null:
		_retencion.visible = sistema.retenido
	for i in range(_piedras_a.size()):
		_piedras_a[i].visible = i < carga_izquierda
		_piedras_b[i].visible = i < carga_derecha
	if absf(sistema.posicion - _ultima_posicion) > 0.00001:
		_dibujar_cuerda()
		_ultima_posicion = sistema.posicion
	if tipo == "agua":
		_dibujar_agua()


func _dibujar_cuerda() -> void:
	puntos_cuerda = PackedVector3Array([Vector3(X_A, _a.position.y + ALTO_CARGA, 0), Vector3(X_A, TECHO, 0)])
	for i in range(1, 25):
		var a: float = lerpf(PI, PI * 0.5, float(i) / 24.0)
		puntos_cuerda.append(Vector3(-1.5 + RADIO * cos(a), TECHO + RADIO * sin(a), 0))
	puntos_cuerda.append(Vector3(1.5, TECHO + RADIO, 0))
	for i in range(1, 25):
		var a: float = lerpf(PI * 0.5, 0.0, float(i) / 24.0)
		puntos_cuerda.append(Vector3(1.5 + RADIO * cos(a), TECHO + RADIO * sin(a), 0))
	puntos_cuerda.append(Vector3(X_B, _b.position.y + _enganche_b, 0))
	_cuerda.mesh = Geo.cuerda(puntos_cuerda)
	for p in _poleas:
		p.rotation.z = sistema.posicion / RADIO


func longitud_cuerda() -> float:
	var longitud: float = 0.0
	for i in range(1, puntos_cuerda.size()):
		longitud += puntos_cuerda[i - 1].distance_to(puntos_cuerda[i])
	return longitud


func _dibujar_agua() -> void:
	if _recipiente_cubo != null:
		_dibujar_agua_modelos()
		return
	var h: float = circuito.receptor / circuito.capacidad_receptor * 0.58
	Geo.colocar_tubo(_agua_cubo, Vector3(0, 0.065, 0), Vector3(0, 0.065 + h, 0))
	_agua_deposito.scale.y = maxf(circuito.deposito / circuito.area_deposito, 0.001)
	_agua_deposito.position = Vector3(-3.5, 3.8 + _agua_deposito.scale.y * 0.5, 0.3)
	_agua_deposito.visible = circuito.deposito > 0.0001
	_rueda_valvula.rotation.z = PI * 0.5 if circuito.valvula else 0.0
	var acumulada: float = 0.0
	for i in range(_agua_tubos.size()):
		var largo_tramo: float = circuito.puntos[i].distance_to(circuito.puntos[i + 1])
		var lo: float = INF
		var hi: float = -INF
		for paquete in circuito.paquetes:
			if float(paquete.hasta) >= acumulada and float(paquete.desde) <= acumulada + largo_tramo:
				lo = minf(lo, maxf(float(paquete.desde), acumulada))
				hi = maxf(hi, minf(float(paquete.hasta), acumulada + largo_tramo))
		_agua_tubos[i].visible = hi > lo
		if hi > lo:
			Geo.colocar_tubo(_agua_tubos[i], circuito.punto(lo), circuito.punto(hi))
		acumulada += largo_tramo
	_chorro.visible = circuito.caudal_salida > 0.00001
	if _chorro.visible:
		Geo.colocar_tubo(_chorro, circuito.puntos[-1], Vector3(X_A, _a.position.y + 0.065 + h, 0.3))
	_fuga.visible = circuito.desague and circuito.liquido() > 0.00001
	if _fuga.visible:
		Geo.colocar_tubo(_fuga, Vector3(X_A + 0.28, _a.position.y + 0.06, 0.3), Vector3(X_A + 0.28, 0.03, 0.3))
	_rebose.visible = circuito.receptor >= circuito.capacidad_receptor - 0.00001 and circuito.caudal_salida > 0.00001
	if _rebose.visible:
		Geo.colocar_tubo(_rebose, Vector3(X_A + 0.46, _a.position.y + 0.64, 0.3), Vector3(X_A + 0.46, 0.03, 0.3))


func _montar_cubo_modelado() -> void:
	_recipiente_cubo = Assets.Recipiente.new()
	_recipiente_cubo.montar(_a, "embudo_bosque", 1.4)
	# Colgado de una cuerda no tiene patas: se le quitan las del soporte (el caño del desagüe se queda).
	var salida_modelo: Vector3 = AcueductoMeshy.v3(_recipiente_cubo.medidas.cano_salida)
	Assets.quitar_patas(_recipiente_cubo.modelo, 1, 0.7, salida_modelo, 0.16, 0.6)
	# La salida del modelo hace de desagüe: se ve el tapón y no nace un
	# chorro debajo del recipiente sin un agujero que lo explique.
	circuito.capacidad_receptor = _recipiente_cubo.capacidad
	_toma_desague = _recipiente_cubo.salida()
	for x in [-0.5, 0.5]:
		Geo.tubo(_a, Vector3(x, 1.12, 0), Vector3(0, ALTO_CARGA, 0), 0.025, _hierro)
	_agua_cubo = _recipiente_cubo.agua
	_chorro = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.035, _liq)
	_fuga = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.025, _liq)
	_rebose = Geo.tubo(self, Vector3.ZERO, Vector3.UP, 0.025, _liq)
	var tapadera := Geo.caja(_a, Vector3(0.08, 0.14, 0.2), _toma_desague + Vector3(0.02, 0, 0), _hierro)
	tapadera.name = "TaponDesague"
	# El grifo visible corresponde a la posición medida del caño.
	Geo.tubo(self, Vector3(X_A + _toma_desague.x, 0.1, _toma_desague.z), Vector3(X_A + _toma_desague.x, 0.02, _toma_desague.z), 0.13, _hierro)


func _hidraulica_modelos() -> void:
	_montar_deposito_modelado()
	var inicio: Vector3 = _recipiente_deposito.salida()
	var fin := Vector3(X_A, 3.3, 0.3)
	circuito.configurar(PackedVector3Array([inicio, fin]))
	# Los assets creados son canales abiertos. Se montan como un acueducto
	# inclinado, no se hace subir el agua por una columna sin presión.
	var surco: Node3D = AcueductoMeshy.tender_surco([inicio, fin], Vector3.FORWARD)
	surco.name = "AcueductoConCaudal"
	add_child(surco)
	var direccion: Vector3 = (fin - inicio).normalized()
	for pieza in surco.get_children():
		var p: Node3D = pieza
		AcueductoMeshy.recortar(p, Plane(-(global_basis * direccion), to_global(inicio)))
		AcueductoMeshy.recortar(p, Plane(global_basis * direccion, to_global(fin)))
		var k: float = AcueductoMeshy.k_recto()
		var agua := MeshInstance3D.new()
		agua.name = "CaudalDentroDelSurco"
		agua.material_override = AcueductoMeshy.material_agua(true)
		p.add_child(agua)
		var base: ArrayMesh = AcueductoMeshy.lamina_rejilla("surco_recto", AcueductoMeshy.nivel_agua("surco_recto", k), float(p.get_meta("x_min", -INF)), float(p.get_meta("x_max", INF)))
		if base == null:
			continue
		var vals := PackedFloat32Array()
		var vertices: PackedVector3Array = base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			vals.append((surco.transform * p.transform * v - inicio).dot(direccion))
		_aguas_surco.append({"nodo": agua, "base": base, "valores": vals})
	# Apoyos del canal: la pieza no queda suspendida por decoración.
	for t in [0.2, 0.8]:
		var apoyo: Vector3 = inicio.lerp(fin, t)
		Geo.tubo(self, Vector3(apoyo.x, 0.05, apoyo.z - 0.2), apoyo - Vector3(0, 0.1, 0), 0.055, _hierro)
	_rueda_valvula = Node3D.new()
	_rueda_valvula.name = "ValvulaFuente"
	add_child(_rueda_valvula)
	_rueda_valvula.position = inicio + Vector3(0.02, 0.03, 0)
	Geo.caja(_rueda_valvula, Vector3(0.08, 0.24, 0.18), Vector3(0, 0.08, 0), Geo.comun("bronce"))     # válvula de bronce, no negra
	Geo.caja(_rueda_valvula, Vector3(0.3, 0.045, 0.045), Vector3(0, 0.22, 0), Geo.comun("bronce"))


func _montar_deposito_modelado() -> void:
	_recipiente_deposito = Assets.Recipiente.new()
	_recipiente_deposito.montar(self, "embudo", 6.8)
	_colocar_salida(_recipiente_deposito, Vector3(-2.9, 3.8, 0.3))
	circuito.fondo_deposito = _recipiente_deposito.altura_para(0.0)
	circuito.altura_deposito = _recipiente_deposito.altura_para
	_agua_deposito = _recipiente_deposito.agua
	var caja: AABB = Pulsador3D.aabb_de(_recipiente_deposito.modelo)
	var suelo: Vector3 = _recipiente_deposito.modelo.position
	for dx in [-0.45, 0.45]:
		var pilar: Node3D = Assets.pieza(self, "pilar_guia", suelo.y, 1)
		if pilar != null:
			pilar.position = Vector3(suelo.x + dx, 0, suelo.z - 0.45)
	Geo.caja(self, Vector3(caja.size.x * 6.8, 0.1, caja.size.z * 6.8), suelo - Vector3(0, 0.05, 0), _piedra)     # mesa del depósito: losa de piedra


func _colocar_salida(recipiente: Assets.Recipiente, donde: Vector3) -> void:
	recipiente.modelo.position = donde - AcueductoMeshy.v3(recipiente.medidas.cano_salida) * recipiente.escala


func _dibujar_agua_modelos() -> void:
	_recipiente_cubo.poner_volumen(circuito.receptor)
	_recipiente_deposito.poner_volumen(circuito.deposito)
	_rueda_valvula.rotation.x = PI * -0.5 if circuito.valvula else 0.0
	var lo: float = INF
	var hi: float = -INF
	for paquete in circuito.paquetes:
		lo = minf(lo, maxf(float(paquete.desde), 0))
		hi = maxf(hi, minf(float(paquete.hasta), circuito.largo))
	for ac in _aguas_surco:
		ac.nodo.visible = hi > lo
		if hi > lo:
			ac.nodo.mesh = AcueductoMeshy.lamina_entre(ac.base, ac.valores, lo, hi)
	_chorro.visible = circuito.caudal_salida > 0.00001
	if _chorro.visible:
		var dentro: Vector3 = _recipiente_cubo.centro_agua(circuito.receptor)
		dentro.x = 0.0
		dentro.z = 0.3
		Geo.colocar_tubo(_chorro, circuito.puntos[-1], _a.position + dentro)
	var tapadera: Node3D = _a.get_node("TaponDesague")
	tapadera.position.y = _toma_desague.y + (0.25 if circuito.desague else 0.0)
	_fuga.visible = circuito.desague and circuito.liquido() > 0.00001
	if _fuga.visible:
		var desde: Vector3 = _a.position + _toma_desague
		Geo.colocar_tubo(_fuga, desde, Vector3(desde.x, 0.03, desde.z))
	_rebose.visible = circuito.receptor >= circuito.capacidad_receptor - 0.00001 and circuito.caudal_salida > 0.00001
	if _rebose.visible:
		var desde: Vector3 = _a.position + _recipiente_cubo.centro_agua(circuito.receptor)
		desde.z += 0.48
		Geo.colocar_tubo(_rebose, desde, Vector3(desde.x, 0.03, desde.z))
