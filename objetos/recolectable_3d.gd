class_name Recolectable3D
extends "res://objetos/pieza_reactiva_3d.gd"

## RECOLECTABLE (la Cueva, 23/10; docs/PLAN_BOSQUE_EOW.md §6). Una planta del suelo (hoy, las setas de la cueva) que se COGE con `E` estando
## cerca y da un INGREDIENTE a la mochila (`Estado.agregar`). Antes de cogerla se le puede lanzar un elemento: se transforma en el ingrediente
## de `Objetos.PLANTAS` (fuego → seta asada, rayo → seta electrificada, hielo → helada, agua → empapada, viento → esporas), cambia de color y
## ya no vuelve a cambiar. Así el ingrediente que se lleva depende del hechizo que se le lanzó: el recolectable habla el idioma del juego.
##
## El aspecto es una pieza del decorado (`setas_rojas`, `setas_azules`, `setas_marrones`): se INTERCALAN por casilla si no se dice cuál, para
## que un corro de setas no sea el mismo modelo repetido. No bloquea el paso.
##
## `rebrota` > 0: a los `rebrota` s vuelve a salir, otra vez sin transformar. 0 = se coge una vez.
##
## SETA RESONANTE (24/10, fase 3 del Pulso; PLAN_PULSO_RESONANTE §4 «setas que maduran», docs/MATERIALES_CUEVA.md). Con `madura=si` la seta está en el grupo de lo que responde a un pulso
## (`Pulso3D.GRUPO_PULSABLE`): cada pulso que la toca la hace BRILLAR un instante (una luz azul suave y unas motas) y, si aún no estaba transformada por un elemento, la MADURA: pasa a dar
## `seta_resonante`. Después admite viento → esporas luminosas o hielo → seta cristalizada, según fuentes.tsv. Esos resultados son terminales.
## El pulso no madura una seta ya transformada por un elemento (la seta asada se queda asada).
## Se coloca desde un mapa con `; pieza <id> seta <x> <y> [variante=roja|azul|marron] [rebrota=<s>] [madura=si]` (escenas/puzle.gd).

signal recogido(objeto: String)

const ALCANCE: float = 2.0              ## u: a cuánto hay que estar para cogerla con E (la jugadora mide ~1)
static var DB_MOCHILA_LLENA: float = -14.0   ## gamefeel U7: volumen de «no_puedes» al intentar coger con la mochila llena
const VARIANTES: Dictionary = {"roja": "setas_rojas", "azul": "setas_azules", "marron": "setas_marrones"}
const ORDEN_VARIANTES: Array = ["roja", "azul", "marron"]
## Las plantas que no son setas usan una pieza del decorado que ya existe (sin arte nuevo) teñida con el color de su objeto.
## 24/10 (tercera tanda): `alga_cueva` y `basalto_suelto` ya son piezas propias (antes `planta_agua` y `rocas_pequenas` teñidas con el color del objeto): llevan su color pintado y no se tiñen.
const VISUAL_PLANTA: Dictionary = {"alga": "alga_cueva", "basalto": "basalto_suelto",
	"tronco_resina": "tronco_resina", "ramas": "ramas_suelo", "bejin": "setas_amarillas"}      # 7/12: tronco con resina, ramas y bejín (piezas ya existentes; no teñidas)
const VISUAL_PROVISIONAL: Array = []        ## las plantas cuyo modelo es un préstamo teñido (hoy ninguna)
## 10/12: el MONTÓN DE REBUSCA (`planta = "rebusca"`, `RecolectablesAzar.REBUSCA`): no da un objeto fijo, sino una tirada entre `RecolectablesAzar.restos_suelo(bioma)` (esquirla, mineral, seda, pluma… los objetos del loot de suelo que no tienen
## planta propia). Tira AL MONTARSE y otra vez AL REBROTAR, así `objeto` y `cantidad` se conocen antes de cogerlo y la mochila llena se comprueba como en cualquier planta. No se transforma con elementos.
## Pieza ya existente, sin teñir y de decorado (se pisa): rocas pequeñas en las ruinas, montón de hojas en el bosque.
const REBUSCA: String = "rebusca"
const VISUAL_REBUSCA: Dictionary = {"ruinas": "rocas_pequenas", "bosque": "hojas_monton"}
const VISUAL_REBUSCA_DEFECTO: String = "rocas_pequenas"
const ESCALA_VISUAL: Dictionary = {"basalto": 1.5, "bejin": 2.0}
## 11/11: modelos de planta que solo están como escena en `arte/piezas` (no en las bibliotecas de la maqueta): se cargan de ahí sin preguntar a la maqueta,
## que si no avisaría «sin pieza» (las plantas del bosque: flor de luna, raíz, lavanda, bayas, flor silvestre).
const SOLO_ESCENA: Array = ["flores_blancas", "raiz_reactiva", "planta_violeta", "arbusto_bayas", "flores_colores", "tronco_resina", "tronco_sin_resina"]   # 7/12: el tronco conserva su «cuerpo» (colisión) de la escena
## 3/12/2026 (Pablo: «sí, hazlo», tarjeta «Packs nuevos: piezas que pueden ser recogibles»): MODELO PROPIO del pack Stylescape HD (arte/stylescape_hd/piezas,
## fuera de git) para objetos que tomaban prestado otro. objeto -> [pieza, escala uniforme]. Cuando se le lanza un elemento y el objeto nuevo tiene aquí su
## modelo, se CAMBIA el modelo (la flor de luna quemada pasa a ser la flor roja) en vez de teñir el de antes. Sin el pack, todo sale como antes.
## Escalas medidas en escenas/PruebaRecogiblesPacks: a tamaño nativo las flores miden 0,3-0,6 u y se pierden junto a la jugadora (1 u).
## Probado y descartado: el musgo de cueva con shd_mossy_grass_02 (desde la cámara son cuatro motas oscuras); sigue con el musgo colgante.
const RUTA_PACK: String = "res://arte/stylescape_hd/piezas/%s.tscn"
const MODELO_PACK: Dictionary = {
	"flor_luna": ["shd_flower_white_04", 2.0],
	"flor_ardiente": ["shd_flower_red_03", 1.6],
	"petalos": ["shd_flower_pink_04", 1.5],
	"lavanda": ["res://arte/piezas/mata_lavanda.tscn", 1.0],
	"flor_silvestre": ["res://arte/piezas/mata_silvestre.tscn", 1.0],
	"nenufar": ["shd_waterlily_patch_01", 1.0],
	"espadana": ["shd_bulrush_02", 1.2],
	# 7/12: dos fuentes del pack Lost Cave (arte/lostcave, fuera de git). Si el primer elemento empieza por `res://` es la RUTA COMPLETA; si no, `RUTA_PACK % id`.
	# Medido en escenas/PruebaRecogiblesPacks: la planta brillante mide 0,46 u nativa (a 1,5 queda en 0,69) y el cristal azul 0,64 (a 1,0). Sin el pack cae a la primitiva.
	"brote_chispa": ["res://arte/lostcave/piezas/lost_glowingplant_a.tscn", 1.5],
	"cristal_escarcha": ["res://arte/lostcave/piezas/lost_singlecrystal_blue_a.tscn", 1.0],
	# 7/12: las ramas (corteza) con las ramas sueltas de Stylescape HD: `ramas_suelo` (Meshy) lleva pegado un disco de tierra gris que se lee como un parche.
	"corteza": ["shd_branch_scatter_01", 1.0],
}
## 7/12: plantas que, al cogerse, dejan otra pieza en su sitio hasta que rebrotan (como las bayas con su arbusto agotado): planta -> pieza de arte/piezas.
const RESIDUO_PLANTA: Dictionary = {"tronco_resina": "tronco_sin_resina"}
## F1 (29/10, PLAN_BASE_DATOS): el basalto cogido sobre roca que enfrió el HIELO es OBSIDIANA (`Lava3D.via_de_roca`). Se mira al estar disponible y al cogerlo.
const OBJETO_ROCA_HIELO: String = "obsidiana"   ## la roca suelta se lee mal a la altura de la cámara: se agranda
const CADA_CONDICION: float = 0.2      ## s entre mirada y mirada a `coge_si`
const OBJETO_MADURO: String = "seta_resonante"   ## lo que da la seta madurada por un pulso
const T_BRILLO_PULSO: float = 0.9      ## s que dura el brillo de la seta cuando le llega un pulso
const LUZ_PULSO: float = 1.1           ## energía de su luz en lo más alto del brillo
const LUZ_PULSO_ALCANCE: float = 3.0   ## u
const GESTO_AGACHARSE: String = "agacharse"   ## rol de Pj3D (clip de Meshy, ClipsFamilia): la jugadora se agacha a cogerla
const VEL_AGACHARSE: float = 1.8       ## el clip entero dura 3,5 s; a 1,8× las manos llegan al suelo a ~1 s y todo el gesto dura ~1,9 s

