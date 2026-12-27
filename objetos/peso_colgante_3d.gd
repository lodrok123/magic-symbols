class_name PesoColgante3D
extends Area3D
## 7/12/2026 · PESOS COLGANDO (decisión de Pablo, DIARIO: «pon pesos colgando, busca referencias de puzles con pesos y cuerdas»). Referencias:
## Uncharted 4 (cubo que se llena de agua), Tomb Raider (contrapesos), Zelda TotK santuario Rotsumamu (balancines), Amnesia (trampilla con polea).
## 8/12/2026 · FÍSICA DE LOS CONJUNTOS MECÁNICOS (revisión de Pablo del banco LabConjuntosMecanicos): la pieza ya no inventa el recorrido. Se mueve con el
## mismo `sistema_poleas.gd` que ContrapesoReja, DepositoCuboReja y Balanza (cuerda inextensible, masas, rozamiento, topes), con poleas Meshy y materiales de
## ruinas; la reja sube EXACTAMENTE lo que corre la cuerda:
##   · contrapeso  cuerda continua 1:1 sobre dos poleas: la piedra baja 1,50 m y la reja sube 1,50 m.
##   · cesta/cubo/balanza  la carga solo puede bajar 0,40 m (se carga a ras de suelo: las rocas se empujan hasta la plataforma). Un TORNO de dos radios
##     (polea de 0,16 m y tambor de 0,60 m en el mismo eje) cambia el recorrido: 0,40 m de cuerda pequeña son 1,50 m de cuerda de la reja. Lo que se gana en
##     recorrido se paga en fuerza: la reja pesa en la carga `RELACION_TORNO` veces su masa, y por eso hace falta `pide`.
## La cuerda va por el aire: de la polea en lo alto de un poste junto al peso a otra polea sobre el cajón de la reja, y de ahí baja a la hoja, que SUBE
## como un rastrillo mientras baja el peso (PuertaPuzle.colgada). Cuatro variantes (`tipo=`):
##   · cesta       plataforma colgada que baja cuando lo que lleva pesa `pide` o más (rocas empujables 1/2/3, bloque de tierra 1).
##   · cubo        lo mismo con un cubo que se llena de agua (`hace=<id>.llenar`, p. ej. desde una pila): lleno pesa `agua` (3) y baja con `pide` (2).
##                 Con `gotea=s` pierde agua desde que está lleno y, `s` segundos después, ya no aguanta a la reja: sube y la reja baja (es el reloj).
##   · contrapeso  una piedra colgada en alto, sujeta por una cuerda de retención atada al pie del poste. `hace=<id>.soltar` (una placa) suelta
##                 el pestillo; quemar la cuerda de retención con fuego también la suelta. Cae, tira y la reja sube.
##   · balanza     dos platillos colgados de la misma cuerda (`en=x,y` es el otro). La cuerda no lleva ningún ramal más que sus dos platillos; el torno de la
##                 reja va en el eje de la polea de aquí, así que el platillo de aquí ha de pesar `pide` (1) más que el otro para bajar y subir la reja.
## El fuego quema la cuerda (decisión de Pablo): en el contrapeso es la de retención (el peso cae y abre). En la cesta, el cubo y la balanza (26/12: arden todas; lo
## que las guarda es estar donde no se llega) hay que darle a la SOGA, que va por encima de la carga (`soga_arde_3d.gd`): la carga cae al suelo y la reja tras ella,
## y a los 6 s la soga vuelve a izarla. `arde=no`, no arde. `arde=si` (sin usar en ningún mapa) prende también al darle a la carga o a su poste.
## Señales `tira` (ya ha bajado del todo y la reja está arriba), `suelta` (deja de tirar), `rota`; condiciones `tirando`, `floja`, `rota`.

signal tira
signal suelta
signal rota
## R9 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md, «mecanismos y retorno»). Todo OPCIONAL: sin `flag=` ni `dosis=` la pieza hace lo de siempre.
##   · CARGA POR DOSIS (`dosis=<n>`, solo el cubo): cada hechizo de agua vierte 1/n del cubo (`verter`). El cubo ya sumaba agua y peso (`carga`), así que se
##     abre de DOS maneras: llenándolo, o con rocas en su plataforma, o con parte de cada cosa.
##   · SALIDA DE RECUPERACIÓN: `vaciar()` devuelve el agua que tenía (acción `vaciar`). `agua_recibida − agua_devuelta − agua_goteada = nivel_agua`: no se crea ni se pierde.
##   · GUARDADO (`flag=<nivel.sala.hecho>`): la carga PARCIAL de agua se guarda («agua:0.50») y vuelve al recargar. Cuando el mecanismo tira por primera vez,
##     la bandera pasa a «hecho»: se emite `primera_vez` (UNA vez por partida: para el premio) y queda CALZADO: al volver sigue abajo y la reja arriba aunque
##     las rocas hayan vuelto a su sitio o el agua se haya ido. El acceso ganado no se pierde; el premio no se repite.
signal primera_vez

