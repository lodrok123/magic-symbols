extends RefCounted
## Estados independientes de ensayo. Cada fila es capítulo, rótulo, x, y, hito y variante.
const GRUPOS := ["Terrafina","Bosque 01","Bosque 02","Puesto","Canouro","Regreso"]
const NIVELES := ["Cueva_Terrafina","Bosque01Prototipo01","BosqueProto02","PuestoLeonardo","CuevaCanouro","BosqueProto02"]
const SALAS := [
	[0, "Entrada de la mina", 9, 50, 0, ""],
	[0, "Vagoneta de la pista", 10, 43, 0, ""],
	[0, "Vagoneta del pulsador", 5, 30, 0, ""],
	[0, "Tintero de Haz", 36, 32, 0, ""],
	[0, "Raíces del Haz", 37, 30, 1, ""],
	[0, "Braseros del premio", 31, 23, 1, ""],
	[0, "Barril y muro", 24, 25, 1, ""],
	[0, "Dos braseros", 46, 27, 1, ""],
	[0, "Pista de las dos piedras", 41, 21, 1, ""],
	[0, "Cristal y receptor", 56, 19, 1, ""],
	[0, "Claro del tesoro", 63, 16, 1, ""],
	[0, "Cofre de Muro", 64, 11, 1, ""],
	[0, "Raíces del Muro", 64, 11, 2, ""],
	[0, "Xigantón", 68, 7, 2, ""],
	[1, "Boca de Terra Fina", 30, 87, 3, ""],
	[1, "O camposanto", 23, 86, 3, ""],
	[1, "Vereda de las zarzas", 29, 80, 3, ""],
	[1, "Campana · cofre de Pulso", 25, 71, 3, ""],
	[1, "Campana · prueba de Pulso", 27, 70, 4, "campana"],
	[1, "Antorchas del tronco", 30, 64, 4, ""],
	[1, "Raíz de Giamonios", 15, 61, 4, ""],
	[1, "Refugio de cazadores", 31, 54, 4, ""],
	[1, "Cortina de zarzas", 18, 54, 4, ""],
	[1, "Puente torcido", 32, 48, 4, ""],
	[1, "El vallecito", 30, 39, 4, ""],
	[1, "Braseros del santuario", 23, 32, 4, ""],
	[1, "Contrafuego", 23, 24, 4, ""],
	[1, "Laxe · cofre de Rebote", 12, 27, 4, ""],
	[1, "Laxe · prueba de Rebote", 10, 26, 5, "laxe"],
	[1, "Descanso de la laxe", 9, 19, 5, ""],
	[1, "Dos rebotes", 10, 8, 5, ""],
	[1, "Antorchas de la esquina", 32, 14, 5, ""],
	[1, "Paso al segundo bosque", 34, 8, 5, ""],
	[2, "Farol · cofre de Buscar", 3, 28, 5, ""],
	[2, "Farol · prueba de Buscar", 5, 25, 6, "farol"],
	[2, "La noria muda", 22, 35, 6, "noria"],
	[2, "Esclusa · saliente", 68, 64, 6, "esclusa"],
	[2, "Esclusa · roca y placa", 65, 66, 6, "peso"],
	[2, "O vakamulo", 14, 36, 6, ""],
	[2, "Gotera y brasero", 12, 14, 6, ""],
	[2, "Cofre de la balsa", 30, 10, 6, ""],
	[2, "Dos riegos", 58, 13, 6, ""],
	[2, "Roca tras el seto", 48, 29, 6, ""],
	[2, "Riego del pulsador", 72, 30, 6, ""],
	[2, "Puente del aliviadero", 16, 53, 6, ""],
	[2, "El apostadero", 40, 53, 6, ""],
	[2, "El contrapeso", 65, 37, 6, ""],
	[2, "El foxo del lobo", 66, 48, 6, ""],
	[2, "La caza del vakamulo", 84, 41, 6, ""],
	[2, "Campamento rateiro", 85, 54, 6, ""],
	[2, "Desde arriba", 84, 66, 6, ""],
	[2, "Dos rocas y dos placas", 16, 76, 6, ""],
	[2, "Peso y brasero", 36, 75, 6, ""],
	[2, "Muíño de la ribera", 58, 75, 6, ""],
	[2, "Tipi y Collo · encargo", 82, 8, 6, ""],
	[2, "La mano roja · ritual", 71, 13, 6, "ritual"],
	[3, "Tahona · cofre de Suelo", 72, 38, 6, ""],
	[3, "Tahona · prueba de Suelo", 74, 36, 7, "tahona"],
	[3, "El calzo", 61, 32, 7, ""],
	[3, "Lo que pesa no sube", 46, 29, 7, ""],
	[3, "La hondonada", 31, 32, 7, ""],
	[3, "Secadero · cofre de Carga", 19, 12, 7, ""],
	[3, "Secadero · prueba de Carga", 21, 16, 8, "secadero"],
	[3, "Primera hoja", 71, 35, 7, "hoja0"],
	[3, "Segunda hoja", 42, 32, 7, "hoja1"],
	[3, "Tercera hoja", 33, 34, 7, "hoja2"],
	[3, "El vigía", 21, 39, 8, "hoja3"],
	[3, "La cama", 11, 39, 8, "hoja4"],
	[3, "La última hoja y las vigas", 4, 39, 8, "hoja5"],
	[3, "El hogar abierto", 3, 39, 9, ""],
	[4, "Entrada y presentación", 9, 10, 9, "jefe0"],
	[4, "Canouro · fase 1", 9, 10, 9, "jefe1"],
	[4, "Canouro · fase 2", 9, 10, 9, "jefe2"],
	[4, "Canouro · fase 3", 9, 10, 9, "jefe3"],
	[4, "Legado y carta", 9, 10, 10, "jefe4"],
	[5, "Puesto al amanecer", 3, 39, 11, "puesto"],
	[5, "Regreso · practicar Guardia", 71, 14, 11, "guardia"],
	[5, "Mostrar el grimorio", 82, 8, 11, "mostrar"],
	[5, "Portón de Monte Sumicio", 82, 5, 12, "porton"],
]
const GANADOS := [
	[1,"haz","cueva_terrafina.haz.tintero.escrito","Haz"],
	[2,"muro","cueva_terrafina.cofre_m1.abierto","Muro"],
	[4,"raido","bosque01prototipo01.campana.cofre","Pulso"],
	[5,"rebote","bosque01prototipo01.cats10.lugar.cofre","Rebote"],
	[6,"buscar","bosqueproto02.buscar.cofre","Buscar"],
	[7,"suelo","bosquecabana.suelo.cofre","Suelo"],
	[8,"retardo","bosquecabana.carga.cofre","Carga"]]

