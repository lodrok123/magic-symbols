extends "res://laboratorios/piloto_v8/piloto_arte_v8.gd"
## ASPECTO PILOTO PARA BOSQUES GENERADOS (5/12/2026). Decisión de Pablo (DIARIO 5/12, «Sí, enlázalo»): el generador de mapas ofrece el aspecto del piloto
## de arte V8 y la cámara A como interruptor, solo en bosques NUEVOS (parámetro `aspecto_piloto: true`; ver herramientas/generador_mapas/exportador_mapa.gd).
##
## El vestido V3–V8 está compuesto a mano: sus ANCLAS (ruta, claros de luz, colinas, huellas de puzles, altar, puente…) son coordenadas del mapa PilotoArteV8.
## Aquí las anclas salen del MAPA que se carga (mundo/datos_nivel/mapas/<nivel>.txt), que se lee antes de montar nada:
##   · sendero  = las casillas `g` (camino del generador): un campo de distancias sustituye a los tramos escritos a mano;
##   · claros   = el interior de las salas: un punto es claro cuanto más lejos está de la masa `#`. Pasillos y bordes quedan a la sombra del dosel;
##   · huellas  = el rectángulo de las piezas de cada puzle (ids `catN_…` / `catsN_…`): dentro no se viste nada y sus paredes son matorral;
##   · piezas   = junto a cualquier `; pieza` (enemigos, cofres, jarrones, fuentes…) no se viste y el relieve se aplana;
##   · corros de helecho, flores en masa y rocas bajas se reparten solos por los bordes de los claros (nada sólido: no cambia por dónde se pasa).
## Lo que NO se pone (es del mapa hecho a mano): terraza, santuario, casa de castro, puente y escalera vestidos, brasero, roble, cofre, hitos y rayos de sol.
## Primer paso de la opción A: luz, suelo, hierba, masas y matas de cierre. Hitos y rincones, después.
##
## El mapa ha de ser CUADRADO (toda la cadena del piloto recorre `_lado` × `_lado`): el exportador lo completa con masa `#` si no lo es.
## Sigue siendo el guion del laboratorio (Ctrl+F1 alterna el piloto y la base, Ins la cámara): no toca ningún archivo del juego.

## 16/12/2026 · Pablo: «para los árboles que estén muy lejos o de fondo, usar imágenes»: los árboles del fondo de fuera del mapa que quedan
## lejos se dibujan como una imagen plana que mira a la cámara, no como el modelo de 12.000 triángulos. Ver `ArteBosque._montar_fondo`.
## Encendido de serie en todos los bosques desde el 16/12 (Pablo, tras probarlo en DemoNovedades).
@export var fondo_imagenes: bool = true

## 17/12/2026 · Pablo, tras probarlo en la cabaña: «con lod 0,12 no aprecio empeoramiento de la calidad y sí veo mejora en el rendimiento, vamos por ahí».
## Árboles por distancia, modo Rápido de serie: calidad normal cerca de la cámara; lejos, LOD basto y sin sombra (ver arboles_por_distancia.gd).
## En la cabaña bajó de 31 a 11–13 ms de GPU. `arboles_comparar` enseña el rótulo y la tecla L (Original / Equilibrado / Rápido) para compararlo.
@export var arboles_por_distancia: bool = true
@export var arboles_comparar: bool = false

const RES_CAMPO: int = 4                ## muestras por casilla de los campos de distancia
const TOPE_CAMPO: float = 2.0            ## casillas: más lejos de esto, el campo vale el tope
const FUERA := Vector2(-1000.0, -1000.0)

var _g_filas: PackedStringArray = PackedStringArray()
var _g_lado: int = 0
var _g_huellas: Array[Rect2i] = []
var _g_no_vestir: Dictionary = {}        ## casillas con pieza y sus 8 vecinas
var _g_planas: Dictionary = {}           ## casillas donde el relieve se aplana (piezas y huellas)
var _g_n: int = 0
var _g_senda: PackedFloat32Array = PackedFloat32Array()
var _g_muro: PackedFloat32Array = PackedFloat32Array()
var _g_plano: PackedFloat32Array = PackedFloat32Array()
var _g_md5: String = ""