const SOGA = preload("res://objetos/soga_arde_3d.gd")
const Sistema = preload("res://objetos/mecanismos/sistema_poleas.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const Assets = preload("res://objetos/mecanismos/assets_conjuntos.gd")

## 25/12/2026 (Pablo: eran «bloques grises en un palo»): el contrapeso es un SILLAR ATADO (el `peso` de `ca_grua`, sin su tramo largo de cuerda) que cuelga entre los dos postes
## de una grúa de madera (`cb_contrapeso`, sin su peso ni el travesaño de abajo), con un poste de amarre para la retención. Solo dibujo; sin los modelos, la piedra y la horca de antes.
const RUTA_SILLAR: String = "res://arte/bosque03/ca_grua.glb"
const RUTA_GRUA: String = "res://arte/bosque03/cb_contrapeso.glb"
const ESCALA_GRUA: float = 0.95            ## el travesaño queda justo encima de la polea (2,75)
const ESCALA_SILLAR: float = 1.05
const SILLAR_CENTRO: float = -2.05         ## u del modelo, desde el nodo `peso`: el centro del sillar
const SILLAR_NUDO: float = -1.45           ## …y lo alto de su atadura: ahí se corta y ahí se ata la cuerda que se dibuja
static var _recortes: Dictionary = {}      ## las dos mallas recortadas, comunes
var _con_grua: bool = false
var _nudo: float = 0.31                    ## u del centro de la piedra a donde se ata la cuerda
const Y_POLEA: float = 2.75                ## u: altura del eje de la polea/tambor de lo alto del poste
const SUBE_REJA: float = 1.5               ## u que sube la reja (PuertaPuzle.colgada) = lo que corre la cuerda de la reja
const ALTO_HOJA: float = 2.1               ## u: alto de la hoja de la reja (la cuerda se ata a su borde de arriba)
const H_ARRIBA: float = 0.45               ## u: altura de la plataforma en reposo (la sujeta el peso de la reja)
const H_ALTO: float = H_ABAJO + SUBE_REJA      ## 1,55 u: la cesta `alto=si` en reposo
const H_ABAJO: float = 0.05                ## u: apoyada en el suelo
const CARRERA_CARGA: float = H_ARRIBA - H_ABAJO     ## 0,40 u: lo que baja una carga que se carga a ras de suelo
const RELACION_TORNO: float = SUBE_REJA / CARRERA_CARGA   ## 3,75: radio del tambor / radio de la polea chica
const R_POLEA: float = 0.16                ## radio de las poleas (la rueda Meshy se escala a este radio)
const R_TORNO: float = R_POLEA * RELACION_TORNO    ## 0,60 u: tambor de la cuerda de la reja
const R_CUERDA: float = 0.028
const Y_CONTRAPESO_ARRIBA: float = 1.95    ## u: altura del centro de la piedra sujeta; baja SUBE_REJA (1:1) hasta 0,45
const Y_PARED: float = 4.07                ## u sobre el suelo de la reja: eje de la polea que hay sobre el cajón del rastrillo
const REMATE_CAJON: float = 0.12
const TOPE_HOJA: float = 2.14              ## u: lo más alto de la hoja de la reja modelada en reposo (marco: 2,40)
const T_LLENA: float = 1.8                 ## s que tarda el cubo en llenarse
const T_ARDE: float = 1.0
const T_IZA: float = 0.7                   ## s que tarda la soga nueva en subir la carga a su sitio
const COLOR_CUERDA: Color = Color(0.62, 0.47, 0.28)
const COLOR_ARDE: Color = Color(0.95, 0.27, 0.07)      ## rojo anaranjado: con (1; 0,5; 0,15) y más brillo se veía amarilla
## Masas relativas (como las del banco: no son kilos). `pide` está en las mismas unidades que `peso_valor` de una roca (1, 2, 3).
const G_JUEGO: float = 20.0                ## m/s² de la simulación: con la gravedad real la cesta tardaba >2 s en bajar; la relación entre masas es la física
const MASA_PIEDRA: float = 3.4             ## el contrapeso
const MASA_REJA: float = 2.0               ## lo que cuelga de la cuerda de la reja en el contrapeso (1:1)
const MASA_PLATAFORMA: float = 0.4         ## una plataforma o un cubo vacíos (igual en los dos platillos de la balanza)
const MARGEN_PESO: float = 0.5             ## la reja aguanta `pide` menos esto: con exactamente `pide` hay ventaja suficiente para vencer el rozamiento
const MARGEN_AGUA: float = 0.12            ## ídem para el cubo, cuyo peso crece sin saltos: baja casi justo al pasar `pide`

var tipo: String = "cesta"
var celda: Vector2i = Vector2i.ZERO
var otra: Vector2i = Vector2i(-9999, -9999)       ## el otro platillo (balanza)
var pide: float = 2.0
var agua_peso: float = 3.0
var gotea: float = 0.0
## 22/12/2026 (Gondemunde, el lagar): `fuga=<s>` en un cubo = duelas abiertas: lleno del todo se vaciaría en `s` segundos, y pierde agua SIEMPRE que no esté tirando (no solo tras llenarse,
## como `gotea`). Cuenta a qué ritmo llega el agua, no con qué forma: un chorro, varios golpes seguidos, o uno solo si algo más ya pesa en la plataforma. 0 = no pierde (lo de siempre).
var fuga: float = 0.0
var arde: bool = false
var lado: Vector3 = Vector3(1, 0, 0)        ## hacia dónde está el poste desde el centro de la casilla

var sistema = Sistema.new()                 ## la física del conjunto (la misma que ContrapesoReja/DepositoCuboReja/Balanza)
var bajada: float = 0.0                    ## 0 = arriba (reposo), 1 = abajo (reja arriba): posición / recorrido de la carga
var reja_sube: float = 0.0                 ## u que ha subido la hoja de la reja (= lo que ha corrido su cuerda)
var tirando: bool = false
var rota_ya: bool = false
var suelto: bool = false                   ## contrapeso: ya no lo sujeta la retención
var nivel_agua: float = 0.0
var carga: float = 0.0                     ## lo que pesa lo que lleva ahora (pruebas)
var carga_otra: float = 0.0
var flag_estado: String = ""             ## R9: bandera donde se guarda ("" = no se guarda)
var dosis: int = 0                       ## R9: hechizos de agua para llenar el cubo (0 = el agua no lo llena, como siempre)
## 18/12/2026 (Pablo: «con agua, llenar de agua un sitio»; lámina «El cubo del contrapeso»): `chorro=<s>` en un cubo = segundos de HAZ DE AGUA SOSTENIDO que lo llenan
## (`llenar_chorro`, lo llama `Lanzador3D` en cada paso del sostén). 0 = el haz no lo llena. Un golpe suelto (flecha, haz sin sostener) no lo llena: sostener = llenar.
var chorro: float = 0.0
## 18/12/2026 · LA BALANZA JUSTA (lámina «La balanza justa», aceptada): en una `balanza`, `chorro=<s>` pone una TINAJA en el platillo de aquí que el haz de agua sostenido llena
## (llena pesa `agua`); `pesa=<n>` es una pesa de piedra FIJA en el otro platillo (no se empuja: así no se puede vaciar la balanza a mano); `justa=<margen>` cambia la regla de la reja:
## ya no cuelga de la cuerda, la abre la señal `equilibrada` (los dos platillos pesan lo mismo ± `justa`) y la cierra `desequilibrada`. Si te pasas, el fuego evapora agua (`EVAPORA`).
var justa: float = 0.0
var pesa: float = 0.0
var equilibrada: bool = false
signal equilibrio(si: bool)
const EVAPORA: float = 0.3                ## fracción de tinaja que quita un golpe de fuego
var _pesa_vis: Node3D = null
var hecho: bool = false                  ## R9: ya tiró alguna vez en esta partida (calzado)
var alto: bool = false                   ## 15/12 (Pablo: «no debería funcionar porque no está en alto»): `alto=si` en una cesta: cuelga a H_ALTO y baja SUBE_REJA hasta el suelo, 1:1 con la reja (sin torno). Arriba no le entran rocas empujadas; abajo sí.
var piedras: int = 0                     ## cesta `alto=si`: piedras que le ha echado la tierra (1 de peso cada una, hasta MAX_PIEDRAS); el agua la vacía. Como la balsa con `carga=si`.
const MAX_PIEDRAS: int = 2
var _piedras_vis: Array = []
var ayuda_peso: float = 1.0              ## 15/12 (torno con contrapeso): lo que tira el molino enlazado (`molino=`, `ayuda=`) mientras gira, en las unidades de `pide`
var ayudando: bool = false               ## el molino está girando ahora
var _molino: Node3D = null
var _soga_molino: MeshInstance3D = null
var lastre: float = 0.0                  ## R9: peso del calce que lo mantiene abajo una vez hecho
var agua_recibida: float = 0.0           ## R9: balance: fracciones de cubo vertidas…
var agua_devuelta: float = 0.0           ## …devueltas por `vaciar`…
var agua_goteada: float = 0.0            ## …y perdidas por el goteo
var dosis_dadas: int = 0                 ## R9: vertidos que han cabido (entero: lo ve la matriz de reactivos)
var primeras: int = 0                    ## veces que ESTE nodo ha emitido `primera_vez` (las pruebas)

var _reja_v: float = 0.0                   ## velocidad de caída de la reja cuando se rompe la cuerda
var _reja_dibujada: float = -1.0
var _arde_t: float = -1.0
var _soga: Area3D = null                   ## 26/12: la zona de golpe de la cuerda (cesta, cubo y balanza)
var _soga_arde: bool = true
var _izando: bool = false                  ## la soga ha vuelto y está subiendo la carga
var _t_agua: float = 0.0                   ## > 0: llenándose; < 0: vaciándose
var _objetivos: Array = []                 ## PuertaPuzle que levanta
var _fuentes: Array = []                   ## Node3D que lo sueltan o lo llenan
var _montado: bool = false
var _plataforma: Node3D = null
var _plataforma_b: Node3D = null
var _piedra: Node3D = null
var _agua: MeshInstance3D = null
var _chorro: MeshInstance3D = null
var _mecanica: Node3D = null               ## poste, brazo, poleas Meshy, torno y cajón: se rehace al enlazar la reja
var _giros: Array = []                     ## ruedas que giran con la cuerda: {nodo, signo, radio, de = "carga" | "reja"}
var _pestillo: Node3D = null
var _cuerdas: MeshInstance3D = null        ## todas las cuerdas en una malla (se rehace al moverse)
var _mat_cuerda: StandardMaterial3D = null
var _mat_madera: StandardMaterial3D = null
var _mat_hierro: StandardMaterial3D = null
var _mat_piedra: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _encima: Dictionary = {}               ## nodo de peso -> su altura sobre el suelo cuando llegó (para llevarlo con la plataforma)
var _ultimo: Array = []                    ## los puntos de las cuerdas (pruebas)
var _d: Vector3 = Vector3(-1, 0, 0)        ## horizontal: hacia donde corre la cuerda desde la polea de la carga (hacia la reja o el otro platillo)
var _dp: Vector3 = Vector3(-1, 0, 0)       ## horizontal: hacia la reja (la polea de la pared)
var _c_a: Vector3 = Vector3.ZERO           ## centro del eje de la polea de la carga
var _c_b: Vector3 = Vector3.ZERO           ## centro de la polea del otro platillo (balanza)
var _paredes: Array = []                   ## por reja: {obj, q (pie de la reja, local), w (centro de la polea de la pared)}


func preparar(p_celda: Vector2i, p: Dictionary) -> void:
	celda = p_celda
	tipo = String(p.get("tipo", "cesta"))
	pide = float(p.get("pide", 1.0 if tipo == "balanza" else 2.0))
	agua_peso = float(p.get("agua", 3.0))
	gotea = float(p.get("gotea", 0.0))
	fuga = maxf(float(p.get("fuga", 0.0)), 0.0) if tipo == "cubo" else 0.0
	arde = bool(p.get("arde", tipo == "contrapeso"))
	_soga_arde = tipo != "contrapeso" and bool(p.get("arde", true))
	alto = bool(p.get("alto", false)) and tipo == "cesta"
	var en: Array = p.get("en", [])
	if not en.is_empty():
		otra = en[0]
	var dirs: Dictionary = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0), "o": Vector3(-1, 0, 0)}
	if p.has("lado"):
		lado = dirs.get(String(p["lado"]), lado)
	flag_estado = String(p.get("flag", ""))
	dosis = int(p.get("dosis", 0))
	chorro = float(p.get("chorro", 0.0)) if (tipo == "cubo" or tipo == "balanza") else 0.0
	justa = float(p.get("justa", 0.0)) if tipo == "balanza" else 0.0
	pesa = float(p.get("pesa", 0.0)) if tipo == "balanza" else 0.0
	_restaurar()
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group(Reactivo3D.GRUPO_ARDE)
	add_to_group("plato_peso")         # 20/12: la piedra de la tierra sola se queda en sus platillos (`plato_en`)
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 2.6, 1.0)
	forma.shape = caja
	forma.position = lado * 0.75 + Vector3(0.0, 1.3, 0.0)
	add_child(forma)
	if alto:
		add_to_group("reactivo3d")        # como la zona de carga de la balsa: la tierra y el agua lanzadas le llegan
		# la cesta alta se golpea en su columna (donde se apunta), no solo en el poste
		var forma_cesta := CollisionShape3D.new()
		var caja_cesta := BoxShape3D.new()
		caja_cesta.size = Vector3(0.9, 2.2, 0.9)
		forma_cesta.shape = caja_cesta
		forma_cesta.position = Vector3(0.0, 1.1, 0.0)
		add_child(forma_cesta)
	if (tipo == "cubo" and dosis > 0) or chorro > 0.0:
		# R9: el cubo que se llena con hechizos se golpea en el CUBO (donde se apunta), no solo en el poste, que queda detrás.
		var forma_cubo := CollisionShape3D.new()
		var caja_cubo := BoxShape3D.new()
		caja_cubo.size = Vector3(0.9, 1.2, 0.9)
		forma_cubo.shape = caja_cubo
		forma_cubo.position = Vector3(0.0, 0.6, 0.0)
		add_child(forma_cubo)
	_mat_cuerda = StandardMaterial3D.new()
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.roughness = 0.95
	_mat_madera = Geo.comun("madera")
	_mat_hierro = Geo.comun("hierro")
	_mat_piedra = Geo.comun("piedra")
	_cuerdas = MeshInstance3D.new()
	_cuerdas.name = "Cuerdas"
	_cuerdas.material_override = _mat_cuerda
	add_child(_cuerdas)
	if _soga_arde:
		_soga = SOGA.new()
		add_child(_soga)
		_soga.connect("prendida", _ver_llama)
		_soga.connect("apagada", _apagar)
		_soga.connect("quemada", _romper)
		_soga.connect("vuelve", func() -> void: _izando = true)
	match tipo:
		"contrapeso":
			_con_grua = ResourceLoader.exists(RUTA_SILLAR) and ResourceLoader.exists(RUTA_GRUA)
			_piedra = _montar_sillar() if _con_grua else _caja_m(Vector3(0.62, 0.62, 0.62), _mat_piedra, self)
			_piedra.name = "Contrapeso"
			_pestillo = _caja_m(Vector3(0.08, 0.3, 0.08), _mat_hierro, self)
			_pestillo.name = "Pestillo"
		"cubo":
			_plataforma = _montar_cubo()
		_:
			_plataforma = _montar_plataforma()
	if tipo == "balanza" and otra.x > -9999:
		var o: Vector3 = Terreno3D.centro_de(otra, Terreno3D.y_pies(otra)) - global_position
		_plataforma_b = _montar_plataforma()
		_plataforma_b.name = "PlatilloB"
		_plataforma_b.position = o
		if pesa > 0.0:
			_pesa_vis = _caja_m(Vector3(0.7, 0.5, 0.7), _mat_piedra, _plataforma_b)       # la pesa fija, labrada en piedra
			_pesa_vis.name = "Pesa"
			_pesa_vis.position = Vector3(0.0, 0.3, 0.0)
	if tipo == "balanza" and chorro > 0.0 and _plataforma != null:
		var tinaja: Node3D = _montar_cubo()         # la misma pieza que el cubo (duelas, aros y el agua aprobada), más pequeña, sobre el platillo
		remove_child(tinaja)
		_plataforma.add_child(tinaja)
		tinaja.name = "Tinaja"
		tinaja.scale = Vector3.ONE * 0.75
		tinaja.position = Vector3(0.0, 0.05, 0.0)
	sistema.gravedad = G_JUEGO
	sistema.recorrido = SUBE_REJA if tipo == "contrapeso" or alto else CARRERA_CARGA
	sistema.relacion_c = RELACION_TORNO
	_armar_mecanica()
	set_process(true)


