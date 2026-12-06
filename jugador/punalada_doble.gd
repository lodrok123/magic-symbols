class_name PunaladaDoble
extends RefCounted

## PUÑALADA DOBLE del goblin asesino (1/12, Pablo: «un ataque tipo puñalada», con vídeo de referencia: estocada a fondo con zancada y las dos dagas clavando
## a la vez). En Mixamo no hay ninguna así (ver PROMPTS_GOBLIN_ASESINO.md: Double_Dagger_Stab casi no avanza y Standing_Torch_Melee_Attack_Stab clava con una
## mano), así que se construye POR CÓDIGO sobre la guardia del Idle, como AtaqueDoble (y con sus mismas herramientas: direcciones de hueso, llaves y curvas).
##
## Secuencia (DURACION s; fracciones en las constantes T_*):
##   1. RECOGE (0 → T_RECOGE): los dos codos atrás y las manos junto a las costillas, con las hojas mirando al frente; el cuerpo se agacha y echa el peso atrás.
##   2. ZANCADA Y CLAVA (T_SALTA → T_CLAVA): el pie de DELANTE (el izquierdo, PIE_QUE_AVANZA) da un paso largo adelante (pisa en T_PISA), la cadera avanza y baja, el torso se inclina y los dos
##      brazos se disparan a la vez hacia delante, casi paralelos, a la altura del pecho. En T_CLAVA llegan estirados: EL GOLPE (uno solo, con las dos dagas).
##   3. AGUANTA (T_CLAVA → T_SOSTIENE) a fondo, quieto: es la ventana para castigarle.
##   4. VUELVE a la guardia: el pie se recoge y los brazos bajan (llegan en t = 1).
##
## CÓMO SE CONSTRUYE: igual que AtaqueDoble (cinemática directa en espacio de esqueleto, +Z = delante, +X = izquierda del personaje) más las PIERNAS por
## cinemática inversa de dos huesos (UpLeg, Leg): cada tobillo va a su objetivo (el de la guardia, más el paso en el pie que avanza), con la rodilla doblada en
## el mismo plano que en la guardia (así en t = 0 la pose es exactamente la del Idle). Los pies conservan la orientación de la guardia (planos en el suelo).
## Las distancias de la zancada van en fracciones del LARGO DE LA PIERNA (muslo + pierna), para que valgan con cualquier escala del esqueleto.

const NOMBRE_CLIP: String = "PunaladaDoble"
## Duración de la secuencia ANTES de estirarla: los instantes T_* son fracciones de ella (los usa `en_clip` para pasar al clip final).
const DURACION_FUENTE: float = 1.0
const FPS: float = 60.0
const PREFIJO_HUESO: String = "mixamorig_"

## 7/12, Pablo (revisión de animaciones): «Extendería los fotogramas del 0,213 a 0,367 para dar una sensación de tomar fuerza».
## Ese tramo (el final de la carga y el arranque de la zancada) se reproduce ESTIRA veces más lento; el resto va igual.
const ESTIRA_DESDE: float = 0.213
const ESTIRA_HASTA: float = 0.367
const ESTIRA: float = 2.0
const DURACION: float = DURACION_FUENTE + (ESTIRA_HASTA - ESTIRA_DESDE) * (ESTIRA - 1.0)

## --- Instantes (fracción de DURACION_FUENTE, la secuencia sin estirar; en el clip final: `en_clip(T_*)`) ---
const T_RECOGE: float = 0.28                 ## codos atrás, agachado: la carga
const T_SALTA: float = 0.33                  ## arranca la zancada
const T_PISA: float = 0.40                   ## el pie que avanza pisa delante
const T_CLAVA: float = 0.43                  ## los dos brazos estirados: EL GOLPE
const T_SOSTIENE: float = 0.58               ## acaba de aguantar a fondo
const T_RECOGE_PIE: float = 0.84             ## el pie ya ha vuelto
## El instante en que sale el golpe, en fracción del clip FINAL (lo usan Pj3D.MOMENTOS_CORTE, Combate3D y las pruebas). T_CLAVA va después del tramo estirado.
const CORTES: Array = [(T_CLAVA * DURACION_FUENTE + (ESTIRA_HASTA - ESTIRA_DESDE) * (ESTIRA - 1.0)) / DURACION]


