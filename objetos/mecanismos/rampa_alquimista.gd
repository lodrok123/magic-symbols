extends RefCounted

const Catalogo = preload("res://nucleo/materiales/catalogo.gd")
const META := 6.5
var x := 0.0
var v := 0.0
var suelo := "piedra"
var resina := false
var mojado := false
var hielo := false
var unido := false
var calor := 0.0

func calentar() -> void:
	calor = minf(1,calor+0.6)
	hielo = false
	mojado = false
	if calor>=1 or not resina:
		unido = false
	if calor>=1:
		resina = false

func enfriar() -> void:
	calor = 0
	if mojado:
		hielo = true
		unido = true
		v = 0
	else:
		suelo = "hielo"

func paso(dt: float) -> void:
	if unido:
		v = 0
		return
	var datos := Catalogo.contacto("madera","piedra",0.0,suelo=="hielo")
	var factor := 0.15 if suelo=="aceite" else (2.6 if suelo=="barro" else 1.0)
	var normal := 9.4
	var pendiente := 2.8
	if v<=0 and pendiente<=normal*float(datos.estatica)*factor:
		return
	v = clampf(v+(pendiente-normal*float(datos.dinamica)*factor)*dt,0,4)
	var anterior := x
	x = minf(10,x+v*dt)
	if resina and anterior<=META and x>=META and v<=5.0*(1.0-calor):
		x = META
		unido = true
		v = 0
	if x>=10:
		v = 0

func placa() -> bool:
	return absf(x-META)<0.6 and v<0.05