static func mapa(s: Array) -> String:
	return "PuestoLeonardo" if s[5]=="puesto" else NIVELES[s[0]]

static func libro(s: Array) -> String:
	var nombres := PackedStringArray(["Flecha"])
	for g in GANADOS:
		if s[4]>=g[0]:
			nombres.append(g[3])
	return " · ".join(nombres)

static func preparar(s: Array) -> void:
	Partida.nueva()
	Partida.ranura_actual = 1
	var f := Flags.i()
	var r: int = s[4]
	var evento := String(s[5])
	if r>0 or s[1]=="Tintero de Haz":
		f.poner("cueva_terrafina.puerta_1.abierta")
	for g in GANADOS:
		if r>=g[0]:
			f.poner("global.glifo."+String(g[1]))
			f.poner(g[2])
	if r>=2 or s[1]=="Cofre de Muro":
		f.poner("cueva_terrafina.puerta_3.abierta")
	if r>=2:
		f.poner("global.cofre.legendario_visto")
	if r>=3:
		for id in ["cofre","limpio","salida"]:
			f.poner("cueva_terrafina.jefe1."+id)
		Mejoras.subir("huecos_glifo")
		Estado.i().dar_oro(150)
		Estado.i().agregar("carbon",2)
		Estado.i().agregar("cebo_miel",1)
		Estado.i().agregar("fragmento_savia",1)
		Estado.i().agregar("savia_elemental",1)
	if evento=="ritual":
		f.poner("fraga.muralla.peaje")
		f.poner("fraga.bolsa.saco",1)
	if s[0]>=3:
		f.poner("fraga.muralla.peaje")
		f.poner("fraga.muralla.regreso")
		f.poner(HiloDemo.F_PUESTO)
	var hojas := int(evento.right(1)) if evento.begins_with("hoja") else (5 if r>=9 else 0)
	for i in hojas:
		f.poner("fraga.leonardo.jornada%d" % (i+1))
	if r>=9:
		f.poner("fraga.leonardo.ultima")
		f.poner("fraga.puesto.refugio")
		f.poner(HiloDemo.F_VIGAS)
	if evento in ["jefe1","jefe2","jefe3"] or r>=10:
		f.poner(HiloDemo.F_VISTO)
		f.poner(HiloDemo.F_FASE,3 if r>=10 else int(evento.right(1)))
	if r>=10:
		f.poner(HiloDemo.F_VENCIDO)
	if r>=11:
		f.poner(HiloDemo.F_GRIMORIO)
		f.poner(HiloDemo.F_BRAZALETE)
		f.poner(HiloDemo.F_NOTA)
		Estado.i().agregar("brazal_resguardo",1)
	if evento in ["mostrar","porton"]:
		f.poner("fraga.vuelta.goblin")
	if r>=12:
		f.poner(HiloDemo.F_PERMISO)

class Punto extends Node:
	var celda: Vector2i
	func direccion_mirada() -> Vector3:
		return Vector3.FORWARD

static func colocar(mundo: Node,s: Array) -> void:
	if s[0]==4:
		return # El guion del Canouro controla su propia entrada y la cámara.
	var e := Punto.new()
	e.celda = Vector2i(s[2],s[3])
	Niveles.colocar(mundo,e)
	e.free()
	var puesto := mundo.get_node_or_null("PuestoGuardabosques")
	if puesto != null:
		puesto.call("_reconciliar")
