extends SceneTree
## Contratos de las tres ideas antes de conectarlas al laboratorio visual.
const Ciclo = preload("res://laboratorios/norn_poc/ciclo_vapor.gd")
const Baba = preload("res://laboratorios/norn_poc/baba_secable.gd")
const Selector = preload("res://laboratorios/norn_poc/selector_jefe.gd")
var fallos: int = 0
var comprobaciones: int = 0


func _ok(condicion: bool, texto: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", texto)


func _initialize() -> void:
	_vapor()
	_baba()
	_jefe()
	print("Norn POC: %d comprobaciones; TOTAL DE FALLOS: %d" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)


func _vapor() -> void:
	var c := Ciclo.new()
	_ok(c.condensar() == 0, "el frío sin vapor no crea agua")
	_ok(c.soplar() == 0, "el viento sin vapor no transporta agua")
	_ok(c.evaporar(-3) == 0 and c.condensar(-2) == 0, "cantidades negativas no invierten una conversión")
	_ok(c.evaporar(20) == 8 and c.total() == 8, "la evaporación no supera el inventario")
	c.conducto_abierto = false
	_ok(c.soplar(8) == 0 and c.vapor_origen == 8, "la compuerta cerrada conserva el vapor en origen")
	c.conducto_abierto = true
	_ok(c.soplar(8) == 8 and c.total() == 8, "el viento transporta conservando material")
	_ok(c.condensar(8) == 6 and c.vapor_destino == 2, "el recipiente limita la conversión y conserva el sobrante")
	_ok(c.condensar(8) == 0 and c.total() == 8, "un recipiente lleno no consume vapor")
	_ok(c.resuelto(), "seis unidades alcanzan el objetivo")
	for i in range(500):
		c.evaporar(2)
		c.soplar(2)
		c.condensar(2)
	_ok(c.total() == 8 and c.agua_destino == 6, "repetir entradas no duplica material")


func _baba() -> void:
	var b := Baba.new()
	_ok(not b.bloquea(), "la baba húmeda no crea una pared")
	_ok(not b.secar(true) and b.humeda == 4, "un ocupante impide materializar el sólido sin consumir baba")
	_ok(b.secar() and b.residuo == 3 and b.vapor == 1, "el secado produce residuo y vapor")
	_ok(b.bloquea() and b.total() == 4, "el residuo bloquea conservando material")
	_ok(not b.secar() and b.total() == 4, "el calor repetido no fabrica otra costra")
	_ok(b.romper() and not b.bloquea() and b.escombro == 3, "romper abre el paso y deja escombro")
	_ok(not b.romper() and b.total() == 4, "la rotura no se puede cobrar dos veces")


func _jefe() -> void:
	var s := Selector.new()
	_ok(s.elegir(2.0, false) == "barrido", "cerca y seca favorece barrido")
	_ok(s.elegir(8.0, false) == "proyectil", "lejos y seca favorece proyectil")
	_ok(s.elegir(6.0, true) == "descarga", "mojada favorece descarga")
	_ok(s.elegir(NAN, false).is_empty(), "un contexto inválido no elige un ataque")
	_ok(not s.registrar("inexistente"), "un id desconocido no modifica las recargas")
	_ok(s.registrar("descarga") and not s.registrar("descarga"), "la recarga impide repetir inmediatamente")
	_ok(s.elegir(6.0, true) != "descarga", "mojada no anula la recarga")
	s.registrar("proyectil")
	s.registrar("barrido")
	_ok(s.elegir(6.0, true).is_empty(), "sin ataques disponibles el jefe espera")
	s.avanzar(-2.0)
	_ok(s.elegir(6.0, true).is_empty(), "un delta negativo no adelanta recargas")
	s.avanzar(5.0)
	_ok(s.elegir(6.0, true) == "descarga", "las recargas terminan con tiempo de simulación")
	s = Selector.new()
	s.registrar("barrido")
	s.avanzar(4.0)
	_ok(s.elegir(4.0, false) != "barrido", "la repetición reciente cambia una decisión equilibrada")
	for i in range(8):
		s.avanzar(5.0)
		s.registrar("barrido")
	_ok(s.recientes.size() == 3, "el historial tiene capacidad acotada")
