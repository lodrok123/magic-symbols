extends RefCounted

const Cronica = preload("res://magia/cronica_temporal.gd")
const Soporte = preload("res://nucleo/materiales/elemento_estructural.gd")
const Polea = preload("res://objetos/mecanismos/sistema_poleas.gd")
const MateriaBloque = preload("res://nucleo/materiales/estado_material.gd")
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const PASO := 1.0/Cronica.HZ
const NOMBRES := ["Losa","Puente","Rotor","Esfera","Reja","Madera","Piedra"]
const EJES := [-5.0,0.0,5.0]
const PLACA := Vector2(-2.6,-4.35)
const ALTAR := Vector2(0,-6.5)
const INICIO := Vector2(0,4.35)
var pos := INICIO
var relojes: Array[Cronica] = []
var madera := MateriaBloque.new("madera",0.07)
var piedra := MateriaBloque.new("piedra",0.025)
var soporte := Soporte.new("madera",0.04,3)
var polea := Polea.new()
var elegido := 1
var mano := -1
var carga := 0.0
var energia := 0.0
var tiempo := 0.0
var acumulado := 0.0
var lado := 1
var cruce := -1
var rescates := 0
var victoria := false
var pausa := false
var aviso := ""
var mostrar := 0.0

func _init() -> void:
	relojes.append(Cronica.new({"y":0.0,"v":0.0,"cayendo":false}))
	relojes.append(Cronica.new({"roto":false,"vida":0.6,"giro":0.0,"dano":0.0}))
	relojes.append(Cronica.new({"angulo":PI/2,"v":1.15}))
	relojes.append(Cronica.new({"x":-2.0,"v":0.0},8))
	relojes.append(Cronica.new({"y":0.0,"v":0.0,"inverso":0.0}))
	relojes.append(Cronica.new({"pos":Vector2(-2.6,4.35),"material":Cronica.capturar_material(madera)}))
	relojes.append(Cronica.new({"pos":Vector2(2.6,4.35),"material":Cronica.capturar_material(piedra)}))

func mensaje(s: String) -> void:
	aviso = s
	mostrar = 2.0

func abierto(i: int) -> bool:
	match i:
		0: return float(relojes[0].estado.y)> -0.32
		1: return not relojes[1].estado.roto
		2: return absf(sin(float(relojes[2].estado.angulo)))<0.24
	return false

func bloque(i: int) -> MateriaBloque:
	return madera if i==5 else piedra

func _coger() -> void:
	if mano>=0:
		if cruce>=0:
			mensaje("Deposita el bloque en una orilla.")
			return
		var r := relojes[mano]
		r.guardar()
		r.estado.pos = pos
		mano = -1
		mensaje("Bloque depositado.")
		return
	if elegido<5 or relojes[elegido].modo!=Cronica.NORMAL:
		mensaje("Selecciona madera (6) o piedra (7) en tiempo normal.")
		return
	if pos.distance_to(relojes[elegido].estado.pos)>1.3:
		mensaje("Acércate al bloque seleccionado.")
		return
	mano = elegido
	mensaje("Bloque en suspensión. Q lo deposita.")

func _elemento(k: int) -> void:
	if elegido<5 or relojes[elegido].modo!=Cronica.NORMAL:
		mensaje("Aplica elementos a un bloque en tiempo normal.")
		return
	var p := bloque(elegido)
	var r := relojes[elegido]
	r.guardar()
	if k==KEY_N:
		p.electrificada = p.conductor()
	else:
		var runa: RuneData = AGUA if k==KEY_C else (HIELO if k==KEY_B else FUEGO)
		p.aplicar(runa)
		p.temperatura = 18 if k==KEY_C else (-12 if k==KEY_B else 95)
		if not p.conductor():
			p.electrificada = false
	r.estado.material = Cronica.capturar_material(p)
	mensaje("Masa %.1f kg   ·   Humedad %.0f %%   ·   %.0f °C" % [p.masa(),p.humedad*100,p.temperatura])

func tecla(k: int) -> void:
	if victoria:
		return
	if k==KEY_P:
		pausa = not pausa
		return
	if pausa:
		return
	if k>=KEY_1 and k<=KEY_7:
		elegido = k-KEY_1
		mostrar = 0
		return
	var r := relojes[elegido]
	if elegido==mano and k in [KEY_T,KEY_F,KEY_G]:
		mensaje("Suelta el bloque antes de modificar su tiempo.")
		return
	match k:
		KEY_T:
			if not r.rebobinar():
				mensaje("Libera la suspensión o espera a que haya historial.")
		KEY_F:
			if not r.detener():
				mensaje("La reconstrucción ya tiene un plazo fijo.")
		KEY_G:
			if elegido not in [0,1] or not r.reconstruir():
				mensaje("Selecciona losa o puente en tiempo normal.")
		KEY_I:
			if r.modo!=Cronica.NORMAL or elegido not in [2,4]:
				mensaje("Invierte el rotor (3) o la polea (5) en tiempo normal.")
				return
			r.guardar()
			if elegido==2:
				r.estado.v = -float(r.estado.v)
			else:
				r.estado.inverso = 0.0 if r.estado.inverso>0 else Cronica.RUNA.persiste
		KEY_SPACE:
			if elegido!=3 or not r.empujar(12):
				mensaje("Selecciona la esfera con 4.")
		KEY_Q: _coger()
		KEY_C,KEY_B,KEY_V,KEY_N: _elemento(k)
		KEY_E:
			if pos.distance_to(ALTAR)<1.0 and energia>=1 and pos.y< -5.35:
				victoria = true
			else:
				mensaje("Carga el cristal, cruza la reja y pulsa E junto al altar.")

