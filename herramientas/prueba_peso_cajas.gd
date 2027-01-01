extends SceneTree
## 22/12/2026 · PESO DE CAJAS Y JARRONES (física y química, regla 9, interruptor `peso_cajas` de `mundo/quimica_entorno_3d.gd`; `nucleo/peso_3d.gd`).
## «Si puedo empujarlo o llevarlo, sirve de peso»: una caja pesa 1 y un jarrón LLENO pesa 1; el jarrón vacío, nada; lo que se lleva en brazos no pesa hasta que se deja.
## Mundo falso (como prueba_puzle.gd), sin escena ni ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_peso_cajas.gd
##   1 · la cuenta común: caja 1, jarrón vacío 0, jarrón lleno 1 (resina, agua, brasas), roto 0, en brazos 0 y al dejarlo vuelve a pesar.
##   2 · placa de peso 1: la caja la pisa al dejarla y la suelta al quitarla; el jarrón vacío no; el lleno sí; en brazos encima, no; rota encima, se suelta.
##   3 · plato del ascensor (`PlataformaContrapeso3D`) y cesta de cuerda (`PesoColgante3D`): la misma cuenta.
##   4 · el interruptor: apagada la regla (global, por nivel o con MS_QUIMICA_SIN) todo vuelve a pesar 0 y la placa se suelta; encendida otra vez, vuelve.
##   5 · lo de antes sigue igual: la roca y el barril pesan lo mismo con la regla encendida o apagada.
##   6 · la caja en el plato y en la cesta; la placa SIN peso (la pisa la caja, no el jarrón vacío; `pisada=si`, no); MS_QUIMICA_SIN; y la caja que arde encima pesa hasta que se consume.
## En el nivel de verdad, con la jugadora cogiendo y dejando el jarrón: `prueba_peso_cajas_nivel.gd`.

const MundoFalso = preload("res://herramientas/prueba_puzle.gd").MundoFalso
const Peso = preload("res://nucleo/peso_3d.gd")
const Quimica = preload("res://mundo/quimica_entorno_3d.gd")
const REGLA: String = "peso_cajas"

var _fallos: int = 0
var _comprobaciones: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_comprobaciones += 1
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	await _prueba()
	print("COMPROBACIONES: %d" % _comprobaciones)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _mundo() -> MundoFalso:
	var m := MundoFalso.new()
	m._lado = 8
	m._mapa = PackedStringArray(["########", "#......#", "#......#", "#......#", "#......#", "#......#", "#......#", "########"])
	m._props = Node3D.new()
	m.add_child(m._props)
	root.add_child(m)
	Lanzador3D.configurar(m)
	for y in range(8):
		for x in range(8):
			if m._mapa[y][x] == "#":
				m._bloqueadas[Vector2i(x, y)] = true
	Lanzador3D.montar_agua_sim()
	return m


## La placa lee cada 0,1 s (CADA) y el plato cada fotograma: 8 fotogramas a 30 fps (0,27 s) sobran para las dos.
func _lectura() -> void:
	for i in 8:
		await process_frame


func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## Deja la pieza en `c` como lo hace la jugadora: la coge (libera su casilla) y la suelta.
func _llevar_a(r: Rompible3D, c: Vector2i) -> void:
	_ok("  se puede coger %s" % r.name, r.al_coger())
	r.global_position = _pos(c) + Vector3(0.0, 1.2, 0.0)
	r.al_soltar(_pos(c))


