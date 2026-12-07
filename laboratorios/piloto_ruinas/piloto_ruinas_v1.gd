extends "res://laboratorios/lab_camara_perspectiva_3d.gd"
## PILOTO DE ARTE DE LAS RUINAS, V1 (6/12/2026). Lo mismo que se hizo con el bosque (pilotos V3 a V9) y con la cueva (V1 y V2), en las ruinas.
##
## BASE: la cárcel sumicia de prueba (escenas/PruebaCarcelSumicia.tscn, nivel CarcelSumicia) tal como está: muros gruesos del pack Stylescape,
## su losa, techo de sombra con boquetes y la luz «mazmorra_techada». No se toca ninguno de sus archivos: el piloto es una capa encima que se
## enciende y se apaga (Ctrl+F1). Se ve con la cámara A4, como los otros pilotos, para que el alzado de los muros entre en cuadro.
##
## REFERENCIAS (las dos propias de Pablo en revision_ruinas_2026-12-02: el pazo de granito con hiedra y el pasillo de losas con haces dorados; y
## del tablero de referencias, Tunic «ruinas con un haz de luz que cruza», Tiny Glade «muros cálidos a la luz de la tarde», Kena «ruina tragada
## por la vegetación»). Lo ya decidido que el piloto respeta: piedra de tonos grisáceos (2/12: lo cálido lo pone la luz, no el material),
## texturas y material del pack sin teñir, techo de sombra con boquetes (3/12), fuego naranja y nunca amarillo, nada deformado (escala uniforme).
##
## QUÉ HACE ESTA V1 (como la fase B del plan V7 del bosque y la V1 de la cueva: primero luz, valor y paleta):
##   1 · Luz de tarde por los boquetes: el sol entra dorado; la sombra deja de ser gris y se tiñe de azul violáceo.
##   2 · Cada charco de sol rebota: una luz cálida sin sombra que sube por los muros de al lado.
##   3 · Donde entra el sol, crece: musgo, hierba y helechos en cada charco de luz. Es lo que rompe el llano de losa.
##   4 · La ruina se la traga la vegetación: hiedra colgando de la coronación de los muros y matas al pie.
##   5 · Aire: el polvo de los haces se dora, hay motas flotando y se van los pétalos y hojas del bosque.
## Los braseros no se tocan en esta V1 (su luz sale del sistema de estados; ver el documento).
##
## PABLO: todo se afina en las constantes de abajo.
## Teclas: Ctrl+F1 alterna el piloto y la base · Ins / Supr cámara · Esc suelta el cursor.

const ParedesSS = preload("res://presentacion/paredes_stylescape.gd")

