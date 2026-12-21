extends RefCounted

const ICONOS := preload("res://art/ui/morral_iconos.png")
const CATALOGO := preload("res://art/ui/morral_catalogo.png")
const LADO := 160
const COLUMNAS := 12
const INDICES := {
	"fragmento_tintero": 0,"fragmento_savia": 1,"oro": 2,"glifo_resonancia": 3,
	"perla": 4,"aletas": 5,"brazal_resguardo": 6,"frasco_vacio": 7,
	"engarce_glifo": 8,"hoja_grimorio": 9,"llave_goblin": 10,"flor_luna": 11,
	"flor_ardiente": 12,"flor_rocio": 13,"flor_chispa": 14,"flor_escarcha": 15,
	"petalos": 16,"lavanda": 17,"helecho": 18,"flor_silvestre": 19,
	"alga_cueva": 20,"alga_seca": 21,"alga_cargada": 22,"musgo_cueva": 23,
	"helecho_cueva": 24,"nenufar": 25,"espadana": 26,"seta_asada": 27,
	"seta_humeda": 28,"seta_helada": 29,"seta_electrificada": 30,"seta_resonante": 31,
	"esporas_luminosas": 32,"seta_cristalizada": 33,"seta_palida": 34,"raiz": 35,
	"raiz_cenizas": 36,"raiz_hinchada": 37,"raiz_magnetica": 38,"brote_chispa": 39,
	"huevo": 40,"huevo_asado": 41,"cristal_tierra": 42,"resina": 43,
	"ambar": 44,"pluma": 45,"seda": 46,"mineral_veta": 47,
	"esquirla_cristal": 48,"basalto": 49,"obsidiana": 50,"polvo_cristal": 51,
	"cristal_cargado": 52,"ceniza_geoda": 53,"cristal_escarcha": 54,"pocion_grande": 55,
	"pocion_mayor": 56,"frescor": 57,"abrigo": 58,"savia_aislante": 59,
	"elixir_filtro": 60,"elixir_templado": 61,"bulbo_luz": 62,"pigmento_carmesi": 63,
	"pigmento_ocre": 64,"pigmento_musgo": 65,"pigmento_ambar": 66,"pigmento_rocio": 67,
	"pigmento_escarcha": 68,"pigmento_eco": 69,"capa": 70,"capucha": 71,
	"piernas": 72,"tunica": 73,"capa_escarcha": 74,"tunica_salamandra": 75,
	"capucha_musgo": 76,"capa_verde": 77,"capucha_verde": 78,"tunica_lobo": 79,
	"piernas_lobo": 80,"atuendo_verde": 81,"atuendo_aventurera": 82,"atuendo_teja": 83,
	"atuendo_sumicio": 84,"atuendo_lobo": 85,"colmillo_goblin": 86,"jiron_escudo": 87,
	"pelaje_loberno": 88,"garra_canouro": 89,"baba_limo": 90,"gota_veneno": 91,
	"pluma_chaman": 92,"polvo_golem": 93,"nucleo_eco": 94,"geoda_resonante": 95,
	"savia_elemental": 96,"fruto_chispa": 97,"bomba_resina": 98,"bola_helada": 99,
	"bomba_humo": 100,"tarro_baba": 101,"cebo_miel": 102,"odre_rocio": 103,
	"piedra_repique": 104,"ovillo_raices": 105,"saquito_vendaval": 106,"semilla_imantada": 107,
	"llave": 108,"esporas": 109,"gema_resina": 110,"gema_baba": 111,
	"gema_humo": 112,"gema_rocio": 113,"corteza": 114,"carbon": 115,
	"panal": 116,
}

const IDS := [
	"pocion", "antidoto", "tonico_tinta", "balsamo_protector",
	"baya", "seta", "flor", "piedra",
	"esencia_resina", "esencia_baba", "esencia_humo", "esencia_rocio",
	"llave_goblin", "infusion_brezo", "inventario", "vestuario"
]

# Separaciones del atlas pintado, en píxeles. Conservar la proporción de las siluetas.
const X := [1, 314, 626, 941, 1253]
const Y := [1, 319, 626, 937, 1253]

static func dibujar(c: CanvasItem, id: String, centro: Vector2, lado: float) -> bool:
	if INDICES.has(id):
		var indice: int = INDICES[id]
		var origen := Vector2(indice % COLUMNAS, floori(float(indice)/COLUMNAS)) * LADO
		var tamano := Vector2.ONE * lado
		c.draw_texture_rect_region(CATALOGO, Rect2(centro - tamano*0.5,tamano),Rect2(origen,Vector2.ONE*LADO))
		return true
	var i := IDS.find(id)
	if i < 0:
		return false
	var col := i % 4
	var fila := floori(i / 4.0)
	var src := Rect2(X[col], Y[fila], X[col+1]-X[col], Y[fila+1]-Y[fila])
	var tam := src.size * lado / maxf(src.size.x, src.size.y)
	c.draw_texture_rect_region(ICONOS, Rect2(centro - tam * 0.5, tam), src)
	return true