## Un instante de la secuencia sin estirar (fracción de DURACION_FUENTE) -> fracción del clip final.
static func en_clip(t: float) -> float:
	var s: float = t * DURACION_FUENTE
	if s <= ESTIRA_DESDE:
		return s / DURACION
	if s <= ESTIRA_HASTA:
		return (ESTIRA_DESDE + (s - ESTIRA_DESDE) * ESTIRA) / DURACION
	return (s + (ESTIRA_HASTA - ESTIRA_DESDE) * (ESTIRA - 1.0)) / DURACION


## Al revés: fracción del clip final -> instante de la secuencia sin estirar (fracción de DURACION_FUENTE).
static func en_fuente(v: float) -> float:
	var s: float = v * DURACION
	var fin_estirado: float = ESTIRA_DESDE + (ESTIRA_HASTA - ESTIRA_DESDE) * ESTIRA
	if s <= ESTIRA_DESDE:
		return s / DURACION_FUENTE
	if s <= fin_estirado:
		return (ESTIRA_DESDE + (s - ESTIRA_DESDE) / ESTIRA) / DURACION_FUENTE
	return (s - (ESTIRA_HASTA - ESTIRA_DESDE) * (ESTIRA - 1.0)) / DURACION_FUENTE

## --- Brazos (mismo formato que AtaqueDoble: [fracción, dirección Arm (azimut, elevación), dirección ForeArm, roll, modo de llegada]) ---
## Recogido: el brazo apunta atrás y abajo (el codo detrás del cuerpo) y el antebrazo, al frente (la mano junto a la costilla, la hoja hacia delante).
const RECOGIDO_DERECHO: Array = [Vector2(-150.0, -55.0), Vector2(-8.0, -10.0)]
const RECOGIDO_IZQUIERDO: Array = [Vector2(150.0, -55.0), Vector2(8.0, -10.0)]          ## el mismo, en espejo
## Clavado: los dos brazos estirados al frente, un poco hacia dentro (las dos hojas casi juntas) y algo por debajo del hombro (el pecho de la jugadora).
const AZ_CLAVA: float = 9.0
const ELEV_CLAVA: float = -6.0

const BRAZO_DERECHO: Array = [
	[0.0, null, null, 0.0, "acelera"],
	[T_RECOGE, RECOGIDO_DERECHO[0], RECOGIDO_DERECHO[1], 0.0, "frena"],
	[T_SALTA, RECOGIDO_DERECHO[0], RECOGIDO_DERECHO[1], 0.0, "lineal"],
	[T_CLAVA, Vector2(AZ_CLAVA, ELEV_CLAVA), Vector2(AZ_CLAVA, ELEV_CLAVA), 0.0, "acelera"],
	[T_SOSTIENE, Vector2(AZ_CLAVA, ELEV_CLAVA), Vector2(AZ_CLAVA, ELEV_CLAVA), 0.0, "lineal"],
	[1.0, null, null, 0.0, "suave"],
]
## El izquierdo, espejo del derecho y a la vez (las dos manos clavan juntas).
const BRAZO_IZQUIERDO: Array = [
	[0.0, null, null, 0.0, "acelera"],
	[T_RECOGE, RECOGIDO_IZQUIERDO[0], RECOGIDO_IZQUIERDO[1], 0.0, "frena"],
	[T_SALTA, RECOGIDO_IZQUIERDO[0], RECOGIDO_IZQUIERDO[1], 0.0, "lineal"],
	[T_CLAVA, Vector2(-AZ_CLAVA, ELEV_CLAVA), Vector2(-AZ_CLAVA, ELEV_CLAVA), 0.0, "acelera"],
	[T_SOSTIENE, Vector2(-AZ_CLAVA, ELEV_CLAVA), Vector2(-AZ_CLAVA, ELEV_CLAVA), 0.0, "lineal"],
	[1.0, null, null, 0.0, "suave"],
]

## --- Torso ([fracción, grados, modo]) ---
## Inclinación hacia delante (+) de Spine: atrás al cargar, a fondo al clavar.
const TORSO_INCLINA: Array = [
	[0.0, 0.0, "suave"], [T_RECOGE, -6.0, "suave"], [T_SALTA, -6.0, "lineal"], [T_CLAVA, 28.0, "acelera"], [T_SOSTIENE, 28.0, "lineal"], [1.0, 0.0, "suave"],
]
## Cuánto de esa inclinación deshace el cuello (la cabeza sigue mirando a la jugadora).
const CABEZA_CONTRAINCLINA: float = 0.7
## Giro del torso (null = el de la guardia): al clavar los hombros se ponen de frente, para que las dos manos lleguen igual de lejos.
const TORSO_GIRO: Array = [
	[0.0, null, "suave"], [T_SALTA, null, "lineal"], [T_CLAVA, 0.0, "acelera"], [T_SOSTIENE, 0.0, "lineal"], [1.0, null, "suave"],
]

