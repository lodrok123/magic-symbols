import bpy, math, random, os, tempfile, json
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path
random.seed(71)
root=Path.cwd()/'arte/meshy/cabana_guardabosques'
tmp=root/'vistas';tmp.mkdir(exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name,c):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=.94
 return m
stone=[mat('Granito '+str(i),(.30+i*.033,.275+i*.03,.25+i*.029)) for i in range(5)]
slate=[mat('Pizarra '+str(i),(.07+i*.016,.10+i*.019,.14+i*.022)) for i in range(4)]
wood=[mat('Castaño '+str(i),(.21+i*.047,.09+i*.024,.037+i*.014)) for i in range(4)]
green=[mat('Hoja '+str(i),(.14+i*.052,.25+i*.044,.045+i*.009)) for i in range(4)]
iron=mat('Hierro',(.066,.06,.053));glass=mat('Cristal oscuro',(.042,.073,.085)); tan=mat('Testa',(.58,.32,.13));cream=mat('Lana cruda',(.83,.69,.49));orange=mat('Lana ocre',(.62,.226,.069))
def finish(o,m):
 o.data.materials.append(m);return o
def box(p,d,m,b=.03):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.dimensions=d;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if b:
  mod=o.modifiers.new('Cantos','BEVEL');mod.width=min(b,min(d)*.24);mod.segments=1;bpy.ops.object.modifier_apply(modifier=mod.name)
 return finish(o,m)
def blob(p,d,m,sub=1):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=p);o=bpy.context.object;o.scale=d;return finish(o,m)
def rod(a,b,r,s,m,n=8):
 a,b=Vector(a),Vector(b);v=b-a
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=s,depth=v.length,location=(a+b)/2);o=bpy.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler();return finish(o,m)
def masonry(a,b,z,h,n,depth=.45):
 cuts=[a]+[a+(b-a)*(i+random.uniform(-.17,.17))/n for i in range(1,n)]+[b]
 for l,r in zip(cuts,cuts[1:]):box(((l+r)/2,0,z+h/2),(r-l,depth-random.random()*.018,h),random.choice(stone),.055)
def wall(kind):
 for j in range(5):
  z=j*.48
  if kind=='recto' or (kind=='puerta' and j==4) or (kind=='ventana' and j in [0,1,4]):masonry(-1.15,1.15,z,.48,3+j%2)
  else:
   for a,b in [(-1.15,-.51),(.51,1.15)]:masonry(a,b,z,.48,1+(j%2))
 if kind=='puerta':
  for i in range(5):box((-.408+i*.204,-.045,.95),(.201,.22,1.90),wood[i%4])
  for z in [.45,1.42]:box((-.25,-.17,z),(.46,.035,.065),iron)
  bpy.ops.mesh.primitive_torus_add(location=(.30,-.20,.95),rotation=(pi/2,0,0),major_radius=.083,minor_radius=.017,major_segments=12,minor_segments=5);finish(bpy.context.object,iron)
  box((0,-.17,.055),(1.2,.55,.11),stone[3])
 if kind=='ventana':
  box((0,.04,1.44),(1.01,.07,.95),glass)
  for x in [-.48,0,.48]:box((x,-.06,1.44),(.055,.085,.96),wood[1])
  for z in [.99,1.44,1.89]:box((0,-.06,z),(1,.085,.055),wood[1])
  for i in range(13):blob((.61+.09*sin(i),-.235,.75+i*.075),(.066,.023,.084),green[i%4])
def mesh(name,verts,faces,m):
 d=bpy.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update();o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);return finish(o,m)
def gable():
 for j in range(5):
  z=.30*j;w=2.3*(1-z/1.5);v=w-.46;n=6-j
  for i in range(n):
   x=-w+i*2*w/n;xx=x+2*w/n
   top=lambda t:max(-v,min(v,t))
   p=[(x,z),(xx,z),(top(xx),z+.30),(top(x),z+.30)]
   if j==3 and i==1:
    for side in [-1,1]:box((side*.19,0,z+.15),(.27,.44,.30),stone[2])
    continue
   pts=[(a,y,b) for y in [-.22,.22] for a,b in p];mesh('Sillar',pts,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],random.choice(stone))
def roof(width,run,rise,base,rows):
 ang=math.atan2(rise,run)
 for j in range(rows):
  y=-run/2+(j+.5)*run/rows
  for i in range(4):
   o=box((-width/2+(i+.5)*width/4,y,base+(y+run/2)*rise/run+.035),(width/4-.006,run/rows/cos(ang)*1.12,.105),random.choice(slate),.045);o.rotation_euler.x=ang+.035
 for x in [-width*.39,0,width*.39]:rod((x,-run/2,base-.07),(x,run/2,base+rise-.07),.085,.09,wood[1],6)
