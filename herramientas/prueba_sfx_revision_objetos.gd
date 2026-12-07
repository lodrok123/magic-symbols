extends SceneTree
## 6/12/2026 (revisión SFX de Pablo, OBJETOS Y PUZLES): cada objeto que se puede montar sin escena completa suena su clave UNA vez en su transición
## (y no en las que no tocan: carga, estado estable, recogida, soltar antes de tiempo...). Sin ventana: se cuenta con `Sfx.REGISTRAR`.
## Antes de cada comprobación se vacía la veda antirráfaga (`Sfx._ultima`) para que un segundo disparo de verdad cuente.
## Los bucles de `Sfx3D.ambiente` (roca de trampa, eje del molino) no se anotan en el registro: se mira el reproductor.
## Fuera de esta prueba (piden jugadora y lanzador de verdad): el atril (H19) y coger/apoyar (N07).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sfx_revision_objetos.gd

const TRAMPA = preload("res://objetos/trampa_mecanica_ruinas.gd")
const TINAJA = preload("res://objetos/tinaja_fragil_3d.gd")

## Una simulación de agua de mentira: profundidad por casilla y una corriente fija.
class AguaFalsa extends AguaSim3D:
	var hondo: Dictionary = {}
	var corr: Vector2 = Vector2.ZERO
	func profundidad_casilla(c: Vector2i) -> float:
		return float(hondo.get(c, 0.0))
	func corriente_en(_pos: Vector3) -> Vector2:
		return corr

class Rompible extends Node3D:
	var celda: Vector2i
	var roto_ya: bool = false
	func recibir_explosion(_punto: Vector3) -> void:
		roto_ya = true

var _fallos: int = 0
var _mundo: Node3D = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Vacía el registro y la veda (si no, dos disparos en el mismo milisegundo cuentan uno).
func _limpia() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Sfx3D._ultima.clear()


func _veda() -> void:
	Sfx._ultima.clear()
	Sfx3D._ultima.clear()


func _espera(s: float) -> void:
	await create_timer(s).timeout


func _initialize() -> void:
	await process_frame
	Sfx.REGISTRAR = true
	_mundo = Node3D.new()
	_mundo.name = "MundoPrueba"
	root.add_child(_mundo)
	_mapa_llano()
	_claves_en_catalogo()
	_trampas()
	_balsa()
	_tinaja()
	_cuerda()
	_molino()
	_nexo()
	_nivel_agua()
	_receptor()
	_colmena_y_nido()
	_mamoa()
	_respiradero()
	_flotador()
	_barril()
	await _compuertas()
	await _placa()
	_lanzables()
	await _puentes()
	await _tronco()
	Terreno3D.agua_sim = null
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Un mapa de mentira, todo suelo con borde de pared (20 × 16): sin él, varios objetos preguntan la letra de su casilla a un mundo que no existe.
func _mapa_llano() -> void:
	var filas: PackedStringArray = []
	var bloq: Dictionary = {}
	for y in range(16):
		var f: String = ""
		for x in range(20):
			if x == 0 or y == 0 or x == 19 or y == 15:
				f += "#"
				bloq[Vector2i(x, y)] = true
			else:
				f += "."
		filas.append(f)
	Terreno3D.agua_sim = null
	Terreno3D.cargar_datos(filas, bloq)


func _claves_en_catalogo() -> void:
	var faltan: Array = []
	for k in ["pinchos_aviso", "pinchos_salida", "prensa_baja", "prensa_golpe", "mazo_inicia", "roca_choca", "balsa_flota", "balsa_atraca", "tinaja_rompe",
			"cuerda_rompe", "nexo_cambia", "nivel_agua_toca", "tronco_cruje", "tronco_agua", "puente_raices_crece", "receptor_rearme", "panal_cae", "nido_sacude",
			"mamoa_losa", "respiradero_sopla", "atril_presta", "losas_suben", "losas_asientan", "flotador_entra", "mecha", "compuerta_baja", "compuerta_tope",
			"placa_hunde", "mecanismo_asienta", "coger_agarre", "coger_apoyo", "recipiente_cae"]:
		if not Sfx.CATALOGO.has(k):
			faltan.append(k)
		else:
			var f: String = Sfx.CARPETA + String(Sfx.archivos_de(Sfx.CATALOGO[k])[0])
			if not ResourceLoader.exists(f):
				faltan.append(f)
	for k in ["roca_rueda", "molino_eje"]:
		if Sfx3D.bucle(k) == null:
			faltan.append(k)
	_ok("0 todas las claves existen y su audio carga", faltan.is_empty(), str(faltan))