## --- 1 · Sol y ambiente. El piloto parte de la luz que la base tiene DE VERDAD en pantalla (la escena le aplica sus factores) y la tiñe;
##     el ángulo del sol no cambia: los boquetes del mapa están puestos para él. ---
const SOL_COLOR: Color = Color(1.0, 0.86, 0.64)
const SOL_ENERGIA: float = 1.12                  ## × la de la base
const TINTE_ARRIBA: Color = Color(0.90, 0.95, 1.10)          ## × el ambiente que mira al cielo: la sombra se va al azul violáceo (7/12: muy sensible; ver V2)
const TINTE_ABAJO: Color = Color(0.99, 0.96, 0.99)           ## × el rebote del suelo
const SOMBRA_BLUR: float = 1.1
## --- Techo de sombra propio: el de la base va en losetas de 0,38 u y el charco de sol sale con el borde en escalones ---
const TECHO_FINO: int = 48                       ## losetas por casilla y lado en el borde de los boquetes
const TECHO_GRUESO: int = 6                      ## y lejos del borde
const TECHO_DIENTE: float = 0.14                 ## cuánto se sale y se mete el borde del boquete (fracción del radio)
const CONTRASTE: float = 1.0
const SATURACION: float = 1.06
const GLOW: float = 1.0                          ## × el que traía
## --- 2 · Rebote de cada charco de sol ---
const REBOTE_COLOR: Color = Color(1.0, 0.78, 0.50)
const REBOTE_ENERGIA: float = 0.7
const REBOTE_ALCANCE: float = 2.6                ## u por cada casilla de radio del boquete
const REBOTE_ALTO: float = 0.7
## --- 3 · Vegetación de los charcos de luz: [pieza, escala] (las piezas van a su tamaño del pack; la escala es uniforme) ---
const MUSGO: Array = [["shd_mossy_grass_01", 1.5], ["shd_mossy_grass_02", 1.3]]
const HIERBAS: Array = [["shd_grassforest_01", 1.2], ["shd_grassforest_02", 0.8], ["shd_mossy_grass_01", 1.3], ["shd_mossy_grass_02", 1.1], ["shd_grassforest_03", 1.0]]
const HELECHOS: Array = [["shd_fern_01", 0.75], ["shd_fern_02", 0.7], ["helecho", 0.9]]
const HIERBAS_POR_CHARCO: int = 9
const HELECHOS_POR_CHARCO: int = 3
## --- 4 · Hiedra y pie de muro ---
const HIEDRAS: Array = [["ss_hangingivy_01", 1.3], ["ss_hangingivy_02", 1.0], ["ss_hangingivy_03", 1.3], ["ss_hangingivy_05", 1.1], ["ss_hangingivy_06", 1.1]]
const HIEDRA_FUERA: float = 0.47                 ## u desde el centro de la casilla de muro hasta su cara
const HIEDRA_PROB: float = 0.55                  ## de cada casilla de muro que mira a una sala
const CORONA: Array = [["ss_hangingivy_04", 1.0], ["shd_mossy_grass_01", 1.6], ["shd_mossy_grass_02", 1.4], ["shd_grassforest_01", 1.0]]
const CORONA_PROB: float = 0.5                   ## verde sobre la coronación de esos muros
const PIE_PROB: float = 0.38                     ## mata al pie del muro norte de cada casilla de suelo
const ESCOMBROS: Array = [["ss_rubble_01", 0.8], ["ss_rubble_02", 0.8]]
## --- 5 · Aire ---
const POLVO_COLOR: Color = Color(1.0, 0.93, 0.80)
const POLVO_DENSIDAD: float = 0.8                ## × la bruma del techo
const MOTAS: int = 120
const MOTAS_COLOR: Color = Color(1.0, 0.84, 0.55, 0.42)

const CARPETAS: Array = ["res://arte/stylescape/piezas/%s.tscn", "res://arte/stylescape_hd/piezas/%s.tscn", "res://arte/lostcave/piezas/%s.tscn",
	"res://arte/pure_nature/piezas/%s.tscn", "res://arte/piezas/%s.tscn", "res://arte/fantasy_env/piezas/%s.tscn"]

var piloto_activo := false
var piloto_listo := false
var _pr: Node3D                                  ## todo lo que añade el piloto
var _pr_ambiente: Array = []                   ## partículas de ambiente del bosque (pétalos y hojas): se esconden con el piloto
var _pr_brumas: Array = []                          ## [material de niebla, densidad, color]
var _pr_motas_nodo: GPUParticles3D
var _rotulo_pr: Label
var _pr_charcos: Array = []                         ## [centro en el suelo (Vector3), radio (u)]
var _pr_ocupadas: Dictionary = {}                   ## casillas con una pieza del nivel: ahí no se planta
var _pr_env0: Dictionary = {}
var _pr_base: Dictionary = {}
var _pr_techos_base: Array = []
var _pr_techo: MeshInstance3D
var _pr_boquetes: Array = []                    ## [x, y, radio] en casillas, como en el mapa
var _pr_rect_techo: Array = []
var _pr_faltan: Dictionary = {}
var _pr_cache: Dictionary = {}
var _pr_puestas: int = 0


func _ready() -> void:
	super._ready()
	_pr_montar.call_deferred()


func _pr_montar() -> void:
	var t0 := Time.get_ticks_msec()
	while (_env == null or _sol == null or _jugador == null) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	if _env == null or _sol == null:
		push_warning("PilotoRuinasV1: la escena no tiene entorno o sol; el piloto no se monta")
		return
	_pr_env0 = {"contraste": _env.adjustment_contrast, "saturacion": _env.adjustment_saturation, "ajustes": _env.adjustment_enabled, "glow": _env.glow_intensity}
	_pr = Node3D.new()
	_pr.name = "VestidoPilotoRuinas"
	add_child(_pr)
	for _k in 8:
		await get_tree().process_frame
	_pr_guardar_base()
	_pr_leer_mapa()
	_pr_recoger_luces()
	_pr_techo_fino()
	_pr_rebotes()
	_pr_vegetacion()
	_pr_hiedra()
	_pr_motas_aire()
	_pr_rotulo()
	piloto_listo = true
	poner_piloto(true)
	print("PilotoRuinasV1: %d charcos de luz, %d piezas de vestido" % [_pr_charcos.size(), _pr_puestas])
	if not _pr_faltan.is_empty():
		push_warning("PilotoRuinasV1: faltan piezas (¿pack sin generar?): %s" % ", ".join(_pr_faltan.keys()))