def tree():
 rod((0,0,.1),(-.19,.02,2.25),.8,.53,wood[0],12)
 for i in range(11):
  t=i*2*pi/11;x,y=cos(t),sin(t)
  rod((1.28*x,1.28*y,.04),(.43*x,.43*y,.58),.07,.26,wood[0])
  rod((.49*x,.49*y,.47),(-.19+.44*cos(t+.43),.44*sin(t+.43),2.19),.17,.20,wood[i%3])
  end=(1.87*x,1.87*y,4.35+.40*cos(i*2))
  rod((-.18,.02,1.92),end,.25,.095,wood[0]); blob(end,(1.18,1.12,1.03),green[i%4],2)
  blob((x,y,4.96+.12*sin(t)),(1.43,1.33,.96),green[(i+1)%4],2)
 blob((-.15,-.67,1.09),(.22,.035,.35),iron,2)
def scatter():
 for i,(x,y) in enumerate([(-.18,0),(.05,.07),(.16,-.05)]):
  blob((x,y,.073),(.083,.075,.069),tan,2)
  for k in range(40):
   a=k*2.4;z=(k+.5)/40;r=math.sqrt(1-z*z);v=Vector((cos(a)*r,sin(a)*r,z));c=Vector((x,y,.073));rod(c+v*.063,c+v*.098,.011,0,wood[3],4)
 for x,y in [(-.08,-.10),(.01,-.13),(.22,.04),(.06,-.045)]:blob((x,y,.032),(.043,.038,.033),wood[1],2)
 for x in [-.24,.23]:blob((x,.093,.017),(.066,.028,.012),tan)