var celda: Vector2i = Vector2i.ZERO
var planta: String = "seta"             ## fila de `Objetos.PLANTAS`
var objeto: String = "seta"             ## lo que da al cogerla (cambia si se le lanza un elemento)
var cantidad: int = 1                   ## cuántas unidades da al cogerla (1; la rebusca, entre el min y el max de su fila)
var bioma: String = "bosque"            ## solo la rebusca: de qué `loot_<bioma>_suelo` saca sus restos (lo pone quien la monta, antes de `preparar`)
var _tiradas_rebusca: int = 0
var variante: String = ""
## 13/12 (Pablo, revisión de reactivos): la pieza del decorado que la dibuja mientras no la transforme un elemento, si quien la monta quiere otra que la de la tabla
## (la seta, la flor y el corro de setas de letra `s`, `f`, `h` conservan su modelo de siempre). Se pone ANTES de entrar en el árbol. "" = la de la tabla.
var pieza_propia: String = ""
var rebrota: float = 0.0
## 15/12 (idea «setas que rebrotan con riego», aceptada por Pablo): con `riego` > 0 la planta recogida queda VIVA (un pie en el suelo) y no vuelve sola:
## el agua (`Materia.riega`) la riega y a los `riego` s vuelve a salir. Un riego por cosecha. Mapa: `riego=<s>`.
var riego: float = 0.0
var regada: bool = false                 ## regada y creciendo
var riegos: int = 0                      ## veces que se ha regado (las pruebas)
var _plazo: float = 0.0                  ## s del rebrote en curso (`rebrota` o `riego`)
var recogido_ya: bool = false
## Condición para poder cogerlo (la misma expresión que `si=` de Puzle3D: `casilla(20,14).helada`). Vacía = siempre. Mientras no se cumpla NO se ve ni se coge:
## el alga aparece atrapada en el hielo y el basalto, sobre la roca recién enfriada; si la condición se pierde (el hielo se funde, la lava vuelve) desaparece.
var coge_si: Array = []
var puzle: Object = null                ## el Puzle3D que sabe evaluar `coge_si` (cumple_expr)
var madura: bool = false                ## `madura=si`: responde a un pulso (brilla y, sin transformar, pasa a seta resonante)
var maduraciones: int = 0               ## pulsos que la han hecho madurar (las pruebas)
var pulsos_recibidos: int = 0           ## pulsos que la han tocado (las pruebas)
var brillo: float = 0.0                 ## 1 al llegar un pulso, baja a 0 en T_BRILLO_PULSO
var disponible: bool = true
var _mundo: Node = null
var _visual: Node3D = null
var _t: float = 0.0
var _t_cond: float = 0.0
var _rebrotando: bool = false
var _cogiendo: bool = false             ## la jugadora ya se agacha a cogerla (otra E no lo repite)
var _luz: OmniLight3D = null            ## la luz azul de cuando le llega un pulso (se crea la primera vez)
var _reaccion_seta: Node3D
var _residuo: Node3D
## 13/12 (Pablo, revisión de reactivos: «Vamos a darle reactividad al fuego» y «No lo veo»): las `ramas` son un MONTÓN de ramas de verdad (ramas sueltas del
## pack Stylescape HD apiladas y agrandadas por igual; sin el pack, palos de primitivas) en vez de las ramitas esparcidas, que se perdían en la hierba. El FUEGO
## las prende (CombustionObjeto3D, el fuego de los demás reactivos): arden `T_ARDE_RAMAS` s y quedan carbonizadas; desde el impacto ya dan `carbon` (fuentes.tsv).
const T_ARDE_RAMAS: float = 3.0
## 15/12/2026 (Pablo: «resina, que sería combustible»): el TRONCO DE RESINA con su resina dentro es COMBUSTIBLE. El fuego lo prende, arde T_ARDE_RESINA s
## (cuatro veces más que las ramas) y, mientras arde, prende lo inflamable que tenga a una casilla (`Reactivo3D.GRUPO_ARDE`) cada T_CONTAGIO_RESINA s.
## Al apagarse queda ÁMBAR para recoger (fuentes.tsv). Sin resina (recogida con E) no arde.
const T_ARDE_RESINA: float = 12.0
const T_CONTAGIO_RESINA: float = 1.0
const ARDEN: Dictionary = {"ramas": T_ARDE_RAMAS, "tronco_resina": T_ARDE_RESINA}
var prendidos: int = 0                  ## cosas a las que la resina ardiendo ha pegado fuego (las pruebas)
var _t_contagio: float = 0.0
const RAMAS_PACK: Array = ["shd_branches_01", "shd_branches_02", "shd_branches_03"]
const ESCALA_RAMA: float = 2.3
var arde_t: float = 0.0                 ## s que le quedan ardiendo al montón de ramas (0 = no arde)
var _combustion: Node3D = null