## --- Piernas y cadera (fracciones del largo de la pierna; [fracción, valor, modo]) ---
const CADERA_ADELANTE: Array = [
	[0.0, 0.0, "suave"], [T_RECOGE, -0.05, "suave"], [T_SALTA, -0.05, "lineal"], [T_CLAVA, 0.50, "frena"], [T_SOSTIENE, 0.50, "lineal"], [1.0, 0.0, "suave"],
]
const CADERA_BAJA: Array = [
	[0.0, 0.0, "suave"], [T_RECOGE, 0.06, "suave"], [T_SALTA, 0.06, "lineal"], [T_CLAVA, 0.22, "frena"], [T_SOSTIENE, 0.22, "lineal"], [1.0, 0.0, "suave"],
]
## El pie que avanza: cuánto avanza y cuánto se levanta en el paso.
const PIE_ADELANTE: Array = [
	[0.0, 0.0, "suave"], [T_SALTA, 0.0, "lineal"], [T_PISA, 0.95, "frena"], [T_SOSTIENE, 0.95, "lineal"], [T_RECOGE_PIE, 0.0, "suave"], [1.0, 0.0, "lineal"],
]
const PIE_ALZA: Array = [
	[0.0, 0.0, "suave"], [T_SALTA, 0.0, "lineal"], [(T_SALTA + T_PISA) * 0.5, 0.10, "frena"], [T_PISA, 0.0, "acelera"], [T_SOSTIENE, 0.0, "lineal"],
	[(T_SOSTIENE + T_RECOGE_PIE) * 0.5, 0.07, "suave"], [T_RECOGE_PIE, 0.0, "suave"], [1.0, 0.0, "lineal"],
]
## El que ya va delante en la guardia (el Idle del asesino adelanta el IZQUIERDO ~0,12 alturas y retrasa el derecho ~0,11): si avanzara el de atrás,
## el paso solo lo pondría a la par del otro y no se vería zancada (medidas_estocada_asesino.gd).
const PIE_QUE_AVANZA: String = "Left"

const ARRIBA: Vector3 = Vector3(0.0, 1.0, 0.0)
const DERECHA_MODELO: Vector3 = Vector3(1.0, 0.0, 0.0)
const DELANTE: Vector3 = Vector3(0.0, 0.0, 1.0)