# ---------------------------------------------------------------------------------------------------------------------
#  Encender y apagar
# ---------------------------------------------------------------------------------------------------------------------

func poner_piloto(activo: bool) -> void:
	if not piloto_listo:
		return
	piloto_activo = activo
	_pr.visible = activo
	_pr_motas_nodo.emitting = activo
	_pr_motas_nodo.visible = activo
	for tb in _pr_techos_base:
		if is_instance_valid(tb):
			(tb as Node3D).visible = not activo or _pr_techo == null
	for a in _pr_ambiente:
		if is_instance_valid(a):
			(a as Node3D).visible = not activo
	for b in _pr_brumas:
		var fm: FogMaterial = b[0] as FogMaterial
		fm.density = float(b[1]) * (POLVO_DENSIDAD if activo else 1.0)
		fm.albedo = POLVO_COLOR if activo else b[2]
	_env.adjustment_enabled = true if activo else bool(_pr_env0["ajustes"])
	_env.adjustment_contrast = CONTRASTE if activo else float(_pr_env0["contraste"])
	_env.adjustment_saturation = SATURACION if activo else float(_pr_env0["saturacion"])
	_env.glow_intensity = float(_pr_env0["glow"]) * (GLOW if activo else 1.0)
	_pr_luz(activo)
	if _rotulo_pr != null:
		_rotulo_pr.text = ("PILOTO DE RUINAS V1" if activo else "BASE (cárcel sumicia, luz «mazmorra_techada»)") + "\nCtrl+F1 piloto / base · Ins cámara"


## La luz de la base tal como está en pantalla: se guarda una vez y de ella sale la del piloto.
func _pr_guardar_base() -> void:
	LuzZona3D.aplicar(_env, _sol, zona_luz)
	var mat: ProceduralSkyMaterial = _env.sky.sky_material as ProceduralSkyMaterial if _env.sky != null else null
	_pr_base = {"sol_color": _sol.light_color, "sol_energia": _sol.light_energy, "blur": _sol.shadow_blur, "mat": mat}
	if mat != null:
		_pr_base["arriba"] = mat.sky_top_color
		_pr_base["abajo"] = mat.ground_bottom_color


## El sol y el ambiente del piloto (o los de la base). El ángulo no se toca.
func _pr_luz(activo: bool = true) -> void:
	_sol.light_color = SOL_COLOR if activo else _pr_base["sol_color"]
	_sol.light_energy = float(_pr_base["sol_energia"]) * (SOL_ENERGIA if activo else 1.0)
	_sol.shadow_blur = SOMBRA_BLUR if activo else float(_pr_base["blur"])
	# 7/12: el cielo de la escena NO es el que se guardó al empezar (la luz de zona crea uno nuevo): se tiñe el que haya ahora, partiendo de los
	# colores de la base guardados. Antes se salía aquí y la sombra nunca se teñía.
	var mat: ProceduralSkyMaterial = _env.sky.sky_material as ProceduralSkyMaterial if _env.sky != null else null
	if mat == null or not _pr_base.has("arriba"):
		return
	var arriba: Color = _pr_base["arriba"]
	var abajo: Color = _pr_base["abajo"]
	if activo:
		arriba = Color(arriba.r * TINTE_ARRIBA.r, arriba.g * TINTE_ARRIBA.g, arriba.b * TINTE_ARRIBA.b)
		abajo = Color(abajo.r * TINTE_ABAJO.r, abajo.g * TINTE_ABAJO.g, abajo.b * TINTE_ABAJO.b)
	if mat.sky_top_color.is_equal_approx(arriba) and mat.ground_bottom_color.is_equal_approx(abajo):
		return
	var medio: Color = arriba.lerp(abajo, 0.5)
	mat.sky_top_color = arriba
	mat.sky_horizon_color = medio
	mat.ground_horizon_color = medio
	mat.ground_bottom_color = abajo


