extends RefCounted
## V7 · Río vivo: máscara de cantos (estela y espuma) y eje del río para las hojas que bajan.
var piedras: ImageTexture
var zona: Vector4
var linea := Curve2D.new()
const N := 8

func preparar(bosque, cantos: MultiMeshInstance3D) -> void:
	var centros := []
	var rect := Rect2()
	for lote in [cantos,bosque._orilla_cantos]:
		if lote == null or lote.multimesh == null:
			continue
		var mm: MultiMesh = lote.multimesh
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var p := Vector2(t.origin.x,t.origin.z)
			rect = Rect2(p,Vector2.ZERO) if centros.is_empty() else rect.expand(p)
			centros.append(Vector3(p.x,p.y,t.basis.get_scale().x*0.5))
	_cauce(bosque)
	if centros.is_empty():
		# Sin cantos (mapa sin río): máscara vacía de un píxel lejos del mapa.
		zona = Vector4(-100.0,-100.0,1.0,1.0)
		piedras = ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_R8))
		return
	rect = rect.grow(0.9)
	zona = Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	# 52 píxeles por unidad (el laboratorio), con tope de 2048 por lado: en un mapa
	# grande los cantos de todo el río daban una imagen de miles de píxeles.
	var ppu := minf(52.0,2048.0/maxf(rect.size.x,rect.size.y))
	var k := ppu/52.0
	var tam := Vector2i((rect.size*ppu).ceil())
	var img := Image.create_empty(tam.x,tam.y,false,Image.FORMAT_R8)
	for punto: Vector3 in centros:
		var c := (Vector2(punto.x,punto.y)-rect.position)*Vector2(tam)/rect.size
		var radio := punto.z*ppu
		var alcance := ceili(radio+19.0*k)
		for y in range(maxi(0,int(c.y)-alcance),mini(tam.y,int(c.y)+alcance)):
			for x in range(maxi(0,int(c.x)-alcance),mini(tam.x,int(c.x)+alcance)):
				var d := Vector2(x+0.5,y+0.5).distance_to(c)
				var peso := 1.0-smoothstep(radio*0.7,radio+17.0*k,d)
				if peso > img.get_pixel(x,y).r:
					img.set_pixel(x,y,Color(peso,0,0))
	piedras = ImageTexture.create_from_image(img)
	print("V7 cauce ",linea.point_count," puntos ",linea.get_point_position(0) if linea.point_count > 0 else Vector2.ZERO,
		" → ",linea.get_point_position(linea.point_count-1) if linea.point_count > 0 else Vector2.ZERO,", ",centros.size()," piedras")

## Eje del río por donde bajan las hojas (el laboratorio lo fijaba a mano para
## Bosque 01: hacia el sur desde la columna 6). Ahora se busca en cada mapa:
## se recorre el agua fila a fila (o columna a columna, por el lado en que el
## agua se extiende más) desde cada cabecera, siguiendo la tira más cercana
## hasta que se corta o salta más de 3 casillas; se queda el recorrido más largo.
func _cauce(bosque) -> void:
	var celdas: Array[Vector2i] = []
	for y in bosque._lado:
		for x in bosque._lado:
			if bosque._es_agua(bosque._letra(Vector2i(x,y))):
				celdas.append(Vector2i(x,y))
	if celdas.is_empty():
		return
	var caja := Rect2i(celdas[0],Vector2i.ONE)
	for c in celdas:
		caja = caja.expand(c).expand(c+Vector2i.ONE)
	var vertical := caja.size.y >= caja.size.x
	var largo: int = caja.size.y if vertical else caja.size.x
	var ancho_eje: int = caja.size.x if vertical else caja.size.y
	var desde: int = caja.position.y if vertical else caja.position.x
	var lado0: int = caja.position.x if vertical else caja.position.y
	var agua := {}
	for c in celdas:
		agua[c] = true
	# Tiras de agua de cada fila: (inicio, fin) en el eje transversal.
	var filas: Array = []
	for k in range(desde,desde+largo):
		var tramos: Array[Vector2] = []
		var ini := -1
		for j in range(lado0,lado0+ancho_eje+1):
			var c := Vector2i(j,k) if vertical else Vector2i(k,j)
			if agua.has(c) and ini < 0:
				ini = j
			elif not agua.has(c) and ini >= 0:
				tramos.append(Vector2(ini,j-1))
				ini = -1
		filas.append(tramos)
	var mejor_camino: Array[Vector2] = []
	for f in filas.size():
		for cabeza: Vector2 in filas[f]:
			# Cabecera: ninguna tira de la fila anterior la toca.
			if f > 0 and (filas[f-1] as Array).any(func(t: Vector2): return t.x <= cabeza.y+1 and t.y >= cabeza.x-1):
				continue
			var camino: Array[Vector2] = []
			var eje := (cabeza.x+cabeza.y+1.0)*0.5
			for g in range(f,filas.size()):
				var tramos: Array = filas[g]
				if tramos.is_empty():
					break
				var mejor: Vector2 = tramos[0]
				for t: Vector2 in tramos:
					if absf((t.x+t.y+1.0)*0.5-eje) < absf((mejor.x+mejor.y+1.0)*0.5-eje):
						mejor = t
				var medio := (mejor.x+mejor.y+1.0)*0.5
				if not camino.is_empty() and absf(medio-eje) > 3.0:
					break
				eje = medio
				var k := desde+g
				camino.append(Vector2(medio,k+0.5) if vertical else Vector2(k+0.5,medio))
			if camino.size() > mejor_camino.size():
				mejor_camino = camino
	for p in mejor_camino:
		linea.add_point(p*bosque.S)

