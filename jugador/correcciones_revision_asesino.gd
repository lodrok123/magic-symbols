extends RefCounted

## REVISIÓN DE ANIMACIONES, GOBLIN ASESINO (7/12, Pablo en el lab de revisión). Lo llama correcciones_revision_npc.gd al cargar el modelo.
##   · walk: «Separar un poco los pies y separar las piernas». El andar agazapado (Crouch_Walk_with_Torch) pisa con los dos pies casi en la misma línea (1–3 cm
##     de separación de lado) y la pierna derecha se cruza por delante de la izquierda. Cada muslo se abre hacia fuera ABRE grados (giro en la cadera sobre el
##     eje delante-atrás del cuerpo); la rodilla sigue al muslo y el pie conserva su orientación de antes (plano en el suelo). Quedan a 6–8 cm.
## La puñalada (PunaladaDoble) y las dagas al ahogarse (Pj3D.EQUIPO_OCULTO_EN) se arreglan donde se construyen.

const VERSION = 1
const CLIPS: PackedStringArray = ["walk"]
const ABRE: float = 9.0                 ## ° que se abre cada muslo

static var activo: bool = true


static func aplicar(ap: AnimationPlayer, sk: Skeleton3D) -> void:
	if not activo or ap == null or sk == null or not ap.has_animation("walk"):
		return
	var npc = preload("res://jugador/correcciones_revision_npc.gd")
	var an: Animation = npc.abrir_hacia_fuera(ap.get_animation("walk"), sk, "UpLeg", "Leg", "Foot", ABRE, ABRE)
	an.set_meta("revision_asesino", VERSION)
	npc._sustituir(ap, "walk", an)