# ---- H01-H04: trampas mecánicas de las ruinas ----
func _trampas() -> void:
	var lejos := Node3D.new()
	_mundo.add_child(lejos)
	lejos.position = Vector3(999, 0, 999)
	# Pinchos: clic al entrar en aviso, salida al desplegar; nada al recogerse.
	var t := TRAMPA.new()
	t.preparar("pinchos", Vector2i(3, 3), lejos)
	_mundo.add_child(t)
	t.set_process(false)
	var actor := Node3D.new()
	_mundo.add_child(actor)
	actor.position = t.position
	t.jugador = actor
	_limpia()
	t.actualizar(0.01)
	_veda()
	t.actualizar(0.3)
	_ok("H01 pinchos: un clic al entrar en aviso", Sfx.veces("pinchos_aviso") == 1 and Sfx.veces("pinchos_salida") == 0, str(Sfx.CONTEO))
	t.actualizar(0.7)
	_veda()
	t.actualizar(0.05)
	_ok("H01 pinchos: la salida suena una vez al desplegar", Sfx.veces("pinchos_salida") == 1, str(Sfx.CONTEO))
	actor.position = Vector3(999, 0, 999)
	_veda()
	t.actualizar(t.duracion_golpe())
	t.actualizar(0.7)
	_ok("H01 pinchos: recogerse no suena", Sfx.veces("pinchos_salida") == 1 and Sfx.veces("pinchos_aviso") == 1 and t.fase == "reposo", str(Sfx.CONTEO))
	t.free()
	actor.free()
	# Prensa: la bajada justo antes del golpe y el golpe al contactar (su cabeza cae al empezar «golpe»); una vez por ciclo.
	var p := TRAMPA.new()
	p.preparar("prensa", Vector2i(3, 3), lejos)
	_mundo.add_child(p)
	p.set_process(false)
	_limpia()
	p.actualizar(0.3)
	_ok("H02 prensa: en el aviso temprano aún no baja", Sfx.veces("prensa_baja") == 0, str(Sfx.CONTEO))
	_veda()
	p.actualizar(0.2)
	_veda()
	# 7/12/2026 (Pablo, playtest del 6/12: «falta un movimiento más sutil y anticipación»): el aviso de la prensa dura ahora
	# duracion_aviso() (mínimo PRENSA_AVISO_MIN), no 0,9 s; los tiempos se piden a la trampa, la comprobación no se afloja.
	p.actualizar(p.duracion_aviso() - 0.5 - 0.3 + 0.01)
	_ok("H02 prensa: la bajada suena una vez antes del golpe", Sfx.veces("prensa_baja") == 1 and Sfx.veces("prensa_golpe") == 0 and p.fase == "aviso", str(Sfx.CONTEO))
	_veda()
	p.actualizar(0.3)
	_ok("H02 prensa: el golpe suena al contactar (empieza «golpe»)", Sfx.veces("prensa_golpe") == 1 and p.fase == "golpe", str(Sfx.CONTEO))
	_veda()
	p.actualizar(0.1)
	_ok("H02 prensa: no repite durante el golpe", Sfx.veces("prensa_golpe") == 1 and Sfx.veces("prensa_baja") == 1)
	p.actualizar(p.duracion_golpe())
	p.actualizar(0.7)
	_veda()
	p.actualizar(p.descanso + 0.01)
	_veda()
	p.actualizar(p.duracion_aviso() + 0.05)
	_ok("H02 prensa: el ciclo siguiente vuelve a sonar una vez cada uno", Sfx.veces("prensa_baja") == 2 and Sfx.veces("prensa_golpe") == 2, str(Sfx.CONTEO))
	p.free()
	# Mazo: solo al iniciar el movimiento (nada durante el aviso ni la pasada).
	var m := TRAMPA.new()
	m.preparar("pendulo", Vector2i(3, 3), lejos)
	_mundo.add_child(m)
	m.set_process(false)
	_limpia()
	m.actualizar(0.5)
	_ok("H03 mazo: el aviso no suena", Sfx.veces("mazo_inicia") == 0)
	_veda()
	m.actualizar(0.45)
	_veda()
	m.actualizar(0.5)
	_veda()
	m.actualizar(0.5)
	_ok("H03 mazo: suena una vez al iniciar el movimiento", Sfx.veces("mazo_inicia") == 1 and m.fase == "golpe", str(Sfx.CONTEO))
	m.free()
	# Roca: bucle mientras rueda (tono y volumen con la velocidad), un golpe al chocar y el bucle apagado.
	var r := TRAMPA.new()
	r.preparar("roca", Vector2i(3, 3), lejos, {"largo": 3})
	_mundo.add_child(r)
	r.set_process(false)
	var tope := Rompible.new()
	tope.celda = Vector2i(6, 3)
	tope.add_to_group("explosionable")
	_mundo.add_child(tope)
	_limpia()
	r.actualizar(0.95)
	var rueda: AudioStreamPlayer3D = r._rueda
	_ok("H04 roca: al echar a rodar arranca el bucle de rodadura", rueda != null and is_instance_valid(rueda))
	r.actualizar(1.0 / 30.0)
	r.actualizar(1.0 / 30.0)
	var tono_rodando: float = rueda.pitch_scale if rueda != null else 0.0
	_ok("H04 roca: el bucle va a la velocidad de la roca (tono ≈ 1 a 1 casilla/s)", absf(tono_rodando - 1.0) < 0.05, "tono %.3f" % tono_rodando)
	for i in 150:
		_veda()
		r.actualizar(1.0 / 30.0)
		if r.fase != "golpe":
			break
	_ok("H04 roca: un golpe al chocar con lo que la para", Sfx.veces("roca_choca") == 1 and r.fase == "recuperacion", "%s fase %s" % [str(Sfx.CONTEO), r.fase])
	_ok("H04 roca: el bucle se apaga al chocar", r._rueda == null)
	tope.free()
	r.free()
	lejos.free()