## `p_variante` vacío = la que toque por casilla (intercaladas). `mundo` = la maqueta (pone el modelo con su escala de `Pieza3D.MEDIDA`).
func preparar(p_celda: Vector2i, p_variante: String = "", p_rebrota: float = 0.0, mundo: Node = null, p_planta: String = "seta") -> void:
	celda = p_celda
	planta = p_planta
	objeto = String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))
	if planta == REBUSCA:
		_tirar_rebusca()
	variante = p_variante if VARIANTES.has(p_variante) else String(ORDEN_VARIANTES[absi(celda.x * 7 + celda.y * 13) % ORDEN_VARIANTES.size()])
	rebrota = p_rebrota
	_mundo = mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	_hacerse_blanco()
	add_to_group("recolectable")
	add_to_group(HechizoVivo.GRUPO_TOCABLE)       # 21/12: el toque y el muro quieto también la alcanzan
	add_to_group(QUIMICA.GRUPO)                   # 22/12: el incendio también la asa (`recibir_fuego`)
	add_to_group(PistaProximidad.GRUPO)           # gamefeel U6: la pista «[E] Recoger» cuando está a mano
	PistaProximidad.asegurar(get_tree())
	if madura:
		add_to_group(Pulso3D.GRUPO_PULSABLE)
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.45
	forma.shape = esfera
	forma.position = Vector3(0.0, 0.3, 0.0)
	add_child(forma)
	disponible = coge_si.is_empty()
	_poner_visual()
	_aplicar_disponible()
	set_process(not coge_si.is_empty())


## La pieza del decorado que dibuja esta planta: la de siempre (alga, basalto, las tres setas por variante) o, para las plantas nuevas de F1 (musgo, helecho de cueva, seta pálida…), la que
## dice la columna `modelo` de su objeto en `objetos.tsv`. "" = no hay pieza y se pone una primitiva (esfera del color del objeto).
func _id_visual() -> String:
	if _usa_pieza_propia():
		return pieza_propia
	if planta == REBUSCA:
		return String(VISUAL_REBUSCA.get(bioma, VISUAL_REBUSCA_DEFECTO))
	if VISUAL_PLANTA.has(planta):
		return String(VISUAL_PLANTA[planta])
	if planta == "seta":
		return String(VARIANTES[variante])
	var base: String = String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))
	var m: String = String(BD.objeto(base).get("modelo", ""))
	return m if m != "" and ResourceLoader.exists("res://arte/piezas/%s.tscn" % m) else ""


## 10/12: la tirada de la rebusca (al montarse y al rebrotar): `objeto` y `cantidad` entre las filas de `RecolectablesAzar.restos_suelo(bioma)`. Con `semilla_forzada` >= 0 sale siempre lo mismo en cada
## casilla y número de tirada (las pruebas); si no, azar de verdad. Sin restos (bioma sin tabla de suelo) no da nada: `objeto` queda vacío y no se puede coger.
func _tirar_rebusca() -> void:
	var dado: RandomNumberGenerator = null
	if RecolectablesAzar.semilla_forzada >= 0:
		dado = RecolectablesAzar.nuevo_dado("rebusca|%d|%d|%d" % [celda.x, celda.y, _tiradas_rebusca])
	_tiradas_rebusca += 1
	var r: Dictionary = RecolectablesAzar.tirar_rebusca(bioma, dado)
	objeto = String(r.get("objeto", ""))
	cantidad = int(r.get("n", 0))


## El modelo del pack para `obj`, ya a su escala, o null si no tiene o el pack no está en esta máquina.
static func modelo_pack(obj: String) -> Node3D:
	if not MODELO_PACK.has(obj):
		return null
	var m: Array = MODELO_PACK[obj]
	var ruta: String = String(m[0]) if String(m[0]).begins_with("res://") else RUTA_PACK % String(m[0])
	if not ResourceLoader.exists(ruta):
		return null
	if obj == "brote_chispa":
		var brote: Node3D = _brote_chispa(ruta)
		if brote != null:
			return brote
	var pieza: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
	pieza.scale = Vector3.ONE * float(m[1])
	var cuerpo: Node = pieza.get_node_or_null("cuerpo")       # una planta recogible no bloquea el paso
	if cuerpo != null:
		pieza.remove_child(cuerpo)
		cuerpo.free()
	var n := Node3D.new()
	n.add_child(pieza)
	Ocluso3D.convertir_nodo(n)          # el material del juego (se quema, se moja, transparencia junto a la jugadora)
	return n


## 13/12 (Pablo, revisión de reactivos: «No se ve el asset. Es un palo pequeño»): el brote de chispa era UN tallo de 0,05 u de grueso (la planta brillante de Lost Cave).
## Ahora es una MATA: una roseta de hojas anchas al pie (`lost_largegroundplant`) y tres tallos de la planta brillante, más altos y abiertos, cada uno con su
## CHISPA en la punta (una bolita encendida del color del rayo) y una luz suave. Todo con piezas que ya había, a escala uniforme. null si falta la roseta.
const BROTE_ROSETA: String = "res://arte/lostcave/piezas/lost_largegroundplant.tscn"
const COLOR_CHISPA := Color(1.0, 0.9, 0.38)
static func _brote_chispa(ruta_tallo: String) -> Node3D:
	if not ResourceLoader.exists(BROTE_ROSETA):
		return null
	var n := Node3D.new()
	var roseta: Node3D = (load(BROTE_ROSETA) as PackedScene).instantiate() as Node3D
	roseta.scale = Vector3.ONE * 1.5
	n.add_child(roseta)
	var chispa := StandardMaterial3D.new()
	chispa.albedo_color = COLOR_CHISPA
	chispa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chispa.emission_enabled = true
	chispa.emission = COLOR_CHISPA
	chispa.emission_energy_multiplier = 2.0
	var halo := StandardMaterial3D.new()
	halo.albedo_color = Color(COLOR_CHISPA, 0.28)
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# [giro en Y (grados), inclinación hacia fuera (grados), escala del tallo]
	for t in [[20.0, 16.0, 2.3], [140.0, 24.0, 1.9], [260.0, 20.0, 2.1]]:
		var eje := Node3D.new()
		eje.rotation.y = deg_to_rad(float(t[0]))
		n.add_child(eje)
		var brazo := Node3D.new()
		brazo.rotation.z = deg_to_rad(-float(t[1]))
		eje.add_child(brazo)
		var tallo: Node3D = (load(ruta_tallo) as PackedScene).instantiate() as Node3D
		var cuerpo: Node = tallo.get_node_or_null("cuerpo")
		if cuerpo != null:
			tallo.remove_child(cuerpo)
			cuerpo.free()
		tallo.scale = Vector3.ONE * float(t[2])
		brazo.add_child(tallo)
		Ocluso3D.convertir_nodo(tallo)
		var alto: float = 0.44 * float(t[2])              # el tallo nativo mide 0,46 u
		for par in [[0.085, chispa], [0.17, halo]]:
			var bola := MeshInstance3D.new()
			bola.name = "chispa"
			var es := SphereMesh.new()
			es.radius = float(par[0])
			es.height = float(par[0]) * 2.0
			es.radial_segments = 12
			es.rings = 6
			bola.mesh = es
			bola.material_override = par[1]
			bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bola.position = Vector3(0.0, alto, 0.0)
			brazo.add_child(bola)
	var luz := OmniLight3D.new()
	luz.light_color = COLOR_CHISPA
	luz.light_energy = 0.5
	luz.omni_range = 2.0
	luz.shadow_enabled = false
	luz.light_specular = 0.0
	luz.position = Vector3(0.0, 0.8, 0.0)
	n.add_child(luz)
	Ocluso3D.convertir_nodo(roseta)      # el material del juego en las hojas (los tallos ya se convirtieron arriba); las chispas conservan el suyo
	return n