func avanzar(dt: float,dir: Vector2 = Vector2.ZERO) -> void:
	if pausa or victoria or dt<=0 or not is_finite(dt) or not dir.is_finite():
		return
	acumulado += dt
	while acumulado+0.00000001>=PASO:
		acumulado -= PASO
		_paso(dir.limit_length(1))

func _paso(dir: Vector2) -> void:
	tiempo += PASO
	mostrar = maxf(0,mostrar-PASO)
	var losa := relojes[0]
	if losa.paso() and (losa.estado.cayendo or cruce==0):
		losa.estado.cayendo = true
		losa.estado.v -= 9.81*PASO
		losa.estado.y = maxf(-4,losa.estado.y+losa.estado.v*PASO)
		if losa.estado.y<=-4:
			losa.estado.v = 0
	var puente := relojes[1]
	if puente.paso():
		puente.estado.vida -= PASO
		if puente.estado.vida<=0 and not puente.estado.roto:
			soporte.impacto(400)
			puente.estado.roto = soporte.roto
			puente.estado.dano = soporte.desgaste
		if puente.estado.roto:
			puente.estado.giro = move_toward(puente.estado.giro,1.35,PASO*2.7)
	soporte.roto = puente.estado.roto
	soporte.desgaste = puente.estado.dano
	soporte.causa = "impacto" if soporte.roto else ""
	var rotor := relojes[2]
	if rotor.paso():
		rotor.estado.angulo = wrapf(rotor.estado.angulo+rotor.estado.v*PASO,-PI,PI)
	var bola := relojes[3]
	if bola.paso():
		bola.estado.v = move_toward(bola.estado.v,0,1.4*PASO)
		bola.estado.x += bola.estado.v*PASO
		if bola.estado.x>=2:
			if bola.estado.v>=3:
				energia = 1
				mensaje("Cristal cargado por el impacto.")
			bola.estado.v = 0
			bola.estado.x = -2.0
		elif bola.estado.v==0:
			bola.estado.x = move_toward(bola.estado.x,-2,2*PASO)
	carga = 0
	for i in range(5,7):
		var r := relojes[i]
		var p := bloque(i)
		if r.paso():
			if i==mano:
				r.estado.pos = pos
		else:
			r.restaurar_material(p)
		if mano!=i and r.modo!=Cronica.REBOBINANDO and PLACA.distance_to(r.estado.pos)<0.85:
			carga += p.masa()
			if p.conductor() and p.electrificada:
				energia = 1
	var reja := relojes[4]
	if reja.paso():
		polea.posicion = reja.estado.y
		polea.velocidad = reja.estado.v
		polea.masa_a = 0.8+carga/40.0
		polea.masa_b = 2.0
		if reja.estado.inverso>0:
			var auxiliar := polea.masa_a
			polea.masa_a = polea.masa_b
			polea.masa_b = auxiliar
			reja.estado.inverso = maxf(0,reja.estado.inverso-PASO)
		polea.avanzar(PASO)
		reja.estado.y = polea.posicion
		reja.estado.v = polea.velocidad
	_mover(dir)

func _mover(dir: Vector2) -> void:
	if cruce>=0 and not abierto(cruce):
		pos.y = lado*2.65
		cruce = -1
		rescates += 1
		mensaje("El paso cedió. Has regresado a la orilla.")
		return
	var d := pos+dir*(4.4 if mano>=0 else 5.4)*PASO
	d.x = clampf(d.x,-7.2,7.2)
	d.y = clampf(d.y,-6.9,5.8)
	if d.y< -5.125:
		if pos.y>= -5.125 and (absf(d.x)>1.12 or relojes[4].estado.y<1.28):
			d.y = -5.125
		else:
			d.x = clampf(d.x,-1.12,1.12)
	if cruce>=0:
		var x := float(EJES[cruce])
		d.x = clampf(d.x,x-0.65,x+0.65)
		if absf(d.y)>=2:
			lado = int(signf(d.y))
			cruce = -1
	elif absf(d.y)<2:
		for i in range(3):
			if absf(d.x-float(EJES[i]))<=0.65 and abierto(i):
				cruce = i
				if i==0 and relojes[0].modo==Cronica.NORMAL:
					relojes[0].estado.cayendo = true
				break
		if cruce<0:
			d.y = lado*2.0
	pos = d