func posiciones(t: float) -> PackedVector4Array:
	var resultado := PackedVector4Array()
	var largo := linea.get_baked_length()
	if linea.point_count < 2 or largo < 0.5:
		resultado.resize(N)
		return resultado
	for i in N:
		var s := fposmod((i+0.4)*largo/N+t*0.83,largo)
		var p := linea.sample_baked(s,true)
		p.x += sin(i*3.79+s*0.62)*0.29 + 0.08*sin(s*1.6+i)
		var giro := 2.4*i+0.42*t+sin(s*1.18)*0.63
		var escala := (0.117+0.021*(i%3))*smoothstep(0.0,0.65,minf(s,largo-s))
		resultado.append(Vector4(p.x,p.y,giro,escala))
	return resultado

const PARAM := """
	uniform sampler2D roca_v7 : filter_linear,repeat_disable;
	uniform vec4 region_v7;
	uniform vec3 capas_v7;
	uniform vec4 h0_v7; uniform vec4 h1_v7; uniform vec4 h2_v7; uniform vec4 h3_v7; uniform vec4 h4_v7; uniform vec4 h5_v7; uniform vec4 h6_v7; uniform vec4 h7_v7;
"""
const EFECTOS := """
	if (agua_v5>0.0 && dot(capas_v7,vec3(1.0))>0.0) {
		float liquido = agua_v5*(1.0-a_x);
		vec2 deriva = nm.xz*0.46+vec2(remolino_v5-0.5,0.0)*0.22;
		// Copas proyectadas hacia el observador, deformadas por las olas.
		vec2 uv_ref = (pm.xz + deriva - vec2(0.32,1.42))/ancho_lab;
		float copa = texture(costa_lab,uv_ref).a;
		float follaje = ruido((pm.xz+deriva)*3.9);
		float reflejo = smoothstep(0.12,0.73,copa+(follaje-0.5)*0.30)*liquido*capas_v7.x;
		EMISSION = mix(EMISSION,EMISSION*vec3(0.54,0.67,0.50)+vec3(0.023,0.059,0.018),reflejo*0.72);
		v_spec *= 1.0 - 0.42*reflejo;
		// La estela se alarga aguas abajo del canto.
		vec2 uv_roca = (pm.xz-region_v7.xy)/region_v7.zw;
		float roca = texture(roca_v7,uv_roca).r;
		float cola = texture(roca_v7,uv_roca-dir*(0.14+0.18*remolino_v5)/region_v7.zw).r;
		float burbuja = ruido((pm.xz+deriva*0.18)*22.0);
		float espuma_v7 = smoothstep(0.36,0.76,burbuja*0.62+remolino_v5*0.38);
		float halo = smoothstep(0.16,0.95,max(roca,cola*0.70));
		EMISSION += vec3(0.70,0.96,0.91)*halo*(0.045+0.40*espuma_v7)*liquido*capas_v7.y;
		for(int j=0;j<8;j++){
			vec4 hoja = j==0?h0_v7:j==1?h1_v7:j==2?h2_v7:j==3?h3_v7:j==4?h4_v7:j==5?h5_v7:j==6?h6_v7:h7_v7;
			vec2 d = pm.xz-hoja.xy;
			if(dot(d,d)>0.045 || hoja.w<0.001) continue;
			vec2 eje = vec2(cos(hoja.z),sin(hoja.z));
			vec2 q = vec2(dot(d,eje),dot(d,vec2(-eje.y,eje.x)))/hoja.w;
			q.y += 0.09*(1.0-q.x*q.x);
			float borde = abs(q.y) - 0.48*(1.0-q.x*q.x)*(1.0-0.22*q.x);
			float silueta = (1.0-smoothstep(-0.06,0.06,borde))*liquido*capas_v7.z;
			vec3 pigmento = mix(vec3(0.34,0.50,0.075),vec3(0.91,0.40,0.056),fract(float(j)*0.618));
			pigmento *= 0.77+0.28*step(0.0,q.y)+0.4*(1.0-smoothstep(0.0,0.072,abs(q.y)));
			EMISSION = mix(EMISSION,pigmento,silueta);
			ALBEDO *= 1.0-silueta;
			v_spec *= 1.0-silueta;
		}
	}
"""