func _prueba() -> void:
	Flags.nuevo()
	var m: MundoFalso = _mundo()
	var texto: String = "\n".join([
		"; pieza placa pulsador 4 5 modo=presencia peso=1",
		"; pieza placa2 pulsador 5 5 modo=presencia peso=2",
		"; pieza asc ascensor 1 1 plato=2,1 pide=1 niveles=1",
		"; pieza cesta colgante 1 3 tipo=cesta pide=1",
		"; pieza caja caja 1 5",
		"; pieza vacio jarron 2 5 botin=nada",
		"; pieza lleno jarron 3 5 contenido=agua",
		"; pieza resina jarron 6 5 contenido=resina",
		"; pieza roca roca_empujable 6 4 tam=pequena",
		"; pieza barril barril 6 3",
		"; pieza libre pulsador 4 2 modo=presencia",
	])
	var z := Puzle3D.new()
	root.add_child(z)
	z.iniciar(m, "", texto)
	await _lectura()
	_ok("0 el mapa de la prueba se monta sin avisos", z.avisos.is_empty(), str(z.avisos))
	var placa: Pulsador3D = z.nodo("placa") as Pulsador3D
	var placa2: Pulsador3D = z.nodo("placa2") as Pulsador3D
	var asc: PlataformaContrapeso3D = z.nodo("asc") as PlataformaContrapeso3D
	var cesta: PesoColgante3D = z.nodo("cesta") as PesoColgante3D
	var caja: Rompible3D = z.nodo("caja") as Rompible3D
	var vacio: Rompible3D = z.nodo("vacio") as Rompible3D
	var lleno: Rompible3D = z.nodo("lleno") as Rompible3D
	var resina: Rompible3D = z.nodo("resina") as Rompible3D
	_ok("0 todas las piezas son de su clase", placa != null and placa2 != null and asc != null and cesta != null and caja != null and vacio != null and lleno != null and resina != null)
	if _fallos > 0 and (placa == null or caja == null or asc == null):
		return
	_ok("0 la regla está en REGLAS y vale de serie", Quimica.REGLAS.has(REGLA) and Quimica.vale(REGLA))

	var c_placa := Vector2i(4, 5)
	var c_plato := Vector2i(2, 1)
	var c_cesta := Vector2i(1, 3)

	print("--- 1. la cuenta común")
	_ok("1.1 una casilla sin nada pesa 0", Peso.en_casilla(self, c_placa) == 0)
	_ok("1.2 una caja pesa 1", Peso.en_casilla(self, Vector2i(1, 5)) == 1)
	_ok("1.3 un jarrón vacío pesa 0", Peso.en_casilla(self, Vector2i(2, 5)) == 0)
	_ok("1.4 un jarrón lleno (agua) pesa 1", Peso.en_casilla(self, Vector2i(3, 5)) == 1)
	_ok("1.5 un jarrón de resina pesa 1", Peso.en_casilla(self, Vector2i(6, 5)) == 1)
	_ok("1.6 la roca pequeña pesa 1 y el barril 1, como siempre", Peso.en_casilla(self, Vector2i(6, 4)) == 1 and Peso.en_casilla(self, Vector2i(6, 3)) == 1)
	vacio.llenar("brasas")
	_ok("1.7 el jarrón vacío llenado con brasas (el toque de fuego) pasa a pesar 1", Peso.en_casilla(self, Vector2i(2, 5)) == 1)
	vacio.vaciar()
	_ok("1.8 …y al vaciarse (agua sobre brasas) vuelve a 0", Peso.en_casilla(self, Vector2i(2, 5)) == 0)
	_ok("1.9 en brazos no pesa: al coger la caja su casilla vuelve a 0", caja.al_coger() and Peso.en_casilla(self, Vector2i(1, 5)) == 0)
	caja.al_soltar(_pos(Vector2i(1, 5)))
	_ok("1.10 …y al dejarla pesa otra vez", Peso.en_casilla(self, Vector2i(1, 5)) == 1)

	print("--- 2. la placa de peso 1")
	_ok("2.1 la placa está suelta", not placa.activo and placa.peso_min == 1)
	_llevar_a(caja, c_placa)
	await _lectura()
	_ok("2.2 la caja dejada encima la pisa", placa.activo and placa.peso_en_casilla() == 1, "peso %d" % placa.peso_en_casilla())
	_ok("2.3 la caja encima no pisa la placa de peso 2 de al lado", not placa2.activo and placa2.peso_en_casilla() == 0)
	_ok("2.4 coger la caja la suelta (en brazos no pesa)", caja.al_coger())
	await _lectura()
	_ok("2.5 …la placa se suelta", not placa.activo and placa.peso_en_casilla() == 0)
	caja.al_soltar(_pos(c_placa))
	await _lectura()
	_ok("2.6 dejada otra vez, la pisa", placa.activo)
	caja.romper()
	await _lectura()
	_ok("2.7 rota encima, se suelta (lo roto no pesa)", caja.roto_ya and not placa.activo and placa.peso_en_casilla() == 0)
	_llevar_a(vacio, c_placa)
	await _lectura()
	_ok("2.8 un jarrón vacío encima no la pisa", not placa.activo and placa.peso_en_casilla() == 0)
	vacio.llenar("agua")
	await _lectura()
	_ok("2.9 llenado con el toque de agua, la pisa", placa.activo)
	vacio.vaciar()
	await _lectura()
	_ok("2.10 vaciado (brasas… o agua que se evapora), se suelta", not placa.activo)
	vacio.llenar("agua")
	await _lectura()
	_ok("2.11 vuelto a llenar, la pisa", placa.activo)
	_ok("2.12 se lo lleva en brazos y la placa se suelta", vacio.al_coger())
	await _lectura()
	_ok("2.13 …sin pisar nada", not placa.activo)
	vacio.al_soltar(_pos(Vector2i(2, 5)))
	var sueltas: Array = []
	placa.soltado.connect(func() -> void: sueltas.append(1))
	_llevar_a(lleno, c_placa)
	await _lectura()
	_ok("2.14 un jarrón lleno (agua) la pisa", placa.activo)
	lleno.romper()
	await _lectura()
	_ok("2.15 roto encima (suelta su agua y se pierde), la placa se suelta", lleno.roto_ya and not placa.activo and sueltas.size() >= 1, "efecto %s" % str(lleno.efecto_ultimo.get("efecto", "")))

	print("--- 3. plato del ascensor y cesta de cuerda")
	_ok("3.1 el plato está vacío y el ascensor abajo", asc.peso_en_plato() == 0.0 and not asc.en_lo_alto)
	vacio.al_coger()
	vacio.vaciar()
	vacio.al_soltar(_pos(c_plato))
	await _lectura()
	_ok("3.2 un jarrón vacío en el plato no pesa", asc.peso_en_plato() == 0.0)
	vacio.llenar("brasas")
	await _lectura()
	_ok("3.3 lleno de brasas, el plato carga 1", asc.peso_en_plato() == 1.0 and asc.carga == 1.0, "carga %.1f" % asc.carga)
	var t0: float = Time.get_ticks_msec()
	for i in 90:
		await process_frame
	_ok("3.4 …y el ascensor sube (pide 1)", asc.subida > 0.0, "subida %.2f" % asc.subida)
	_ok("3.5 coger el jarrón del plato lo deja a 0", vacio.al_coger() and asc.peso_en_plato() == 0.0)
	_ok("3.6 la cesta cuenta lo mismo (`PesoColgante3D.peso_en`): vacía 0", cesta.peso_en(c_cesta) == 0.0)
	resina.al_coger()
	resina.global_position = _pos(c_cesta)
	resina.al_soltar(_pos(c_cesta))
	_ok("3.7 …y con un jarrón de resina encima, 1", cesta.peso_en(c_cesta) == 1.0, "peso %.1f" % cesta.peso_en(c_cesta))

	print("--- 4. el interruptor")
	var placa_c := Vector2i(4, 5)
	vacio.al_soltar(_pos(Vector2i(2, 5)))
	var nueva := Rompible3D.new()
	nueva.name = "caja_b"
	nueva.preparar(Vector2i(4, 4), "caja", "nada", 0, false, "", m)
	m._props.add_child(nueva)
	await process_frame
	_llevar_a(nueva, placa_c)
	await _lectura()
	_ok("4.1 encendida, la caja pisa la placa", placa.activo and Peso.en_casilla(self, placa_c) == 1)
	Quimica.apagadas[REGLA] = true
	await _lectura()
	_ok("4.2 apagada con `apagadas`, pesa 0 y la placa se suelta", not Quimica.vale(REGLA) and Peso.en_casilla(self, placa_c) == 0 and not placa.activo)
	Quimica.apagadas.erase(REGLA)
	var antes: Dictionary = Quimica.SIN_EN_NIVEL
	Quimica.SIN_EN_NIVEL = {Cartografia.nivel: [REGLA]}
	_ok("4.3 apagada solo en este nivel (SIN_EN_NIVEL), pesa 0", not Quimica.vale(REGLA) and Peso.en_casilla(self, placa_c) == 0)
	Quimica.SIN_EN_NIVEL = {"OtroNivel": [REGLA]}
	_ok("4.4 apagada en OTRO nivel, aquí sigue pesando", Quimica.vale(REGLA) and Peso.en_casilla(self, placa_c) == 1)
	Quimica.SIN_EN_NIVEL = antes
	Quimica.activa = false
	_ok("4.5 con `activa = false` (MS_QUIMICA=0), pesa 0", Peso.en_casilla(self, placa_c) == 0)
	Quimica.activa = true
	await _lectura()
	_ok("4.6 encendida otra vez, vuelve a pesar y la placa se pisa", Peso.en_casilla(self, placa_c) == 1 and placa.activo)

	print("--- 5. lo de antes no cambia")
	var c_roca := Vector2i(6, 4)
	var c_barril := Vector2i(6, 3)
	var con_roca: int = Peso.en_casilla(self, c_roca)
	var con_barril: int = Peso.en_casilla(self, c_barril)
	Quimica.apagadas[REGLA] = true
	_ok("5.1 la roca y el barril pesan lo mismo con la regla apagada", Peso.en_casilla(self, c_roca) == con_roca and Peso.en_casilla(self, c_barril) == con_barril and con_roca == 1 and con_barril == 1)
	Quimica.apagadas.erase(REGLA)

	print("--- 6. la caja en plato y cesta, la placa sin peso, el entorno y la caja que arde")
	_llevar_a(nueva, c_plato)
	await _lectura()
	_ok("6.1 la caja en el plato carga 1", asc.peso_en_plato() == 1.0 and asc.carga == 1.0)
	nueva.al_coger()
	await _lectura()
	_ok("6.2 …y al quitarla, 0", asc.peso_en_plato() == 0.0)
	nueva.al_soltar(_pos(c_plato))
	nueva.al_coger()
	resina.al_coger()
	resina.al_soltar(_pos(Vector2i(6, 5)))
	nueva.al_soltar(_pos(c_cesta))
	_ok("6.3 la caja en la cesta pesa 1", cesta.peso_en(c_cesta) == 1.0)
	var libre: Pulsador3D = z.nodo("libre") as Pulsador3D
	var c_libre := Vector2i(4, 2)
	_ok("6.4 la placa sin peso está suelta", not libre.activo and libre.peso_min == 0)
	_llevar_a(nueva, c_libre)
	await _lectura()
	_ok("6.5 la caja también pisa la placa sin peso (como el barril)", libre.activo)
	libre.solo_pisada = true
	await _lectura()
	_ok("6.6 …pero no la que solo siente a quien la pisa (`pisada=si`)", not libre.activo)
	libre.solo_pisada = false
	await _lectura()
	Quimica.apagadas[REGLA] = true
	await _lectura()
	_ok("6.7 con la regla apagada, la placa sin peso no siente la caja (lo de antes)", not libre.activo)
	Quimica.apagadas.erase(REGLA)
	nueva.al_coger()
	vacio.vaciar()
	_llevar_a(vacio, c_libre)
	await _lectura()
	_ok("6.8 un jarrón vacío no pisa la placa sin peso", not libre.activo)
	var sin_antes: String = OS.get_environment("MS_QUIMICA_SIN")
	OS.set_environment("MS_QUIMICA_SIN", "peso_cajas, gas_prende")
	var del_entorno: Dictionary = Quimica._apagadas_de_entorno()
	OS.set_environment("MS_QUIMICA_SIN", sin_antes)
	_ok("6.9 MS_QUIMICA_SIN apaga las reglas que nombra y ninguna más", del_entorno.size() == 2 and del_entorno.has(REGLA) and del_entorno.has("gas_prende"), str(del_entorno))
	nueva.al_soltar(_pos(c_placa))
	await _lectura()
	var prende: bool = nueva.prender_fuego()
	await _lectura()
	_ok("6.10 la caja que arde encima sigue pisando la placa", prende and nueva.ardiendo and placa.activo)
	for i in ceili(Rompible3D.T_ARDE_CAJA * 30.0) + 30:
		await process_frame
	_ok("6.11 …hasta que se consume: entonces la suelta", nueva.quemada and nueva.roto_ya and not placa.activo)
	print("TIEMPO: %.0f ms" % (Time.get_ticks_msec() - t0))