## 13/12 (Pablo, revisión de reactivos: «prefiero que sea un tronco con resina a las costras que se montan, que entiendo que eran flores o setas»): el modelo
## `tronco_resina` trae pegadas al tronco unas costras (hongos de repisa y hojas) que no se pueden quitar: son la misma malla. Ahora es el TOCÓN limpio del bosque
## (`arte/piezas/tocon.tscn`, con su colisión) y la resina va encima, hecha aquí: un charco ámbar en el corte y regueros que bajan por la corteza y acaban en gota,
## repartidos por los cuatro lados (la planta se gira por casilla). `con_resina` false = el mismo tocón ya sangrado (lo que queda al cogerla). null sin el tocón.
const TOCON_RESINA: String = "res://arte/piezas/tocon.tscn"
const ESCALA_TOCON_RESINA: float = 1.3
const COLOR_RESINA := Color(0.93, 0.47, 0.06)
static func _tronco_con_resina(con_resina: bool) -> Node3D:
	if not ResourceLoader.exists(TOCON_RESINA):
		return null
	var escena: PackedScene = load(TOCON_RESINA) as PackedScene
	var n: Node3D = escena.instantiate() as Node3D if escena != null else null
	if n == null:
		return null
	n.scale = Vector3.ONE * ESCALA_TOCON_RESINA
	var modelo: Node = n.get_node_or_null("modelo")
	if modelo != null:
		Ocluso3D.convertir_nodo(modelo)
	if not con_resina:
		return n
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLOR_RESINA
	mat.roughness = 0.08
	mat.metallic_specular = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.33, 0.02)
	mat.emission_energy_multiplier = 0.22
	mat.rim_enabled = true
	mat.rim = 0.7
	mat.rim_tint = 0.3
	var resina := Node3D.new()
	resina.name = "resina"
	n.add_child(resina)
	# Medidas del tocón nativo (0,89 × 0,60 × 0,94): el corte está a y = 0,58 y mide ~0,24 de radio; la corteza se abre hacia las raíces.
	var charco := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.12
	es.height = 0.07
	charco.mesh = es
	charco.material_override = mat
	charco.position = Vector3(0.04, 0.585, 0.09)
	charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	resina.add_child(charco)
	# [ángulo (grados; 0 = hacia +Z), largo del reguero, grosor]
	for r in [[8.0, 0.30, 0.036], [98.0, 0.22, 0.03], [185.0, 0.27, 0.034], [276.0, 0.2, 0.03], [40.0, 0.13, 0.026]]:
		var eje := Node3D.new()
		eje.rotation.y = deg_to_rad(float(r[0]))
		resina.add_child(eje)
		var largo: float = float(r[1])
		var grosor: float = float(r[2])
		var reguero := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = grosor
		cap.height = largo + grosor * 2.0
		cap.radial_segments = 10
		cap.rings = 4
		reguero.mesh = cap
		reguero.material_override = mat
		reguero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reguero.rotation.x = deg_to_rad(-5.0)                      # la corteza se abre hacia abajo
		reguero.position = Vector3(0.0, 0.57 - largo * 0.5, 0.195 + largo * 0.045)
		eje.add_child(reguero)
		var gota := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = grosor * 1.7
		bola.height = grosor * 4.2
		bola.radial_segments = 12
		bola.rings = 6
		gota.mesh = bola
		gota.material_override = mat
		gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gota.position = Vector3(0.0, 0.57 - largo, 0.2 + largo * 0.09)
		eje.add_child(gota)
	return n


func _usa_pieza_propia() -> bool:
	return pieza_propia != "" and objeto == String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))


# Un único cuadrado compartido. El shader recibe la posición del jugador del sistema de oclusión.
static var _reflejo_rebusca: QuadMesh

static func _reflejo_suelo() -> QuadMesh:
	if _reflejo_rebusca != null:
		return _reflejo_rebusca
	Ocluso3D.preparar()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
