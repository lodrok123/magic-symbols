extends RefCounted

## Contactos declarados por la sala. Un enlace transmite calor en ambos
## sentidos y transporta señal si las dos superficies son conductoras.
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const Aire = preload("res://mundo/aire_compartido.gd")
const CLIMAS := ["Templado","Lluvia","Helada","Sol y viento"]
const AMBIENTE := [20.0,12.0,-18.0,38.0]
const VIENTO := [0.0,2.0,1.0,6.0]
var aire := Aire.new()
var clima := 0
var piezas: Array[EstadoMaterial] = []
var enlaces: Array[Vector2i] = []
var fuentes: Array[int] = []
var intercambio := PackedFloat64Array()
var exterior := true

func _init() -> void:
	cambiar_clima(0)

func cambiar_clima(indice: int) -> void:
	clima = posmod(indice, CLIMAS.size())
	aire.definir(Vector3.RIGHT * float(VIENTO[clima]))

func agregar(pieza: EstadoMaterial) -> int:
	if pieza.id.is_empty() or pieza.volumen <= 0 or pieza in piezas:
		return -1
	piezas.append(pieza)
	intercambio.append(0)
	return piezas.size()-1

func conectar(a: int, b: int, activo: bool = true) -> void:
	if a == b or mini(a,b)<0 or maxi(a,b)>=piezas.size():
		return
	var par := Vector2i(mini(a,b),maxi(a,b))
	if activo and par not in enlaces:
		enlaces.append(par)
	elif not activo:
		enlaces.erase(par)

func resolver_corriente() -> void:
	var cola: Array[int] = []
	for p in piezas:
		p.electrificada = false
	for i in fuentes:
		if i>=0 and i<piezas.size() and piezas[i].conductor() and not piezas[i].electrificada:
			piezas[i].electrificada = true
			cola.append(i)
	var k := 0
	while k<cola.size():
		var i := cola[k]
		k += 1
		for e in enlaces:
			if e.x != i and e.y != i:
				continue
			var j := e.y if i == e.x else e.x
			if not piezas[j].electrificada and piezas[j].conductor():
				piezas[j].electrificada = true
				cola.append(j)

func avanzar(dt: float) -> void:
	if not is_finite(dt) or dt<=0:
		return
	var pendiente := dt
	while pendiente>0.0000001:
		var h := minf(pendiente,1.0/120.0)
		_paso(h)
		pendiente -= h
	resolver_corriente()

func _paso(dt: float) -> void:
	intercambio.fill(0.0)
	for e in enlaces:
		var a := piezas[e.x]
		var b := piezas[e.y]
		if a.fundido or b.fundido:
			continue
		var tasa := minf(a.transferencia(),b.transferencia())
		var q := (a.temperatura-b.temperatura)*minf(a.capacidad(),b.capacidad())*tasa*dt
		intercambio[e.x] -= q
		intercambio[e.y] += q
	for i in range(piezas.size()):
		var p := piezas[i]
		if p.fundido:
			continue
		p.temperatura += intercambio[i]/p.capacidad()
		if exterior:
			var viento := aire.velocidad(p.posicion_ambiente).length()
			var lluvia := clima==1 and not p.cubierta
			var tasa := 0.18 + viento*0.035 + (0.65 if lluvia else 0.0)
			p.temperatura = lerpf(p.temperatura,float(AMBIENTE[clima]),1.0-exp(-tasa*dt))
			if lluvia:
				p.humedad = minf(1,p.humedad+0.65*dt)
				p.ardiendo = false
			elif not p.helado:
				p.humedad = maxf(0,p.humedad-dt*(0.012+0.045*viento))
		if p.temperatura>=60:
			p.humedad = maxf(0,p.humedad-0.8*dt)
		if p.temperatura<=0 and p.humedad>0:
			p.helado = true
		elif p.temperatura>=3:
			p.helado = false
		if p.id=="hielo" and p.temperatura>0:
			p.fundido = true
		if p.humedad>0 or p.helado:
			p.ardiendo = false
		elif p.temperatura>=145 and EstadoMaterial.Catalogo.DATOS[p.id].arde:
			p.ardiendo = true
		if p.ardiendo:
			p.temperatura = move_toward(p.temperatura,210,90*dt)