# ---- H05: balsa ----
func _balsa() -> void:
	var a := AguaFalsa.new()
	Terreno3D.agua_sim = a
	var b := Balsa3D.new()
	b.preparar([Vector2i(2, 2), Vector2i(3, 2)])
	_mundo.add_child(b)
	b.set_physics_process(false)
	_limpia()
	b._physics_process(1.0 / 30.0)
	_ok("H05 balsa: en seco no suena", Sfx.veces("balsa_flota") == 0)
	a.hondo[Vector2i(2, 2)] = 0.5
	a.hondo[Vector2i(3, 2)] = 0.5
	for i in 120:
		_veda()
		b._physics_process(1.0 / 30.0)
	_ok("H05 balsa: a flote suena una vez y al atracar otra", Sfx.veces("balsa_flota") == 1 and Sfx.veces("balsa_atraca") == 1 and b.atracada, str(Sfx.CONTEO))
	b.free()
	Terreno3D.agua_sim = null


# ---- H06: tinaja frágil ----
func _tinaja() -> void:
	var t := TINAJA.new()
	t.preparar(Vector2i(4, 4))
	_mundo.add_child(t)
	_limpia()
	t.romper()
	_veda()
	t.romper()
	t.recibir_explosion(Vector3.ZERO)
	_ok("H06 tinaja: una rotura por tinaja", Sfx.veces("tinaja_rompe") == 1, str(Sfx.CONTEO))
	t.free()


# ---- H07: cuerda ----
func _cuerda() -> void:
	var c := Cuerda3D.new()
	c.preparar(Vector2i(5, 5))
	_mundo.add_child(c)
	_limpia()
	c.arder()
	_ok("H07 cuerda: arder aún no la rompe (no suena)", Sfx.veces("cuerda_rompe") == 0)
	c._process(Cuerda3D.T_ARDE + 0.1)
	_veda()
	c._romper()
	_ok("H07 cuerda: suena una vez al pasar a ROTA", Sfx.veces("cuerda_rompe") == 1 and c.estado == Cuerda3D.EstadoCuerda.ROTA, str(Sfx.CONTEO))
	c.free()