## Lo que el mapa dice: los boquetes del techo (de ahí salen los charcos de sol) y las casillas que ya tienen una pieza.
func _pr_leer_mapa() -> void:
	var dir_sol: Vector3 = -_sol.global_transform.basis.z
	var alto_techo: float = ParedesSS.ALTO_MURO + TECHO_ALTO
	for linea in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "boquete" and t[1].is_valid_float() and t[2].is_valid_float() and t[3].is_valid_float():
			var arriba := Vector3((float(t[1]) + 0.5) * S, ALTO + alto_techo, (float(t[2]) + 0.5) * S)
			var suelo: Vector3 = arriba + dir_sol * (alto_techo / maxf(-dir_sol.y, 0.05))
			_pr_charcos.append([Vector3(suelo.x, ALTO, suelo.z), float(t[3]) * S])
			_pr_boquetes.append(Vector3(float(t[1]), float(t[2]), float(t[3])))
		elif t.size() >= 5 and t[0] == "techo" and t[1].is_valid_int() and t[2].is_valid_int() and t[3].is_valid_int() and t[4].is_valid_int():
			_pr_rect_techo.append([mini(int(t[1]), int(t[3])), mini(int(t[2]), int(t[4])), maxi(int(t[1]), int(t[3])), maxi(int(t[2]), int(t[4]))])
		elif t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			_pr_ocupadas[Vector2i(int(t[3]), int(t[4]))] = true
		elif t.size() >= 4 and t[0] == "atrezo" and t[2].is_valid_int() and t[3].is_valid_int() and not t[1].contains("calca"):
			_pr_ocupadas[Vector2i(int(t[2]), int(t[3]))] = true


func _pr_suelo(c: Vector2i) -> bool:
	return _en_mapa(c) and ".gTS,".contains(_letra(c))


func _pr_muro(c: Vector2i) -> bool:
	return _en_mapa(c) and _letra(c) == "#"


func _pr_casilla(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / S)), int(floor(p.z / S)))


## Lo que el piloto cambia de lo que ya había: las partículas de ambiente y la bruma del techo.
func _pr_recoger_luces() -> void:
	# Los pétalos y hojas del aire son del bosque: bajo techo sobran (y de cerca tapan).
	for nombre in ["Efectos/Ambiente1", "Efectos/Ambiente2"]:
		var amb: Node = get_node_or_null(nombre)
		if amb is Node3D:
			_pr_ambiente.append(amb)
	for nd in find_children("BrumaTecho*", "FogVolume", true, false):
		var fm: FogMaterial = (nd as FogVolume).material as FogMaterial
		if fm != null:
			_pr_brumas.append([fm, fm.density, fm.albedo])