func _ready() -> void:
	# La luz del piloto es una tarde FIJA. El nivel se llama «Bosque…», así que la maqueta le montaba el ciclo de día y noche, que reescribe el sol y deja
	# el ambiente a la mitad (0,30 en vez de 0,60): sombras casi negras (Pablo, 5/12: «las sombras son antinaturales»). Aquí no se monta.
	var ciclo_antes: bool = CicloDia3D.CICLO_ACTIVO
	CicloDia3D.CICLO_ACTIVO = false
	super._ready()
	CicloDia3D.CICLO_ACTIVO = ciclo_antes
	if get_node_or_null("CicloDia3D") != null:
		push_warning("piloto_arte_gen: el ciclo de día se ha montado igualmente; la luz no será la del piloto.")
	# Fuera los rótulos del laboratorio: esto es un nivel, no una comparación.
	if _hud_cp != null:
		_hud_cp.visible = false
	if _rotulo_v4 != null:
		_rotulo_v4.visible = false
	if arboles_por_distancia:
		var arboles: Node = preload("res://laboratorios/piloto_gen/arboles_por_distancia.gd").new()
		arboles.name = "ArbolesPorDistancia"
		arboles.comparar = arboles_comparar
		add_child(arboles)
	print("GEN: mapa %d × %d, %d huellas de puzle, %d casillas sin vestir, %d corros, %d manchas de flores, %d rocas" % [_g_lado, _g_lado, _g_huellas.size(),
		_g_no_vestir.size(), GRUPOS.size(), FLORES.size(), ROQUEDOS.size()])


# ---------------------------------------------------------------------------------------------------------------------
#  Lectura del mapa y anclas
# ---------------------------------------------------------------------------------------------------------------------

func _gl(x: int, z: int) -> String:
	if z < 0 or z >= _g_filas.size() or x < 0 or x >= _g_filas[z].length():
		return "#"
	return _g_filas[z][x]


func _g_leer_mapa() -> void:
	var texto := FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel)
	_g_md5 = texto.md5_text()
	var piezas_de: Dictionary = {}      # grupo de puzle -> [casillas]
	for cruda in texto.split("\n"):
		var linea := String(cruda).rstrip("\r")
		if linea == "":
			continue
		if not linea.begins_with(";"):
			_g_filas.append(linea)
			continue
		var t := linea.substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza" or not t[3].is_valid_int() or not t[4].is_valid_int() or t[2] == "zona_recolectables":
			continue
		var c := Vector2i(t[3].to_int(), t[4].to_int())
		_g_planas[c] = true
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				_g_no_vestir[c + Vector2i(dx, dz)] = true
		var id := String(t[1])
		if id.begins_with("cat") and id.contains("_"):
			var grupo := id.get_slice("_", 0)
			if grupo.trim_prefix("cats").trim_prefix("cat").is_valid_int():
				if not piezas_de.has(grupo):
					piezas_de[grupo] = []
				(piezas_de[grupo] as Array).append(c)
	_g_lado = _g_filas.size()
	for grupo in piezas_de:
		var r := Rect2i(piezas_de[grupo][0], Vector2i.ONE)
		for c in piezas_de[grupo]:
			r = r.expand(c).expand((c as Vector2i) + Vector2i.ONE)
		r = r.grow(1)
		_g_huellas.append(r)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_g_planas[Vector2i(x, z)] = true


## Distancia en casillas (Chebyshev, hasta `tope`) de la casilla a la masa `#` más cercana.
func _g_a_muro(x: int, z: int, tope: int = 3) -> int:
	for r in range(1, tope + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) == r and _gl(x + dx, z + dz) == "#":
					return r
	return tope + 1


func _g_lejos_de(lista: Array, p: Vector2, minimo: float) -> bool:
	for q in lista:
		if Vector2(q[0], q[1]).distance_to(p) < minimo:
			return false
	return true