# ---- H08: molino ----
func _molino() -> void:
	var a := AguaFalsa.new()
	Terreno3D.agua_sim = a
	var m := Molino3D.new()
	m.preparar(Vector2i(6, 2))
	_mundo.add_child(m)
	m.set_physics_process(false)
	for i in 10:
		m._physics_process(1.0 / 30.0)
	_ok("H08 molino: parado, el eje no suena", m.sonido_eje() == null)
	a.corr = Vector2(0.0, -1.0)
	var tonos: Array = []
	for i in 90:
		m._physics_process(1.0 / 30.0)
		if m.sonido_eje() != null and i % 30 == 29:
			tonos.append(snappedf(m.sonido_eje().pitch_scale, 0.001))
	_ok("H08 molino: girando suena el eje", m.sonido_eje() != null, "velocidad %.2f" % m.velocidad)
	_ok("H08 molino: el tono sube con la velocidad real", tonos.size() >= 2 and float(tonos[-1]) > float(tonos[0]), str(tonos))
	a.corr = Vector2.ZERO
	var t: int = 0
	while m.sonido_eje() != null and t < 900:
		m._physics_process(1.0 / 30.0)
		t += 1
	_ok("H08 molino: al pararse se apaga (con histéresis: casi parado)", m.sonido_eje() == null and absf(m.velocidad) < Molino3D.W_CALLA, "velocidad %.3f tras %d fotogramas" % [m.velocidad, t])
	m.free()
	Terreno3D.agua_sim = null


# ---- H09: nexo de rayo ----
func _nexo() -> void:
	var n := NexoRayo3D.new()
	n.preparar(Vector2i(7, 7))
	_mundo.add_child(n)
	_limpia()
	n.mojar()
	_veda()
	n.mojar()
	_ok("H09 nexo: un chasquido al activarse, nada con la conexión estable", Sfx.veces("nexo_cambia") == 1, str(Sfx.CONTEO))
	_veda()
	n.secar()
	_veda()
	n.secar()
	var ult: Dictionary = Sfx.ULTIMOS[-1] if not Sfx.ULTIMOS.is_empty() else {}
	_ok("H09 nexo: otro al descargarse, más grave", Sfx.veces("nexo_cambia") == 2 and is_equal_approx(float(ult.get("tono", 0.0)), 0.8), str(ult))
	Terreno3D.conductores.erase(Vector2i(7, 7))
	n.free()


# ---- H10: indicador de nivel ----
func _nivel_agua() -> void:
	var a := AguaFalsa.new()
	Terreno3D.agua_sim = a
	var d := NivelAgua3D.new()
	d.preparar(Vector2i(8, 2), 0.45)
	_mundo.add_child(d)
	d.set_physics_process(false)
	_limpia()
	a.hondo[Vector2i(8, 2)] = 0.5
	d.leer()
	_veda()
	a.hondo[Vector2i(8, 2)] = 0.42           # dentro de la histéresis: sigue alcanzado
	d.leer()
	_ok("H10 nivel: un toque al cruzar el umbral; la histéresis no repite", Sfx.veces("nivel_agua_toca") == 1 and d.alcanzado, str(Sfx.CONTEO))
	_veda()
	a.hondo[Vector2i(8, 2)] = 0.2
	d.leer()
	var db_alc: float = Sfx.db_de("nivel_agua_toca")
	var ult: Dictionary = Sfx.ULTIMOS.back() if not Sfx.ULTIMOS.is_empty() else {}
	_ok("H10 nivel: perderlo suena el mismo toque, %.0f dB más suave" % NivelAgua3D.DB_PIERDE,
		Sfx.veces("nivel_agua_toca") == 2 and not d.alcanzado and String(ult.get("nombre", "")) == "nivel_agua_toca"
		and is_equal_approx(float(ult.get("db", 0.0)), db_alc + NivelAgua3D.DB_PIERDE), str(ult))
	d.free()
	Terreno3D.agua_sim = null


# ---- H14: receptor de pulso ----
func _receptor() -> void:
	var r := ReceptorPulso3D.new()
	r.preparar(Vector2i(9, 9))
	_mundo.add_child(r)
	_limpia()
	r.activar()
	_ok("H14 receptor: activarse no suena a rearme", Sfx.veces("receptor_rearme") == 0)
	_veda()
	r.apagar()
	_veda()
	r.apagar()
	_ok("H14 receptor: el rearme suena una vez", Sfx.veces("receptor_rearme") == 1, str(Sfx.CONTEO))
	Terreno3D.liberar_celda(Vector2i(9, 9))
	r.free()


