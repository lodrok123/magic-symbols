extends "res://herramientas/fisica_pc2/ensayo.gd"

const Sala = preload("res://laboratorios/la_montana.gd")
const Escena = preload("res://laboratorios/LaMontana.tscn")
const Pista = preload("res://objetos/mecanismos/pista_montana.gd")
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const Catalogo = preload("res://nucleo/materiales/catalogo.gd")
const RAYO = preload("res://nucleo/lightning_rune.tres")

func ejecutar() -> void:
	var perfiles := 0
	for id in Catalogo.IDS:
		var f := Catalogo.ficha(id)
		if f.densidad>0 and f.estatica>=f.dinamica and f.dinamica>=0 and f.rodadura>=0 and f.restitucion>=0 and f.restitucion<=1 and f.absorcion>=0:
			perfiles += 1
	medir("M01 Perfiles",perfiles,"perfiles",perfiles==7 and Catalogo.DATOS.size()==7)
	var raro := EstadoMaterial.new("desconocido")
	medir("M02 Material desconocido",raro.masa(),"kg",raro.masa()==0 and raro.contacto("metal").is_empty() and raro.aplicar(Sala.FUEGO)=="")
	var copia := Catalogo.ficha("madera")
	copia.densidad = 0
	var madera := EstadoMaterial.new("madera",1)
	medir("M03 Copia independiente",madera.masa(),"kg",is_equal_approx(madera.masa(),700))
	for i in range(3):
		madera.aplicar(Sala.AGUA)
	medir("M04 Saturacion",madera.masa(),"kg",madera.humedad==1 and is_equal_approx(madera.masa(),945))
	var metal := EstadoMaterial.new("metal",1)
	metal.aplicar(Sala.AGUA)
	medir("M05 Pelicula sin absorcion",metal.masa(),"kg",metal.humedad>0 and is_equal_approx(metal.masa(),7800))
	madera.aplicar(Sala.HIELO)
	medir("M06 Congelacion",madera.masa(),"kg",madera.helado and is_equal_approx(madera.masa(),945))
	madera.aplicar(Sala.FUEGO)
	medir("M07 Deshielo",madera.humedad,"fraccion",not madera.helado and madera.humedad==1 and not madera.ardiendo)
	var ciclo := true
	for esperado in ["seca","seca","prende","apaga"]:
		var cambio := madera.aplicar(Sala.AGUA if esperado=="apaga" else Sala.FUEGO)
		ciclo = ciclo and cambio==esperado
	medir("M08 Secado y combustion",madera.humedad,"fraccion",ciclo and not madera.ardiendo and madera.humedad==0.5)
	var rayo := Materia.de(RAYO)
	var conduce := Materia.reaccion(rayo,"metal")=="conduce"
	medir("M09 Conduccion",1 if conduce else 0,"booleano",conduce and Materia.reaccion(rayo,"piedra")!="conduce")
	var par := Catalogo.contacto("madera","piedra")
	medir("M10 Contacto simetrico",par.estatica,"coef",par==Catalogo.contacto("piedra","madera") and par.estatica>madera.contacto("piedra").estatica)
	var sala: Sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	sala.set_process(false)
	for boton in [3,3,4,6]:
		sala.accion(boton)
	for i in range(5*hz):
		sala._physics_process(1.0/hz)
	var seco := sala.pistas[0]
	var frio := sala.pistas[1]
	medir("M11 Adherencia",seco.s,"m",seco.libre and seco.s==0 and seco.pieza.humedad==0)
	medir("M12 Meta helada",frio.carro-Pista.TOPE,"m",frio.resuelto() and frio.impulso>0 and frio.contactos>0 and frio.carro<=Pista.FIN)
	sala.accion(9)
	medir("M13 Reinicio",sala.pistas[1].s,"m",sala.pistas[1].s==0 and not sala.pistas[1].libre and sala.pistas[1].pieza.humedad==0 and sala.pistas[1].carro==Pista.TOPE)
	sala.free()
	var bola := Pista.new("madera",26,true)
	var hielo := Pista.new("madera",38,true)
	hielo.aplicar(Sala.HIELO)
	bola.libre = true
	hielo.libre = true
	for i in range(hz):
		bola.avanzar(1.0/hz)
		hielo.avanzar(1.0/hz)
	var error := absf(bola.v-bola.omega*Pista.RADIO)
	medir("M14 Rodadura",error,"m/s",bola.v>0 and error<0.002)
	var patina := hielo.v-hielo.omega*Pista.RADIO
	medir("M15 Deslizamiento",patina,"m/s",hielo.pieza.helado and patina>0.1)
	var ligero := Pista.new("madera",0)
	var pesado := Pista.new("metal",0)
	ligero.empujar(180)
	pesado.empujar(180)
	medir("M16 Impulso comun",ligero.v,"m/s",ligero.v>pesado.v and is_equal_approx(pesado.v*pesado.pieza.masa(),180))
	for i in range(hz):
		ligero.avanzar(1.0/hz)
	medir("M17 Frenado",ligero.s,"m",ligero.s>0 and ligero.v==0)
	var paso := 1.0/240
	ligero.s = Pista.TOPE-Pista.RADIO-0.301
	ligero.v = 3
	var masa := ligero.pieza.masa()
	var antes := masa*(3-Pista.G*float(ligero.rozamiento.dinamica)*paso)
	ligero.avanzar(paso)
	var residual := absf(antes-masa*ligero.v-Pista.MASA_CARRO*ligero.velocidad_carro)
	medir("M18 Momento del choque",residual,"N s",ligero.contactos==1 and ligero.impulso>0 and residual<0.001)