## El mismo techo de sombra de la base (no se dibuja: solo da sombra) con los mismos boquetes, pero en losetas tres veces más finas y con el
## borde ondulado en vez de dentado al azar: el charco de sol deja de tener escalones.
func _pr_techo_fino() -> void:
	# Los techos de sombra de la base: solo dan sombra (SHADOWS_ONLY) y son losetas en caja. Con más de un `; techo` en el mapa, Godot los renombra
	# («@MultiMeshInstance3D@n»): se buscan por lo que son, no por el nombre.
	_pr_techos_base = []
	for nd in find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (nd as MultiMeshInstance3D).multimesh
		if (nd as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and mm != null and mm.mesh is BoxMesh \
				and is_equal_approx((mm.mesh as BoxMesh).size.y, 0.25):
			_pr_techos_base.append(nd)
	if _pr_rect_techo.is_empty() or _pr_techos_base.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y: float = ALTO + ParedesSS.ALTO_MURO + TECHO_ALTO
	# Losetas gruesas lejos de los boquetes y finas (TECHO_FINO por casilla) solo en su borde.
	var grueso: float = 1.0 / float(TECHO_GRUESO)                 # en casillas
	var sub: int = maxi(TECHO_FINO / TECHO_GRUESO, 1)
	for rc in _pr_rect_techo:
		for j in range(int(rc[1]) * TECHO_GRUESO, (int(rc[3]) + 1) * TECHO_GRUESO):
			for i in range(int(rc[0]) * TECHO_GRUESO, (int(rc[2]) + 1) * TECHO_GRUESO):
				var c := Vector2((float(i) + 0.5) * grueso, (float(j) + 0.5) * grueso)
				var estado: int = _pr_techo_estado(c, grueso * 0.75)
				if estado == 0:
					continue
				if estado == 1:
					_pr_techo_loseta(st, float(i) * grueso, float(j) * grueso, grueso, y)
					continue
				var fino: float = grueso / float(sub)
				for jj in sub:
					for ii in sub:
						var x0: float = float(i) * grueso + float(ii) * fino
						var z0: float = float(j) * grueso + float(jj) * fino
						if _pr_techo_estado(Vector2(x0 + fino * 0.5, z0 + fino * 0.5), 0.0) != 0:
							_pr_techo_loseta(st, x0, z0, fino, y)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	_pr_techo = MeshInstance3D.new()
	_pr_techo.name = "TechoFino"
	_pr_techo.mesh = st.commit()
	_pr_techo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_pr.add_child(_pr_techo)
	print("PilotoRuinasV1: techo fino sobre %d rect., %d techos de la base, %d boquetes" % [_pr_rect_techo.size(), _pr_techos_base.size(), _pr_boquetes.size()])


## 0 = dentro de un boquete, 1 = techo, 2 = a menos de `margen` del borde de un boquete (solo si margen > 0). `c` en casillas.
func _pr_techo_estado(c: Vector2, margen: float) -> int:
	var cerca := false
	for k in _pr_boquetes.size():
		var b: Vector3 = _pr_boquetes[k]
		var d := Vector2(c.x - 0.5 - b.x, c.y - 0.5 - b.y)
		var largo: float = d.length()
		if largo > b.z * (1.0 + TECHO_DIENTE) + margen:
			continue
		var ang: float = d.angle()
		var fase: float = float(k) * 1.7
		var borde: float = b.z * (1.0 + TECHO_DIENTE * (0.55 * sin(ang * 3.0 + fase) + 0.30 * sin(ang * 5.0 + fase * 2.3) + 0.15 * sin(ang * 9.0 + fase * 0.7)))
		if margen > 0.0 and absf(largo - borde) < margen:
			cerca = true
		elif largo < borde:
			return 0
	return 2 if cerca else 1


func _pr_techo_loseta(st: SurfaceTool, x0: float, z0: float, lado: float, y: float) -> void:
	for e in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3((x0 + e.x * lado) * S, y, (z0 + e.y * lado) * S))

# ---------------------------------------------------------------------------------------------------------------------
#  2 · Rebote de los charcos de sol
# ---------------------------------------------------------------------------------------------------------------------

func _pr_rebotes() -> void:
	var grupo := Node3D.new()
	grupo.name = "Rebotes"
	_pr.add_child(grupo)
	for ch in _pr_charcos:
		var centro: Vector3 = ch[0]
		if not _pr_suelo(_pr_casilla(centro)):
			continue
		var o := OmniLight3D.new()
		o.light_color = REBOTE_COLOR
		o.light_energy = REBOTE_ENERGIA
		o.omni_range = REBOTE_ALCANCE * float(ch[1]) / S + 2.0
		o.omni_attenuation = 1.6
		o.light_specular = 0.0
		o.shadow_enabled = false
		grupo.add_child(o)
		o.position = centro + Vector3(0.0, REBOTE_ALTO, 0.0)


# ---------------------------------------------------------------------------------------------------------------------
#  3 y 4 · Vegetación
# ---------------------------------------------------------------------------------------------------------------------

## Caja que ocupa una pieza recién instanciada (en su propio espacio).
func _pr_caja(n: Node, xf: Transform3D, caja: Array) -> void:
	var t: Transform3D = xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var b: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		caja[0] = b if not bool(caja[1]) else (caja[0] as AABB).merge(b)
		caja[1] = true
	for h in n.get_children():
		_pr_caja(h, t, caja)