func _anclas_v8() -> void:
	_g_leer_mapa()
	_g_campos()
	var centro := Vector2(_g_lado, _g_lado) * 0.5
	var inicio := Vector2i(int(centro.x), int(centro.y))
	for z in _g_lado:
		for x in _g_lado:
			if _gl(x, z) == "S":
				inicio = Vector2i(x, z)
	# Nada de lo compuesto a mano: fuera del mapa o vacío.
	RUTA.clear()
	RAMAL_CASTRO.clear()
	RAMAL_BRASERO.clear()
	RAMALES_V8 = []
	MONTICULOS.clear()
	VISTAS = [[inicio, 0.0]]
	TZ0 = FUERA
	TZ1 = FUERA
	ALTAR = FUERA
	ESC = FUERA
	PUENTE = Vector3(FUERA.x, FUERA.y, FUERA.y)
	CASA = FUERA
	BRASERO = FUERA
	BANCO = FUERA
	COFRE = FUERA
	PETROGLIFO_ENTRADA = FUERA
	MENHIR_CRUCE = FUERA
	ARBOLES_TERRAZA.clear()
	ARBOLES_TERRAZA.append(FUERA)
	ARBOLES_TERRAZA.append(FUERA)
	RIBERA_Z = Vector2(1.0, _g_lado - 1.0)
	RIBERA_N = mini(5 * _g_lado * _g_lado, 12000)
	ARBOLES_NOMBRE = []
	MADERA_CAIDA = []
	DERIVA = []
	BOLOS = []
	COLINAS.clear()
	LOMAS_TERRAZA = []
	AFLORA_TERRAZA = []
	LOMOS_V7 = []
	VAGUADA_V7 = FUERA
	HOMBRO_V7 = FUERA
	ROBLE_HITO = FUERA
	ESQUINA_POZA = Rect2(FUERA, Vector2.ZERO)
	HOJAS_CENTRO = centro
	CLAROS = []
	CALZADAS = []
	AFLORAMIENTOS = []
	SITIOS_PARADA = []
	CEBOS_GLIFO = []
	HOJAS_GRANDES = []
	SETAS_BRILLO = []
	# Lo que se reparte solo, por los bordes de los claros. Todo decorado sin cuerpo: no cambia por dónde se pasa.
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("aspecto piloto " + nivel)
	GRUPOS = []
	FLORES = []
	ROQUEDOS = []
	var corros: Array = []
	var flores: Array = []
	var rocas: Array = []
	var candidatas: Array = []
	for z in range(1, _g_lado - 1):
		for x in range(1, _g_lado - 1):
			if ".,".contains(_gl(x, z)) and not _g_no_vestir.has(Vector2i(x, z)) and not _en_puzle(Vector2i(x, z)):
				candidatas.append(Vector2i(x, z))
	# Barajado propio (con el dado de la semilla): el orden de las casillas no ha de notarse.
	for i in range(candidatas.size() - 1, 0, -1):
		var j := dado.randi_range(0, i)
		var tmp: Vector2i = candidatas[i]
		candidatas[i] = candidatas[j]
		candidatas[j] = tmp
	var tope_corros := _g_lado * _g_lado / 60
	var tope_flores := _g_lado * _g_lado / 90
	var tope_rocas := _g_lado * _g_lado / 160
	for c in candidatas:
		var p := Vector2(c.x + 0.5, c.y + 0.5) + Vector2(dado.randf_range(-0.3, 0.3), dado.randf_range(-0.3, 0.3))
		var muro := _g_a_muro(c.x, c.y)
		if _dist_senda(p * S) < 1.6:
			continue
		if muro == 1 and rocas.size() < tope_rocas and _g_lejos_de(rocas, p, 6.0) and dado.randf() < 0.35:
			rocas.append([p.x, p.y, dado.randi_range(1, 5), dado.randf_range(0.6, 1.1), false])
		elif muro == 1 and corros.size() < tope_corros and _g_lejos_de(corros, p, 3.0):
			corros.append([p.x, p.y])
		elif muro == 2 and flores.size() < tope_flores and _g_lejos_de(flores, p, 4.0):
			var especie: String = ["lavanda", "margarita", "lupino"][(c.x / 12 + (c.y / 12) * 2) % 3]
			flores.append([p.x, p.y, dado.randf() * PI, dado.randf_range(1.6, 2.6), dado.randi_range(22, 40), especie])
	for q in corros:
		GRUPOS.append(Vector2(q[0], q[1]))
	FLORES = flores
	ROQUEDOS = rocas


# ---------------------------------------------------------------------------------------------------------------------
#  Campos de distancia (sendero, masa y piezas), muestreados con interpolación bilineal
# ---------------------------------------------------------------------------------------------------------------------

func _g_dist_casilla(p: Vector2, x: int, z: int) -> float:
	return p.distance_to(Vector2(clampf(p.x, x * S, (x + 1) * S), clampf(p.y, z * S, (z + 1) * S)))


