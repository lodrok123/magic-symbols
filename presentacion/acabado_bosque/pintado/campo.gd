extends RefCounted

var fields:Dictionary={}
var maps:Dictionary={}

func bake(scene,mat,ao:Image):
	var side:int=scene._lado
	var N:=side*8
	var base:Image=mat.get_shader_parameter("lab_base").get_image()
	var lab:Image=mat.get_shader_parameter("lab_mapa").get_image()
	var road:Image=mat.get_shader_parameter("mapa").get_image()
	for a in [base,lab,road]: a.resize(N,N,Image.INTERPOLATE_BILINEAR)
	# El cielo se calcula con las máscaras de cada nivel salvo el horneado de Bosque 01.
	if ao.is_empty():
		ao.copy_from(Image.create(N,N,false,Image.FORMAT_R8))
		for z in N:
			for x in N:
				var p:=base.get_pixel(x,z)
				var sky:=clampf(1.-.48*p.r-.22*p.g-.27*lab.get_pixel(x,z).a,.21,1.)
				ao.set_pixel(x,z,Color(sky,0,0))
	var h:=Image.create(N,N,false,Image.FORMAT_RF)
	var dist:=Image.create(N,N,false,Image.FORMAT_RGBA8)
	var noise:=FastNoiseLite.new()
	noise.frequency=.037
	noise.seed=705
	var rows:=[]
	for y in side:
		for x in side:
			var c:=Vector2i(x,y)
			rows.append(Vector2(Terreno3D.y_pies(c),float(scene._letra(c)=="~" or Terreno3D.es_hueco_cauce(c))))
	for y in N:
		for x in N:
			var info:Vector2=rows[(y>>3)*side+(x>>3)]
			var w:=road.get_pixel(x,y)
			var b:=base.get_pixel(x,y)
			var l:=lab.get_pixel(x,y)
			var path:=maxf(w.b,l.g)
			var g:=noise.get_noise_2d(x,y)
			var alt:=info.x+.065*g-.046*path+.034*4.*path*(1.-path)+.043*b.g
			h.set_pixel(x,y,Color(alt,0,0))
			dist.set_pixel(x,y,Color(maxf(b.g,b.r*.6),maxf(w.a,b.r),info.y,path))
	# Propagación de proximidades por vecindad de ocho direcciones.
	for step in [1,-1]:
		var seq=range(N) if step==1 else range(N-1,-1,-1)
		for y in seq:
			for x in seq:
				var p:=dist.get_pixel(x,y)
				for delta in [Vector2i(-step,0),Vector2i(0,-step),Vector2i(-step,-step),Vector2i(step,-step)]:
					var v:=dist.get_pixel(clampi(x+delta.x,0,N-1),clampi(y+delta.y,0,N-1))
					var k:float=1.414 if delta.x*delta.y!=0 else 1.
					p=Color(maxf(p.r,v.r-.095*k),maxf(p.g,v.g-.15*k),maxf(p.b,v.b-.075*k),maxf(p.a,v.a-.14*k))
				dist.set_pixel(x,y,p)
	var blur:=h.duplicate() as Image
	blur.resize(side*2,side*2,Image.INTERPOLATE_BILINEAR)
	blur.resize(N,N,Image.INTERPOLATE_BILINEAR)
	var broad:=dist.duplicate() as Image
	broad.resize(side*2,side*2,Image.INTERPOLATE_BILINEAR)
	broad.resize(N,N,Image.INTERPOLATE_BILINEAR)
	fields["prox7"]=dist
	for key in ["luz7","suelo7","flujo7","copa7"]:fields[key]=Image.create(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var al:=h.get_pixel(x,y).r
			var curve:=clampf(.5+6.*(blur.get_pixel(x,y).r-al),0.,1.)
			var d:=dist.get_pixel(x,y)
			var b:=broad.get_pixel(x,y)
			var sky:=ao.get_pixel(x,y).r
			var canopy:=lab.get_pixel(x,y).a
			var wet:=clampf(d.b*.84+curve*.27+.24*(1.-sky),0.,1.)
			var path:=maxf(road.get_pixel(x,y).b,lab.get_pixel(x,y).g)
			var rich:=clampf(.58+noise.get_noise_2d(x,y)*.53+wet*.25-path*.52,0.,1.)
			var indirect:=Vector3(.32,.54,.27).lerp(Vector3(.91,.52,.24),b.a)
			indirect=indirect.lerp(Vector3(.21,.56,.77),b.b)
			var gx:=broad.get_pixel(mini(N-1,x+1),y)-broad.get_pixel(maxi(0,x-1),y)
			var gy:=broad.get_pixel(x,mini(N-1,y+1))-broad.get_pixel(x,maxi(0,y-1))
			var axis:=Vector2(-gy.a-gy.b-gy.r*.4,gx.a+gx.b+gx.r*.4)+Vector2(.035,noise.get_noise_2d(x,y)*.05)
			var t:=axis.angle()*2.
			fields.luz7.set_pixel(x,y,Color(indirect.x,indirect.y,indirect.z,sky))
			fields.suelo7.set_pixel(x,y,Color(wet,curve,path,rich))
			fields.flujo7.set_pixel(x,y,Color(.5+.5*cos(t),.5+.5*sin(t),clampf(axis.length()*6.,0.,1.),clampf(.5+(al-1.035)*5.,0.,1.)))
			fields.copa7.set_pixel(x,y,Color(canopy,sky*(1.-.45*canopy),maxf(d.r,canopy),rich*(1.-d.g)))
	for key in fields:
		var img:Image=fields[key]

		img.generate_mipmaps()
		maps[key]=ImageTexture.create_from_image(img)
