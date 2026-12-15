extends RefCounted
## Depósito finito -> válvula -> tubería por gravedad -> recipiente y desagüe.
## Los paquetes conservan volumen y posición: cerrar la válvula no borra el
## agua que ya está viajando. No admite sifones, bombas ni ramales implícitos.

var puntos: PackedVector3Array = PackedVector3Array()
var largo: float = 0.0
var radio: float = 0.09
var area_deposito: float = 1.3456
var altura_deposito: Callable = Callable()  # volumen -> cota, para cuencos medidos
var fondo_deposito: float = 3.8
var volumen_inicial: float = 0.65
var deposito: float = 0.65
var capacidad_receptor: float = PI * 0.415 * 0.415 * 0.58
var receptor: float = 0.0
## El hielo ya está incluido en receptor. Solo la parte líquida puede salir.
var hielo: float = 0.0
var drenado: float = 0.0
var valvula: bool = false
var desague: bool = false
var caudal: float = 0.0
var caudal_salida: float = 0.0
var caudal_desague: float = 0.055
var paquetes: Array = []          # {volumen, desde, hasta, velocidad}
var error_montaje: String = ""


func configurar(ruta: PackedVector3Array) -> bool:
	puntos = ruta
	largo = 0.0
	error_montaje = ""
	if puntos.size() < 2:
		error_montaje = "La tubería necesita entrada y salida."
	else:
		for i in range(1, puntos.size()):
			var distancia: float = puntos[i].distance_to(puntos[i - 1])
			if distancia < 0.001:
				error_montaje = "Hay una junta sin longitud."
			if puntos[i].y > puntos[i - 1].y + 0.001:
				error_montaje = "Un conducto por gravedad no puede subir sin presión."
			largo += distancia
		if puntos[0].y > fondo_deposito + 0.001:
			error_montaje = "La entrada no está conectada al fondo del depósito."
	return error_montaje.is_empty()


func avanzar(delta: float) -> void:
	if not error_montaje.is_empty() or largo <= 0.0:
		return
	var restante: float = maxf(delta, 0.0)
	var entregado: float = 0.0
	while restante > 0.000001:
		var dt: float = minf(restante, 1.0 / 60.0)
		entregado += _paso(dt)
		restante -= dt
	caudal_salida = entregado / maxf(delta, 0.000001)


func _paso(dt: float) -> float:
	var salida: float = 0.0
	for i in range(paquetes.size() - 1, -1, -1):
		var p: Dictionary = paquetes[i]
		var avance: float = float(p.velocidad) * dt
		p.desde += avance
		p.hasta += avance
		if float(p.hasta) >= largo:
			var fraccion: float = clampf((float(p.hasta) - largo) / maxf(float(p.hasta) - float(p.desde), 0.000001), 0.0, 1.0)
			var sale: float = float(p.volumen) * fraccion
			salida += sale
			p.volumen -= sale
			p.hasta = largo
		if float(p.volumen) < 0.00000001 or float(p.desde) >= largo:
			paquetes.remove_at(i)
	# Torricelli con pérdidas por longitud. La velocidad se asigna a cada
	# paquete al entrar: también puede salir tras cerrar la válvula.
	var superficie: float = float(altura_deposito.call(deposito)) if altura_deposito.is_valid() else fondo_deposito + deposito / area_deposito
	var altura: float = superficie - puntos[-1].y
	var perdida: float = 1.0 + 0.035 * largo / (2.0 * radio) + 0.4 * float(puntos.size() - 2)
	var rapidez: float = sqrt(2.0 * 9.81 * maxf(altura, 0.0) / perdida)
	caudal = PI * radio * radio * rapidez if valvula and deposito > 0.0 else 0.0
	var entra: float = minf(deposito, caudal * dt)
	if entra > 0.0:
		deposito -= entra
		paquetes.append({"volumen": entra, "desde": 0.0, "hasta": rapidez * dt, "velocidad": rapidez})
	receptor += salida
	var rebose: float = maxf(receptor - capacidad_receptor, 0.0)
	receptor -= rebose
	drenado += rebose
	if desague:
		var fuga: float = minf(liquido(), caudal_desague * dt)
		receptor -= fuga
		drenado += fuga
	return salida


func liquido() -> float:
	return maxf(0.0, receptor - hielo)


func en_tuberia() -> float:
	var volumen: float = 0.0
	for p in paquetes:
		volumen += float(p.volumen)
	return volumen


func volumen_total() -> float:
	return deposito + receptor + en_tuberia() + drenado


func reiniciar() -> void:
	deposito = volumen_inicial
	hielo = 0.0
	receptor = 0.0
	drenado = 0.0
	caudal = 0.0
	caudal_salida = 0.0
	paquetes.clear()
	valvula = false
	desague = false


func punto(distancia: float) -> Vector3:
	if puntos.is_empty():
		return Vector3.ZERO
	var queda: float = maxf(distancia, 0.0)
	for i in range(1, puntos.size()):
		var tramo: float = puntos[i - 1].distance_to(puntos[i])
		if queda <= tramo:
			return puntos[i - 1].lerp(puntos[i], queda / maxf(tramo, 0.001))
		queda -= tramo
	return puntos[-1]
