extends "res://herramientas/fisica_pc2/ensayo.gd"

const Banco = preload("res://objetos/mecanismos/deposito_elemental.gd")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const C := Vector2i(1,1)
var b: Banco
var caso := ""
var controles := 0
var senales := 0
var sala: Node

func comprobar(texto: String, ok: bool) -> void:
	controles += 1
	print(("OK " if ok else "FALLO ") + caso + " " + texto)
	if not ok:
		fallos += 1

func ejecutar() -> void:
	caso = OS.get_environment("MS_Q")
	Terreno3D.cargar_datos(PackedStringArray(["...","...","..."]),{})
	if caso in ["Q04","Q05","Q06","Q07","Q08"]:
		if caso == "Q08":
			var escena := load("res://laboratorios/DepositoCuatroElementos.tscn") as PackedScene
			sala = escena.instantiate()
			root.add_child(sala)
			b = sala.get("banco")
		else:
			b = Banco.new()
			root.add_child(b)
		b.set_physics_process(false)
		b.cambio.connect(func(abierta: bool):
			if abierta:
				senales += 1
		)
	match caso:
		"Q01": red(false)
		"Q02": red(true)
		"Q03": cuerda()
		"Q04": umbrales()
		"Q05": fases()
		"Q06": condensacion()
		"Q07": visibilidad()
		"Q08": persistencia()
		_: comprobar("Identificador de prueba",false)
	if sala != null:
		sala.free()
	elif b != null:
		b.free()
	Terreno3D.agua_sim = null
	Terreno3D.olvidar_datos()
	medir(caso,controles,"controles",controles>0 and fallos==0)

func red(puente: bool) -> void:
	var a := RefCounted.new()
	var otro := RefCounted.new()
	if puente:
		Terreno3D.cargar_datos(PackedStringArray(["...",".b.","..."]),{})
		var sim := AguaSim3D.new()
		sim.configurar(3,3,3,2.3,func(_c): return 0.0,func(_c): return false)
		sim.llenar_casilla(C,0.8)
		Terreno3D.agua_sim = sim
		comprobar("El agua bajo el puente conduce",Terreno3D.conduce(C))
		Terreno3D.poner_helada(C,true)
	comprobar("Sin aportes no conduce",not Terreno3D.conduce(C))
	for par in [[a,otro],[otro,a]]:
		NexoRayo3D.poner_conductor(C,true,par[0])
		NexoRayo3D.poner_conductor(C,true,par[1])
		NexoRayo3D.poner_conductor(C,true,par[1])
		NexoRayo3D.poner_conductor(C,false,par[0])
		NexoRayo3D.poner_conductor(C,false,par[0])
		comprobar("La segunda fuente sigue activa",Terreno3D.conduce(C))
		NexoRayo3D.poner_conductor(C,false,par[1])
		comprobar("La baja final restaura el estado",not Terreno3D.conduce(C))
	if puente:
		Terreno3D.poner_helada(C,false)
		comprobar("Deshielo sin fuentes artificiales",Terreno3D.conduce(C))

func cuerda() -> void:
	var c := Cuerda3D.new()
	var vecina := Cuerda3D.new()
	c.mojable = true
	vecina.position = Vector3(3,0,0)
	root.add_child(c)
	root.add_child(vecina)
	comprobar("Seca acepta agua y calor",c.spell_reacts(AGUA) and c.spell_reacts(FUEGO))
	c.on_spell_hit(AGUA)
	comprobar("Mojada no admite contagio",not c.can_burn() and c.spell_reacts(FUEGO))
	c.ignite()
	comprobar("No prende por contacto húmedo",not c.is_lit)
	c.on_spell_hit(FUEGO)
	comprobar("Primer calor seca",c.can_burn() and not c.is_lit)
	comprobar("El hielo está previsto",c.spell_reacts(HIELO))
	c.on_spell_hit(HIELO)
	comprobar("La escarcha permite arder",c._escarcha_s>0 and c.spell_reacts(FUEGO))
	c.on_spell_hit(FUEGO)
	c._process(0.1)
	comprobar("Arde sin romper el soporte ni prender la vecina",c.is_lit and not c.rota_ya and not vecina.is_lit)
	comprobar("El agua está prevista al arder",c.spell_reacts(AGUA))
	c.on_spell_hit(AGUA)
	comprobar("Apagada y húmeda",not c.is_lit and c.humedad_s>0)
	c.free()
	vecina.free()

