extends Node3D
## Sala de prueba del glifo Posición: la jugadora, la caja, la placa, el brasero y la cima.
## La escena no decide nada del hechizo: pide el plan y lo obedece (marco, choque y dibujo).
##   godot --path . res://laboratorios/LabPosicionControlada.tscn [-- --foto=<carpeta>]

const Plan = preload("plan.gd")
const Mundo = preload("mundo.gd")
const Busqueda = preload("busqueda.gd")
const Dibujo = preload("dibujo.gd")
const Interfaz = preload("panel.gd")
const Registro = preload("registro.gd")
const Vista = preload("vista.gd")
const Foto = preload("foto.gd")
const Efectos = preload("efectos.gd")
const Entrada = preload("entrada.gd")
const RECARGA_TINTA: float = 4.0                  ## por segundo (regla de la sala)
const PAUSA: float = 0.34
const PASO_S: float = 0.16

var variante: String = "A"
var elemento: String = "tierra"
var glifos: Dictionary = {"altura": 1, "posicion": 1}
var estado: Dictionary = {}
var tinta: float = 100.0
var mirada: int = 0
var apuntando: String = ""                        ## "" = no; si no, con qué se mantiene ("tecla" o "raton")
var cursor: Vector2i = Vector2i.ZERO
var efectos: Array[Dictionary] = []
var hechos: Array[String] = []
var registro: Registro = Registro.new()
var panel: Interfaz
var vista: Vista
var manual: bool = false                          ## la prueba avanza el tiempo ella
var _espera: float = 0.0
var _andando: float = 0.0
var _reciente: float = 0.0                        ## s en que aún se enseña lo que se acaba de lanzar
var _mensaje: String = ""
var _mensaje_t: float = 0.0
var _receta_ultima: String = ""
var _foto: Foto                                     ## hay que retenerlo o la captura muere en el primer await


func _ready() -> void:
	Terreno3D.casilla = Plan.CELDA
	# La interfaz está medida para 1280×720 (el proyecto escala desde una base menor y no cabía).
	if get_window() != null:
		get_window().content_scale_size = Vector2i(1280, 720)
	vista = Vista.new()
	add_child(vista)
	panel = Interfaz.new()
	add_child(panel)
	panel.variante_pedida.connect(elegir_variante)
	panel.elemento_pedido.connect(func(e: String) -> void:
		cancelar()
		elemento = e)
	panel.glifo_cambiado.connect(cambiar_glifo)
	panel.receta_pedida.connect(cargar_receta)
	panel.limpiar_pedido.connect(func() -> void:
		cancelar()
		glifos.clear())
	panel.reiniciar_pedido.connect(reiniciar)
	panel.tabla_pedida.connect(alternar_tabla)
	var foto: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			foto = a.trim_prefix("--foto=")
	if foto != "":
		registro.ruta = foto.path_join("registro_foto.jsonl")
	registro.cargar()
	reiniciar()
	if foto != "":
		_foto = Foto.new()
		_foto.sacar(self, foto)


func _exit_tree() -> void:
	registro.cerrar()


func elegir_variante(letra: String) -> void:
	variante = letra
	reiniciar()


## Sala, tinta y cronómetro a cero. La receta se conserva.
func reiniciar() -> void:
	cancelar()
	for e in efectos:
		(e["raiz"] as Node3D).queue_free()
	efectos.clear()
	hechos.clear()
	estado = Mundo.nuevo_estado()
	tinta = 100.0
	mirada = 0
	_espera = 0.0
	_mensaje_t = 0.0
	panel.ocultar_tabla()
	registro.abrir(variante)
	vista.colocar_actores(estado, mirada, 1000.0)
	pintar()


func cambiar_glifo(g: String, paso: int) -> void:
	cancelar()
	var n: int = int(glifos.get(g, 0)) + paso
	if paso > 0 and Plan.total(glifos) >= Hechizo.MAX_GLIFOS:
		decir("Máximo %d glifos" % Hechizo.MAX_GLIFOS)
		return
	panel.poner_receta(-1)
	glifos[g] = clampi(n, 0, 3)
	if int(glifos[g]) == 0:
		glifos.erase(g)


func cargar_receta(i: int) -> void:
	cancelar()
	var r: Array = Interfaz.RECETAS[i]
	elemento = r[1]
	glifos = (r[2] as Dictionary).duplicate()
	panel.poner_receta(i)


func usa_posicion() -> bool:
	return int(glifos.get("posicion", 0)) > 0


func plan_actual() -> Dictionary:
	var yo: Vector2i = estado["jugadora"]
	var d: Vector2i = Mundo.DIRS[mirada]
	var destino: Vector2i = cursor if apuntando != "" else (yo if usa_posicion() and Plan.VARIANTES[variante]["bajo_pies"] else yo + d)
	return Plan.calcular(glifos, elemento, destino, yo, d, estado, Plan.VARIANTES[variante])


func empezar(con: String) -> void:
	if _espera > 0.0 or apuntando != "":
		return
	if not usa_posicion():
		lanzar(estado["jugadora"] + Mundo.DIRS[mirada])
		return
	# El cursor arranca donde se pueda: bajo los pies, o delante si la variante no lo deja.
	cursor = estado["jugadora"] if Plan.VARIANTES[variante]["bajo_pies"] else estado["jugadora"] + Mundo.DIRS[mirada]
	apuntando = con


