extends Node3D

## Bisagra en la orilla izquierda. El ángulo se integra con aceleración
## limitada. La red solo recibe cambios al conseguir o perder el apoyo.
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const MAXIMO := 1.18
const ASIENTO := 0.25
var celdas: Array[Vector2i] = []
var solicitado := false
var transitable := false
var esperando := false
var angulo := MAXIMO
var omega := 0.0
var estable := 0.0
var longitud := 0.0
var ancho := 0.0
var nivel := 0.0
var cambios := 0

func montar(inicio: Vector2i, tramos: int) -> void:
	nivel = Terreno3D.alto_suelo
	var lado := Terreno3D.casilla
	longitud = tramos*lado
	ancho = lado
	position = Terreno3D.centro_de(inicio,nivel)-Vector3.RIGHT*lado*0.5
	for i in range(tramos):
		celdas.append(inicio+Vector2i(i,0))
	var madera := Geo.material(Color("ae7646"))
	var metal := Geo.material(Color("d2a561"),true)
	for i in range(tramos*4):
		Geo.caja(self,Vector3(lado*0.25-0.035,0.17,ancho),Vector3((i+0.5)*lado/4,-0.085,0),madera)
	for signo in [-1,1]:
		Geo.caja(self,Vector3(longitud,0.25,0.11),Vector3(longitud/2,-0.09,signo*ancho*0.46),metal)
	Geo.tubo(self,Vector3(0,0,-ancho*0.57),Vector3(0,0,ancho*0.57),0.16,metal)
	rotation.z = angulo

func sobre(p: Vector3, margen: float = 0.0) -> bool:
	return p.x>=position.x-margen and p.x<=position.x+longitud+margen and absf(p.z-position.z)<=ancho*0.5+margen

func avanzar(dt: float, ocupantes: Array) -> void:
	esperando = false
	if not solicitado and transitable:
		for p: Vector3 in ocupantes:
			if sobre(p,0.24) and p.y>=nivel-0.12:
				esperando = true
				return
	if not solicitado:
		_publicar(false)
	var objetivo := 0.0 if solicitado else MAXIMO
	var restante := dt
	while restante>0.0000001:
		var h := minf(restante,1.0/120)
		restante -= h
		var distancia := objetivo-angulo
		var deseada := signf(distancia)*minf(1.2,sqrt(6.0*absf(distancia)))
		omega = move_toward(omega,deseada,3.0*h)
		if absf(distancia)<=absf(omega*h)+0.000001 and distancia*omega>=0:
			angulo = objetivo
			omega = 0.0
		else:
			angulo = clampf(angulo+omega*h,0,MAXIMO)
		estable = estable+h if solicitado and angulo==0 and omega==0 else 0.0
	rotation.z = angulo
	var izq := celdas[0] - Vector2i.RIGHT
	var der := celdas[-1] + Vector2i.RIGHT
	var alineado := absf(Terreno3D.y_pies(izq)-nivel)<0.1 and absf(Terreno3D.y_pies(der)-nivel)<0.1
	_publicar(solicitado and estable>=ASIENTO and alineado and ancho>=Terreno3D.casilla)

func _publicar(valor: bool) -> void:
	if transitable==valor:
		return
	transitable = valor
	cambios += 1
	for c in celdas:
		if valor:
			Terreno3D.y_puentes[c] = nivel
		else:
			Terreno3D.y_puentes.erase(c)
		Terreno3D.poner_letra(c,"b" if valor else "~")

func _exit_tree() -> void:
	_publicar(false)