## Pone una pieza a `alto` veces su tamaño del pack (ESCALA UNIFORME: nada se deforma), centrada en `pos`. `colgada`: su borde de arriba queda en pos.y;
## si no, su base. Devuelve null (y lo apunta) si la pieza no está en esta máquina.
func _pr_pieza(grupo: Node3D, id: String, pos: Vector3, giro: float, alto: float, colgada: bool = false, hundir: float = 0.0) -> Node3D:
	if not _pr_cache.has(id):
		var escena: PackedScene = null
		for plantilla in CARPETAS:
			var ruta: String = String(plantilla) % id
			if ResourceLoader.exists(ruta):
				escena = load(ruta) as PackedScene
				break
		_pr_cache[id] = escena
	if _pr_cache[id] == null:
		_pr_faltan[id] = true
		return null
	var n: Node3D = (_pr_cache[id] as PackedScene).instantiate() as Node3D
	n.transform = Transform3D.IDENTITY
	var caja: Array = [AABB(), false]
	_pr_caja(n, Transform3D.IDENTITY, caja)
	# El transform propio de la raíz ya va dentro de la caja: se quita para no aplicarlo dos veces.
	var b: AABB = caja[0]
	if not bool(caja[1]) or b.size.y < 0.001:
		n.free()
		_pr_faltan[id] = true
		return null
	var k: float = alto
	var base := Basis(Vector3.UP, deg_to_rad(giro)) * Basis.from_scale(Vector3.ONE * k)
	var centro := Vector3(b.position.x + b.size.x * 0.5, (b.end.y if colgada else b.position.y), b.position.z + b.size.z * 0.5)
	n.transform = Transform3D(base, pos - base * centro - Vector3(0.0, hundir, 0.0))
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if b.size.y * k < 0.2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for co in n.find_children("*", "CollisionObject3D", true, false):
		co.queue_free()                       # es decorado: no bloquea
	grupo.add_child(n)
	_pr_puestas += 1
	return n


func _pr_libre(p: Vector3) -> bool:
	var c: Vector2i = _pr_casilla(p)
	if not _pr_suelo(c) or _pr_ocupadas.has(c):
		return false
	# Ni pegado a un muro (la pieza lo atravesaría) ni encima de otra casilla ocupada vecina.
	var fx: float = p.x / S - float(c.x)
	var fz: float = p.z / S - float(c.y)
	if (fx < 0.16 and not _pr_suelo(c + Vector2i(-1, 0))) or (fx > 0.84 and not _pr_suelo(c + Vector2i(1, 0))):
		return false
	if (fz < 0.16 and not _pr_suelo(c + Vector2i(0, -1))) or (fz > 0.84 and not _pr_suelo(c + Vector2i(0, 1))):
		return false
	return true


## Donde entra el sol, crece: una mancha de musgo, hierba dentro del charco y helechos en su borde (a media sombra).
func _pr_vegetacion() -> void:
	var grupo := Node3D.new()
	grupo.name = "Charcos"
	_pr.add_child(grupo)
	var rng := RandomNumberGenerator.new()
	for i in _pr_charcos.size():
		var centro: Vector3 = _pr_charcos[i][0]
		var radio: float = float(_pr_charcos[i][1])
		rng.seed = hash(Vector3i(int(centro.x * 10.0), int(centro.z * 10.0), 61))
		if _pr_suelo(_pr_casilla(centro)):
			for k in 3:
				var pm: Vector3 = centro + Vector3(rng.randf_range(-0.45, 0.45), 0.0, rng.randf_range(-0.45, 0.45)) * radio
				if _pr_suelo(_pr_casilla(pm)):
					var m: Array = MUSGO[rng.randi() % MUSGO.size()]
					_pr_pieza(grupo, String(m[0]), pm + Vector3(0.0, 0.012, 0.0), rng.randf() * 360.0, float(m[1]) * rng.randf_range(0.8, 1.3))
		var puestas := 0
		var intentos := 0
		while puestas < int(round(float(HIERBAS_POR_CHARCO) * clampf(radio / S, 0.5, 1.2))) and intentos < 60:
			intentos += 1
			var a: float = rng.randf() * TAU
			var d: float = sqrt(rng.randf()) * radio * 0.95
			var p: Vector3 = centro + Vector3(cos(a) * d, 0.0, sin(a) * d)
			if not _pr_libre(p):
				continue
			var h: Array = HIERBAS[rng.randi() % HIERBAS.size()]
			if _pr_pieza(grupo, String(h[0]), p, rng.randf() * 360.0, float(h[1]) * rng.randf_range(0.8, 1.25), false, 0.03) != null:
				puestas += 1
		puestas = 0
		intentos = 0
		while puestas < HELECHOS_POR_CHARCO and intentos < 40:
			intentos += 1
			var a2: float = rng.randf() * TAU
			var p2: Vector3 = centro + Vector3(cos(a2), 0.0, sin(a2)) * radio * rng.randf_range(0.95, 1.35)
			if not _pr_libre(p2):
				continue
			var f: Array = HELECHOS[rng.randi() % HELECHOS.size()]
			if _pr_pieza(grupo, String(f[0]), p2, rng.randf() * 360.0, float(f[1]) * rng.randf_range(0.85, 1.2), false, 0.02) != null:
				puestas += 1


