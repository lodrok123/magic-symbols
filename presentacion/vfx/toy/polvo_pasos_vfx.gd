class_name PolvoPasos
extends Node3D

## POLVO DE PASOS DE ENEMIGO (27/12/2026; láminas del druida 5-6 y del chamán 6): bocanadas pardas redondas a ras de suelo detrás de los pies, al correr. Mismo color que el polvo de
## paso de la jugadora (`Caminar3D.POLVO_PASO_COLOR`), algo más pardo como en el dibujo. Solo dibujo.
## API: `PolvoPasos.soltar(en, pos, dir)` una vez por zancada (`pos` = el pie en el mundo, `dir` = hacia dónde corre). Un solo nodo por `en`; se libera solo.

const N_BOCANADAS: int = 4             ## por zancada: un racimo pegado al talón (27/12/2026)
const VIDA: float = 0.6                ## s
const TAM: Vector2 = Vector2(0.11, 0.19)      ## diámetro al nacer y al morir (27/12/2026)
## El racimo: [atrás (u), de lado (u), alto (u), tamaño relativo]
const RACIMO: Array = [[0.14, 0.00, 0.07, 1.15], [0.22, 0.04, 0.05, 0.90], [0.18, -0.02, 0.15, 0.80], [0.29, -0.01, 0.04, 0.60]]
const ESPERA_FIN: float = 1.0          ## s sin zancadas antes de liberarse
const OSCURECE: float = 0.80           ## cuánto más pardo que el polvo de la jugadora

var zancadas: int = 0
var _quieto: float = 0.0
var _manchas: NaturalezaManchas = null


static func color_polvo() -> Color:
	var c: Color = Caminar3D.POLVO_PASO_COLOR
	return Color(c.r, c.g, c.b).lerp(Color(0.22, 0.15, 0.11), OSCURECE)


static func soltar(en: Node, pos: Vector3, dir: Vector3) -> PolvoPasos:
	var p: PolvoPasos = en.get_node_or_null("PolvoPasos") as PolvoPasos
	if p == null or p.is_queued_for_deletion():
		p = PolvoPasos.new()
		p.name = "PolvoPasos"
		en.add_child(p)
	p._zancada(pos, dir)
	return p


func _ready() -> void:
	_montar()


func _montar() -> void:
	if _manchas != null:
		return
	_manchas = NaturalezaManchas.new()
	_manchas.name = "Polvo"
	add_child(_manchas)
	_manchas.montar(48, 0.0, 0.45)


func _zancada(pos: Vector3, dir: Vector3) -> void:
	_montar()
	zancadas += 1
	_quieto = 0.0
	var atras := Vector3(-dir.x, 0.0, -dir.z)
	atras = atras.normalized() if atras.length() > 0.01 else Vector3(0, 0, -1)
	var lado := Vector3(-atras.z, 0, atras.x)
	var col: Color = color_polvo()
	for i in N_BOCANADAS:
		var r: Array = RACIMO[i % RACIMO.size()]
		var p: Vector3 = pos + atras * float(r[0]) + lado * (float(r[1]) + randf_range(-0.015, 0.015)) + Vector3(0, float(r[2]), 0)
		var v: Vector3 = atras * randf_range(0.10, 0.22) + Vector3(0, randf_range(0.05, 0.12), 0)
		_manchas.emitir(p, v, VIDA * randf_range(0.9, 1.1), TAM.x * float(r[3]), TAM.y * float(r[3]), col.lightened(0.08), col.darkened(0.12), 0.94)


func _process(delta: float) -> void:
	_quieto += delta
	if _quieto >= ESPERA_FIN and _manchas.vivas() == 0:
		queue_free()


func estado() -> Dictionary:
	return {"zancadas": zancadas, "vivas": _manchas.vivas() if _manchas != null else 0}