# ---- H15 y H16: colmena y nido ----
func _colmena_y_nido() -> void:
	var c := Colmena3D.new()
	c.preparar(Vector2i(10, 2))
	_mundo.add_child(c)
	_limpia()
	c.caer_panal()
	_veda()
	c.caer_panal()
	_ok("H15 colmena: el panal suena una vez al caer", Sfx.veces("panal_cae") == 1, str(Sfx.CONTEO))
	c.free()
	var n := Nido3D.new()
	n.preparar(Vector2i(10, 4))
	_mundo.add_child(n)
	_limpia()
	n.sacudir(1000.0)
	_veda()
	n.sacudir(1000.2)                       # dentro de la espera del botín: ni pluma ni sonido
	_ok("H16 nido: una sacudida por botín, con su misma espera", Sfx.veces("nido_sacude") == 1 and n.sacudidas == 1, str(Sfx.CONTEO))
	_veda()
	n.sacudir(5000.0)
	_ok("H16 nido: pasada la espera vuelve a sonar", Sfx.veces("nido_sacude") == 2)
	n.free()


# ---- H17: mámoa ----
func _mamoa() -> void:
	_limpia()
	var m: Mamoa3D = Mamoa3D.crear(_mundo, Vector2i(11, 6), false, true)
	_ok("H17 mámoa: nacer tapada (cargar) no suena", Sfx.veces("mamoa_losa") == 0 and not m.abierta)
	m.destapar_a_mano()
	_veda()
	m.revisar()
	_ok("H17 mámoa: liberar la losa suena una vez", Sfx.veces("mamoa_losa") == 1 and m.abierta, str(Sfx.CONTEO))
	_veda()
	m.tapar_a_mano()
	_ok("H17 mámoa: taparla con la losa vuelve a sonar", Sfx.veces("mamoa_losa") == 2 and not m.abierta, str(Sfx.CONTEO))
	m.free()


# ---- H18: respiradero ----
func _respiradero() -> void:
	var r := Respiradero3D.new()
	r.preparar(Vector2i(12, 2), 8.0, 5.0, 1.0, "", 0.0, null)
	_mundo.add_child(r)
	r.set_physics_process(false)
	_limpia()
	r.exhalar()
	_ok("H18 respiradero: un soplo por exhalación", Sfx.veces("respiradero_sopla") == 1, str(Sfx.CONTEO))
	r.prender()
	_veda()
	r.exhalar()
	_ok("H18 respiradero: ardiendo no exhala ni sopla", Sfx.veces("respiradero_sopla") == 1)
	for v in NubeVeneno3D.vivas.duplicate():
		if is_instance_valid(v):
			(v as Node).free()
	r.free()


# ---- N10: flotador ----
func _flotador() -> void:
	var f: Flotador3D = Flotador3D.crear("caja")
	_mundo.add_child(f)
	f.freeze = true
	_limpia()
	var suave: bool = f._sonar_entrada(0.3)
	_ok("N10 flotador: entrar despacio (balanceo, nacer en el agua) no salpica", not suave and Sfx.veces("flotador_entra") == 0)
	_veda()
	var fuerte: bool = f._sonar_entrada(3.0)
	_ok("N10 flotador: caer al agua con fuerza salpica una vez", fuerte and Sfx.veces("flotador_entra") == 1, str(Sfx.CONTEO))
	f.free()


# ---- N04: mecha del barril ----
func _barril() -> void:
	var b := Barril3D.new()
	b.preparar(Vector2i(13, 4))
	_mundo.add_child(b)
	_limpia()
	b.encender()
	_veda()
	b.encender()
	_ok("N04 barril: la mecha suena una vez al encender (bucle)", Sfx.veces("mecha") == 1 and b.sonido_mecha() != null, str(Sfx.CONTEO))
	b.apagar()
	_ok("N04 barril: al apagarse la mecha se corta el sonido", b.sonido_mecha() == null)
	_veda()
	b.encender()
	_ok("N04 barril: encenderlo otra vez vuelve a sonar (un bucle nuevo)", Sfx.veces("mecha") == 2 and b.sonido_mecha() != null)
	b._process(Barril3D.T_MECHA + 0.1)
	_ok("N04 barril: al explotar se corta el sonido", b.explotado and b.sonido_mecha() == null)
	b.free()