## Lo llama Puzle3D cuando ya están todas las piezas y las reglas: busca la reja que levanta (reglas `cuando=<yo>…`) y quién lo suelta o lo llena
## (reglas `hace=<yo>.soltar|llenar`).
func enlazar(pz: Object) -> void:
	for r in pz.call("reglas"):
		var rr: Dictionary = r
		var mio: bool = String(rr.get("cuando_id", "")) == String(name)
		for a in (rr.get("acciones", []) as Array):
			var ad: Dictionary = a
			var obj: Object = pz.call("pieza", String(ad.get("id", "")))
			if obj == null or not is_instance_valid(obj.get("nodo")):
				continue
			var nodo: Node = obj.get("nodo")
			if mio and justa <= 0.0 and String(obj.get("tipo")) == "puerta" and not _objetivos.has(nodo):      # la balanza justa no cuelga la reja: la abren sus señales
				_objetivos.append(nodo)
				nodo.set("colgada", true)
			if String(ad.get("id", "")) == String(name) and ["soltar", "llenar"].has(String(ad.get("accion", ""))):
				var f: Object = pz.call("pieza", String(rr.get("cuando_id", "")))
				if f != null and is_instance_valid(f.get("nodo")) and not _fuentes.has(f.get("nodo")):
					_fuentes.append(f.get("nodo"))
	_armar_mecanica()
	_montado = true
	_dibujar()


## 15/12 (concepto `torno_contrapeso`): un molino tira de la misma cuerda que la carga. Mientras gira suma `ayuda_peso`; la reja se mueve por la suma.
func enlazar_molino(molino: Node3D, peso: float) -> void:
	_molino = molino
	if peso > 0.0:
		ayuda_peso = peso
	if molino.has_signal("girando"):
		molino.connect("girando", func(si: bool) -> void: ayudando = si)
	ayudando = bool(molino.get("activo"))
	# La soga del molino: del eje de la rueda a la polea de lo alto del poste. Tensa mientras ayuda, floja (más oscura) cuando no.
	_soga_molino = MeshInstance3D.new()
	_soga_molino.name = "SogaMolino"
	var caja := BoxMesh.new()
	var desde: Vector3 = molino.global_position + Vector3(0.0, 0.75, 0.0)
	var hasta: Vector3 = to_global(_c_a)
	var largo: float = desde.distance_to(hasta)
	caja.size = Vector3(R_CUERDA * 2.4, R_CUERDA * 2.4, largo)
	_soga_molino.mesh = caja
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR_CUERDA
	_soga_molino.material_override = m
	add_child(_soga_molino)
	_soga_molino.top_level = true
	if largo > 0.01:
		_soga_molino.look_at_from_position((desde + hasta) * 0.5, hasta, Vector3.UP)

# ---------------------------------------------------------------------------------------------------------------------------------------
#  Acciones
# ---------------------------------------------------------------------------------------------------------------------------------------

func soltar() -> void:
	if tipo != "contrapeso" or suelto:
		return
	suelto = true
	Sfx.play(self, "mecanismo_asienta")
	if _pestillo != null:
		var tw: Tween = create_tween()
		tw.tween_property(_pestillo, "rotation:z", 1.3, 0.15).set_trans(Tween.TRANS_BACK)


func llenar() -> void:
	if tipo != "cubo" or rota_ya:
		return
	agua_recibida += 1.0 - nivel_agua       # R9: el balance cuenta lo que le falta para llenarse
	_t_agua = T_LLENA


## R9: vierte una fracción de cubo (sin argumento, una dosis: 1/`dosis`). Devuelve lo que ha CABIDO; lo que no cabe no se pierde: se queda en quien lo vertía.
func verter(fraccion: float = -1.0) -> float:
	if tipo != "cubo" or rota_ya:
		return 0.0
	var pedido: float = fraccion if fraccion >= 0.0 else 1.0 / float(maxi(dosis, 1))
	var cabe: float = clampf(pedido, 0.0, 1.0 - nivel_agua)
	if cabe <= 0.0:
		return 0.0
	nivel_agua += cabe
	agua_recibida += cabe
	dosis_dadas += 1
	if nivel_agua >= 0.999 and gotea > 0.0:
		_t_agua = -gotea
	_guardar()
	return cabe


## 18/12/2026 · El haz de agua SOSTENIDO llena el cubo: cada paso del sostén vierte `segundos / chorro` de cubo (lleno en `chorro` s). Lo llama `Lanzador3D._llenar_con_haz`.
func llenar_chorro(segundos: float, elemento: String) -> void:
	if chorro <= 0.0 or rota_ya or _arde_t >= 0.0 or elemento != "agua":
		return
	if tipo == "balanza":
		var cabe: float = clampf(segundos / chorro, 0.0, 1.0 - nivel_agua)
		nivel_agua += cabe
		agua_recibida += cabe
		return
	if tipo == "cubo":
		verter(segundos / chorro)


