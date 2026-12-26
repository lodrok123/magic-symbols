extends Node3D
var mask:Image
var density:float

var materials:Dictionary={}
var anchors:Dictionary={}

func stamp(point:Vector3,r:float,small:bool):
	var c:=Vector2(point.x,point.z)*density
	var n:=ceili(r*density)
	if c.x< -n or c.y< -n or c.x>=mask.get_width()+n or c.y>=mask.get_width()+n:return
	for y in range(maxi(0,int(c.y)-n),mini(mask.get_width(),int(c.y)+n+1)):
		for x in range(maxi(0,int(c.x)-n),mini(mask.get_width(),int(c.x)+n+1)):
			var f:=1.-smoothstep(.15,1.,c.distance_to(Vector2(x,y))/n)
			if f<=0.:continue
			var a:=mask.get_pixel(x,y)
			if small:a.g=maxf(a.g,f)
			else:a.r=maxf(a.r,f)
			mask.set_pixel(x,y,a)

func configure(scene,tex:Texture2D,ao:Texture2D):
	var n:=mini(2048,scene._lado*32)
	density=n/(scene._lado*2.3)
	mask=Image.create(n,n,false,Image.FORMAT_RG8)
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
	render_mode unshaded,depth_draw_never,cull_back;
	uniform sampler2D stroke6 : repeat_enable,filter_linear_mipmap;
	uniform sampler2D occ6 : repeat_disable,filter_linear_mipmap;
	uniform float wood6; uniform float ancho6;
	uniform int fase7;
	uniform float intensidad_musgo : hint_range(0.0,1.0) = 0.5;
	varying vec3 wp6;
	varying vec3 wn6;
	void vertex(){
		wp6=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		wn6=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	}
	void fragment(){
		float h=max(wp6.y-1.025,0.);
		vec3 n=normalize(wn6);
		vec3 wt=pow(abs(n),vec3(3.));
		wt/=max(.001,wt.x+wt.y+wt.z);
		vec3 p=wp6*vec3(.69,.46,.69);
		vec4 d=texture(stroke6,p.zy)*wt.x+texture(stroke6,p.xz)*wt.y+texture(stroke6,p.xy)*wt.z;
		vec4 f=texture(stroke6,wp6.xz*1.61+wp6.y*vec2(.48,.72));
		float ao=texture(occ6,wp6.xz/ancho6).r;
		float grain=d.r*.65+d.g*.20+f.g*.10+f.b*.05;
		float sky=clamp(n.y,0.,1.);
		float height=mix(.44, .68,wood6)+grain*1.42-.56+sky*.34+(1.-ao)*.26;
		float mask=(1.-smoothstep(height-.14,height+.09,h))*smoothstep(.17,.39,grain+.10*(1.-smoothstep(.0,.48,h)));
		float tips=smoothstep(.35,.68,grain+.1*sky+.07*f.r);
		vec3 moss=mix(vec3(.026,.066,.023),vec3(.245,.336,.051),tips);
		moss*= (.65+.43*ao)*(.76+.30*sky+.13*dot(n,normalize(vec3(.4,.8,.2))))*(.83+.29*f.g);
		if(fase7>=2){
			float liquen=smoothstep(.57,.74,d.g*.5+f.r*.5)*smoothstep(.19,.62,sky);
			moss=mix(moss,vec3(.39,.46,.17),liquen*.55);
			moss*=vec3(.91,1.04,.94)+vec3(.14,.08,.04)*ao;
			mask=max(mask,liquen*.44*(1.-wood6));
		}
		ALBEDO=moss;
		ALPHA=intensidad_musgo*mask*mix(.89,.71,wood6)*smoothstep(.94,1.055,wp6.y);
	}"""
	for k in [0,1]:
		var m:=ShaderMaterial.new()
		m.shader=sh
		m.set_shader_parameter("ancho6",scene._lado*scene.S)
		m.set_shader_parameter("fase7",5)
		m.set_shader_parameter("stroke6",tex)
		m.set_shader_parameter("occ6",ao)
		m.set_shader_parameter("wood6",float(k))
		materials[k]=m

	for mi in scene._props.find_children("*","MultiMeshInstance3D",true,false):
		if not mi.visible or mi.multimesh==null or mi.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
		var mm:MultiMesh=mi.multimesh
		var id:=String(mm.get_meta("modelo_bosque",""))
		var wood:=int("tronco" in id or "arbol" in id or "pino" in id)
		if wood==0 and not ("roca" in id or "piedra" in id):continue
		var box:=mm.mesh.get_aabb()
		for j in mm.instance_count:
			var t:Transform3D=mi.global_transform*mm.get_instance_transform(j)
			var b: AABB=t*box
			var loc:=b.get_center()
			if b.position.y>1.92:continue
			var skin:=MeshInstance3D.new()
			skin.mesh=mm.mesh
			skin.transform=t
			skin.material_override=materials[wood]
			skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			skin.visibility_range_end=25.
			add_child(skin)

			anchors[loc]=id
			var samples:=0
			for si in mm.mesh.get_surface_count():
				var verts:PackedVector3Array=mm.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				for v in range(0,verts.size(),maxi(1,verts.size()/320)):
					var pt:Vector3=t*verts[v]
					if pt.y>1.39 or pt.y<.8:continue
					stamp(pt,.32,false)
					samples+=1
			if samples==0:stamp(loc,.48,false)