# ---- S10: compuerta ----
func _compuertas() -> void:
	# De piedra (el pedrusco que abre un barril): desliza y tope al final de carrera.
	var k := Compuerta3D.new()
	k.preparar(Vector2i(14, 2), false, "explosion")
	_mundo.add_child(k)
	_ok("S10 compuerta: el pedrusco cuenta como piedra", k.hoja_de_piedra())
	_limpia()
	k.abrir()
	_ok("S10 compuerta de piedra: suena al moverse, aún sin tope", Sfx.veces("compuerta_baja") == 1 and Sfx.veces("compuerta_tope") == 0)
	await _espera(Compuerta3D.T_MOVER + 0.25)
	_ok("S10 compuerta de piedra: tope una vez al final de carrera", Sfx.veces("compuerta_tope") == 1 and Sfx.veces("compuerta_baja") == 1, str(Sfx.CONTEO))
	k.free()
	# La de madera (la pieza modelada por defecto): ni el deslizar de piedra ni su tope.
	var w := Compuerta3D.new()
	w.preparar(Vector2i(14, 5))
	_mundo.add_child(w)
	_limpia()
	w.abrir()
	await _espera(Compuerta3D.T_MOVER + 0.25)
	_ok("S10 compuerta de otro material: no usa las claves de piedra", (w.hoja_de_piedra() == false and Sfx.veces("compuerta_baja") == 0 and Sfx.veces("compuerta_tope") == 0) or w.hoja_de_piedra(),
		"piedra=%s %s" % [str(w.hoja_de_piedra()), str(Sfx.CONTEO)])
	_ok("S10 compuerta de madera: suena su sonido de antes una vez", w.hoja_de_piedra() or Sfx.veces("compuerta_madera") == 1,
		"madera=%s %s" % [str(w.hoja_de_madera()), str(Sfx.CONTEO)])
	w.free()
	Terreno3D.cauces_abiertos.clear()


# ---- R12: placa de presión ----
func _placa() -> void:
	var p := Pulsador3D.new()
	p.preparar(Vector2i(15, 2), "presencia")
	_mundo.add_child(p)
	p.set_process(false)
	_limpia()
	p.pulsar()
	_ok("R12 placa: se hunde y suena el pestillo, el mecanismo aún no", Sfx.veces("placa_hunde") == 1 and Sfx.veces("mecanismo_asienta") == 0)
	await _espera(Pulsador3D.T_ASIENTA + 0.2)
	_ok("R12 placa: el mecanismo se asienta una vez ~0,35 s después", Sfx.veces("mecanismo_asienta") == 1, str(Sfx.CONTEO))
	p._rearmar()
	_limpia()
	p.pulsar()
	p._rearmar()                            # la sueltan antes del asentamiento
	await _espera(Pulsador3D.T_ASIENTA + 0.2)
	_ok("R12 placa: soltarla antes no hace sonar el asentamiento (ni al soltar)", Sfx.veces("mecanismo_asienta") == 0, str(Sfx.CONTEO))
	p.free()


# ---- R15: lanzables ----
func _lanzables() -> void:
	for par in [["tarro_baba", 1], ["bulbo_luz", 0], ["cebo_miel", 0], ["fruto_chispa", 0]]:
		var l := Lanzable3D.new()
		l.objeto = String(par[0])
		l.desde = Vector3(0, 1, 0)
		l.hasta = Vector3(2.3, 0, 0)
		_mundo.add_child(l)
		l.set_process(false)
		_limpia()
		l.aterrizar()
		_ok("R15 %s: recipiente_cae %d" % [par[0], par[1]], Sfx.veces("recipiente_cae") == int(par[1]), str(Sfx.CONTEO))
		if is_instance_valid(l):
			l.free()