def blanket():
 nx,ny=18,24;verts=[]
 for j in range(ny+1):
  t=j/ny
  for i in range(nx+1):
   x=(i/nx-.5)*.6;verts.append((x,-.09*cos(pi*t)+.014*sin(i*.78),.02+.43*sin(pi*t)+.01*cos(i*.76)))
 faces=[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]
 o=mesh('Lana',verts,faces,orange);o.data.materials.append(cream);o.data.materials.append(stone[1])
 for k,p in enumerate(o.data.polygons):p.material_index=(int((k%nx)//3)%2+int((k//nx)//4)%2)
 for i in range(19):
  for j in [0,ny]:
   a=Vector(verts[j*(nx+1)+i]);rod(a,a+Vector((.003,.002,-.018)),.003,.002,cream,5)
def asset(n):
 if n<3:wall(['recto','puerta','ventana'][n])
 elif n==3:
  for i in range(6):box((0,0,(i+.5)*2.5/6),(.55-i%2*.035,.52+i%2*.03,2.5/6),stone[i%5],.05)
 elif n==4:gable()
 elif n==5:roof(2.3,2.80,1.60,.14,5)
 elif n==6:
  for i in range(6):
   for s in [-1,1]:box((-.96+i*.384,s*.155,.16),(.39,.40,.09),slate[i%4]).rotation_euler.x=-s*.56
  for i in range(3):blob((-.76+i*.76,0,.30),(.16,.12,.105),stone[i],2)
 elif n==7:
  for i in range(4):
   for s in [-1,1]:box((s*.19,0,.16+i*.30),(.38,.76,.32),stone[(i+int(s))%5],.055)
  for x in [-.29,.29]:
   for y in [-.29,.29]:box((x,y,1.35),(.14,.14,.27),stone[1])
  box((0,0,1.54),(.8,.8,.13),slate[2])
 elif n in [8,9]:
  porch=n==8;w,r,h=(2.3,1.6,2.16) if porch else (2.2,1,1.19)
  roof(w,r,.31,h,3 if porch else 1)
  for x in [-w*.42,w*.42]:
   for y in ([-r*.37] if porch else [-r*.36,r*.36]):rod((x,y,0),(x+.035,y+.045,h+.06),.095,.079,wood[2])
  box((0,-r*.35,h-.06),(w,.14,.16),wood[1])
  if porch:
   bpy.ops.mesh.primitive_torus_add(location=(.65,-r*.35,h-.19),rotation=(pi/2,0,0),major_radius=.058,minor_radius=.013,major_segments=12,minor_segments=5);finish(bpy.context.object,iron)
  else:
   for j in range(4):
    for i in range(8-j%2):
     x=-.83+i*.236+j%2*.10;z=.125+j*.225;y=-.405+random.uniform(-.04,.04)
     rod((x,y,z),(x,.38,z),.133,.118,wood[i%4]);rod((x,y-.006,z),(x,y,z),.108,.108,tan)
 elif n==10:
  for x in [-1.07,1.07]:box((x,0,.65),(.16,.18,1.3),wood[1])
  def g(x,z):return (-.99+x*cos(.39),-x*sin(.39),z)
  for i in range(7):
   x=i*.292+.055;box(g(x,.66),(.123,.08,1.12),wood[i%4]).rotation_euler.z=-.39;rod(g(x,1.2),g(x,1.29),.076,0,wood[i%4],4)
  for z in [.24,.63,1.05]:box(g(.93,z),(1.85,.10,.10),wood[2]).rotation_euler.z=-.39
  rod(g(.07,.22),g(1.82,1.04),.073,.073,wood[0],4)
 elif n==11:tree()
 elif n==12:scatter()
 elif n==13:
  for x in [-1.14,1.14]:
   for j in range(3):box((x,0,.085+j*.16),(.56+.035*j,1.25-j*.06,.17),stone[j],.07)
  box((0,0,.585),(3.2,1.6,.23),stone[3],.13)
 elif n==14:
  for x in [-.091,.091]:
   blob((x,-.05,.043),(.081,.158,.041),iron,2);blob((x,-.051,.095),(.078,.15,.077),wood[1],2);rod((x,.025,.095),(x,.025,.255),.068,.075,wood[1],12);blob((x,.025,.254),(.061,.061,.009),iron,2)
   for j in range(4):rod((x-.033,-.078+j*.012,.15+j*.017),(x+.03,-.073+j*.012,.157+j*.017),.006,.006,tan)
 elif n==15:blanket()
 else:
  blob((0,0,1.1),(10,4.8,2.6),green[0],2)
  for i in range(15):
   x=random.uniform(-6.3,6.3);y=random.uniform(-1.6,1.6);h=2.7*(1-abs(x)/10)+random.uniform(.3,1.8)
   for j in range(2):box((x,y,2.5+(j+.5)*h/2),(random.uniform(1.4,2.8),random.uniform(1.4,2.4),h/2+.1),stone[i%5],.34).rotation_euler.z=random.uniform(-.27,.27)
names='casa_muro_recto casa_muro_puerta casa_muro_ventana casa_esquinal casa_hastial casa_tejado_tramo casa_cumbrera casa_chimenea casa_porche lenera_pizarra cancela_madera castano_trasmocho erizos_castana pontella_losa botas_guardabosques manta_cuadros berrocal_lejano'.split()
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.samples=6;scene.render.resolution_x=560;scene.render.resolution_y=480;scene.render.resolution_percentage=100
world=bpy.data.worlds.new('Estudio');scene.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.82,.85,.89,1)
scene.render.film_transparent=True
for i,name in enumerate(names):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete();asset(i)
 bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.context.selected_objects[0];bpy.ops.object.join();o=bpy.context.object;o.name=name
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 if i==16:
  import bmesh
  bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.0001,plane_co=(0,0,0),plane_no=(0,0,1),clear_inner=True);edges=[e for e in bm.edges if e.is_boundary];bmesh.ops.holes_fill(bm,edges=edges);bm.to_mesh(o.data);bm.free();o.data.update()
 pts=[v.co.copy() for v in o.data.vertices];low=Vector([min(p[k] for p in pts) for k in range(3)]);hi=Vector([max(p[k] for p in pts) for k in range(3)]);off=Vector(((low.x+hi.x)/2,(low.y+hi.y)/2,low.z))
 for v in o.data.vertices:v.co-=off
 bpy.ops.export_scene.gltf(filepath=str(root/'modelos'/(name+'.glb')),use_selection=True,export_yup=True)
 target=Vector((0,0,(hi.z-low.z)/2));direction=Vector((.56,-1,.54)).normalized();bpy.ops.object.camera_add(location=target+direction*40);cam=bpy.context.object;cam.rotation_euler=(-direction).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';scene.camera=cam
 inv=cam.rotation_euler.to_matrix().transposed();points=[inv@(p-off-target) for p in pts];width=max(p.x for p in points)-min(p.x for p in points);height=max(p.y for p in points)-min(p.y for p in points);cam.data.ortho_scale=max(width,height*560/480)*1.15
 center=Vector(((max(p.x for p in points)+min(p.x for p in points))/2,(max(p.y for p in points)+min(p.y for p in points))/2,0));cam.location+=cam.rotation_euler.to_matrix()@center
 bpy.ops.object.light_add(type='SUN');light=bpy.context.object;light.rotation_euler=(.62,-.52,-.30);light.data.energy=3;light.data.angle=.3
 scene.render.filepath=str(tmp/(name+'.png'));bpy.ops.render.render(write_still=True)
print('COMPLETE',tmp)