global uniform vec4 oc_jugador;
varying float intensidad;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	float cerca = 1.0 - smoothstep(2.0, 3.8, distance(p.xz, oc_jugador.xz));
	float pulso = pow(max(0.0, sin(TIME * 2.8 + dot(p.xz, vec2(1.7, 0.6)))), 6.0);
	intensidad = oc_jugador.w > 0.0 ? cerca * (0.18 + 0.82 * pulso) : 0.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= 0.57 + 0.43 * pulso;
}
void fragment() {
	vec2 d = abs(UV * 2.0 - 1.0);
	float estrella = 1.0 - smoothstep(0.55, 1.0, d.x + d.y + 7.0*d.x*d.y);
	ALBEDO = vec3(1.8, 1.35, 0.62);
	ALPHA = intensidad * estrella;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_reflejo_rebusca = QuadMesh.new()
	_reflejo_rebusca.size = Vector2(0.23, 0.31)
	_reflejo_rebusca.material = mat
	return _reflejo_rebusca


func _detalle_rebusca(base: Node3D) -> Node3D:
	var grupo := Node3D.new()
	grupo.add_child(base)
	var es_bosque := bioma == "bosque"
	var escena := preload("res://arte/piezas/hojarasca_rebusca.tscn") if es_bosque else preload("res://arte/piezas/cascote_rebusca.tscn")
	var detalle := escena.instantiate() as Node3D
	grupo.add_child(detalle)
	Ocluso3D.convertir_nodo(detalle)
	var luz := MeshInstance3D.new()
	luz.name = "reflejo"
	luz.mesh = _reflejo_suelo()
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.position = Vector3(0.04, 0.49 if es_bosque else 0.55, 0.0)
	grupo.add_child(luz)
	return grupo


func _poner_visual() -> void:
	var id: String = _id_visual()
	var n: Node3D = modelo_pack(objeto) if planta != REBUSCA and planta != "ramas" and not _usa_pieza_propia() else null
	if planta == "ramas" and not _usa_pieza_propia():
		n = _monton_ramas()      # la rebusca lleva siempre su montón, sea cual sea el objeto de la tirada
	if n != null:
		n.set_meta("modelo_pack", objeto)
	if n == null and planta == "tronco_resina" and not _usa_pieza_propia():
		n = _tronco_con_resina(true)
	if n == null and planta == "bayas" and ResourceLoader.exists("res://arte/meshy/blender_interacciones/bayas_separadas.glb"):
		n = (load("res://arte/meshy/blender_interacciones/bayas_separadas.glb") as PackedScene).instantiate()
		Ocluso3D.convertir_nodo(n)
	if n == null and id != "":
		if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("_pieza") and not SOLO_ESCENA.has(id):
			n = _mundo.call("_pieza", id) as Node3D
		if n == null:
			var escena: PackedScene = load("res://arte/piezas/%s.tscn" % id) as PackedScene
			if escena != null:
				n = escena.instantiate() as Node3D
	if n == null:
		n = _primitiva()
	if n == null:
		return
	if planta == REBUSCA and objeto != "" and not _usa_pieza_propia() and VISUAL_REBUSCA.has(bioma):
		n = _detalle_rebusca(n)
	n.name = "visual"
	n.rotation.y = deg_to_rad(90.0 * float(absi(celda.x * 31 + celda.y * 17) % 4))      # 4/11: múltiplo de 90° (antes % 360)
	add_child(n)
	_visual = n
	if ARDEN.has(planta):
		if is_instance_valid(_combustion): _combustion.queue_free()
		_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
		add_child(_combustion)
		_combustion.escala_llamas = 1.1
		_combustion.cantidad_focos = 6
		_combustion.copiar_materiales = true
		_combustion.montar(n, false)
		if objeto in ["carbon", "ambar"]:
			_combustion.carbonizar()
	if planta == "nenufar":
		_al_agua(n)
	elif planta == "espadana":
		_a_la_orilla(n)
	if planta == "seta":
		_reaccion_seta = preload("res://presentacion/reaccion_seta_3d.gd").new()
		n.add_child(_reaccion_seta)
		_reaccion_seta.montar(n)
	if VISUAL_PLANTA.has(planta):
		if VISUAL_PROVISIONAL.has(planta):
			Paleta3D.tintar(n, Objetos.color(objeto))
		n.scale *= float(ESCALA_VISUAL.get(planta, 1.0))
	n.visible = disponible and not recogido_ya


## 3/12: el nenúfar crece en la orilla (RecolectablesAzar solo lo pone junto al agua): sus hojas se desplazan hacia la casilla de agua vecina y bajan a la
## lámina, así flotan en vez de quedarse en el suelo seco. La casilla (y el alcance para cogerlo) siguen siendo los de la orilla.
const NENUFAR_HACIA_AGUA: float = 1.75      ## u desde el centro de la orilla: el borde del agua está a 1,15 y las hojas abren 0,5 (con 1,0 se quedaban en la arena)
func _al_agua(n: Node3D) -> void:
	var c: Vector2i = RecolectablesAzar.agua_vecina(celda)
	if c == celda:
		return
	var d := Vector3(float(c.x - celda.x), 0.0, float(c.y - celda.y)).normalized()
	n.position = d * NENUFAR_HACIA_AGUA
	if Terreno3D.hay_mundo():
		n.position.y = minf(0.0, Terreno3D.alto_agua - Terreno3D.y_pies(celda) + 0.02)


## El montón de ramas: nueve ramas cruzadas en dos pisos, cada una agrandada por igual (sin estirar). Determinista por casilla.
func _monton_ramas() -> Node3D:
	var raiz := Node3D.new()
	var escenas: Array = []
	for id in RAMAS_PACK:
		var ruta: String = RUTA_PACK % String(id)
		if ResourceLoader.exists(ruta):
			escenas.append(load(ruta))
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.42, 0.27, 0.15)
	madera.roughness = 0.9
	for i in 9:
		var piso: int = i / 3 if i < 6 else 2
		var rama: Node3D = null
		if not escenas.is_empty():
			rama = (escenas[i % escenas.size()] as PackedScene).instantiate() as Node3D
			var cuerpo: Node = rama.get_node_or_null("cuerpo")
			if cuerpo != null:
				rama.remove_child(cuerpo)
				cuerpo.free()
			rama.scale = Vector3.ONE * ESCALA_RAMA
		else:
			var mi := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.05
			cil.bottom_radius = 0.065
			cil.height = 1.3
			cil.radial_segments = 6
			cil.material = madera
			mi.mesh = cil
			mi.rotation.x = PI * 0.5
			rama = Node3D.new()
			rama.add_child(mi)
		var eje := Node3D.new()
		eje.add_child(rama)
		# Cada piso cruza al de debajo; dentro del piso, las ramas van casi paralelas y separadas.
		var lado: float = float(i % 3) - 1.0
		eje.rotation = Vector3(0.10 * lado, (PI * 0.5 if piso == 1 else 0.0) + 0.28 * lado + 0.5 * float(piso == 2), 0.0)
		eje.position = Vector3(lado * 0.24 if piso != 1 else 0.0, 0.07 + 0.13 * float(piso), lado * 0.24 if piso == 1 else 0.0)
		raiz.add_child(eje)
	# Las ramas del pack tienen el origen en una punta: se centra el montón en su casilla.
	var centro: Vector3 = Pieza3D._caja(raiz, Transform3D.IDENTITY).get_center()
	for eje in raiz.get_children():
		(eje as Node3D).position -= Vector3(centro.x, 0.0, centro.z)
	Ocluso3D.convertir_nodo(raiz)          # el material del juego (se quema, se moja)
	return raiz


## 13/12 (Pablo, revisión de reactivos: «revisar que se pone cerca de zonas con agua»): la espadaña crece en el BORDE del agua. Si su casilla tiene agua al
## lado, la mata se arrima a ese borde (sin meterse: el canto del agua está a media casilla); la casilla y el alcance para cogerla no cambian.
const ESPADANA_HACIA_AGUA: float = 0.36     ## fracción de casilla desde el centro hacia el agua (0,5 = el canto)
func _a_la_orilla(n: Node3D) -> void:
	var c: Vector2i = RecolectablesAzar.agua_vecina(celda)
	if c == celda:
		return
	var d := Vector3(float(c.x - celda.x), 0.0, float(c.y - celda.y)).normalized()
	n.position += d * ESPADANA_HACIA_AGUA * Terreno3D.casilla


## Sin pieza de decorado: una esfera pequeña del color del objeto (la misma salida que el botín del suelo).
func _primitiva() -> Node3D:
	var raiz := Node3D.new()
	var mi := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.2
	es.height = 0.3
	var m := StandardMaterial3D.new()
	m.albedo_color = Objetos.color(objeto)
	es.material = m
	mi.mesh = es
	mi.position = Vector3(0.0, 0.18, 0.0)
	raiz.add_child(mi)
	return raiz


## ¿Se cumple la condición ahora? Sin `coge_si` siempre; con ella y sin puzle que la evalúe, nunca.
func puede_cogerse() -> bool:
	if coge_si.is_empty():
		return true
	return puzle != null and is_instance_valid(puzle) and bool(puzle.call("cumple_expr", coge_si))