func _g_campos() -> void:
	_g_n = _g_lado * RES_CAMPO + 1
	var paso := S / float(RES_CAMPO)
	var tope := TOPE_CAMPO * S
	_g_senda.resize(_g_n * _g_n)
	_g_muro.resize(_g_n * _g_n)
	_g_plano.resize(_g_n * _g_n)
	var radio := int(ceilf(TOPE_CAMPO))
	for iz in _g_n:
		for ix in _g_n:
			var p := Vector2(ix, iz) * paso
			var cx := mini(int(p.x / S), _g_lado - 1)
			var cz := mini(int(p.y / S), _g_lado - 1)
			var a_senda := tope
			var a_no_senda := tope
			var a_muro := tope
			var a_plano := tope
			for dz in range(-radio, radio + 1):
				for dx in range(-radio, radio + 1):
					var x := cx + dx
					var z := cz + dz
					var letra := _gl(x, z)
					var d := _g_dist_casilla(p, x, z)
					if letra == "g":
						a_senda = minf(a_senda, d)
					else:
						a_no_senda = minf(a_no_senda, d)
					if letra == "#":
						a_muro = minf(a_muro, d)
					if _g_planas.has(Vector2i(x, z)):
						a_plano = minf(a_plano, d)
			# De momento: lo hondo que está el punto dentro de la banda de camino (negativo) o su distancia a ella (positivo).
			_g_senda[iz * _g_n + ix] = (a_senda - a_no_senda) if a_senda < tope else 1000.0
			_g_muro[iz * _g_n + ix] = a_muro
			_g_plano[iz * _g_n + ix] = a_plano if a_plano < tope else 1000.0
	# El sendero es el EJE de la banda, no la banda entera (el generador abre el camino con 2-6 casillas de ancho y en los claros lo llenaba todo de tierra):
	# un punto de la banda está en el eje si es casi tan hondo como el más hondo de su alrededor. Queda una senda de ~2 × MEDIA_SENDA de ancho.
	var hondo := PackedFloat32Array()
	hondo.resize(_g_n * _g_n)
	for i in _g_n * _g_n:
		hondo[i] = maxf(0.0, -_g_senda[i])
	var alcance := int(1.25 * RES_CAMPO)     # más alcance = senda a trozos donde la banda cambia de ancho
	for iz in _g_n:
		for ix in _g_n:
			var i := iz * _g_n + ix
			if hondo[i] <= 0.0:
				if _g_senda[i] < 999.0:
					_g_senda[i] += MEDIA_SENDA
				continue
			var cima := 0.0
			for jz in range(maxi(iz - alcance, 0), mini(iz + alcance, _g_n - 1) + 1):
				for jx in range(maxi(ix - alcance, 0), mini(ix + alcance, _g_n - 1) + 1):
					cima = maxf(cima, hondo[jz * _g_n + jx])
			_g_senda[i] = minf((cima - hondo[i]) - MEDIA_SENDA, hondo[i] + MEDIA_SENDA) if cima > 0.0 else MEDIA_SENDA


func _g_muestra(campo: PackedFloat32Array, p: Vector2) -> float:
	var q := (p * float(RES_CAMPO) / S).clamp(Vector2.ZERO, Vector2.ONE * float(_g_n - 1) - Vector2.ONE * 0.0001)
	var x := int(q.x)
	var z := int(q.y)
	var f := q - Vector2(x, z)
	var i := z * _g_n + x
	return lerpf(lerpf(campo[i], campo[i + 1], f.x), lerpf(campo[i + _g_n], campo[i + _g_n + 1], f.x), f.y)


## Distancia (u) al sendero: 0 en el eje de la banda de camino del generador (ver `_g_campos`). El resto de la banda es prado con hierba
## (ver `_peso_hierba_v4`). Así el sendero no se come los claros.
const MEDIA_SENDA: float = 0.9
func _dist_senda(p: Vector2, _solo_principal: bool = false) -> float:
	return maxf(0.0, _g_muestra(_g_senda, p) + 0.70)


## 16/12/2026 · Las casillas de CUENCA (letra `c`: fosos y vasos de los puzles de agua) cuentan como agua para el suelo del piloto. Pablo, jugando
## DemoNovedades: «se ha dibujado el suelo en vez de pozo para el agua». El suelo continuo solo se abría en `~` y `b`, y tapaba el foso con una losa.
## Con esto la malla no cubre la cuenca ni su borde (se ve el foso del terreno base), el relieve se aplana al acercarse y dentro no se suma altura.
func _dist_agua(p: Vector2) -> float:
	var d := super._dist_agua(p)
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var v := c + Vector2i(dx, dy)
			if _gl(v.x, v.y) == "c":
				var q := Vector2(clampf(p.x, v.x * S, (v.x + 1) * S), clampf(p.y, v.y * S, (v.y + 1) * S))
				d = minf(d, p.distance_to(q))
	return d