## R9: la salida de recuperación. Vacía el cubo y devuelve el agua que tenía (fracción de cubo).
func vaciar() -> float:
	if tipo != "cubo":
		return 0.0
	var habia: float = nivel_agua
	nivel_agua = 0.0
	_t_agua = 0.0
	agua_devuelta += habia
	_guardar()
	return habia


## R9: guarda la carga parcial de agua. Una vez «hecho» ya no se toca la bandera.
func _guardar() -> void:
	if flag_estado == "" or hecho:
		return
	if nivel_agua > 0.0:
		Flags.i().poner(flag_estado, "agua:%.3f" % nivel_agua)
	else:
		Flags.i().quitar(flag_estado)


## R9: lo guardado al montar. «hecho» = calzado (abajo y con la reja arriba, sin repetir `primera_vez`); «agua:x» = el cubo con esa agua.
func _restaurar() -> void:
	if flag_estado == "" or not Flags.i().tiene(flag_estado):
		return
	var v: String = String(Flags.i().valor(flag_estado, ""))
	if v.begins_with("agua:"):
		nivel_agua = clampf(v.substr(5).to_float(), 0.0, 1.0)
		agua_recibida = nivel_agua
	else:
		hecho = true
		lastre = pide + 1.0


func quemar() -> void:
	arder()


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Lo que arde (como Cuerda3D)
# ---------------------------------------------------------------------------------------------------------------------------------------

var is_lit: bool = false

func can_burn() -> bool:
	if _soga != null:
		return arde and bool(_soga.call("can_burn"))
	return arde and _arde_t < 0.0 and not rota_ya and not (tipo == "contrapeso" and suelto)


func ignite(_desde: Vector3 = Vector3.INF) -> void:
	arder()


func arder() -> void:
	if not can_burn():
		return
	if _soga != null:
		_soga.call("ignite")
		return
	_arde_t = 0.0
	is_lit = true
	_ver_llama()


func _ver_llama() -> void:
	_mat_cuerda.albedo_color = COLOR_ARDE.darkened(0.75)
	_mat_cuerda.emission_enabled = true
	_mat_cuerda.emission = COLOR_ARDE
	_mat_cuerda.emission_energy_multiplier = 1.0
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.6, 0.3)
	_luz.light_energy = 1.0
	_luz.omni_range = 3.0
	_luz.position = lado * 0.6 + Vector3(0.0, 1.0 if tipo == "contrapeso" else Y_POLEA - 0.4, 0.0)
	add_child(_luz)


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if tipo == "balanza" and chorro > 0.0 and not arde and Materia.calienta(m):
		if nivel_agua > 0.0:
			var quita: float = minf(nivel_agua, EVAPORA)       # 18/12: si te pasas, el fuego evapora agua de la tinaja
			nivel_agua -= quita
			agua_goteada += quita
			Sfx.play(self, "agua")
		return
	if alto and not rota_ya and _arde_t < 0.0:
		if Materia.golpea(m):
			if piedras < MAX_PIEDRAS:
				piedras += 1
				_poner_piedras()
				Sfx.play(self, "placa_hunde")
			return
		if (Materia.riega(m) or Materia.moja(m)) and piedras > 0:
			piedras = 0
			_poner_piedras()
			return
	if tipo == "cubo" and dosis > 0 and _arde_t < 0.0 and Materia.riega(m):
		verter()                              # R9: el agua llena el cubo por dosis
		return
	if Materia.calienta(m) or Materia.conduce(m):
		arder()
	elif (Materia.riega(m) or Materia.enfria(m)) and _arde_t >= 0.0:
		_apagar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if tipo == "balanza" and chorro > 0.0 and not arde and Materia.calienta(m):
		return nivel_agua > 0.0
	if alto and not rota_ya and _arde_t < 0.0:
		if Materia.golpea(m):
			return piedras < MAX_PIEDRAS
		if (Materia.riega(m) or Materia.moja(m)) and piedras > 0:
			return true
	if tipo == "cubo" and dosis > 0 and _arde_t < 0.0 and Materia.riega(m):
		return nivel_agua < 1.0 and not rota_ya
	if Materia.calienta(m) or Materia.conduce(m):
		return can_burn()
	return (Materia.riega(m) or Materia.enfria(m)) and _arde_t >= 0.0


## Las piedras de la cesta alta: tantas rocas pequeñas a la vista como `piedras`.
func _poner_piedras() -> void:
	if _plataforma == null:
		return
	while _piedras_vis.size() > piedras:
		(_piedras_vis.pop_back() as Node).queue_free()
	while _piedras_vis.size() < piedras:
		var i: int = _piedras_vis.size()
		var v: Node3D = Pieza3D.crear_visual(RocasEstilizadas.id_de(String(RocasEstilizadas.FORMA_DEFECTO["pequena"]), ""))
		if v == null:
			var bola := MeshInstance3D.new()
			var esf := SphereMesh.new()
			esf.radius = 0.2
			esf.height = 0.36
			bola.mesh = esf
			bola.material_override = _mat_piedra
			v = bola
		v.name = "Piedra%d" % i
		_plataforma.add_child(v)
		v.scale = Vector3.ONE * 0.55
		v.position = Vector3(-0.15 + 0.3 * float(i), 0.06, 0.08 - 0.16 * float(i))
		v.rotation.y = 1.3 * float(i)
		_piedras_vis.append(v)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(lado * 0.6 + Vector3(0.0, 1.2, 0.0))


func _apagar() -> void:
	_arde_t = -1.0
	is_lit = false
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.emission_enabled = false
	if _luz != null:
		_luz.queue_free()
		_luz = null


func _romper() -> void:
	_apagar()
	if rota_ya:
		return
	if tipo == "contrapeso":
		suelto = true                        # se quema la retención: el peso cae y tira
		if _pestillo != null:
			_pestillo.visible = false
		return
	rota_ya = true                           # se quema la cuerda de la que cuelga: cae al suelo y la reja baja
	_mat_cuerda.albedo_color = Color(0.2, 0.17, 0.15)
	rota.emit()
	if equilibrada:
		equilibrada = false
		equilibrio.emit(false)
	if tirando:
		tirando = false
		suelta.emit()


## 20/12/2026 (tierra_identidad, láminas 5 y 6, F4): el platillo de `c` (o null). La piedra de la tierra sola que cae en él se queda y pesa 1
## (`PiedraTierra._posar_en_plato`), colgada de este nodo para bajar con él. Solo la cesta y la balanza tienen platillo donde posarla.
func plato_en(c: Vector2i) -> Node3D:
	if tipo != "cesta" and tipo != "balanza":
		return null
	if c == celda:
		return _plataforma
	if tipo == "balanza" and c == otra:
		return _plataforma_b
	return null


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Física
# ---------------------------------------------------------------------------------------------------------------------------------------

## Lo que pesa lo que hay en una casilla: lo del grupo `peso` (`peso_valor`; roca pequeña 1, mediana 2, bloque 3) y la tierra de un hechizo
## (1), como la placa de peso (Pulsador3D.peso_en_casilla).
const Peso = preload("res://nucleo/peso_3d.gd")
func peso_en(c: Vector2i) -> float:
	return float(Peso.en_casilla(get_tree(), c)) if is_inside_tree() else 0.0      # 22/12: la cuenta común


## Pone las masas del sistema según lo que cuelga ahora de cada cuerda (la reja se reduce a una masa equivalente en la carga).
func _poner_masas() -> void:
	match tipo:
		"contrapeso":
			sistema.masa_a = MASA_PIEDRA
			sistema.masa_b = MASA_REJA
			sistema.masa_c = 0.0
			sistema.relacion = 1.0
			sistema.retenido = not suelto
		"balanza":
			carga = peso_en(celda) + (nivel_agua * agua_peso if chorro > 0.0 else 0.0)
			carga_otra = peso_en(otra) + pesa
			sistema.masa_a = MASA_PLATAFORMA + carga
			sistema.masa_b = MASA_PLATAFORMA + carga_otra
			sistema.relacion = 1.0
			sistema.masa_c = 0.0 if justa > 0.0 else maxf(pide - MARGEN_PESO, 0.0) / RELACION_TORNO     # el torno de la reja va en el eje de la polea de aquí (la balanza justa no lleva reja en la cuerda)
		_:
			carga = float(piedras) + peso_en(celda) + (nivel_agua * agua_peso if tipo == "cubo" else 0.0) + lastre + (ayuda_peso if ayudando else 0.0)      # R9: el calce de un mecanismo ya hecho
			sistema.masa_a = MASA_PLATAFORMA + carga
			var rel: float = 1.0 if alto else RELACION_TORNO
			sistema.relacion = rel
			sistema.masa_b = (MASA_PLATAFORMA + maxf(pide - (MARGEN_AGUA if tipo == "cubo" else MARGEN_PESO), 0.0)) / rel
			sistema.masa_c = 0.0
	if rota_ya:
		# Sin cuerda no hay nada que sostenga: la carga cae libre y la reja cae por su peso.
		sistema.masa_a = MASA_PLATAFORMA
		sistema.masa_b = 0.0
		sistema.masa_c = 0.0
		sistema.retenido = false