## ¿Se está viendo su modelo ahora mismo? (para las pruebas y las capturas)
func visible_en_mundo() -> bool:
	return _visual != null and _visual.visible


## Muestra u oculta la planta según `disponible` (y la deja o no a tiro de los hechizos).
func _aplicar_disponible() -> void:
	_refrescar_roca()
	if _visual != null:
		_visual.visible = disponible and not recogido_ya
	if is_instance_valid(_residuo): _residuo.visible = disponible and recogido_ya
	collision_layer = Lanzador3D.CAPA_REACTIVO if (disponible and (not recogido_ya or (riego > 0.0 and not regada))) else 0


## El basalto sobre roca enfriada por HIELO es obsidiana. Mira las lavas del nivel (grupo `lava3d`); solo cambia el objeto mientras no se haya transformado ni cogido.
func _refrescar_roca() -> void:
	if planta != "basalto" or recogido_ya or not disponible:
		return
	var hielo: bool = false
	if is_inside_tree():
		for l in get_tree().get_nodes_in_group("lava3d"):
			if is_instance_valid(l) and l.has_method("via_de_roca") and String(l.call("via_de_roca", celda)) == Lava3D.VIA_HIELO:
				hielo = true
	var nuevo: String = OBJETO_ROCA_HIELO if hielo else String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))
	if nuevo != objeto:
		objeto = nuevo
		if _visual != null and hielo:
			Paleta3D.tintar(_visual, Objetos.color(objeto))


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(rune_data, _direccion, hechizo):
		return
	if recogido_ya:
		regar()
		return
	if arde_t > 0.0:
		apagar_fuego(_via(rune_data, hechizo) != "tierra")
		return
	if _estalla(rune_data, hechizo):
		estallar()
		return
	var via: String = _via(rune_data,hechizo)
	var nuevo: String = String(_tabla()[via])
	objeto = nuevo
	if ARDEN.has(planta) and via == "fuego" and _combustion != null:
		# 13/12: el montón prende de verdad, arde un rato y queda carbonizado (ya da carbón). 15/12: el tronco de resina igual, más tiempo, y contagia.
		arde_t = float(ARDEN[planta])
		_t_contagio = T_CONTAGIO_RESINA
		_combustion.prender(Lanzador3D.ultimo_impacto if Lanzador3D.ultimo_impacto.is_finite() else _combustion.punto_frontal())
		Mundo3D.avisar_reaccion(Mundo3D.R_PRENDIDO, global_position if is_inside_tree() else position, self)
		Sfx.play(self, via)
		set_process(true)
		return
	if planta == "seta" and via in ["viento","hielo","agua"] and is_instance_valid(_reaccion_seta):
		_reaccion_seta.aplicar(via,nuevo in ["esporas_luminosas","seta_cristalizada"],_direccion)
		Sfx.play(self,via)
		return
	var c: Color = (Objetos.DATOS.get(nuevo, {}) as Dictionary).get("color", Color.WHITE)
	var propio: Node3D = modelo_pack(nuevo)
	if propio != null and _visual != null:
		# 3/12: el objeto nuevo tiene su propio modelo del pack (flor de luna + fuego = la flor roja): se cambia el modelo en vez de teñir
		propio.name = "visual"
		propio.rotation = _visual.rotation
		propio.position = _visual.position
		propio.set_meta("modelo_pack", nuevo)
		remove_child(_visual)            # fuera ya, para que el nuevo se llame «visual» (con el viejo aún dentro, Godot lo renombraría)
		_visual.queue_free()
		add_child(propio)
		_visual = propio
	elif _visual != null:
		Paleta3D.tintar(_visual, c)
	if get_parent() is Node3D:
		VfxKit3D.oro_motas(get_parent() as Node3D, global_position + Vector3(0.0, 0.4, 0.0), 8, 0.8, 0.1, 1.0, false, false, 0.2, Vector3.UP, 70.0)
	Sfx.play(self, "sello_ok")


const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
## 22/12 (química): qué apaga lo que arde. El agua o el frío (`agua_apaga_piezas`) y, sin vapor, la tierra (`tierra_sofoca`). Lo que ya se ha hecho carbón o ámbar sigue siéndolo.
func _apaga(rune_data: RuneData, hechizo: Hechizo = null) -> bool:
	if arde_t <= 0.0:
		return false
	var via: String = _via(rune_data, hechizo)
	return (via in ["agua", "hielo"] and QUIMICA.vale("agua_apaga_piezas")) or (via == "tierra" and QUIMICA.vale("tierra_sofoca"))


func esta_ardiendo() -> bool:
	return arde_t > 0.0


func apagar_fuego(con_agua: bool = true) -> bool:
	if arde_t <= 0.0 or not QUIMICA.vale("agua_apaga_piezas" if con_agua else "tierra_sofoca"):
		return false
	arde_t = 0.0
	if _combustion != null:
		_combustion.carbonizar()
		_combustion.apagar()
	Sfx.play(self, "agua" if con_agua else "tierra")
	Mundo3D.avisar_reaccion(Mundo3D.R_APAGADO_AGUA if con_agua else Mundo3D.R_CONSUMIDO, global_position + Vector3(0.0, 0.3, 0.0), self)
	set_process(not coge_si.is_empty() or _rebrotando or brillo > 0.0)
	return true


## 22/12 (química, `bejin_estalla`): el bejín maduro revienta con el fuego o con un golpe de tierra y suelta sus esporas: los enemigos de dentro te pierden de vista, como con la bomba de humo.
## Se pierde el bejín: o te lo guardas o lo usas.
const ESPORAS_RADIO: float = 1.8        ## casillas
const ESPORAS_S: float = 3.5
const ESPORAS_COLOR: Dictionary = {"claro": Color(0.93, 0.86, 0.55), "sombra": Color(0.70, 0.58, 0.30), "viejo": Color(0.60, 0.52, 0.34), "opacidad": 0.85}
var estallidos: int = 0

func _estalla(rune_data: RuneData, hechizo: Hechizo = null) -> bool:
	return planta == "bejin" and not recogido_ya and disponible and _via(rune_data, hechizo) in ["fuego", "tierra"] and QUIMICA.vale("bejin_estalla")


func estallar() -> void:
	if recogido_ya or not is_inside_tree():
		return
	estallidos += 1
	recogido_ya = true
	collision_layer = 0
	if _visual != null:
		_visual.visible = false
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	var ciegos: int = Lanzables._humo(get_tree(), j, global_position, ESPORAS_RADIO, ESPORAS_S)
	JarronCargado.nube_humo(get_tree(), global_position, ESPORAS_RADIO * Terreno3D.casilla, ESPORAS_S, ESPORAS_COLOR)
	Sfx.play(self, "panal_cae")
	QUIMICA._apuntar("bejin_estalla", global_position, maxi(1, ciegos))
	if rebrota > 0.0:
		_t = 0.0
		_plazo = rebrota
		_rebrotando = true
		set_process(true)


