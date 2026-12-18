extends "res://herramientas/fisica_pc2/ensayo.gd"

const Banco = preload("res://objetos/mecanismos/fundicion.gd")
const Sala = preload("res://laboratorios/la_fundicion.gd")
const Escena = preload("res://laboratorios/LaFundicion.tscn")
const Montana = preload("res://laboratorios/la_montana.gd")

func esperar(b: Banco, segundos: int) -> void:
	for i in range(hz*segundos):
		b.avanzar(1.0/hz)

func energia(b: Banco) -> float:
	var total := 0.0
	for p in b.red.piezas:
		total += p.capacidad()*p.temperatura
	return total

func ejecutar() -> void:
	var b := Banco.new("metal")
	b.red.exterior = false
	b.emisor.temperatura = 100
	b.separar()
	var inicio := energia(b)
	esperar(b,1)
	medir("U01 Transferencia",b.puente.temperatura,"C",b.puente.temperatura>50 and b.emisor.temperatura<100)
	medir("U02 Aislamiento",b.bobina.temperatura,"C",is_equal_approx(b.bobina.temperatura,20))
	var error := absf(energia(b)-inicio)
	medir("U03 Balance termico",error,"u",error<0.00001)
	b = Banco.new()
	b.aplicar(Banco.FUEGO)
	esperar(b,12)
	medir("U04 Ignicion",b.puente.temperatura,"C",b.puente.ardiendo and b.puente.temperatura>=145)
	b.aplicar(Banco.AGUA)
	medir("U05 Apagado",b.puente.temperatura,"C",not b.puente.ardiendo and b.puente.humedad>0 and b.puente.temperatura<=25)
	b = Banco.new("hielo")
	b.aplicar(Banco.FUEGO)
	esperar(b,2)
	medir("U06 Fusion",b.puente.temperatura,"C",b.puente.fundido and not b.puente.conductor())
	b = Banco.new()
	b.aplicar(Banco.RAYO)
	medir("U07 Aislante seco",b.red.fuentes.size(),"fuentes",b.emisor.electrificada and not b.bobina.electrificada)
	b.aplicar(Banco.AGUA)
	medir("U08 Pelicula conductora",b.puente.humedad,"fraccion",b.bobina.electrificada)
	b.aplicar(Banco.HIELO)
	medir("U09 Corte por hielo",b.puente.temperatura,"C",b.puente.helado and not b.bobina.electrificada)
	b = Banco.new("metal")
	b.aplicar(Banco.RAYO)
	b.separar()
	medir("U10 Desconexion",b.red.enlaces.size(),"enlaces",not b.bobina.electrificada and b.puente.electrificada)
	b.separar()
	b.red.conectar(0,2)
	b.red.conectar(2,0)
	b.red.resolver_corriente()
	medir("U11 Ciclo sin duplicados",b.red.enlaces.size(),"enlaces",b.red.enlaces.size()==3 and b.bobina.electrificada)
	b.aplicar(Banco.RAYO)
	medir("U12 Corte de fuente",b.red.fuentes.size(),"fuentes",not b.emisor.electrificada and not b.bobina.electrificada and not b.puente.electrificada)
	var cerca := b.carro.fuerza_magnetica(0.5,1)
	medir("U13 Alcance",cerca,"N",cerca>b.carro.fuerza_magnetica(2,1) and cerca<=90)
	var aislante := Banco.EstadoMaterial.new("piedra")
	var pista := Montana.new()
	root.add_child(pista)
	pista.set_physics_process(false)
	pista.accion(11)
	var quieta := not pista.pistas[1].libre
	for i in range(Materia.MATERIALES.find("metal")):
		pista.accion(0)
	pista.accion(11)
	medir("U14 Selectividad",pista.pistas[1].v,"m/s",aislante.fuerza_magnetica(1,1)==0 and quieta and pista.pistas[1].v>0 and pista.pistas[0].v==0)
	medir("U15 Inversion",b.carro.fuerza_magnetica(0.5,-1),"N",is_equal_approx(b.carro.fuerza_magnetica(0.5,-1),-cerca))
	b.aplicar(Banco.RAYO)
	esperar(b,4)
	medir("U16 Atraccion",b.x,"m",b.x==Banco.RECORRIDO and b.puerta==1)
	b.polaridad = -1
	esperar(b,3)
	medir("U17 Repulsion",b.x,"m",b.x==0 and b.puerta==0)
	b.polaridad = 1
	esperar(b,4)
	b.aplicar(Banco.RAYO)
	esperar(b,8)
	medir("U18 Retorno",b.x,"m",b.x<0.1 and b.puerta==0)
	b = Banco.new()
	b.red.cambiar_clima(1)
	b.puente.cubierta = true
	esperar(b,2)
	medir("U19 Techo",b.puente.humedad,"fraccion",b.puente.humedad==0 and b.emisor.humedad==1)
	b.puente.cubierta = false
	esperar(b,2)
	pista.accion(9)
	pista.accion(10)
	for i in range(2*hz):
		pista._physics_process(1.0/hz)
	medir("U20 Lluvia",b.puente.humedad,"fraccion",b.puente.humedad==1 and b.puente.conductor() and pista.pistas[1].pieza.humedad==1 and pista.pistas[0].pieza.humedad==0)
	pista.free()
	b.red.cambiar_clima(2)
	esperar(b,6)
	medir("U21 Helada",b.puente.temperatura,"C",b.puente.helado and not b.puente.conductor())
	b.red.cambiar_clima(3)
	esperar(b,9)
	medir("U22 Secado al viento",b.puente.humedad,"fraccion",not b.puente.helado and b.puente.humedad==0 and not b.puente.conductor())
	var sala: Sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	sala.accion(0)
	sala.accion(4)
	for i in range(5*hz):
		sala._physics_process(1.0/hz)
	medir("U23 Lluvia a compuerta",sala.banco.puerta,"fraccion",sala.banco.puerta==1 and sala.banco.bobina.electrificada)
	sala.accion(10)
	medir("U24 Reinicio",sala.banco.x,"m",sala.banco.x==0 and sala.banco.puerta==0 and sala.banco.red.fuentes.is_empty() and sala.banco.red.clima==0 and sala.banco.puente.humedad==0)
	sala.free()