## Construye el clip sobre el esqueleto `sk` con la guardia del Idle `base` (t = 0). `prefijo` como en AtaqueDoble.construir.
static func construir(sk: Skeleton3D, base: Animation, prefijo: String) -> Animation:
	var n: int = sk.get_bone_count()
	var local0: Array = []
	local0.resize(n)
	var cadera: int = sk.find_bone(PREFIJO_HUESO + "Hips")
	var pos_cadera: Vector3 = sk.get_bone_rest(cadera).origin if cadera >= 0 else Vector3.ZERO
	for i in range(n):
		local0[i] = sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
	for t in range(base.get_track_count()):
		var nom: String = String(base.track_get_path(t)).get_slice(":", 1)
		var b: int = sk.find_bone(nom)
		if b < 0:
			continue
		if base.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			local0[b] = base.rotation_track_interpolate(t, 0.0)
		elif base.track_get_type(t) == Animation.TYPE_POSITION_3D and b == cadera:
			pos_cadera = base.position_track_interpolate(t, 0.0)
	var orden: Array = AtaqueDoble._orden(sk)
	var guardia: Dictionary = AtaqueDoble._direcciones_guardia(sk, orden, local0)
	var giro_guardia: float = AtaqueDoble._giro_hombros_guardia(sk, orden, local0, pos_cadera)
	# Guardia completa (giros y posiciones globales) para las piernas.
	var g0: Array = []
	var o0: Array = []
	g0.resize(n)
	o0.resize(n)
	for i in orden:
		var p: int = sk.get_bone_parent(i)
		g0[i] = (Quaternion.IDENTITY if p < 0 else (g0[p] as Quaternion)) * (local0[i] as Quaternion)
		o0[i] = pos_cadera if p < 0 else (o0[p] as Vector3) + (g0[p] as Quaternion) * sk.get_bone_rest(i).origin
	# Brazos y torso.
	var cadenas: Dictionary = {}
	for lado in ["Right", "Left"]:
		var tabla: Array = BRAZO_DERECHO if lado == "Right" else BRAZO_IZQUIERDO
		for k in [["Arm", 1], ["ForeArm", 2], ["Hand", 3]]:
			var b: int = sk.find_bone("%s%s%s" % [PREFIJO_HUESO, lado, k[0]])
			if b >= 0:
				cadenas[b] = [tabla, int(k[1])]
	var espina: Array = []
	for nom in ["Spine", "Spine1", "Spine2"]:
		var b: int = sk.find_bone(PREFIJO_HUESO + nom)
		if b >= 0:
			espina.append(b)
	var cuello: int = sk.find_bone(PREFIJO_HUESO + "Neck")
	# Piernas: {UpLeg: datos}. Largo de la pierna = muslo + pierna (el de la derecha; vale de unidad para la zancada).
	var piernas: Dictionary = {}       # índice UpLeg -> [Leg, Foot, a, b, tobillo de la guardia, normal del plano de la rodilla, avanza]
	var por_hueso: Dictionary = {}     # Leg -> UpLeg, Foot -> UpLeg
	var largo_pierna: float = 0.0
	for lado in ["Right", "Left"]:
		var u_l: int = sk.find_bone(PREFIJO_HUESO + lado + "UpLeg")
		var l_l: int = sk.find_bone(PREFIJO_HUESO + lado + "Leg")
		var f_l: int = sk.find_bone(PREFIJO_HUESO + lado + "Foot")
		if u_l < 0 or l_l < 0 or f_l < 0:
			continue
		var a: float = sk.get_bone_rest(l_l).origin.length()
		var bb: float = sk.get_bone_rest(f_l).origin.length()
		largo_pierna = maxf(largo_pierna, a + bb)
		var h: Vector3 = o0[u_l]
		var rod: Vector3 = o0[l_l]
		var tob: Vector3 = o0[f_l]
		var eje: Vector3 = (tob - h).normalized()
		var nrm: Vector3 = (rod - h) - eje * (rod - h).dot(eje)
		nrm = nrm.normalized() if nrm.length() > 0.00001 else DELANTE
		piernas[u_l] = [l_l, f_l, a, bb, tob, nrm, lado == PIE_QUE_AVANZA]
		por_hueso[l_l] = u_l
		por_hueso[f_l] = u_l
	# El clip.
	var dest := Animation.new()
	dest.length = DURACION
	dest.loop_mode = Animation.LOOP_NONE
	var pistas: Array = []
	pistas.resize(n)
	for i in range(n):
		var t_n: int = dest.add_track(Animation.TYPE_ROTATION_3D)
		dest.track_set_path(t_n, NodePath(prefijo + sk.get_bone_name(i)))
		pistas[i] = t_n
	var t_pos: int = -1
	if cadera >= 0:
		t_pos = dest.add_track(Animation.TYPE_POSITION_3D)
		dest.track_set_path(t_pos, NodePath(prefijo + sk.get_bone_name(cadera)))
	var pasos: int = maxi(int(ceil(DURACION * FPS)), 2)
	var previo: Array = []
	previo.resize(n)
	for f in range(pasos + 1):
		var v: float = float(f) / float(pasos)      # fracción del clip final
		var u: float = en_fuente(v)                 # instante de la secuencia (el tramo de la carga va más lento)
		var psi: float = AtaqueDoble.valor(TORSO_GIRO, u, giro_guardia) - giro_guardia
		var cabeceo: float = AtaqueDoble.valor(TORSO_INCLINA, u)
		var cad_u: Vector3 = pos_cadera + Vector3(0.0, -AtaqueDoble.valor(CADERA_BAJA, u), AtaqueDoble.valor(CADERA_ADELANTE, u)) * largo_pierna
		var paso: Vector3 = Vector3(0.0, AtaqueDoble.valor(PIE_ALZA, u), AtaqueDoble.valor(PIE_ADELANTE, u)) * largo_pierna
		var g: Array = []
		var o: Array = []
		g.resize(n)
		o.resize(n)
		var dir_pierna: Dictionary = {}    # Leg -> dirección que le toca (la calcula su UpLeg)
		for i in orden:
			var p: int = sk.get_bone_parent(i)
			var gp: Quaternion = Quaternion.IDENTITY if p < 0 else (g[p] as Quaternion)
			o[i] = cad_u if p < 0 else (o[p] as Vector3) + gp * sk.get_bone_rest(i).origin
			var q: Quaternion = gp * (local0[i] as Quaternion)
			if espina.has(i):
				if i == espina[0]:
					q = Quaternion(DERECHA_MODELO, deg_to_rad(cabeceo)) * q
				q = Quaternion(ARRIBA, deg_to_rad(psi) / float(espina.size())) * q
			elif i == cuello:
				q = Quaternion(DERECHA_MODELO, -deg_to_rad(cabeceo) * CABEZA_CONTRAINCLINA) * q
				q = Quaternion(ARRIBA, -deg_to_rad(psi) * AtaqueDoble.CABEZA_CONTRAGIRO) * q
			elif cadenas.has(i):
				var cd: Array = cadenas[i]
				var cual: int = int(cd[1])
				var dir: Vector3
				if cual < 3:
					dir = AtaqueDoble.direccion_brazo(cd[0] as Array, u, cual, guardia[i] as Vector3)
				else:
					var peso_guardia: float = AtaqueDoble._peso_guardia(cd[0] as Array, u)
					dir = AtaqueDoble.direccion_brazo(cd[0] as Array, u, 2, guardia[sk.get_bone_parent(i)] as Vector3)
					if peso_guardia > 0.0:
						dir = dir.slerp(guardia[i] as Vector3, peso_guardia)
				var actual: Vector3 = q * ARRIBA
				q = Quaternion(actual.normalized(), dir) * q
				q = Quaternion(dir, deg_to_rad(AtaqueDoble.roll_brazo(cd[0] as Array, u))) * q
			elif piernas.has(i):
				# Cinemática inversa de dos huesos: del origen del muslo al tobillo objetivo, con la rodilla en el plano de la guardia.
				var pd: Array = piernas[i]
				var a: float = float(pd[2])
				var bb: float = float(pd[3])
				var objetivo: Vector3 = (pd[4] as Vector3) + (paso if bool(pd[6]) else Vector3.ZERO)
				var hh: Vector3 = o[i]
				var hacia: Vector3 = objetivo - hh
				var d: float = clampf(hacia.length(), absf(a - bb) + 0.0001, (a + bb) * 0.9995)
				var eje: Vector3 = hacia.normalized()
				var nrm: Vector3 = (pd[5] as Vector3) - eje * (pd[5] as Vector3).dot(eje)
				nrm = nrm.normalized() if nrm.length() > 0.00001 else DELANTE
				var cos_a: float = clampf((a * a + d * d - bb * bb) / (2.0 * a * d), -1.0, 1.0)
				var rodilla: Vector3 = hh + eje * (a * cos_a) + nrm * (a * sqrt(1.0 - cos_a * cos_a))
				var tobillo: Vector3 = hh + eje * d
				var actual_m: Vector3 = (q * sk.get_bone_rest(int(pd[0])).origin).normalized()
				q = Quaternion(actual_m, (rodilla - hh).normalized()) * q
				dir_pierna[int(pd[0])] = (tobillo - rodilla).normalized()
			elif por_hueso.has(i):
				var pd2: Array = piernas[por_hueso[i]]
				if i == int(pd2[0]):
					var actual_p: Vector3 = (q * sk.get_bone_rest(int(pd2[1])).origin).normalized()
					q = Quaternion(actual_p, dir_pierna[i] as Vector3) * q
				else:
					q = g0[i] as Quaternion            # el pie, plano como en la guardia
			q = q.normalized()
			g[i] = q
			var loc: Quaternion = (gp.inverse() * q).normalized()
			if previo[i] != null and (previo[i] as Quaternion).dot(loc) < 0.0:
				loc = Quaternion(-loc.x, -loc.y, -loc.z, -loc.w)
			previo[i] = loc
			dest.rotation_track_insert_key(int(pistas[i]), DURACION * v, loc)
		if t_pos >= 0:
			dest.position_track_insert_key(t_pos, DURACION * v, cad_u)
	return dest