## 22/12 · Química del entorno: el fuego del mundo (hierba, arbusto, gas, explosión) le hace lo mismo que un hechizo de fuego: la seta se asa, las ramas dan carbón, la resina arde.
func recibir_fuego(desde: Vector3, _causa: String) -> bool:
	if recogido_ya or not spell_reacts(QUIMICA.FUEGO):
		return false
	var antes: Vector3 = Lanzador3D.ultimo_impacto
	Lanzador3D.ultimo_impacto = desde
	on_spell_hit(QUIMICA.FUEGO)
	Lanzador3D.ultimo_impacto = antes
	return true


## 21/12 («el haz calienta»): la seta asada que sigue bajo el haz sostenido se pasa y queda en CARBÓN. Un toque o una flecha solo la asan.
const SE_PASA: Dictionary = {"seta_asada": "carbon"}
const T_SE_PASA: float = 1.0
var _calor_s: float = 0.0
func calentar(segundos: float, elemento: String) -> void:
	if elemento != "fuego" or recogido_ya or not disponible or not SE_PASA.has(objeto):
		return
	_calor_s += segundos
	if _calor_s < T_SE_PASA:
		return
	_calor_s = 0.0
	objeto = String(SE_PASA[objeto])
	if _visual != null:
		Paleta3D.tintar(_visual, Objetos.color(objeto))
	if get_parent() is Node3D and is_inside_tree():
		VfxPuzle3D.polvo(get_parent() as Node3D, position + Vector3(0.0, 0.3, 0.0), 0.35)
	Sfx.play(self, "fuego")
	PlayLog.event("variante_forma", {"objeto": planta, "gesto": "haz", "efecto": objeto})


## La resina ardiendo pega fuego a lo inflamable que tenga a una casilla (en las cuatro direcciones y en diagonal).
func _contagiar_llama() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if n == self or not (n is Node3D) or not is_instance_valid(n) or not n.has_method("can_burn"):
			continue
		var d: Vector3 = (n as Node3D).global_position - global_position
		d.y = 0.0
		if d.length() <= Terreno3D.casilla * 1.5 and bool(n.call("can_burn")):
			n.call("ignite", global_position)
			prendidos += 1


## Reacciona si aún está sin transformar y su planta tiene algo para ese elemento.
func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data != null and recogido_ya and riego > 0.0:
		return disponible and not regada and Materia.riega(Materia.de(hechizo if hechizo != null else rune_data))
	if rune_data == null or recogido_ya or not disponible or planta == REBUSCA:
		return false
	if arde_t > 0.0:
		return _apaga(rune_data, hechizo)
	if _estalla(rune_data, hechizo):
		return true
	var base: String = String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))
	var admite_paso: bool = objeto == base or (planta == "seta" and objeto == OBJETO_MADURO)
	return admite_paso and _tabla().has(_via(rune_data, hechizo))


## 13/11 (tarea 11): la tabla de la planta va por nombre de elemento; el nombre sale de las PROPIEDADES del hechizo (`Materia.via`), no de sus etiquetas.
func _via(rune_data: RuneData, hechizo: Hechizo) -> String:
	return Materia.via(Materia.de(hechizo if hechizo != null else rune_data))


func nivel_altura() -> int:
	return 0


## --- Contrato con el pulso (solo con `madura=si`) ---

## Le llega el frente de un pulso (`Pulso3D._avisar`): brilla y, si sigue siendo la seta base, madura a seta resonante. Devuelve true si maduró.
func on_pulso(pulso: Pulso3D) -> bool:
	if not madura or recogido_ya or not disponible or pulso == null:
		return false
	pulsos_recibidos += 1
	var maduro_ahora: bool = false
	if objeto == String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta)):
		maduro_ahora = true
		maduraciones += 1
		objeto = OBJETO_MADURO
		if planta == "seta" and is_instance_valid(_reaccion_seta):
			_reaccion_seta.marcar_resonante()
		elif _visual != null:
			Paleta3D.tintar(_visual, Objetos.color(OBJETO_MADURO))
	if is_inside_tree():
		if get_parent() is Node3D:
			VfxCalidad3D.motas(get_parent() as Node3D, global_position + Vector3(0.0, 0.45, 0.0), Pulso3D.COLOR_BASE, 14 if maduro_ahora else 6, 0.9, 0.07, 1.0, 0.2)
		Sfx.play(self, Pulso3D.SFX_PULSO, 1.25 if maduro_ahora else 1.05)
	_encender_brillo()
	return maduro_ahora


func _encender_brillo() -> void:
	brillo = 1.0
	if _luz == null:
		_luz = OmniLight3D.new()
		_luz.name = "luz_pulso"
		_luz.light_color = Pulso3D.COLOR_BASE
		_luz.omni_range = LUZ_PULSO_ALCANCE
		_luz.shadow_enabled = false
		_luz.position = Vector3(0.0, 0.6, 0.0)
		add_child(_luz)
	_luz.light_energy = LUZ_PULSO
	set_process(true)


func _tabla() -> Dictionary:
	if planta == "seta" and objeto == OBJETO_MADURO:
		return (Objetos.PLANTAS.get(OBJETO_MADURO,{}) as Dictionary).get("tabla",{})
	return (Objetos.PLANTAS.get(planta, {}) as Dictionary).get("tabla", {})


## --- Cogerla ---

func _unhandled_input(ev: InputEvent) -> void:
	if recogido_ya or not disponible or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var pj: Vector3 = _pos_jugador()
	if pj == Vector3.INF:
		return
	# Con varias a mano solo la más cercana responde (cada una recibe la tecla).
	var mia: float = _dist(pj, global_position)
	if mia > ALCANCE:
		return
	for o in get_tree().get_nodes_in_group("recolectable"):
		if o != self and is_instance_valid(o) and not bool(o.get("recogido_ya")) and bool(o.get("disponible")) and _dist(pj, (o as Node3D).global_position) < mia:
			return
	_coger_agachando()


## Con la tecla E la jugadora se AGACHA a cogerla (clip `agacharse`, 24/10) y la planta pasa a la mochila en el fondo de la agachada (Pj3D.instante_clip). Si no se puede agachar
## (no hay jugadora, está ocupada o nadando) se coge ya, como antes. `recoger()` sigue siendo instantáneo: lo usan las pruebas y las reglas del mapa.
func _coger_agachando() -> void:
	if _cogiendo:
		return
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node = lanz.get("jugador") as Node if lanz != null else null
	if j != null and is_instance_valid(j) and j.has_method("gesto") and float(j.call("gesto", GESTO_AGACHARSE, VEL_AGACHARSE)) > 0.0:
		_cogiendo = true
		var hacia: Vector3 = global_position - (j as Node3D).global_position
		hacia.y = 0.0
		if hacia.length() > 0.01 and j.has_method("mirar_hacia"):
			j.call("mirar_hacia", hacia)
		get_tree().create_timer(Pj3D.instante_clip(GESTO_AGACHARSE) / VEL_AGACHARSE, false).timeout.connect(_al_llegar_las_manos)
		return
	recoger()