## Hiedra colgando de la coronación de los muros que miran al sur (los que ve la cámara), matas al pie y algo de escombro y raíz.
func _pr_hiedra() -> void:
	var grupo := Node3D.new()
	grupo.name = "HiedraYPie"
	_pr.add_child(grupo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pr_muro(c) or not _pr_suelo(c + Vector2i(0, 1)):
				continue
			var cara: Vector3 = _centro_celda(c, ALTO) + Vector3(0.0, 0.0, HIEDRA_FUERA)
			if rng.randf() < HIEDRA_PROB:
				var hi: Array = HIEDRAS[rng.randi() % HIEDRAS.size()]
				_pr_pieza(grupo, String(hi[0]), cara + Vector3(rng.randf_range(-0.7, 0.7), ParedesSS.ALTO_MURO + 0.05, 0.13), 0.0, float(hi[1]) * rng.randf_range(0.85, 1.15), true)
			if rng.randf() < CORONA_PROB:
				var co: Array = CORONA[rng.randi() % CORONA.size()]
				_pr_pieza(grupo, String(co[0]), _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.7, 0.7), ParedesSS.ALTO_MURO + 0.01, rng.randf_range(-0.1, 0.3)), rng.randf() * 360.0, float(co[1]))
			var abajo := c + Vector2i(0, 1)
			if _pr_ocupadas.has(abajo):
				continue
			var pie: Vector3 = _centro_celda(abajo, ALTO) + Vector3(rng.randf_range(-0.8, 0.8), 0.0, -S * 0.5 + rng.randf_range(0.28, 0.5))
			var r: float = rng.randf()
			if r < PIE_PROB:
				var lista: Array = HELECHOS if rng.randf() < 0.45 else HIERBAS
				var e: Array = lista[rng.randi() % lista.size()]
				_pr_pieza(grupo, String(e[0]), pie, rng.randf() * 360.0, float(e[1]) * rng.randf_range(0.8, 1.15), false, 0.02)
			elif r < PIE_PROB + 0.12:
				var es: Array = ESCOMBROS[rng.randi() % ESCOMBROS.size()]
				_pr_pieza(grupo, String(es[0]), pie, rng.randf() * 360.0, float(es[1]))


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Aire
# ---------------------------------------------------------------------------------------------------------------------

func _pr_motas_aire() -> void:
	_pr_motas_nodo = GPUParticles3D.new()
	_pr_motas_nodo.name = "MotasRuinas"
	_pr_motas_nodo.amount = MOTAS
	_pr_motas_nodo.lifetime = 9.0
	_pr_motas_nodo.preprocess = 9.0
	_pr_motas_nodo.local_coords = false
	_pr_motas_nodo.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 8, 28))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.0, 1.2, 5.0)
	pm.direction = Vector3(0.3, -0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.10
	pm.gravity = Vector3(0.0, -0.01, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(0.75, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	_pr_motas_nodo.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var punto := GradientTexture2D.new()
	punto.gradient = grad
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(1.0, 0.5)
	punto.width = 32
	punto.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = MOTAS_COLOR
	m.albedo_texture = punto
	q.material = m
	_pr_motas_nodo.draw_pass_1 = q
	_pr_motas_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pr_motas_nodo)


func _pr_rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "HudPilotoRuinas"
	capa.layer = 50
	add_child(capa)
	_rotulo_pr = Label.new()
	_rotulo_pr.position = Vector2(16, 12)
	_rotulo_pr.add_theme_font_size_override("font_size", 15)
	_rotulo_pr.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	_rotulo_pr.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_rotulo_pr.add_theme_constant_override("outline_size", 5)
	capa.add_child(_rotulo_pr)


func _process(delta: float) -> void:
	super._process(delta)
	if not piloto_listo:
		return
	if piloto_activo:
		_pr_luz(true)         # las zonas del mapa (Zonas3D) reescriben el sol al cruzarlas: el piloto manda mientras esté encendido
	if _pr_motas_nodo != null and _jugador != null:
		_pr_motas_nodo.global_position = _jugador.position + Vector3(0.0, 1.3, -1.5)


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed and k.keycode == KEY_F1:
		poner_piloto(not piloto_activo)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(ev)