# ---- N09 y H13: puentes (una voz por puente, nada al cargar) ----
func _puentes() -> void:
	var celdas: Array = [Vector2i(3, 12), Vector2i(4, 12), Vector2i(5, 12)]
	var centros: Array = []
	for c in celdas:
		centros.append(Terreno3D.centro_de(c, 0.0))
	var pl := PuenteReactivo3D.new()
	_mundo.add_child(pl)
	pl.preparar(celdas, centros, 0.3, 0.0, null, Color.WHITE)
	_limpia()
	pl.tender()
	await _espera(PuenteReactivo3D.RETRASO_INICIAL + 3.0 * PuenteReactivo3D.RETRASO_LOSA + PuenteReactivo3D.DURA_SUBIDA + 0.6)
	_ok("N09 losas: una voz al empezar y un asentamiento al final", Sfx.veces("losas_suben") == 1 and Sfx.veces("losas_asientan") == 1, str(Sfx.CONTEO))
	pl.free()
	var pc := PuenteReactivo3D.new()
	_mundo.add_child(pc)
	pc.preparar(celdas, centros, 0.3, 0.0, null, Color.WHITE)
	_limpia()
	pc.tender_ya()
	await _espera(0.2)
	_ok("N09 losas: tender_ya (cargar) no suena", Sfx.veces("losas_suben") == 0 and Sfx.veces("losas_asientan") == 0)
	pc.free()
	var pr := PuenteRaices3D.new()
	_mundo.add_child(pr)
	pr.preparar(celdas, centros, 0.3, 0.0, null, Color.WHITE)
	_limpia()
	pr.tender()
	await _espera(PuenteRaices3D.RETRASO_INICIAL + 3.0 * PuenteRaices3D.RETRASO_TRAMO + PuenteRaices3D.DURA_SUBIDA + 0.6)
	_ok("H13 raíces: una voz por puente (no por tramo)", Sfx.veces("puente_raices_crece") == 1, str(Sfx.CONTEO))
	pr.free()
	var pr2 := PuenteRaices3D.new()
	_mundo.add_child(pr2)
	pr2.preparar(celdas, centros, 0.3, 0.0, null, Color.WHITE)
	_limpia()
	pr2.tender_ya()
	await _espera(0.2)
	_ok("H13 raíces: tender_ya (cargar) no suena", Sfx.veces("puente_raices_crece") == 0)
	pr2.free()


# ---- H12: tronco puente (va el último: carga un mapa de mentira con río) ----
func _tronco() -> void:
	var filas: PackedStringArray = []
	var bloq: Dictionary = {}
	for y in range(9):
		var f: String = ""
		for x in range(14):
			if x == 0 or y == 0 or x == 13 or y == 8:
				f += "#"
				bloq[Vector2i(x, y)] = true
			elif y == 4 and x >= 4 and x <= 6:
				f += "~"
			else:
				f += "."
		filas.append(f)
	Terreno3D.agua_sim = null
	Terreno3D.cargar_datos(filas, bloq)
	Terreno3D.activar_fuente_casillas()
	Terreno3D.y_puentes.clear()
	var t := TroncoPuente3D.new()
	_mundo.add_child(t)
	t.preparar(null, Terreno3D.centro_de(Vector2i(7, 4), Terreno3D.alto_suelo), Vector3.LEFT, Vector2i(6, 4))
	_ok("H12 tronco: sabe que cae al agua", t.cae_al_agua())
	_limpia()
	t.caer()
	await _espera(0.15)
	_ok("H12 tronco: cruje al desprenderse, aún no ha tocado el agua", Sfx.veces("tronco_cruje") == 1 and Sfx.veces("tronco_agua") == 0, str(Sfx.CONTEO))
	await _espera(TroncoPuente3D.T_CAIDA + 0.3)
	_ok("H12 tronco: cae al agua una vez", Sfx.veces("tronco_agua") == 1 and Sfx.veces("tronco_cruje") == 1, str(Sfx.CONTEO))
	t.free()
	# Sin agua delante (nivel editado a mano): cruje, pero no suena a agua.
	var t2 := TroncoPuente3D.new()
	_mundo.add_child(t2)
	t2.preparar(null, Terreno3D.centro_de(Vector2i(7, 2), Terreno3D.alto_suelo), Vector3.LEFT, Vector2i(6, 2))
	_ok("H12 tronco: sin río delante no cae al agua", not t2.cae_al_agua())
	_limpia()
	t2.caer()
	await _espera(TroncoPuente3D.T_CAIDA + 0.4)
	_ok("H12 tronco sin agua: cruje y nada de agua", Sfx.veces("tronco_cruje") == 1 and Sfx.veces("tronco_agua") == 0, str(Sfx.CONTEO))
	t2.free()
	# caer_ya (volver a un nivel con el tronco caído): mudo.
	var t3 := TroncoPuente3D.new()
	_mundo.add_child(t3)
	t3.preparar(null, Terreno3D.centro_de(Vector2i(7, 6), Terreno3D.alto_suelo), Vector3.LEFT, Vector2i(6, 6))
	_limpia()
	t3.caer_ya()
	_ok("H12 tronco: caer_ya (cargar) no suena", Sfx.veces("tronco_cruje") == 0 and Sfx.veces("tronco_agua") == 0)
	t3.free()
