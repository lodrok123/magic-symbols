extends RefCounted

# Coordenadas del suelo XZ. Cada tramo conserva la intensidad que recibe.
const SOL := Vector2i(5,-3)
const LUNA := Vector2i(-2,2)
const LENTE := Vector2i(3,0)
const PRISMA := Vector2i(3,-3)
var carril := false
var giro_a := false
var giro_b := false
var pantalla := false
var vapor := 0.0
var hielo := 1.0
var ultima := []
var luz := {}
var tramos: Array[Dictionary] = []

func espejo() -> Vector2i:
	return Vector2i(-2,-3 if carril else -2)

func reflejar(d: Vector2i,inclinado: bool) -> Vector2i:
	return Vector2i(-d.y,-d.x) if inclinado else Vector2i(d.y,d.x)

func trazar() -> void:
	var firma := [carril,giro_a,giro_b,pantalla,vapor]
	if firma==ultima:
		return
	ultima = firma
	luz.clear()
	tramos.clear()
	var cola := [[Vector2i(-6,0),Vector2i.RIGHT,1.0],[Vector2i(-2,0),Vector2i.DOWN,0.28]]
	var vistos := {}
	while not cola.is_empty() and tramos.size()<64:
		var r: Array = cola.pop_front()
		var p: Vector2i = r[0]
		var d: Vector2i = r[1]
		var intensidad: float = r[2]
		var clave := Vector4i(p.x,p.y,d.x,d.y)
		if vistos.has(clave) or intensidad<0.015:
			continue
		vistos[clave] = true
		var fin := p+d
		if absi(fin.x)>6 or absi(fin.y)>4:
			continue
		tramos.append({"a":p,"b":fin,"i":intensidad})
		if fin==Vector2i(1,-3):
			intensidad *= 1.0-vapor
		if fin==Vector2i(-2,1) and pantalla:
			continue
		luz[fin] = float(luz.get(fin,0.0))+intensidad
		if fin in [SOL,LUNA,LENTE]:
			continue
		if fin==PRISMA:
			cola.append([fin,Vector2i.RIGHT,intensidad*0.45])
			cola.append([fin,Vector2i.DOWN,intensidad*0.45])
			continue
		if fin==Vector2i(-2,0) or fin==espejo():
			d = reflejar(d,giro_a if fin.y==0 else giro_b)
			intensidad *= 0.92
		cola.append([fin,d,intensidad])

func potencia(p: Vector2i) -> float:
	return float(luz.get(p,0.0))

func paso(dt: float) -> void:
	trazar()
	hielo = maxf(0,hielo-potencia(LENTE)*dt*1.6)

func resuelto() -> bool:
	return potencia(SOL)>0.26 and potencia(LUNA)<0.05 and hielo<=0