func umbrales() -> void:
	for volumen in [0.22,0.24,0.26]:
		b.reiniciar()
		b.sistema.posicion = 0.75
		b.circuito.receptor = volumen
		b.circuito.deposito -= volumen
		b.actualizar(0.1)
		var esperado := signf(float(volumen)-0.24)
		comprobar("Sentido inicial con %.2f" % volumen,signf(b.sistema.velocidad)==esperado)
		comprobar("El inicio del movimiento no abre la reja",not b.abierto and absf(b.balance())<0.00001)

func llenar() -> void:
	b.accionar("agua")
	for i in range(120):
		b.actualizar(0.1)
	comprobar("Entrada hidráulica y apertura",b.abierto and b.circuito.receptor>0.256)
	b.accionar("hielo")
	b.accionar("desague")
	b.actualizar(0.2)

func fases() -> void:
	llenar()
	var masa: float = b.sistema.masa_a
	var hielo: float = b.circuito.hielo
	b.actualizar(1.0)
	comprobar("Hielo sin fuga",hielo>0 and is_equal_approx(hielo,b.circuito.receptor) and is_equal_approx(masa,b.sistema.masa_a))
	b.accionar("desague")
	b.accionar("fuego")
	comprobar("Primero funde",b.circuito.hielo==0 and b.gas.total()==0 and is_equal_approx(b.circuito.receptor,hielo))
	b.accionar("fuego")
	b.actualizar(3.0)
	comprobar("Evapora, aligera y baja la reja",b.gas.total()>0 and b.sistema.masa_a<masa and not b.abierto)
	comprobar("Balance de fases",absf(b.balance())<0.00001)

func soplar() -> void:
	b.accionar("viento")
	for paso in range(110):
		b.actualizar(1.0/60)

func condensacion() -> void:
	b.condensado = 0.115
	b.circuito.deposito -= 0.295
	b.circuito.receptor = 0.18
	b.accionar("fuego")
	b.accionar("condensar")
	comprobar("No recoge gas distante",is_equal_approx(b.condensado,0.115))
	soplar()
	var antes: float = b.gas.total()
	b.accionar("condensar")
	comprobar("Recoge solo los 5 L libres",absf(b.condensado-0.12)<0.00001)
	comprobar("El exceso sigue en la nube",b.gas.total()>0 and absf(antes-b.gas.total()-0.005)<0.00001)
	comprobar("Balance tras viento y frío",absf(b.balance())<0.00001)

func visibilidad() -> void:
	var a := Vector3(1.575,1.575,-2)
	var fin := Vector3(1.575,1.575,2)
	var suelo := [Vector2i(1,0)]
	comprobar("Sin gas ni suelo, las partículas no dan cobertura",CoberturaVapor.cobertura_emision(a,fin,[],1,null)==0)
	var base := CoberturaVapor.cobertura_emision(a,fin,suelo,1,null)
	comprobar("Una casilla completa",is_equal_approx(base,1))
	b.gas.anadir(Vector3(1.575,1.575,0),0.015)
	var gas := CoberturaVapor.cobertura_emision(a,fin,[],1,b.gas)
	comprobar("El gas corta la vista",gas>=1)
	comprobar("La misma emisión no se suma",is_equal_approx(CoberturaVapor.cobertura_emision(a,fin,suelo,1,b.gas),maxf(base,gas)))
	comprobar("Por encima se ve",CoberturaVapor.cobertura_emision(a+Vector3.UP,fin+Vector3.UP,[],1,b.gas)==0)

func persistencia() -> void:
	var peor := 0.0
	for ciclo in range(20):
		b.reiniciar()
		llenar()
		b.accionar("desague")
		b.accionar("fuego")
		b.accionar("fuego")
		b.accionar("viento")
		b.actualizar(0.15)
		var anterior := b.balance()
		sala.call("_accion","guardar")
		b.reiniciar()
		sala.call("_accion","cargar")
		comprobar("Restaura el estado intermedio",b.fase==2 and b.gas.total()>0 and absf(b.balance()-anterior)<0.00001)
		for paso in range(180):
			b.actualizar(1.0/60)
		b.accionar("condensar")
		b.actualizar(0.1)
		peor = maxf(peor,absf(b.balance()))
		comprobar("Un solo evento de apertura",senales==ciclo+1 and b.aperturas==1)
		comprobar("Resuelto tras restaurar",b.fase==4)
	comprobar("Balance máximo en veinte ciclos",peor<0.00001)