func _al_llegar_las_manos() -> void:
	_cogiendo = false
	if is_instance_valid(self) and is_inside_tree():
		recoger()


## La coge (sin mirar distancias: también la usan las pruebas y las reglas). Devuelve false si la mochila está llena o no se cumple `coge_si`.
func recoger() -> bool:
	if recogido_ya or not puede_cogerse() or objeto == "":
		return false
	_refrescar_roca()
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	if Estado.i().agregar(objeto, cantidad) <= 0:
		if lanz != null and lanz.has_method("avisar"):
			lanz.call("avisar", "Mochila llena")
		Sfx.play_ui("no_puedes", DB_MOCHILA_LLENA)       # gamefeel U7
		return false
	recogido_ya = true
	collision_layer = 0
	if planta == "bayas" and _visual != null:
		_residuo = _visual.duplicate() as Node3D
		_residuo.name = "arbusto_agotado"
		add_child(_residuo)
		preload("res://presentacion/feedback_objeto_3d.gd").quitar_colisiones(_residuo)
		var frutos: Node3D = _residuo.find_child("frutos",true,false)
		if frutos != null:
			frutos.visible = false
		else:
			var agotado = preload("res://presentacion/feedback_objeto_3d.gd").instalar(_residuo,_residuo,true)
			agotado.estado(0,0,0,0,1)
			agotado.marcar_frutos_vacios()
	if RESIDUO_PLANTA.has(planta) and _visual != null:
		# 7/12: el tronco deja el tronco sin resina (con su colisión) hasta rebrotar; el tronco con resina se retira del todo para que no bloquee por duplicado
		var escena: PackedScene = load("res://arte/piezas/%s.tscn" % String(RESIDUO_PLANTA[planta])) as PackedScene
		var sin_resina: Node3D = _tronco_con_resina(false) if planta == "tronco_resina" else null      # 13/12: el mismo tocón, ya sin resina
		if sin_resina != null or escena != null:
			_residuo = sin_resina if sin_resina != null else escena.instantiate() as Node3D
			_residuo.name = "residuo"
			_residuo.rotation = _visual.rotation
			add_child(_residuo)
			remove_child(_visual)
			_visual.queue_free()
			_visual = null
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.15,"hoja",Objetos.color(objeto),4,0.5)
	if _visual != null:
		_visual.visible = false
	AvisoObjeto.mostrar(lanz, objeto, cantidad)      # común: «X (+1)»; épico: borde morado, más largo y destello
	recogido.emit(objeto)                     # el sonido lo pone AvisoObjeto.mostrar, según la calidad (gamefeel S2)
	if rebrota > 0.0:
		_t = 0.0
		_plazo = rebrota
		_rebrotando = true
		set_process(true)
	elif riego > 0.0:
		if not is_instance_valid(_residuo):
			# El pie que queda vivo: una primitiva baja del color del objeto base (falta modelo).
			var pie := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.07
			cil.bottom_radius = 0.1
			cil.height = 0.14
			cil.radial_segments = 8
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.86, 0.8, 0.68)
			cil.material = mat
			pie.mesh = cil
			pie.position.y = 0.07
			pie.name = "pie_vivo"
			_residuo = pie
			add_child(pie)
		collision_layer = Lanzador3D.CAPA_REACTIVO        # sigue a tiro: se riega
	return true


## Riega la planta recogida: a los `riego` s vuelve a salir. Devuelve si ha servido.
func regar() -> bool:
	if not recogido_ya or riego <= 0.0 or regada:
		return false
	regada = true
	riegos += 1
	_t = 0.0
	_plazo = riego
	_rebrotando = true
	collision_layer = 0
	set_process(true)
	if is_inside_tree():
		Sfx.play(self, "agua")
		if is_instance_valid(_residuo):
			preload("res://presentacion/feedback_objeto_3d.gd").brotar(_residuo)
	return true


func _process(delta: float) -> void:
	if arde_t > 0.0:
		arde_t = maxf(0.0, arde_t - delta)
		if planta == "tronco_resina" and arde_t > 0.0:
			_t_contagio -= delta
			if _t_contagio <= 0.0:
				_t_contagio = T_CONTAGIO_RESINA
				_contagiar_llama()
		if _combustion != null:
			_combustion.actualizar(1.0 - arde_t / float(ARDEN.get(planta, T_ARDE_RAMAS)))
			if arde_t <= 0.0:
				_combustion.ardiendo = false
				for f in _combustion.focos: f.visible = false
				_combustion.carbonizar()
				_combustion.calor = 0.35          # quedan ascuas
				_combustion._aplicar()
		if arde_t <= 0.0 and coge_si.is_empty() and not _rebrotando and brillo <= 0.0:
			set_process(false)
			return
	if brillo > 0.0:
		brillo = maxf(brillo - delta / T_BRILLO_PULSO, 0.0)
		if _luz != null:
			_luz.light_energy = LUZ_PULSO * brillo * brillo
		if brillo <= 0.0 and coge_si.is_empty() and not _rebrotando:
			set_process(false)
	if not coge_si.is_empty():
		_t_cond += delta
		if _t_cond >= CADA_CONDICION:
			_t_cond = 0.0
			var ahora: bool = puede_cogerse()
			if ahora != disponible:
				disponible = ahora
				_aplicar_disponible()
	if not _rebrotando:
		return
	_t += delta
	if _t < _plazo:
		return
	_rebrotando = false
	regada = false
	if is_instance_valid(_residuo): _residuo.queue_free()
	_residuo = null
	set_process(not coge_si.is_empty())
	recogido_ya = false
	objeto = String((Objetos.PLANTAS.get(planta, {}) as Dictionary).get("base", planta))
	if planta == REBUSCA:
		_tirar_rebusca()
	if _visual != null:
		_visual.queue_free()
		_visual = null
	_poner_visual()
	if _visual != null: preload("res://presentacion/feedback_objeto_3d.gd").brotar(_visual)
	_aplicar_disponible()


## Gamefeel U6: lo que ofrece a la pista «[E]»: «Recoger» si la E la cogería ahora (a mano, disponible y la más cercana de las que hay a mano); si no, "".
func accion_pista() -> String:
	if recogido_ya or not disponible or _cogiendo or not is_inside_tree():
		return ""
	var pj: Vector3 = _pos_jugador()
	if pj == Vector3.INF:
		return ""
	var mia: float = _dist(pj, global_position)
	if mia > ALCANCE:
		return ""
	for o in get_tree().get_nodes_in_group("recolectable"):
		if o != self and is_instance_valid(o) and not bool(o.get("recogido_ya")) and bool(o.get("disponible")) and _dist(pj, (o as Node3D).global_position) < mia:
			return ""
	return "Recoger"


func _pos_jugador() -> Vector3:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	return j.global_position if j != null else Vector3.INF


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