## Lo que ha subido la hoja de la reja: lo que corre su cuerda.
func _subida_reja() -> float:
	return sistema.subida_c() if tipo == "balanza" else sistema.posicion * sistema.relacion


func _process(delta: float) -> void:
	if _arde_t >= 0.0:
		_arde_t += delta
		if _luz != null:
			_luz.light_energy = 0.8 + 0.4 * absf(sin(_arde_t * 18.0))
		if _arde_t >= T_ARDE:
			_romper()
	# agua del cubo
	if tipo == "cubo":
		if _t_agua > 0.0:
			nivel_agua = minf(1.0, nivel_agua + delta / T_LLENA)
			_t_agua = maxf(0.0, _t_agua - delta)
			if _t_agua <= 0.0 and gotea > 0.0:
				_t_agua = -gotea
		elif _t_agua < 0.0:
			# gotea al ritmo que hace que, `gotea` s después de lleno, el agua pese `pide - 0.5`: ya vencido el rozamiento el cubo sube con decisión
			# (empieza a subir algo antes, al bajar de `pide - MARGEN_AGUA - rozamiento`)
			var umbral: float = (pide - MARGEN_PESO) / maxf(agua_peso, 0.01)
			var ritmo: float = maxf(1.0 - umbral, 0.05) / gotea
			agua_goteada += minf(nivel_agua, delta * ritmo)
			nivel_agua = maxf(0.0, nivel_agua - delta * ritmo)
			if nivel_agua <= 0.0:
				_t_agua = 0.0
		if fuga > 0.0 and not tirando and nivel_agua > 0.0:
			var pierde: float = minf(nivel_agua, delta / fuga)
			nivel_agua -= pierde
			agua_goteada += pierde
	# física del conjunto
	var antes: float = bajada
	var v_antes: float = sistema.velocidad
	_poner_masas()
	if _izando:
		sistema.velocidad = 0.0
		sistema.posicion = move_toward(sistema.posicion, 0.0, sistema.recorrido * delta / T_IZA)
		if sistema.posicion <= 0.0:
			_izando = false
			rota_ya = false
			_mat_cuerda.albedo_color = COLOR_CUERDA
	else:
		sistema.avanzar(delta)
	bajada = sistema.posicion / maxf(sistema.recorrido, 0.001)
	if bajada >= 0.999 and antes < 0.999 and absf(v_antes) > 0.2 and not rota_ya:
		Sfx.play(self, "placa_hunde")
	if rota_ya:
		_reja_v += G_JUEGO * delta
		reja_sube = maxf(0.0, reja_sube - _reja_v * delta)
	else:
		_reja_v = 0.0
		reja_sube = _subida_reja()
	# señales
	if justa > 0.0 and not rota_ya:
		var eq: bool = absf(carga - carga_otra) <= justa
		if eq != equilibrada:
			equilibrada = eq
			equilibrio.emit(eq)
	if not rota_ya:
		if not tirando and bajada >= 0.98:
			tirando = true
			tira.emit()
			if flag_estado != "" and not hecho:           # R9: la primera vez de la partida: se calza y avisa (el premio va con esta señal)
				hecho = true
				lastre = pide + 1.0
				Flags.i().poner(flag_estado, "hecho")
				primeras += 1
				primera_vez.emit()
		elif tirando and bajada < 0.6:
			tirando = false
			suelta.emit()
	# la reja sube con el peso
	for o in _objetivos:
		if is_instance_valid(o) and o.has_method("altura_colgada"):
			o.call("altura_colgada", reja_sube / SUBE_REJA)
	if alto:
		# arriba, la casilla no admite rocas empujadas (pasarían por debajo); abajo, sí
		var oc: Dictionary = BloqueEmpujable3D._ocupadas
		if bajada < 0.9 and not rota_ya:
			if not oc.has(celda):
				oc[celda] = self
		elif oc.get(celda) == self:
			oc.erase(celda)
	_llevar_encima(celda, _altura_a())
	if tipo == "balanza":
		_llevar_encima(otra, _altura_b())
	if absf(bajada - antes) > 0.0001 or not _montado or tipo == "cubo" or chorro > 0.0 or _arde_t >= 0.0 or rota_ya or absf(reja_sube - _reja_dibujada) > 0.0001:
		_dibujar()
		_montado = true


## Altura de la plataforma de aquí (o del cubo): baja lo que corre la cuerda.
func _altura_a() -> float:
	return (H_ALTO if alto else H_ARRIBA) - sistema.posicion


## Altura del otro platillo de la balanza: sube lo que baja el de aquí.
func _altura_b() -> float:
	return H_ABAJO + sistema.posicion


