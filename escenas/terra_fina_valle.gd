extends "res://presentacion/camara_perspectiva_3d.gd"
## TERRA FINA, EL VALLE DE GIAMONIOS (31/12/2026): la zona exterior de la maqueta de Codex (titán, templo, plaza, río con dos puentes, casas,
## terrazas y corredores altos) andando con la jugadora y la cámara A. Escena: escenas/PrototipoTerraFinaValle.tscn
## (tools\probar_terrafina_valle.cmd).
##
##   · lo que se ve  = arte/terra_fina_pueblo/valle_{aldea,naturaleza,titan,horizonte}.scn (herramientas/terra_fina_codex/exportar_valle.py);
##   · lo pisable    = la rejilla que el exportador mide con la cápsula de la maqueta (valle_suelo.res): de ella salen las alturas
##                     (`Terreno3D.perfil_relieve`), las barreras (`Terreno3D.jambas`) y el mapa de letras TerraFinaValle.txt;
##   · lo que tapa a Mid se abre alrededor de ella (terra_fina_recorte.gd);
##   · el titán se ve desde los miradores y al cruzar el río por primera vez (terra_fina_mirador.gd): la cámara A no lo enseña;
##   · al sureste se baja a la Mourindade (TerraFinaPlaza).
##
## El valle en sí (rejilla, maqueta, barreras, luz) está en escenas/terra_fina_bloque_valle.gd, que también usa Terra Fina entera
## (escenas/terra_fina_unida.gd). Este nivel es su anfitrión suelto. El río es solo imagen: no es agua del juego.

## La misma escala que la ciudad: 1/2,2, uniforme en los tres ejes.
const ESCALA := 1.0 / 2.2
const Comun := preload("res://escenas/terra_fina_comun.gd")
const Bloque := preload("res://escenas/terra_fina_bloque_valle.gd")
const Recorte := preload("res://escenas/terra_fina_recorte.gd")
const Mirador := preload("res://escenas/terra_fina_mirador.gd")
## Entrada sur del valle (maqueta).
const INICIO_MAQUETA := Vector2(4.0, 17.8)
## La casa-cantera «Descenso a la Mourindade»: se entra por el hueco de su puerta; al salir se aparece delante, mirando al sur.
const LLEGADA_CIUDAD := Vector2(19.0, 15.0)
const PUERTA_X := 19.0
const PUERTA_Z := Vector2(12.0, 12.9)

## Sin el horizonte ni el titán (para medir qué cuestan).
@export var con_lejos: bool = true
## Terra Fina es de antes del Canouro: sin el Brazal en la mochila no hay Brazal en el antebrazo ni guardia.
var pide_brazal := true
## En el pueblo no se lanzan hechizos.
var sin_hechizos := true

var origen := Vector3.ZERO          ## dónde cae el (0, 0, 0) de la maqueta
var recorte: Recorte
var miradores: Node
var _bloque: Bloque
var _llega_de_la_ciudad := false


func _ready() -> void:
	Comun.dar_de_alta()
	_llega_de_la_ciudad = Niveles.entrada_pendiente == "ciudad"
	if _llega_de_la_ciudad:
		Comun.sin_resumen()
	_bloque = Bloque.new()
	_bloque.name = "BloqueValle"
	_bloque.leer_suelo()
	# Lo más bajo que se pisa queda a ras del suelo del juego: el juego no deja pasar a una casilla cuyo suelo esté más alto que los pies.
	origen = Vector3(_bloque.origen_rejilla.x, ALTO - _bloque.minima * ESCALA, _bloque.origen_rejilla.y)
	_bloque.origen = origen
	_bloque.anfitrion = self
	_bloque.alto = ALTO
	_bloque.relieve = _relieve
	add_child(_bloque)
	super._ready()
	_ocultar_dibujo_del_juego()
	_bloque.montar_maqueta(con_lejos)
	recorte = _bloque.recorte
	Terreno3D.perfil_relieve = _relieve
	Terreno3D.jambas.clear()
	_bloque.cerrar()
	_montar_luces()
	_montar_puerta()
	_colocar_jugadora(INICIO_MAQUETA)
	miradores = Mirador.new()
	miradores.nivel_raiz = self
	add_child(miradores)
	_hud_oculto = true