func soltar(con: String) -> void:
	if apuntando != con:
		return
	apuntando = ""
	lanzar(cursor)


func cancelar() -> void:
	_reciente = 0.0
	apuntando = ""


## Cobra y lanza. Con rechazo no se cobra nada.
func lanzar(destino: Vector2i) -> bool:
	registro.empezar()
	var p: Dictionary = Plan.calcular(glifos, elemento, destino, estado["jugadora"], Mundo.DIRS[mirada], estado, Plan.VARIANTES[variante])
	var motivo: String = p["motivo"]
	if motivo == "" and tinta < float(p["tinta"]):
		motivo = "Falta tinta"
	if motivo != "":
		registro.rechazo(motivo)
		decir(motivo)
		return false
	tinta -= float(p["tinta"])
	_espera = PAUSA + float(p["carga"])
	_reciente = 2.5 + float(p["carga"])
	registro.lanzamiento(p["tinta"])
	_receta_ultima = _texto_receta()
	var raiz := Node3D.new()
	add_child(raiz)
	efectos.append({"plan": p, "raiz": raiz, "edad": -float(p["carga"]), "toys": [], "nacido": false})
	if float(p["carga"]) > 0.0:
		decir("Cargando %d s" % roundi(p["carga"]))
	else:
		Efectos.nacer(self, efectos.back())
	return true


## La carga acabó y ya no cabía: se devuelve la tinta.
func devolver(p: Dictionary, motivo: String) -> void:
	tinta = minf(100.0, tinta + float(p["tinta"]))
	registro.anulado(p["tinta"], motivo)
	decir(motivo)


func _texto_receta() -> String:
	var t: PackedStringArray = [elemento]
	for g in Plan.GLIFOS:
		if glifos.has(g):
			t.append("%s×%d" % [Plan.NOMBRES[g], glifos[g]])
	return " ".join(t)


func andar(d: Vector2i) -> bool:
	mirada = Mundo.DIRS.find(d)
	registro.empezar()
	var movido: bool = Mundo.mover(estado, d)
	if movido:
		_andando = PASO_S
		_reciente = 0.0
		_mirar_retos()
	return movido


func _mirar_retos() -> void:
	if estado["jugadora"] == Mundo.CIMA:
		resolver("subir")
	if estado["caja"] == Mundo.PLACA:
		resolver("caja")


func resolver(reto: String) -> void:
	if hechos.has(reto):
		return
	hechos.append(reto)
	registro.resuelto(reto, _receta_ultima)
	decir("Reto resuelto: %s" % Interfaz.RETOS[reto])


func decir(texto: String) -> void:
	_mensaje = texto
	_mensaje_t = 2.0


func avanzar(dt: float) -> void:
	registro.pasa(dt)
	_espera = maxf(0.0, _espera - dt)
	_reciente -= dt
	_andando -= dt
	_mensaje_t -= dt
	tinta = minf(100.0, tinta + dt * RECARGA_TINTA)
	for e in efectos.duplicate():
		Efectos.seguir(self, e, dt)
	vista.colocar_actores(estado, mirada, dt)


func pintar() -> void:
	# Recién lanzado se enseña lo lanzado, no el rechazo del siguiente.
	var reciente: bool = apuntando == "" and _reciente > 0.0 and not efectos.is_empty()
	var p: Dictionary = efectos.back()["plan"] if reciente else plan_actual()
	var texto: String = "Mantén Espacio y elige casilla" if usa_posicion() else "Espacio: lanza delante"
	if apuntando != "":
		texto = "Suelta para lanzar · %s" % ("bajo tus pies" if cursor == estado["jugadora"] else "casilla elegida")
	if _mensaje_t > 0.0:
		texto = _mensaje
	panel.pintar({"variante": variante, "elemento": elemento, "glifos": glifos, "plan": p, "tinta": tinta,
		"hechos": hechos, "posibles": Busqueda.retos(variante), "estado": texto})
	vista.marcar(p, estado, Plan.radio(glifos, Plan.VARIANTES[variante]) if apuntando != "" else 0)
	vista.encender(hechos.has("brasero"))


func alternar_tabla() -> void:
	if panel.tabla_visible():
		panel.ocultar_tabla()
		return
	cancelar()
	var celdas: Dictionary = {}
	for reto: String in Interfaz.RETOS:
		celdas[reto] = {}
		for letra: String in Plan.VARIANTES:
			celdas[reto][letra] = registro.resumen(letra, reto) if Busqueda.retos(letra)[reto]["se_puede"] else "no se puede en esta variante"
	panel.ver_tabla(celdas)


func _process(dt: float) -> void:
	if not manual:
		if apuntando == "" and _andando <= 0.0 and not panel.tabla_visible():
			for i in 4:
				if Input.is_physical_key_pressed([KEY_D, KEY_S, KEY_A, KEY_W][i]):
					andar(Mundo.DIRS[i])
					break
		# Con la tabla abierta la sala se para: mirar no gasta tiempo.
		if not panel.tabla_visible():
			avanzar(dt)
	pintar()


func _unhandled_input(ev: InputEvent) -> void:
	Entrada.atender(self, ev)
