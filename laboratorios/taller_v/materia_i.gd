extends RefCounted
## Perfiles complementarios del laboratorio. El catálogo del juego se conserva.
const EstadoBase=preload("res://nucleo/materiales/estado_material.gd")
const Inventario=preload("res://nucleo/materiales/inventario_elemental.gd")
const PERFILES={
 "cuerda":"tela","madera húmeda":"madera","agua":"metal","arena":"piedra",
 "barro":"piedra","aceite":"metal","gas":"metal"}
var firme:=false
var tipo:String
var base
var fluido=Inventario.new()
var integridad:=100.0
var presion:=0.0
var recorrido:=0.0
var velocidad:=0.0
var movil:=false
var tension:=0.0
var activa:=false
var hollin:=false
var ultimo:="intacto"
var quemado:=0.0
var consumo:=24.

func _init(nombre:String,riel:=false):
	tipo=nombre
	movil=riel
	base=EstadoBase.new(PERFILES.get(nombre,nombre),0.032)
	if tipo in ["madera húmeda","barro"]:base.humedad=1.0
	if tipo=="cuerda":tension=1.0
	fluido.baba=0
	fluido.agua=2 if tipo=="agua" else 0
	fluido.capacidad=8

func masa()->float:
	if tipo in ["arena","barro"]:return 48+18*base.humedad
	if tipo=='gas':return 1.2
	if tipo=='aceite':return 24.0
	if tipo=='agua':return 12.0+fluido.agua+fluido.vapor
	return base.masa()+fluido.agua

func datos()->Dictionary:
	return {"tipo":tipo,"kg":snappedf(masa(),0.1),"humedad":base.humedad,"temperatura":snappedf(base.temperatura,0.1),"integridad":int(ceil(integridad)),"arde":base.ardiendo,"agua":fluido.agua,"vapor":fluido.vapor,"presion":presion,"riel":recorrido,"tension":tension}

func golpe(fuente)->String:
	if integridad<=0:return "agotado"
	var m:=Materia.de(fuente)
	var calor:=Materia.calienta(m)
	var agua:=Materia.riega(m)
	var viento:=Materia.sopla(m)
	var roca:=Materia.golpea(m)
	var r:=""
	if calor and base.ardiendo:
		ultimo="aviva"
		integridad=maxf(1,integridad-12)
		return ultimo
	if tipo=="hielo":
		if agua:
			base.humedad=minf(1.,base.humedad+.5)
			r="protege"
		elif calor and base.humedad>0:
			base.humedad-=.5
			r="seca"
		elif calor:
			integridad-=50
			fluido.agua+=1
			r="deshielo"
		elif roca:
			integridad-=25
			r="fractura"
	elif tipo=="agua":
		if agua:
			var antes:float=fluido.agua
			fluido.agua=minf(8-fluido.vapor,antes+2)
			r="llena" if fluido.agua>antes else "rebosa"
		elif calor and fluido.evaporar(2)>0:
			base.temperatura=105
			presion=fluido.vapor/8.0
			r="vapor"
		elif viento and fluido.vapor>0:
			fluido.vapor=0
			presion=0
			r="ventila"
	elif tipo in ["arena","barro"]:
		if firme:r="presa firme"
		elif agua:
			tipo="barro"
			base.humedad=1
			r="forma barro"
		elif tipo=="barro" and (calor or roca):
			firme=true
			base.humedad=0. if calor else .5
			r="cocido" if calor else "compactado"
		elif viento and base.humedad>0:
			base.humedad-=0.5
			if base.humedad<=0:tipo="arena"
			r="seca"
		elif viento and tipo=="arena":
			integridad-=25
			r="dispersa"
		elif roca:r="compacta";base.volumen*=0.85
	elif tipo in ["aceite","gas"]:
		if calor:
			base.ardiendo=true
			r="prende"
		elif viento and tipo=="gas":
			integridad=0
			r="dispersa"
		elif agua and tipo=="aceite":r="flota"
	else:
		var caliente:bool=base.temperatura>=90
		r=base.aplicar(fuente)
		if calor:
			base.temperatura=minf(300,base.temperatura+45*base.transferencia())
			hollin=tipo=="piedra"
		if agua:
			base.temperatura=20
			if caliente and r!='apaga':r="vapor"
		if roca:
			integridad-={"cristal":55,"piedra":26,"metal":8,"cuerda":40}.get(tipo,34)
			r="fractura" if tipo in ["cristal","piedra"] else "golpe"
		if base.fundido:integridad=0
		if tipo=="cuerda":tension=maxf(0,integridad/100)
	if movil and (viento or roca or Materia.empuja(m)):
		var mu:float=base.contacto("piedra").dinamica
		velocidad+=minf(7.5,160.0/masa())/(1+mu)
		r="empuja"
	integridad=maxf(0,integridad)
	if integridad<=0:
		base.ardiendo=false
		if r not in ["funde","dispersa","deshielo"]:r="rotura"
	ultimo=r if r!="" else "resiste"
	activa=true
	return ultimo

func avanzar(dt:float)->String:
	if not activa:return ""
	if velocidad>0:
		recorrido=minf(3.6,recorrido+velocidad*dt)
		velocidad=move_toward(velocidad,0,dt*6*float(base.contacto("piedra").dinamica))
		if recorrido>=3.6:velocidad=0
	if base.ardiendo:
		quemado+=dt
		base.temperatura=180
		integridad=maxf(0,integridad-dt*float({"gas":165,"cuerda":43,"aceite":consumo,"vegetal":36}.get(tipo,20)))
		if tipo=="cuerda":tension=integridad/100
		if tipo=="madera":hollin=true
		if integridad<=0:
			base.ardiendo=false
			ultimo="rotura"
			return ultimo
	elif base.temperatura>20:base.temperatura=move_toward(base.temperatura,20,dt*5)
	if fluido.vapor>0:
		fluido.vapor=maxf(0,fluido.vapor-dt*0.12)
		presion=fluido.vapor/8
	activa=base.ardiendo or velocidad>0 or base.temperatura>20 or fluido.vapor>0
	return ""