## Las rocas y la tierra que hay en la casilla suben y bajan con la plataforma (mientras no se estén moviendo).
func _llevar_encima(c: Vector2i, h: float) -> void:
	if tipo == "contrapeso" or not is_inside_tree():
		return
	var suelo: float = Terreno3D.y_pies(c)
	for n in get_tree().get_nodes_in_group("peso"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var n3: Node3D = n
		var en_celda: bool = Terreno3D.celda_de(n3.global_position) == c
		if not en_celda:
			continue
		if bool(n3.get("moviendo")) if n3.get("moviendo") != null else false:
			continue
		if not _encima.has(n3):
			_encima[n3] = clampf(n3.global_position.y - suelo, 0.0, 0.5)
		n3.global_position.y = suelo + h + float(_encima[n3])
	for k in _encima.keys():
		if not is_instance_valid(k):
			_encima.erase(k)


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Montaje: poste, brazo, poleas Meshy, torno y cajón del rastrillo
# ---------------------------------------------------------------------------------------------------------------------------------------

func _caja(tam: Vector3, color: Color, padre: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	m.material_override = mat
	padre.add_child(m)
	return m


func _caja_m(tam: Vector3, mat: Material, padre: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	padre.add_child(m)
	return m


## Viga recta entre dos puntos (locales).
func _viga(a: Vector3, b: Vector3, grosor: float, mat: Material, padre: Node3D) -> MeshInstance3D:
	var largo: float = a.distance_to(b)
	if largo < 0.005:
		return null
	var m := _caja_m(Vector3(grosor, grosor, largo), mat, padre)
	var dir: Vector3 = (b - a) / maxf(largo, 0.0001)
	var arriba: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	m.transform = Transform3D(Basis.looking_at(dir, arriba), (a + b) * 0.5)
	return m


## Vector horizontal unitario desde el eje de esta pieza hacia la reja que levanta (o contrario al poste si aún no hay ninguna).
func _hacia_reja() -> Vector3:
	for o in _objetivos:
		if is_instance_valid(o):
			var q: Vector3 = to_local((o as Node3D).global_position)
			q.y = 0.0
			if q.length() > 0.05:
				return q.normalized()
	return -lado


## (Re)monta lo que no se mueve: el poste con su brazo, las poleas Meshy, el torno y el cajón de cada reja. Los datos de las cuerdas salen de aquí.
func _armar_mecanica() -> void:
	if _mecanica != null:
		_mecanica.name = "MecanicaVieja"
		_mecanica.queue_free()
	_giros.clear()
	_paredes.clear()
	_mecanica = Node3D.new()
	_mecanica.name = "Mecanica"
	add_child(_mecanica)
	var con_torno: bool = tipo != "contrapeso" and not alto
	_dp = _hacia_reja()
	_d = _dp
	var o_b: Vector3 = Vector3.ZERO
	if tipo == "balanza" and otra.x > -9999:
		o_b = Terreno3D.centro_de(otra, Terreno3D.y_pies(otra)) - global_position
		o_b.y = 0.0
		if o_b.length() > 0.05:
			_d = o_b.normalized()
	_c_a = _d * R_POLEA + Vector3(0.0, Y_POLEA, 0.0)
	var y_brazo: float = Y_POLEA + (R_TORNO + 0.2 if con_torno else 0.42)
	if tipo == "contrapeso" and _con_grua:
		_montar_grua()
	else:
		_horca(Vector3.ZERO, y_brazo, _c_a)
	_polea_meshy(_c_a, _d, true, "carga")
	if con_torno:
		_torno(_c_a, _d, y_brazo)
	if tipo == "balanza" and o_b.length() > 0.05:
		_c_b = o_b - _d * R_POLEA + Vector3(0.0, Y_POLEA, 0.0)
		_horca(o_b, y_brazo, _c_b)
		_polea_meshy(_c_b, _d, true, "carga")
	for o in _objetivos:
		if not is_instance_valid(o):
			continue
		var q: Vector3 = to_local((o as Node3D).global_position)
		var w: Vector3 = q - _dp * R_POLEA + Vector3(0.0, Y_PARED, 0.0)
		_paredes.append({"obj": o, "q": q, "w": w})
		_polea_meshy(w, _dp, false, "reja")
		# la polea se apoya, por su placa, en lo alto del cajón del rastrillo
		var y_cajon: float = q.y + TOPE_HOJA + SUBE_REJA + REMATE_CAJON
		if w.y - 0.3 > y_cajon + 0.02:
			_viga(Vector3(w.x, y_cajon, w.z), Vector3(w.x, w.y - 0.3, w.z), 0.09, _mat_hierro, _mecanica)
		# el cajón de piedra que esconde la hoja por encima del dintel (solo con el marco modelado)
		var reja_nodo: Node3D = o as Node3D
		if reja_nodo.find_child("marco", true, false) != null and reja_nodo.get_node_or_null("CajonRastrillo") == null:
			_igualar_al_muro(Geo.cajon_rastrillo(reja_nodo, Vector3.ZERO, Geo.ALTO_MARCO_REJA, TOPE_HOJA + SUBE_REJA))


## 25/12: el cajón de la reja salía de sillería casi blanca sobre un muro oscuro: los mismos sillares, apagados al tono del muro.
func _igualar_al_muro(cajon: Node3D) -> void:
	var m := Geo.comun("piedra").duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.46, 0.45, 0.41)
	m.uv1_scale = Vector3.ONE * 1.7          # ladrillo menudo, como el del muro
	for mi: MeshInstance3D in cajon.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


## La malla de `nombre` (o la primera) de un modelo, sin los triángulos que `fuera` descarta.
func _recorte(ruta: String, nombre: String, fuera: Callable) -> Mesh:
	var clave: String = ruta + "#" + nombre
	if _recortes.has(clave):
		return _recortes[clave]
	var n: Node = (load(ruta) as PackedScene).instantiate()
	var lista: Array = n.find_children(nombre if nombre != "" else "*", "MeshInstance3D", true, false)
	if n is MeshInstance3D and nombre == "":
		lista.push_front(n)
	var res: ArrayMesh = null
	if not lista.is_empty():
		var origen: Mesh = (lista[0] as MeshInstance3D).mesh
		res = ArrayMesh.new()
		for k in origen.get_surface_count():
			var a: Array = origen.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var nuevos := PackedInt32Array()
			for i in range(0, ind.size(), 3):
				if not fuera.call(v[ind[i]], v[ind[i + 1]], v[ind[i + 2]]):
					nuevos.append_array(PackedInt32Array([ind[i], ind[i + 1], ind[i + 2]]))
			a[Mesh.ARRAY_INDEX] = nuevos
			res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			res.surface_set_material(k, origen.surface_get_material(k))
	n.free()
	_recortes[clave] = res
	return res


## El sillar con su atadura, con el origen en su centro (el `_piedra` de siempre).
func _montar_sillar() -> Node3D:
	var p := Node3D.new()
	add_child(p)
	var m := MeshInstance3D.new()
	m.mesh = _recorte(RUTA_SILLAR, "peso", func(a: Vector3, b: Vector3, c: Vector3) -> bool: return (a.y + b.y + c.y) / 3.0 > SILLAR_NUDO)
	m.scale = Vector3.ONE * ESCALA_SILLAR
	m.position.y = -SILLAR_CENTRO * ESCALA_SILLAR
	p.add_child(m)
	_nudo = (SILLAR_NUDO - SILLAR_CENTRO) * ESCALA_SILLAR
	return p


## La grúa (dos postes y travesaño, de cara a la cámara; girada si la cuerda sale de lado, para que pase entre ellos) y el poste de amarre donde estaba el de la horca.
func _montar_grua() -> void:
	var g := MeshInstance3D.new()
	g.name = "Grua"
	g.mesh = _recorte(RUTA_GRUA, "", func(a: Vector3, b: Vector3, c: Vector3) -> bool: return maxf(a.y, maxf(b.y, c.y)) < 0.75 and maxf(absf(a.x), maxf(absf(b.x), absf(c.x))) < 0.56)
	g.scale = Vector3.ONE * ESCALA_GRUA
	g.rotation.y = deg_to_rad(35.0) if absf(_dp.x) > absf(_dp.z) else 0.0
	_mecanica.add_child(g)
	var alto: float = 1.6 if not _fuentes.is_empty() else 0.65
	var base: Vector3 = lado * (Terreno3D.casilla * 0.42)
	var poste := _caja_m(Vector3(0.14, alto, 0.14), _mat_madera, _mecanica)
	poste.position = base + Vector3(0.0, alto * 0.5, 0.0)
	var pie := _caja_m(Vector3(0.3, 0.12, 0.3), _mat_piedra, _mecanica)
	pie.position = base + Vector3(0.0, 0.06, 0.0)


## Poste de madera junto a la casilla con un brazo que llega hasta encima del eje y una tornapunta.
func _horca(o: Vector3, y_brazo: float, extremo: Vector3) -> void:
	var base: Vector3 = o + lado * (Terreno3D.casilla * 0.42)
	var alto_poste: float = y_brazo + 0.14
	var poste := _caja_m(Vector3(0.22, alto_poste, 0.22), _mat_madera, _mecanica)
	poste.position = base + Vector3(0.0, alto_poste * 0.5, 0.0)
	var a: Vector3 = Vector3(base.x, y_brazo, base.z)
	var b: Vector3 = Vector3(extremo.x, y_brazo, extremo.z)
	var dir: Vector3 = (b - a)
	dir.y = 0.0
	var u: Vector3 = dir.normalized() if dir.length() > 0.01 else -lado
	_viga(a - u * 0.11, b + u * 0.1, 0.17, _mat_madera, _mecanica)
	_viga(Vector3(base.x, y_brazo - 0.75, base.z), a + u * minf(dir.length(), 0.7), 0.1, _mat_madera, _mecanica)     # tornapunta
	var pie := _caja_m(Vector3(0.46, 0.14, 0.46), _mat_piedra, _mecanica)
	pie.position = base + Vector3(0.0, 0.07, 0.0)
	# colgaderos: del brazo a la placa de la polea (que cuelga boca abajo del brazo)
	if y_brazo - (Y_POLEA + 0.34) > 0.15:
		_viga(Vector3(extremo.x, y_brazo - 0.08, extremo.z), Vector3(extremo.x, Y_POLEA + 0.34, extremo.z), 0.07, _mat_hierro, _mecanica)


## Polea Meshy (la rueda del modelo, escalada a R_POLEA) en `centro`, con la cuerda corriendo en el plano que contiene `d`. `colgada`: va boca abajo, con su
## placa pegada al brazo; si no, apoyada sobre su placa. Gira con `de`: lo que corre la cuerda de la carga o la de la reja.
func _polea_meshy(centro: Vector3, d: Vector3, colgada: bool, de: String) -> Node3D:
	var eje := Node3D.new()
	eje.name = "PoleaMeshy"
	_mecanica.add_child(eje)
	var y: Vector3 = Vector3.DOWN if colgada else Vector3.UP
	eje.transform = Transform3D(Basis(d, y, d.cross(y)), centro)
	var portador: Node3D = Geo.polea(eje, Vector3.ZERO, R_POLEA, _mat_hierro, true)
	_giros.append({"nodo": portador, "signo": -1.0 if colgada else 1.0, "radio": R_POLEA, "de": de})
	return eje


## El torno de la cuerda de la reja: un tambor de madera de R_TORNO en el MISMO eje que la polea de la carga (gira igual que ella). Cuelga de dos colgaderos.
func _torno(c: Vector3, d: Vector3, y_brazo: float) -> void:
	var z: Vector3 = d.cross(Vector3.UP)
	var centro: Vector3 = c + z * 0.24
	var eje := Node3D.new()
	eje.name = "Torno"
	_mecanica.add_child(eje)
	eje.transform = Transform3D(Basis(d, Vector3.UP, z), centro)
	var rueda := Node3D.new()
	eje.add_child(rueda)
	var tambor := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = R_TORNO
	cil.bottom_radius = R_TORNO
	cil.height = 0.16
	cil.radial_segments = 28
	tambor.mesh = cil
	tambor.material_override = _mat_madera
	tambor.rotation.x = PI * 0.5
	rueda.add_child(tambor)
	# aros de hierro en los bordes y seis radios, para que se lea el giro
	for dz in [-0.085, 0.085]:
		var aro := MeshInstance3D.new()
		var t := TorusMesh.new()          # un aro, no un disco: deja ver la madera del tambor
		t.inner_radius = R_TORNO - 0.01
		t.outer_radius = R_TORNO + 0.03
		t.rings = 28
		t.ring_segments = 8
		aro.mesh = t
		aro.material_override = _mat_hierro
		aro.rotation.x = PI * 0.5
		aro.position = Vector3(0.0, 0.0, dz)
		rueda.add_child(aro)
	for i in range(6):
		var radio := _caja_m(Vector3(R_TORNO * 1.9, 0.07, 0.04), _mat_hierro, rueda)
		radio.position = Vector3(0.0, 0.0, 0.1)
		radio.rotation.z = PI * float(i) / 6.0
	_giros.append({"nodo": rueda, "signo": 1.0, "radio": R_POLEA, "de": "carga"})
	# el eje: una barra de hierro que atraviesa polea y tambor, sostenida por dos colgaderos del brazo
	var e0: Vector3 = c - z * 0.14
	var e1: Vector3 = c + z * 0.4
	Geo.tubo(_mecanica, e0, e1, 0.035, _mat_hierro)
	for p in [e0 + z * 0.02, e1 - z * 0.02]:
		if y_brazo - 0.06 - p.y > 0.05:
			_viga(Vector3(p.x, y_brazo - 0.06, p.z), p, 0.05, _mat_hierro, _mecanica)


## Plataforma de una carga: la balsa de los conjuntos (modelo Meshy) con sus cuatro tirantes; sin modelos, tablas.
func _montar_plataforma() -> Node3D:
	var p := Node3D.new()
	p.name = "Plataforma"
	add_child(p)
	var ancho: float = Terreno3D.casilla * 0.62
	var balsa: Node3D = Assets.pieza(p, "balsa", ancho)
	if balsa != null:
		balsa.position.y = 0.045 - (balsa.get_meta("caja") as AABB).size.y
	else:
		for i in range(5):
			var tabla := _caja_m(Vector3(ancho / 5.0 - 0.03, 0.08, ancho), _mat_madera, p)
			tabla.position = Vector3(-ancho * 0.5 + ancho * (float(i) + 0.5) / 5.0, 0.0, 0.0)
		for z in [-ancho * 0.42, ancho * 0.42]:
			var trav := _caja_m(Vector3(ancho, 0.07, 0.1), _mat_madera, p)
			trav.position = Vector3(0.0, -0.075, z)
	if alto:
		# cuatro costados bajos: de plataforma a cesta
		var m: float = ancho * 0.5
		for s in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var costado := _caja_m(Vector3(0.06 if s.x != 0.0 else ancho, 0.26, ancho if s.x != 0.0 else 0.06), _mat_madera, p)
			costado.position = s * m + Vector3(0.0, 0.15, 0.0)
	var anilla := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.05
	t.outer_radius = 0.09
	anilla.mesh = t
	anilla.material_override = _mat_hierro
	anilla.position = Vector3(0.0, 1.0, 0.0)
	anilla.rotation.x = PI * 0.5
	p.add_child(anilla)
	return p


func _montar_cubo() -> Node3D:
	var p := Node3D.new()
	p.name = "Cubo"
	add_child(p)
	var r: float = 0.55
	var alto: float = 0.75
	# duelas de madera alrededor (un cubo abierto), dos aros de hierro y el fondo
	var n: int = 14
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		var d := _caja_m(Vector3(2.0 * PI * r / float(n) - 0.015, alto, 0.06), _mat_madera, p)
		d.position = Vector3(cos(a) * r, alto * 0.5, sin(a) * r)
		d.rotation.y = -a + PI * 0.5
	var fondo := _caja_m(Vector3(r * 1.9, 0.06, r * 1.9), _mat_madera, p)
	fondo.position = Vector3(0.0, 0.03, 0.0)
	for y in [0.15, alto - 0.12]:
		var aro := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = r + 0.01
		t.outer_radius = r + 0.06
		aro.mesh = t
		aro.material_override = _mat_hierro
		aro.position = Vector3(0.0, y, 0.0)
		p.add_child(aro)
	_agua = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r - 0.03
	c.bottom_radius = r - 0.03
	c.height = 1.0
	_agua.mesh = c
	var liq: Material = AcueductoMeshy.material_agua()          # el agua aprobada (decisión de Pablo: nunca un azul propio)
	_agua.material_override = liq
	_agua.visible = false
	p.add_child(_agua)
	var asa := MeshInstance3D.new()
	var ta := TorusMesh.new()
	ta.inner_radius = r - 0.02
	ta.outer_radius = r + 0.02
	asa.mesh = ta
	asa.material_override = _mat_hierro
	asa.rotation.z = PI * 0.5
	asa.position = Vector3(0.0, alto, 0.0)
	p.add_child(asa)
	_chorro = MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.05
	cc.bottom_radius = 0.07
	cc.height = 1.0
	_chorro.mesh = cc
	_chorro.material_override = liq
	_chorro.visible = false
	add_child(_chorro)
	return p


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------------------------

## Arco de cuerda sobre una polea de radio R_POLEA centrada en `c`, en el plano (d, arriba): del ángulo `a0` al `a1` (0 = hacia `d`, PI/2 = arriba).
func _arco(c: Vector3, d: Vector3, a0: float, a1: float, radio: float = R_POLEA) -> Array:
	var tramos: Array = []
	var n: int = maxi(1, int(ceil(absf(a1 - a0) / 0.35)))
	var previo: Vector3 = c + d * (radio * cos(a0)) + Vector3.UP * (radio * sin(a0))
	for i in range(1, n + 1):
		var a: float = lerpf(a0, a1, float(i) / float(n))
		var p: Vector3 = c + d * (radio * cos(a)) + Vector3.UP * (radio * sin(a))
		if p.distance_to(previo) >= 0.02:
			tramos.append([previo, p])
			previo = p
	return tramos


## Ángulo (en el plano d-arriba) de la normal de la tangente superior que une dos ruedas: la recta de c1 a c2 y el radio perpendicular, hacia arriba.
func _angulo_tangente(c1: Vector3, c2: Vector3, d: Vector3) -> float:
	var v: Vector3 = c2 - c1
	var vd: float = v.dot(d)
	var vy: float = v.y
	var l: float = maxf(sqrt(vd * vd + vy * vy), 0.0001)
	return atan2(vd / l, -vy / l)


## Rehace las cuerdas, la posición de la carga y el giro de las ruedas.
func _dibujar() -> void:
	var lineas: Array = []                   # cada una: Array de Vector3 locales
	var sogas: Array = []                    # 26/12: las que arden (no los tirantes de la plataforma)
	var hay_soga: bool = not rota_ya or _izando
	var tope_polea: Vector3 = Vector3(0.0, Y_POLEA, 0.0)       # donde la cuerda de la carga sale de la polea, por su lado lejano a la reja
	var h: float = _altura_a()
	var gancho: Vector3
	reja_sube = clampf(reja_sube, 0.0, SUBE_REJA)
	_reja_dibujada = reja_sube
	match tipo:
		"contrapeso":
			var y_piedra: float = Y_CONTRAPESO_ARRIBA - sistema.posicion
			_piedra.position = Vector3(0.0, y_piedra, 0.0)
			gancho = Vector3(0.0, y_piedra + _nudo, 0.0)
			lineas.append([tope_polea, gancho])
			# retención: de debajo de la piedra al pestillo del pie del poste
			var pie: Vector3 = lado * (Terreno3D.casilla * 0.42 - 0.14) + Vector3(0.0, 0.45, 0.0)
			if _pestillo != null:
				_pestillo.position = pie
			if not suelto:
				lineas.append([Vector3(0.0, y_piedra - 0.31, 0.0), pie + Vector3(0.0, 0.1, 0.0)])
			else:
				# el cabo quemado o suelto cuelga de la piedra
				lineas.append([Vector3(0.0, y_piedra - 0.31, 0.0), Vector3(0.05, maxf(y_piedra - 0.75, 0.05), 0.04)])
		"cubo":
			_plataforma.position = Vector3(0.0, h, 0.0)
			gancho = Vector3(0.0, h + 0.75, 0.0)
			if hay_soga:
				lineas.append([tope_polea, gancho])
				sogas.append([tope_polea, gancho])
			if _agua != null:
				_agua.visible = nivel_agua > 0.01
				_agua.scale = Vector3(1.0, maxf(nivel_agua * 0.62, 0.001), 1.0)
				_agua.position = Vector3(0.0, 0.06 + nivel_agua * 0.31, 0.0)
			_poner_chorro_cubo(h)
		_:
			_plataforma.position = Vector3(0.0, h, 0.0)
			var ancho: float = Terreno3D.casilla * 0.62 * 0.5 - 0.06
			gancho = Vector3(0.0, h + 1.0, 0.0)
			for e in [Vector3(-ancho, 0.04, -ancho), Vector3(ancho, 0.04, -ancho), Vector3(ancho, 0.04, ancho), Vector3(-ancho, 0.04, ancho)]:
				lineas.append([Vector3(0.0, h, 0.0) + e, gancho])
			if hay_soga:
				lineas.append([tope_polea, gancho + Vector3(0.0, 0.09, 0.0)])
				sogas.append([tope_polea, gancho])
			if tipo == "balanza" and _agua != null:          # 18/12: la tinaja de la balanza justa
				_agua.visible = nivel_agua > 0.01
				_agua.scale = Vector3(1.0, maxf(nivel_agua * 0.62, 0.001), 1.0)
				_agua.position = Vector3(0.0, 0.06 + nivel_agua * 0.31, 0.0)
			if tipo == "balanza" and _plataforma_b != null:
				var hb: float = _altura_b()
				var ob: Vector3 = _plataforma_b.position
				ob.y = hb
				_plataforma_b.position = ob
				var gb: Vector3 = ob + Vector3(0.0, 1.0, 0.0)
				for e in [Vector3(-ancho, 0.04, -ancho), Vector3(ancho, 0.04, -ancho), Vector3(ancho, 0.04, ancho), Vector3(-ancho, 0.04, ancho)]:
					lineas.append([ob + e, gb])
				if hay_soga:
					# la MISMA cuerda: sube de B por su lado lejano, rodea la polea de B, cruza por arriba y rodea la de aquí hasta bajar a A
					lineas.append([Vector3(ob.x, Y_POLEA, ob.z), gb + Vector3(0.0, 0.09, 0.0)])
					lineas.append_array(_arco(_c_b, _d, 0.0, PI * 0.5))
					lineas.append([_c_b + Vector3.UP * R_POLEA, _c_a + Vector3.UP * R_POLEA])
					sogas.append([Vector3(ob.x, Y_POLEA, ob.z), gb])
					sogas.append([_c_b + Vector3.UP * R_POLEA, _c_a + Vector3.UP * R_POLEA])
					lineas.append_array(_arco(_c_a, _d, PI * 0.5, PI))
	# la cuerda de la reja: del tambor (o de la polea de la piedra) a la polea de la pared, y de ahí a la hoja
	if hay_soga:
		for pw in _paredes:
			var o: Node3D = pw["obj"]
			if not is_instance_valid(o):
				continue
			var q: Vector3 = to_local(o.global_position)
			var w: Vector3 = pw["w"]
			var hoja: Vector3 = Vector3(q.x, q.y + ALTO_HOJA + reja_sube, q.z)
			if tipo == "contrapeso" or alto:
				var fi: float = _angulo_tangente(_c_a, w, _dp)
				lineas.append_array(_arco(_c_a, _dp, PI, fi))
				lineas.append([_c_a + (_dp * cos(fi) + Vector3.UP * sin(fi)) * R_POLEA, w + (_dp * cos(fi) + Vector3.UP * sin(fi)) * R_POLEA])
				lineas.append_array(_arco(w, _dp, fi, 0.0))
			else:
				var z: Vector3 = _d.cross(Vector3.UP)
				var cima: Vector3 = _c_a + z * 0.24 + Vector3.UP * R_TORNO
				var fi2: float = _angulo_tangente(cima, w, _dp)
				var p2: Vector3 = w + (_dp * cos(fi2) + Vector3.UP * sin(fi2)) * R_POLEA
				lineas.append([cima, p2])
				sogas.append([cima, p2])
				lineas.append_array(_arco(w, _dp, fi2, 0.0))
			lineas.append([w + _dp * R_POLEA, hoja])
			sogas.append([w + _dp * R_POLEA, hoja])
	# a quien lo suelta (una placa): una cuerda por el aire del pestillo a un poste junto a la placa
	if tipo == "contrapeso":
		for f in _fuentes:
			if not is_instance_valid(f):
				continue
			var pf: Vector3 = to_local((f as Node3D).global_position)
			var hacia: Vector3 = Vector3(-pf.x, 0.0, -pf.z).normalized()       # de la placa hacia el contrapeso
			var arriba_f: Vector3 = pf + hacia * (Terreno3D.casilla * 0.45) + Vector3(0.0, 1.5, 0.0)   # poste en el borde de la placa
			var arriba_p: Vector3 = lado * (Terreno3D.casilla * 0.42) + Vector3(0.0, 1.5, 0.0)
			lineas.append([pf + hacia * 0.35 + Vector3(0.0, 0.18, 0.0), arriba_f])
			lineas.append([arriba_f, arriba_p])
			lineas.append([arriba_p, lado * (Terreno3D.casilla * 0.42 - 0.14) + Vector3(0.0, 0.6, 0.0)])
			_poste_fuente(f as Node3D, arriba_f)
	_ultimo = lineas
	_cuerdas.mesh = _tubos(lineas)
	# las ruedas giran lo que corre la cuerda (ángulo = recorrido / radio)
	for g in _giros:
		var nodo: Node3D = g["nodo"]
		if not is_instance_valid(nodo):
			continue
		var corrida: float = reja_sube if String(g["de"]) == "reja" else sistema.posicion
		nodo.rotation.z = float(g["signo"]) * corrida / float(g["radio"])
	if _soga != null:
		_soga.call("poner", sogas if hay_soga else [])


var _postes_fuente: Dictionary = {}


func _poste_fuente(f: Node3D, p: Vector3) -> void:
	if _postes_fuente.has(f):
		return
	var poste := _caja_m(Vector3(0.12, p.y + 0.1, 0.12), _mat_madera, self)
	poste.position = Vector3(p.x, (p.y + 0.1) * 0.5, p.z)
	_postes_fuente[f] = poste
	var d: Vector3 = Vector3(p.x, 0.0, p.z).normalized() * -1.0
	var eje := Node3D.new()
	eje.name = "PoleaFuente"
	add_child(eje)
	eje.transform = Transform3D(Basis(d, Vector3.DOWN, d.cross(Vector3.DOWN)), p)
	Geo.polea(eje, Vector3.ZERO, R_POLEA, _mat_hierro, true)


func _poner_chorro_cubo(h: float) -> void:
	if _chorro == null:
		return
	var llenando: bool = _t_agua > 0.0 and not _fuentes.is_empty() and is_instance_valid(_fuentes[0])
	_chorro.visible = llenando
	if not llenando:
		return
	var desde: Vector3 = to_local((_fuentes[0] as Node3D).global_position) + Vector3(0.0, 0.9, 0.0)
	desde = desde.lerp(Vector3(0.0, desde.y, 0.0), 0.55)
	var hasta: Vector3 = Vector3(0.0, h + 0.1 + nivel_agua * 0.6, 0.0)
	var d: Vector3 = hasta - desde
	_chorro.position = (desde + hasta) * 0.5
	var y: Vector3 = d.normalized()
	var x: Vector3 = Vector3.UP.cross(y)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	_chorro.basis = Basis(x, y, x.cross(y).normalized()) * Basis.from_scale(Vector3(1.0, d.length(), 1.0))


## Todas las cuerdas en una sola malla: tubos de 8 lados por cada tramo recto (las cuerdas con peso van tensas: rectas).
func _tubos(lineas: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: int = 8
	for l in lineas:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var d: Vector3 = b - a
		if d.length() < 0.01:
			continue
		var y: Vector3 = d.normalized()
		var x: Vector3 = y.cross(Vector3.UP)
		if x.length() < 0.01:
			x = y.cross(Vector3.RIGHT)
		x = x.normalized()
		var z: Vector3 = x.cross(y).normalized()
		for i in range(lados):
			var a0: float = TAU * float(i) / float(lados)
			var a1: float = TAU * float(i + 1) / float(lados)
			var n0: Vector3 = x * cos(a0) + z * sin(a0)
			var n1: Vector3 = x * cos(a1) + z * sin(a1)
			for v in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				st.set_normal(v[1])
				st.add_vertex((v[0] as Vector3) + (v[1] as Vector3) * R_CUERDA)
	var m: ArrayMesh = st.commit()
	return m


## Las cuerdas de ahora (para las pruebas): pares [a, b] en coordenadas globales.
func cuerdas_globales() -> Array:
	var r: Array = []
	for l in _ultimo:
		r.append([to_global(l[0]), to_global(l[1])])
	return r


## Largo total de las cuerdas que unen la carga con la reja (para las pruebas: se conserva mientras corre). Suma los tramos de `_ultimo`
## salvo los tirantes de la plataforma, la retención y la cuerda de la placa: no hay forma de distinguirlos, así que devuelve el total de todos.
func largo_cuerdas() -> float:
	var s: float = 0.0
	for l in _ultimo:
		s += (l[0] as Vector3).distance_to(l[1])
	return s