func _exit_tree() -> void:
	Terreno3D.perfil_relieve = Callable()
	Terreno3D.jambas.clear()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	if recorte != null and _jugador != null and (miradores == null or not (miradores.camara as Camera3D).current):
		recorte.abrir(get_viewport().get_camera_3d(), _jugador.position + Vector3(0.0, 0.8, 0.0))
	# El viaje ya ha puesto a la jugadora en el centro de la casilla de la entrada: se lleva delante de la puerta, con la pantalla en negro.
	if _llega_de_la_ciudad and Niveles.entrada_pendiente == "" and _jugador != null:
		_llega_de_la_ciudad = false
		_montar_ambiente()      # el viaje acaba de reponer la luz de la zona
		var p := suelo_maqueta(LLEGADA_CIUDAD.x, LLEGADA_CIUDAD.y)
		Comun.llegar(self, p, Vector3(0.0, 0.0, 1.0))
		_pies_suave = p
		_camara_salto = true


## Coordenadas de la maqueta → punto del mundo del juego.
func de_maqueta(p: Vector3) -> Vector3:
	return _bloque.de_maqueta(p)


## (x, z) de la maqueta → punto a ras del suelo del juego (sin el relieve).
func punto_maqueta(x: float, z: float) -> Vector3:
	return _bloque.punto_maqueta(x, z)


## (x, z) de la maqueta → donde van los pies.
func suelo_maqueta(x: float, z: float) -> Vector3:
	return _bloque.suelo_maqueta(x, z)


## Punto del mundo → (x, z) de la maqueta.
func en_maqueta(p: Vector3) -> Vector2:
	return _bloque.en_maqueta(p)


## La jugadora (Jugador3D, con su figura en `pj`); `_jugador`, de la maqueta, es solo la figura.
func jugadora() -> Node3D:
	return _bloque.jugadora()


func cerrar_recorte() -> void:
	_bloque.cerrar_recorte()


## Cota pisable (maqueta) en el nodo (i, j); -1000 si no se pisa.
func altura_nodo(i: int, j: int) -> float:
	return _bloque.altura_nodo(i, j)


func nodo_xz(i: int, j: int) -> Vector2:
	return _bloque.nodo_xz(i, j)


func tamano_rejilla() -> Vector2i:
	return _bloque.tamano_rejilla()


## Altura que pisa la jugadora sobre el suelo del juego (u).
func _relieve(p: Vector3) -> float:
	var m := _bloque.en_maqueta(p)
	return (_bloque.altura_maqueta(m.x, m.y) - _bloque.minima) * ESCALA


## La maqueta del juego dibuja suelo, muros y adornos a partir de las letras: aquí todo eso lo pone la maqueta de Codex.
func _ocultar_dibujo_del_juego() -> void:
	_props.visible = false
	for hijo in get_children():
		_ocultar_si_es_del_juego(hijo)
	child_entered_tree.connect(_ocultar_si_es_del_juego, CONNECT_DEFERRED)


func _ocultar_si_es_del_juego(hijo: Node) -> void:
	var nombre := String(hijo.name)
	if hijo is MultiMeshInstance3D or (hijo is Node3D and (nombre == "Precipicio" or nombre == "Hierba" or nombre.begins_with("Bordes"))):
		(hijo as Node3D).visible = false


## La bajada a la ciudad: se entra andando hasta el hueco de la puerta (o con E).
func _montar_puerta() -> void:
	var puerta := Comun.Puerta.new()
	puerta.name = "PuertaCiudad"
	puerta.nivel_raiz = self
	puerta.salida = "a_ciudad"
	puerta.dentro = func(p: Vector3) -> bool:
		var m := en_maqueta(p)
		return absf(m.x - PUERTA_X) < 0.6 and m.y > PUERTA_Z.x and m.y < PUERTA_Z.y
	add_child(puerta)


func _montar_ambiente() -> void:
	if _bloque == null:
		return
	_bloque.poner_ambiente(_env, _sol)


func _montar_luces() -> void:
	_montar_ambiente()
	_bloque.ajustar_luces()


func _colocar_jugadora(p: Vector2) -> void:
	if _jugador == null:
		return
	_jugador.position = suelo_maqueta(p.x, p.y)
	_pies_suave = _jugador.position
	_camara_salto = true