func _desplazamiento(p: Vector2) -> float:
	if _gl(floori(p.x / S), floori(p.y / S)) == "c":
		return 0.0
	return super._desplazamiento(p)


## La casilla de camino `g` es prado: la maqueta la pintaba entera de tierra por su letra, y la senda la pone ya la máscara del piloto (`_dist_senda`).
func _tipo_suelo(c: Vector2i) -> int:
	if _gl(c.x, c.y) == "g":
		return 0
	return super._tipo_suelo(c)


## La hierba también crece en las casillas de camino, fuera de la tierra pintada (el piloto solo la sembraba en `.` y `,`).
func _peso_hierba_v4(x: float, z: float) -> float:
	var c := Vector2i(floori(x / S), floori(z / S))
	if _gl(c.x, c.y) != "g":
		return super._peso_hierba_v4(x, z)
	var p := Vector2(x, z)
	return lerpf(0.16, 0.85, smoothstep(0.22, 0.76, _vruido(p / 4.0, 821))) * smoothstep(1.0, 2.6, _dist_agua(p)) * smoothstep(0.58, 1.45, _dist_senda(p))


## Claro de luz: 0 pegado a la masa (y dentro de ella), 1 en el interior de una sala. Los pasos estrechos quedan a la sombra.
## El río y sus orillas cuentan siempre como claro (Pablo, 12/12/2026, «la lámina negra de sombras que se monta a la orilla del río»):
## las masas de dosel son discos que solo dan sombra y el sol del AGUA no los ve (contrato del agua), así que sobre un río estrecho la
## sombra tapaba las dos orillas y el agua seguía al sol. No se cuelga dosel a menos de RIBERA_AL_SOL del agua.
const RIBERA_AL_SOL: float = 5.5      ## u; la sombra de una masa se abre hasta ~3,6 u de su punto

func _claro(p: Vector2) -> float:
	return maxf(smoothstep(1.5, 3.9, _g_muestra(_g_muro, p)), 1.0 - smoothstep(RIBERA_AL_SOL - 1.5, RIBERA_AL_SOL, _dist_agua(p)))


func _en_puzle(c: Vector2i, margen: int = 0) -> bool:
	for h in _g_huellas:
		if h.grow(margen).has_point(c):
			return true
	return false


## Distancia (u) a lo que ha de quedar llano: huellas de puzle y casillas con pieza.
func _dist_puzle(p: Vector2) -> float:
	return _g_muestra(_g_plano, p)


func _libre(p: Vector2, margen: float = 1.3) -> bool:
	if _g_no_vestir.has(Vector2i(floori(p.x / S), floori(p.y / S))):
		return false
	return super._libre(p, margen)


## El mapa entero (piezas incluidas) entra en la clave de lo que se guarda en disco.
func _clave_cache() -> String:
	return (super._clave_cache() + _g_md5).md5_text()


# ---------------------------------------------------------------------------------------------------------------------
#  Lo compuesto a mano no se pone
# ---------------------------------------------------------------------------------------------------------------------

func _terraza() -> void:
	pass


func _santuario() -> void:
	pass


func _casa_castro() -> void:
	pass


func _puente_y_escalera() -> void:
	pass


func _hitos_del_camino() -> void:
	pass


func _claro_del_brasero() -> void:
	pass


func _roble_del_puente() -> void:
	pass


func _plaza_del_santuario() -> void:
	pass


func _cebos() -> void:
	pass


func _hitos_v8() -> void:
	pass


func _farol_v8() -> void:
	pass


func _atmosfera() -> void:
	super._atmosfera()
	# Rayos de sol, brasa, columna del altar, luciérnagas y luz del cofre: van con los hitos del mapa hecho a mano.
	for nombre in ["RayosDeSol", "RayosDeLosClarosV7", "LuzPetroglifo", "Luciernagas", "BrasaV7", "ChispasDelBrasero", "ColumnaDelAltar"]:
		var n := _atm.get_node_or_null(nombre)
		if n != null:
			n.queue_free()
	if _luz_cofre != null:
		_luz_cofre.queue_free()
		_luz_cofre = null
	var vigia := get_node_or_null("VigiaDelCofreV7")
	if vigia != null:
		vigia.queue_free()


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	if _rotulo_v4 != null:
		_rotulo_v4.text = ""


## La tecla Tab del laboratorio salta a otra escena de prueba: aquí no.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_TAB:
		return
	super._unhandled_input(event)
