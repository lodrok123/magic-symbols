"""Cambia en la maqueta de Codex las puertas, ventanas, barandillas, balcones, ménsulas, jardineras, toldos, estandartes y tejadillos hechos
a cajas por los modelos de Meshy de arte/meshy/piezas/, y exporta un ENSAYO que no toca nada de arte/.

Cómo se lanza (desde la raíz del repo):
    python herramientas\\terra_fina_codex\\piezas_meshy.py --ensayo [--zona ciudad|valle|todo]
    python herramientas\\terra_fina_codex\\piezas_meshy.py --ensayo-valle     (valle con suelo y mapa medidos, y su comparación)
Las escenas salen en user://terrafina_piezas/ (mourindade_*.scn y valle_*.scn). Se miran con herramientas/captura_terrafina_piezas.gd.

El valle ya las lleva (exportar_valle.py llama a `poner_en_valle()`). A la ciudad le falta: `parchear()` después de los PARCHES de
exportar.py y, en exportar.gd, lo que añade `_gd_ciudad()`.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))

# Funciones que se añaden al final de la copia de valle.gd. Las piezas van como Node3D marcados: los giran y mueven al_finish, _mo_rotate,
# set_land y los reparent igual que a las cajas; el exportador los cambia por el modelo (piezas_meshy.gd).
AUXILIARES = '''
func pm(id,pos,k,giro=0.0):
 var o=spawn(Node3D.new(),pos)
 o.set_meta("pieza_meshy",id)
 o.rotation.y=giro
 o.scale=Vector3.ONE*k
 return o

# Puerta. El ventanuco del modelo es un hueco de verdad (se vería la pared): se le pone detrás, dentro del grueso de la hoja, una luz.
func pm_puerta(id,pos,k):
 pm(id,pos,k)
 if id=="puerta_arco_ventanuco":box(pos.x,pos.y+.39*k,pos.z-.012*k,.18*k,.17*k,.004*k,lamp).set_meta("fis","ignore")

# Desvía a un SurfaceTool que se tira lo que ya no se dibuja, para que tf_rng siga la misma secuencia y el resto no cambie.
func pm_mudo():
 var antes=tf_st
 tf_st=SurfaceTool.new()
 tf_st.begin(Mesh.PRIMITIVE_TRIANGLES)
 return antes

# (x, y) = centro de la ventana y z = donde queda el cristal (muy hundido en la pieza, a .078 del centro): por delante de la pared.
# `libre` = ancho que puede ocupar sin pisar a la vecina.
func pm_ventana(x,y,z,w,h,libre):
 var k=minf(minf(libre*.97/.426,(h+.22)/.358),3.0)
 pm("ventana_contras_verdes",Vector3(x,y-.179*k,z+.078*k),k)

# Fila de barandillas que comparten poste, de `ancho` justo, con el número de tramos que deja el alto más cerca de .94. Devuelve la escala.
func pm_baranda(x,y,z,ancho):
 var tramos=1
 var k=ancho/.462
 for i in range(2,9):
  var otra=ancho/(.387*i+.075)
  if absf(.274*otra-.94)<absf(.274*k-.94):
   tramos=i
   k=otra
 for i in tramos:pm("barandilla_balaustres",Vector3(x-ancho*.5+(.231+.387*i)*k,y,z),k)
 return k
'''

PARCHES_PIEZAS = []


def _p(viejo: str, nuevo: str) -> None:
    PARCHES_PIEZAS.append((viejo, nuevo))


# ---------------- puertas de las dos laderas (al_door): hueco más estrecho para que la pieza lo llene sin deformarse.
_p('''func al_door(x,z,wide,stem,color,open=false):
 var join=.283
 var obsidian="312721"
 var p=11
''', '''func al_door(x,z,wide,stem,color,open=false):
 var join=.283
 var p=11
 if not open:
  var verde=not al_wood.has(color)
  var alto=stem+wide
  wide=alto*(.58 if verde else .62)*.5
  stem=alto-wide
  var k=1.04*alto/.51
  pm_puerta("puerta_arco_verde" if verde else "puerta_arco_ventanuco",Vector3(x,0.0,z+.24-.025*k),k)
''')
_p('''  if not open:tf_block(x+xx,top*.5,z+.091,w-.012,top-.037,.118,color if i%3!=1 else tf_pick(al_wood),0,.008)
''', '''  if not open and i%3==1:tf_pick(al_wood)
''')
_p('''  if open:continue
  for hh in [.43,1.3]:
   tf_block(x+i*wide*.645,hh,z+.176,wide*.69,.086,.049,"46392f")
   for k in 3:tf_block(x+i*wide*(.413+.224*k),hh,z+.211,.039,.037,.021,"ca9652",.7,0)
 if not open:
  tf_block(x+wide*.46,.95,z+.193,.142,.209,.071,obsidian,PI*.25)
  tf_arch(x+wide*.46,.907,z+.263,.064,.029,.041,12,true,["c19451"])
''', '')

# ---------------- portón del templo (tf_door con gate).
_p('''  if gate:tf_block(x+q,y+hh/2,z+.065,r*2/n-.017,hh-.04,.085,tf_pick(["70432c","754834","633b29","7e5036"]),0,.009)
''', '''  if gate:tf_pick(["70432c","754834","633b29","7e5036"])
''')
_p('''  if gate:
   for j in [.39,1.67]:
    tf_block(x+s*.87,y+j,z+.136,1.31,.119,.052,"3f3b31")
    tf_block(x+s*.27,y+j,z+.155,.18,.18,.067,"a5824e",PI/4)
    for k in 4:tf_block(x+s*(.54+k*.26),y+j,z+.177,.051,.051,.025,"d1a459",PI/4)
   tf_block(x+s*.29,y+1.03,z+.155,.29,.29,.081,"443931",PI/4)
   tf_arch(x+s*.29,y+.96,z+.249,.091,.04,.055,12,true,["dbad61"])
   tf_block(x+s*.29,y+1.08,z+.218,.081,.081,.07,"d1a459")
  else:
''', '''  if not gate:
''')
_p(''' tf_block(x,y,z+.092,2*r+2.95*t,t*.84,.33,"af9e82")
func tf_tower(x,z,w,top):''', ''' tf_block(x,y,z+.092,2*r+2.95*t,t*.84,.33,"af9e82")
 if gate:
  var kg=(h+r)*1.05/.499
  pm("porton_doble_trisquel",Vector3(x,y,z+.23-.025*kg),kg)
  # Detrás, un tablero donde estaban los tablones de cajas: tapa el agujero que trae el modelo en la hoja derecha y es lo que estorba
  # al medir el suelo (así el rellano del portón se mide igual que antes).
  box(x,y+h*.5,z+.065,2*r-.02,h,.085,"70432c")
  box(x,y+h+r*.3,z+.065,1.5*r,r*.6,.085,"70432c").set_meta("fis","ignore")
func tf_tower(x,z,w,top):''')

# ---------------- estandartes del templo.
_p('''func banner(x,y,z):
 box(x,y,z,1.12,2.64,.08,"124941")
 box(x,y+1.34,z,1.54,.085,.12,"c39d4b")
 for k in 3:
  var a=k*TAU/3
  for j in 18:
   var r=.205*(1-j/21.0)
   var dx=r*sin(j*.44)
   var dy=.205-r*cos(j*.44)
   put(bead,Vector3(x+dx*cos(a)-dy*sin(a),y+dx*sin(a)+dy*cos(a),z+.066),Vector3.ONE*.065,"e3b354")
''', '''func banner(x,y,z):
 pm("estandarte_trisquel",Vector3(x,y-1.12,z+.2),6.94)
''')
_p('''  for s in [-1,1]:tf_block(bx+.51*s,5.6,-12.16,.038,2.59,.022,"cfad67",0,0)
  tf_block(bx,4.36,-12.16,1.03,.065,.022,"cfad67",0,0)
''', '')

# ---------------- ventanas de las dos laderas.
_p('''func al_window(x,y,z,w,h,tone,shutter,lit):
 tf_block(x,y,z,w+.14,h+.13,.167,"533524",0,.013)
 tf_block(x,y,z+.09,w,h,.066,"39291c",0,0)
 if lit:box(x,y,z+.14,w-.105,h-.113,.047,lamp)
 else:tf_block(x,y,z+.14,w-.105,h-.113,.047,"5e695b",0,0)
 tf_block(x,y,z+.177,.051,h,.07,"473322",0,0)
 tf_block(x,y+.094,z+.172,w,.047,.054,"553626",0,0)
 tf_block(x,y-h*.5-.095,z+.069,w+.31,.114,.35,"a28b67")
 if shutter!=0:
  for i in [-1,1]:
   if shutter==i or shutter==2:
    var u=x+i*(w*.68+.086)
    tf_block(u,y,z+.05,w*.35,h+.049,.136,tone)
    for t in [-.29,.29]:tf_block(u,y+t*h,z+.132,w*.37,.067,.066,"513728",0,0)
''', '''func al_window(x,y,z,w,h,tone,shutter,lit,libre=0.0):
 if libre<=0.0:libre=w*1.75 if shutter!=0 else w+.45
 pm_ventana(x,y,z+.16,w,h,libre)
''')
_p('''shutters,(variant+j)%3!=0 or near_house)
''', '''shutters,(variant+j)%3!=0 or near_house,step-.12)
''')

# ---------------- balcón de las dos laderas.
_p('''func al_balcony(x,y,z,w,clr,beds,rails=true):
 # Estructura continua sobre ménsulas de cantería.
 tf_block(x,y,z-.43,w,.162,1.08,"543929")
 for i in [-1,1]:
  var xx=x+i*(w*.5-.19)
  tf_block(xx,y-.218,z-.45,.249,.261,1.018,"ad997e")
  tf_block(xx,y-.435,z-.64,.207,.19,.641,"8f7a5e")
  tf_block(xx,y+.412,z,.129,.888,.133,clr)
  tf_block(xx,y+.893,z,.18,.096,.18,"a58b5e")
 if not rails:return
 tf_block(x,y+.827,z,w,.098,.137,clr)
 tf_block(x,y+.22,z,w,.073,.118,"583722")
 var n=ceili((w-.3)/.236)
 for k in range(1,n):
  tf_block(x+(k/float(n)-.5)*(w-.38),y+.51,z,.069,.551,.076,clr,0,0)
 if beds:
  var left=x-w*.27
  tf_block(left,y+.55,z+.157,w*.38,.246,.34,"964d34")
  tf_block(left,y+.658,z+.17,w*.38+.088,.062,.386,"ba6844")
  use_mesh("meshy/piezas/arbusto_flores",left,y+.55,z+.26,w*.51,.6,.516)
  tf_foliage(left,y+.613,z+.344,w*.32,.94,true)
''', '''func al_balcony(x,y,z,w,clr,beds,rails=true):
 tf_block(x,y,z-.43,w,.162,1.08,"543929")
 for i in [-1,1]:pm("mensula_voluta",Vector3(x+i*(w*.5-.19),y-.785,z-.5),2.0,-PI*.5)
 if not rails:return
 var kb=pm_baranda(x,y+.07,z,w)
 if beds:
  var left=x-w*.27
  var kj=minf(w*.38/.486,2.8)
  pm("jardinera_ventana",Vector3(left,y+.38,z+.051*kb+.078*kj-.03),kj)
  var antes=pm_mudo()
  tf_foliage(left,y+.613,z+.344,w*.32,.94,true)
  tf_st=antes
''')

# ---------------- soportal de entrada.
_p('''  tf_block(xx-s*.318,deck-.337,z,.906,.139,.168,"75432b",s*(-.785))
''', '''  pm("mensula_voluta",Vector3(xx-s*.4,deck-.09-.352*1.9,z),1.9,0.0 if s<0 else PI)
''')
_p(''' al_roof(x,high,z+.223,sw+.763,1.11,.48,variant%3)
''', ''' pm("tejadillo_teja",Vector3(x,high-.4,z-1.35+.183*6.0),6.0)
 var antes=pm_mudo()
 al_roof(x,high,z+.223,sw+.763,1.11,.48,variant%3)
 tf_st=antes
''')

# ---------------- jardinera de la ventana baja y paños de la casa de tres ventanas.
_p('''  tf_block(xx,.94,.29,.878,.16,.371,"9e6843")
  use_mesh("meshy/piezas/helecho_ancho",xx,.982,.369,.929,.39,.61)
''', '''  pm("jardinera_ventana",Vector3(xx,.74,.36),1.9)
''')
_p('''     tf_block(xx,base_top+.349,1.13,.62,1.031,.066,"225249")
     tf_block(xx,base_top-.031,1.175,.619,.07,.07,"e9b869")
     tf_block(xx,base_top+.387,1.179,.241,.241,.058,"d8ad5d",.785)
''', '''     pm("estandarte_trisquel",Vector3(xx,base_top-.16,1.27),3.0)
''')

# Las piezas de una casa que se esconde van con ella (en el valle, al nodo Tapas).
_p('''  if o is MeshInstance3D:
   o.set_meta("grupo_vi","aldea_"+str(av_grupos.size()))
''', '''  if o is MeshInstance3D or o.has_meta("pieza_meshy"):
   o.set_meta("grupo_vi","aldea_"+str(av_grupos.size()))
''')

# ---------------- ventana de la Mourindade.
_p('''func _mo_window(x,y,z,w,h,look,dye):
 # Contraventanas y travesaños de diferente anchura.
 var posts="4c352a"
 var pane=_mo_lights[look%3] if look%5!=0 else "402d27"
 box(x,y,z,w,h,.14,posts)
 box(x,y,z+.077,w-.126,h-.12,.039,pane)
 box(x,y+.06,z+.11,.052,h-.11,.058,posts)
 if look%3!=1:box(x,y+h*.14,z+.12,w-.08,.055,.049,posts)
 box(x,y-.5*h,z+.092,w+.156,.105,.28,posts)
 if look%3==2:
  var dir=1 if look%2==0 else -1
  box(x+dir*w*.574,y,z+.149,w*.38,h*.97,.094,dye,.46*dir)
''', '''func _mo_window(x,y,z,w,h,look,dye,libre=0.0):
 if libre<=0.0:libre=w*1.75 if look%3==2 else w+.4
 pm_ventana(x,y,z+.1,w,h,libre)
''')

# ---------------- balcón de la Mourindade.
_p('''  box(p,y-.48,z+.33,.19,.19,1.42,post).rotation.x=-.68
  box(p,y+.395,front,.125,.88,.13,post)
''', '''  pm("mensula_voluta",Vector3(p,y-.87,z+.18),2.2,-PI*.5)
''')
_p('''  _mo_window(px,y+h*.566,z+.14,(w-.55)*.76/panes,1.04,choice+j+1,dye)
 for i in range(-5,6):
  box(x+i*(w-.61)/10,y+.48,front,.079,.81,.085,dye)
 box(x,y+.921,front,w-.33,.11,.14,post)
 if clan:
  for i in [-1,1]:
   box(x+i*.96,y+.54,front+.088,.52,.92,.058,"1a6561")
   box(x+i*.96,y+.28,front+.129,.52,.093,.044,"d1b469")
 else:
  var c=x+(.83 if choice%2==0 else -.87)
  box(c,y+.55,front+.18,1.34,.33,.44,dye)
  use_mesh("meshy/piezas/helechos_cueva" if choice%2==0 else "meshy/piezas/arbusto_flores",c,y+.57,front+.2,1.53,.81,.68)
''', '''  _mo_window(px,y+h*.566,z+.14,(w-.55)*.76/panes,1.04,choice+j+1,dye,(w-.57)/panes*.98)
 if clan or choice%2==0:pm_baranda(x,y+.07,front-.08,w-.2)
 else:
  var kb=(w-.2)/.788
  for i in [-1,1]:pm("balcon_aspas",Vector3(x+i*.197*kb,y-.01,z+.995-.262*kb),kb)
 if clan:
  for i in [-1,1]:pm("estandarte_trisquel",Vector3(x+i*.96,y+.05,front+.17),2.9)
 else:
  var c=x+(.83 if choice%2==0 else -.87)
  pm("jardinera_ventana",Vector3(c,y+.34,front+.26),2.76)
''')

# ---------------- toldo sobre puerta de la Mourindade.
_p('''func _mo_overhang(x,y,z,w,k):
 var brackets="623c28"
 var cloth=_mo_dyes[k%6]
 for i in [-1,1]:
  box(x+i*w*.425,y-.33,z+.26,.138,.76,.14,brackets)
  box(x+i*w*.425,y-.32,z+.67,.115,.127,1.13,brackets).rotation.x=-.65
 for j in 9:
  var a=x+(j-4)*w/9.0
  box(a,y+.062,z+.52,w/9+.008,.12,1.63,"b59a6b" if j%2==1 else cloth).rotation.x=.177
  box(a,y-.15,z+1.304,w/9+.008,.24+.088*(j%2),.097,"b59a6b" if j%2==1 else cloth)
 box(x,y-.09,z+.98,w+.11,.12,.19,"503528")
''', '''func _mo_overhang(x,y,z,w,k):
 if k%2==0:pm("toldo_rayas_verde",Vector3(x,y-.1,z+.2+.142*6.2),6.2)
 else:pm("toldo_rayas_rojo",Vector3(x,y-.55,z+.2+.157*5.8),5.8)
''')

# ---------------- puerta de las casas-cueva (la de Mid siempre con ventanuco).
_p('''  for i in range(-4,5):
   var top=(2.258-.052*i*i)*h/3.55
   box(.198*i,top*.5,-.047,.189,top,.157,color if i%2 else "644435")
  for y in [.46,1.41]:box(0,y,.057,1.62,.092,.068,"362822")
  box(.49,.99,.126,.115,.12,.098,"daaa57")
  if k%2==1 or clan:_mo_window(0,1.62,.12,.67,.56,1,color)
''', '''  var kp=minf(2.22,2.258*h/3.55+.03)/.51
  pm_puerta("puerta_arco_ventanuco" if k%2==1 or clan else "puerta_arco_verde",Vector3(0,.06,.31-.025*kp),kp)
''')

# ---------------- ventanas, puerta y cajón con planta de las casas de las galerías.
_p('''   _mo_window(px,1.31,.161,win_w,1.07,look+(1 if s==1 else 2),shade)
''', '''   var libre=maxf(.95,2.0*minf(absf(px-door_x)-.66,w*.5-.08-absf(px)))
   _mo_window(px,1.31,.161,win_w,1.07,look+(1 if s==1 else 2),shade,libre)
''')
_p(''' box(door_x,1.01,mouth,1.33,2.04,.135,"291f1d")
 for i in range(-3,4):
  var top=1.998-.0148*i*i
  box(door_x+.171*i,top*.5,mouth+.086,.163,top,.106,shade if (i+look)%3 else "6f492f")
 for s in [-1,1]:
  box(door_x+s*.629,.953,mouth+.109,.101,1.906,.153,wood1)
 for top in [.32,1.084,1.821]:box(door_x,top,mouth+.157,1.15,.068,.071,"3d2c22")
 box(door_x+.361,.82,mouth+.212,.088,.126,.081,"c78f45")
''', ''' if not (style==1 or sidehouse):box(door_x,1.01,mouth,1.33,2.04,.135,"291f1d")
 var kp=(2.16+.08*sin(look))/.51
 pm_puerta("puerta_arco_verde" if look%2==0 else "puerta_arco_ventanuco",Vector3(door_x,0.0,mouth+.24-.025*kp),kp)
''')
_p(''' if style!=3:
  _mo_window(door_x,1.441,mouth+.18,.594,.594,1+(look%2),shade)
''', '')
_p('''  _gal_solid_vi(box(u,.38,.255,.83,.337,.296,"835339"))
  use_mesh("meshy/piezas/arbusto_flores" if look%3==1 else "meshy/piezas/helechos_cueva",u,.51,.274,1.24,.748,.764)
''', '''  pm("jardinera_ventana",Vector3(u,.18,.32 if style==1 or sidehouse else .52),2.55)
''')


def parchear(codigo: str) -> str:
    """Aplica PARCHES_PIEZAS sobre el texto de valle.gd (con saltos \\n). Si un trozo no aparece exactamente una vez, se para."""
    for viejo, nuevo in PARCHES_PIEZAS:
        if codigo.count(viejo) != 1:
            raise SystemExit(f"valle.gd ha cambiado: esperaba una sola vez {viejo!r} y hay {codigo.count(viejo)}")
        codigo = codigo.replace(viejo, nuevo)
    return codigo + AUXILIARES


def poner_en_valle(codigo: str) -> str:
    """`parchear` y, antes de medir el suelo, cada pieza estorba con su envolvente, igual que estorbaban las cajas que sustituye."""
    return _cambiar(parchear(codigo), "   registrar_fisica_vi(0)\n", f"   {PIEZAS_GD}.fisica(roots[0])\n   registrar_fisica_vi(0)\n", "valle.gd")


# ------------------------------------------------------------------------------------------------ ensayo

SALIDA = "user://terrafina_piezas/"
PIEZAS_GD = 'load("res://herramientas/terra_fina_codex/piezas_meshy.gd")'


def _cambiar(texto: str, viejo: str, nuevo: str, donde: str) -> str:
    if texto.count(viejo) != 1:
        raise SystemExit(f"{donde} ha cambiado: esperaba una sola vez {viejo!r} y hay {texto.count(viejo)}")
    return texto.replace(viejo, nuevo)


def _gd_ciudad() -> str:
    """Copia de exportar.gd que guarda en la carpeta de ensayo y entiende las piezas."""
    gd = (AQUI / "exportar.gd").read_text(encoding="utf-8").replace("\r\n", "\n")
    gd = _cambiar(gd, 'const CARPETA := "res://arte/terra_fina_pueblo/"', f'const CARPETA := "{SALIDA}"\nvar _pm := {PIEZAS_GD}\nvar _pm_tapas: Array = []', "exportar.gd")
    gd = _cambiar(gd, '\tif nodo.scene_file_path.begins_with("res://arte/modelos/"):\n\t\t_vecino(n3, t, galeria)\n\t\treturn\n',
                  '\tif nodo.scene_file_path.begins_with("res://arte/modelos/"):\n\t\t_vecino(n3, t, galeria)\n\t\treturn\n'
                  '\tif nodo.has_meta("pieza_meshy"):\n\t\t_pieza(n3, t, galeria)\n\t\treturn\n', "exportar.gd")
    gd = _cambiar(gd, '\t_montar("tapa", tapa, _raices["baja"])\n',
                  '\t_montar("tapa", tapa, _raices["baja"])\n\tfor par: Array in _pm_tapas:\n\t\t_pm.colocar(par[0], par[1], tapa, _raices["baja"])\n', "exportar.gd")
    gd = _cambiar(gd, '\tprint("EXPORTADO")\n', '\t_pm.imprimir()\n\tprint("EXPORTADO")\n', "exportar.gd")
    return gd + '''

func _pieza(n: Node3D, t: Transform3D, galeria: bool) -> void:
	if _tapa != "":
		_pm_tapas.append([n, t])
		return
	var c := t.origin + Vector3.UP * 0.5
	var d := _destino(c, galeria)
	if d == "" and _en_cierre(c, t.origin.y):
		d = "cierre"
	if d == "":
		_cuenta["fuera"] += 1
		return
	_pm.colocar(n, t, _raices[d])
'''


def _gd_valle(medir: bool = False, carpeta: str = SALIDA) -> str:
    """Copia de exportar_valle.gd que guarda en la carpeta de ensayo y entiende las piezas. Sin `medir`
    no mide el suelo ni escribe el mapa; con él, los dos salen en la carpeta de ensayo."""
    gd = (AQUI / "exportar_valle.gd").read_text(encoding="utf-8").replace("\r\n", "\n")
    gd = _cambiar(gd, 'const CARPETA := "res://arte/terra_fina_pueblo/"', f'const CARPETA := "{carpeta}"', "exportar_valle.gd")
    # El mapa del nivel no se toca NUNCA desde un ensayo.
    gd = _cambiar(gd, 'const MAPA := "res://mundo/datos_nivel/mapas/TerraFinaValle.txt"', f'const MAPA := "{carpeta}TerraFinaValle.txt"',
                  "exportar_valle.gd")
    bloque = '\tvar suelo := _medir_suelo()\n\tif suelo.is_empty():\n\t\treturn\n\t_guardar_suelo(suelo)\n\t_escribir_mapa(suelo)\n'
    crear = f'\tDirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("{carpeta}"))\n'
    return _cambiar(gd, bloque, crear + bloque if medir else '', "exportar_valle.gd")


def _ensayar(base, valle: Path, gd: str, gancho: str, entorno_extra: dict, final: str, piezas: bool = True, fisica: bool = False) -> int:
    codigo = valle.read_text(encoding="utf-8").replace("\r\n", "\n")
    with tempfile.TemporaryDirectory(prefix="tf_piezas_") as tmp:
        copia_gd = Path(tmp) / "exportar_ensayo.gd"
        copia_gd.write_text(gd, encoding="utf-8", newline="\n")
        for viejo, nuevo in base.PARCHES:
            nuevo = nuevo.replace(f"res://herramientas/terra_fina_codex/{gancho}", copia_gd.as_posix())
            codigo = _cambiar(codigo, viejo, nuevo, "valle.gd")
        copia = Path(tmp) / "valle_ensayo.gd"
        if piezas:
            codigo = poner_en_valle(codigo) if fisica else parchear(codigo)
        copia.write_text(codigo, encoding="utf-8", newline="\n")
        entorno = dict(os.environ, TF_DIR=str(valle.parent), TF_FAST="1", **entorno_extra)
        orden = [base.buscar_godot(), "--headless", "--path", str(base.REPO), "--script", str(copia)]
        res = subprocess.run(orden, env=entorno, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=1200)
    print(res.stdout)
    print(res.stderr, file=sys.stderr)
    if res.returncode != 0 or final not in res.stdout:
        print(f"El ensayo NO ha terminado bien (código {res.returncode}).")
        return 1
    return 0


def _ensayo_valle(base, valle: Path) -> int:
    """El valle con las piezas y, de control, el de cajas medido hoy; después compara suelo pisable y mapa de los dos con los del juego."""
    control = SALIDA + "control/"
    entorno = {"TF_EXPORT_VALLE": "1"}
    if _ensayar(base, valle, _gd_valle(True, control), "exportar_valle.gd", dict(entorno, TF_SOLO_SUELO="1"), "EXPORTADO_VALLE", False):
        return 1
    if _ensayar(base, valle, _gd_valle(True), "exportar_valle.gd", entorno, "EXPORTADO_VALLE", True, True):
        return 1
    with tempfile.TemporaryDirectory(prefix="tf_piezas_") as tmp:
        guion = Path(tmp) / "comparar.gd"
        guion.write_text(f'extends SceneTree\n\nfunc _initialize() -> void:\n\t{PIEZAS_GD}.comparar("{control}", "{SALIDA}")\n\tquit()\n',
                         encoding="utf-8", newline="\n")
        res = subprocess.run([base.buscar_godot(), "--headless", "--path", str(base.REPO), "--script", str(guion)],
                             capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
    print(res.stdout)
    print(res.stderr, file=sys.stderr)
    return 0 if "COMPARADO" in res.stdout else 1


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--ensayo", action="store_true")
    ap.add_argument("--ensayo-valle", action="store_true")
    ap.add_argument("--zona", choices=["ciudad", "valle", "todo"], default="ciudad")
    ap.add_argument("--valle", default="")
    args = ap.parse_args()
    if not args.ensayo and not args.ensayo_valle:
        ap.print_help()
        return 1
    for s in (sys.stdout, sys.stderr):
        s.reconfigure(encoding="utf-8", errors="replace")
    import exportar
    import exportar_valle
    valle = Path(args.valle) if args.valle else exportar.VALLE_DE_SERIE
    if not valle.exists():
        print(f"No encuentro {valle}")
        return 1
    mal = 0
    if args.ensayo_valle:
        return _ensayo_valle(exportar_valle, valle)
    if args.zona in ("ciudad", "todo"):
        mal += _ensayar(exportar, valle, _gd_ciudad(), "exportar.gd", {"TF_EXPORT": "1", "TF_SIN_INTERIOR": "1"}, "EXPORTADO\n")
    if args.zona in ("valle", "todo"):
        mal += _ensayar(exportar_valle, valle, _gd_valle(), "exportar_valle.gd", {"TF_EXPORT_VALLE": "1"}, "EXPORTADO_VALLE")
    return 1 if mal else 0


if __name__ == "__main__":
    sys.exit(main())
