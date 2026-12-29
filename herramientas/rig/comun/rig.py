# -*- coding: utf-8 -*-
"""Poner huesos, pesos y clips a un GLB sin esqueleto con una FICHA en vez de un programa nuevo.

    herramientas\\blender\\comun\\lanzar.ps1 herramientas\\rig\\comun\\rig.py -Argumentos "<acción> ..."

    mirar <glb> [--nombre n] [--modelo N]      qué hay dentro y output/rig/<n>/mirar.png con rejilla
    ficha <glb> <nombre> [--modelo N] [--tipo bipedo|cuadrupedo|rigido] [--forzar]
                                               output/rig/<nombre>/ficha.json con las articulaciones ESTIMADAS
    huesos <nombre>                            huesos.png: los huesos de la ficha encima de la malla. MIRAR Y CORREGIR
    rigear <nombre>                            output/rig/<nombre>/<nombre>.glb
    poses <nombre | glb>                       poses.png: posturas extremas, en rojo lo que se estira más del 60 %
    revisar <nombre | glb>                     auditoría de pesos OK/FALLO (código 1 si hay algún FALLO)

Unidades de la ficha: Blender (Z arriba), el personaje MIRA A -Y, pies en z = 0, centrado en x e y, su lado izquierdo en +X.
Las que se ven en la rejilla de huesos.png.

FORMATO COMÚN
    "nombre", "tipo", "entrada" (GLB, relativo al repo), "modelo" (cuál de los que trae, 1..N), "giro_z" (grados para que
    mire a -Y), "estimadas" (lo que ha puesto la máquina y nadie ha mirado), "salida" (opcional, otra ruta del GLB),
    "textura_max" (1024).
"bipedo" (65 huesos mixamorig, `riggear` de tools/autorig_tendera.py)
    "alto" (0.95: se escala a esto antes de todo), "escala_final" (1.0: escala del GLB que sale),
    "donante" ("arte/modelos/goblin_base.glb"), "corte_donante" (0.89 quita el gorro del goblin_base; null con otros)
    "tronco": {Hips, Spine, Spine1, Spine2, Neck, Head, HeadTop_End: [x,y,z]}
    "extremidades": {Shoulder, Arm, ForeArm, Hand (muñeca), UpLeg, Leg (rodilla), Foot (tobillo), ToeBase, Toe_End}
                    lado IZQUIERDO (x > 0); el derecho es su espejo
    "derecha": {} mismas claves, solo para lo que no sea espejo (x negativa)
    "umbral_cabeza": [z0, z1] por encima todo es de Head, con rampa
    "clips": ["idle","walk","hablar"] del donante ([] = sin clips); "clips_mixamo": {"mi_clip": "Nombre en mixamo_clips.glb"}
    "reglas": [{"nombre":"bolsa", "caja":[x0,x1,y0,y1,z0,z1], "huesos":{"Hips":1}, "fuerza":1, "borde":0.015,
                "color":[r,g,b], "excepto_color":[r,g,b], "tolerancia":0.18, "excepto_piel":false}]
              (trenza, bolsa, falda, coroza...; color 0..1 de la textura). Falda o túnica hasta los tobillos:
              {"nombre":"falda", "caja":[-0.24,0.24,-0.5,0.5,0.14,0.44], "huesos":{"Hips":1}, "fuerza":0.9, "excepto_piel":true}
"cuadrupedo" (Wolf de arte/modelos/emberheart.glb con sus clips)
    "escala" (factor sobre el GLB de entrada: talla del lobo), "ymed_patas", "donante"
    "escalar_traslaciones": false (como el jabalí; true escala el vaivén de los clips al alto de patas, como el loberno)
    "medidas": {y0 (morro), ydel (patas delanteras), ytra (traseras), grupa (nace la cola), y1 (punta), barriga, lomo}
    "patas": {delL, delR, traL, traR: [x,y] del pie}; "orejas": {L, R: {"punta":[x,y,z], "largo"}} ({} = sin orejas)
"rigido" (objetos con partes que se mueven: una pieza, un hueso, peso 1)
    "alto" (null = tamaño original)
    "piezas": [{"nombre":"base"}, {"nombre":"tapa", "padre":"base", "caja":[...], "pivote":[x,y,z], "eje":[1,0,0],
                "angulo":90, "por_vertice":false}]
    Cada pieza suelta de la malla va entera a la primera caja que contenga su centro; lo demás, a la base.
    "por_vertice": true corta por vértice (para mallas de una sola pieza).
"""
import json
import os
import re
import sys

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(_AQUI, "..", "..", ".."))
for _d in (_AQUI, os.path.join(RAIZ, "herramientas", "blender", "comun"), os.path.join(RAIZ, "tools")):
    if _d not in sys.path:
        sys.path.insert(0, _d)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402

import taller as T  # noqa: E402
import r_malla as M  # noqa: E402
import r_bipedo as B  # noqa: E402
import r_cuadrupedo as C  # noqa: E402
import r_vista as V  # noqa: E402
from r_malla import ErrorRig  # noqa: E402

SALIDA = os.path.join(RAIZ, "output", "rig")
DONANTES = {"bipedo": "arte/modelos/goblin_base.glb", "cuadrupedo": "arte/modelos/emberheart.glb"}
USO = "Acciones: mirar <glb> | ficha <glb> <nombre> | huesos <nombre> | rigear <nombre> | poses <nombre> | revisar <nombre>"


def ruta_abs(p):
    if os.path.isabs(p):
        return p
    a = os.path.join(RAIZ, p)
    return a if os.path.exists(a) else os.path.abspath(p)


def relativa(p):
    try:
        r = os.path.relpath(p, RAIZ)
    except ValueError:
        return p
    return p if r.startswith("..") else r.replace("\\", "/")


def carpeta(nombre):
    return os.path.join(SALIDA, nombre)


def valida_nombre(n):
    if not re.fullmatch(r"[a-z0-9_]+", n):
        raise ErrorRig("El nombre \"%s\" no vale: minúsculas, cifras y guion bajo" % n)


def leer_ficha(nombre):
    valida_nombre(nombre)
    r = os.path.join(carpeta(nombre), "ficha.json")
    if not os.path.isfile(r):
        raise ErrorRig("No hay ficha en %s: primero `ficha <glb> %s`" % (r, nombre))
    try:
        with open(r, encoding="utf-8-sig") as h:
            f = json.load(h)
    except json.JSONDecodeError as x:
        raise ErrorRig("La ficha no es JSON válido: línea %d, columna %d: %s" % (x.lineno, x.colno, x.msg))
    faltan = [k for k in ("nombre", "tipo", "entrada") if k not in f]
    if faltan:
        raise ErrorRig("A la ficha le falta: %s" % ", ".join(faltan))
    if f["tipo"] not in ("bipedo", "cuadrupedo", "rigido"):
        raise ErrorRig("\"tipo\" es \"%s\": vale bipedo, cuadrupedo o rigido" % f["tipo"])
    if f["nombre"] != nombre:
        raise ErrorRig("La ficha de %s dice que se llama %s" % (nombre, f["nombre"]))
    return f


def escribir_ficha(f):
    """JSON con cada terna en una línea, para corregir a mano."""
    r = os.path.join(carpeta(f["nombre"]), "ficha.json")
    os.makedirs(os.path.dirname(r), exist_ok=True)
    t = json.dumps(f, indent=2, ensure_ascii=False)
    t = re.sub(r"\[\s+([^\[\]{}]*?)\s+\]", lambda m: "[" + re.sub(r"\s+", " ", m.group(1)) + "]", t)
    with open(r, "w", encoding="utf-8") as h:
        h.write(t + "\n")
    return r


def salida_de(f):
    return ruta_abs(f["salida"]) if f.get("salida") else os.path.join(carpeta(f["nombre"]), f["nombre"] + ".glb")


# ------------------------------------------------------------------ mirar
def mirar(glb, nombre=None, numero=1):
    ruta = ruta_abs(glb)
    obj, info = M.cargar(ruta)
    P, Tr = M.vertices(obj), M.triangulos(obj)
    nombre = nombre or re.sub(r"[^a-z0-9_]", "_", os.path.splitext(os.path.basename(ruta))[0].lower())
    valida_nombre(nombre)
    S = M.muestras(P, Tr)
    et = M.modelos(P, Tr, S)
    n = int(et.max()) + 1
    sueltas = M.piezas_sueltas(P, Tr)
    print("ARCHIVO   %s" % ruta)
    print("MALLAS    %d | triángulos %d | vértices %d | piezas sueltas %d" % (info["mallas"], len(Tr), len(P), sueltas.max() + 1))
    print("MODELOS   %d%s" % (n, "  *** varios en la misma malla: elige con --modelo ***" if n > 1 else ""))
    for i in range(n):
        q = P[et == i]
        print("   %d: x %+.2f..%+.2f  alto %.3f  %d vértices" % (i + 1, q[:, 0].min(), q[:, 0].max(), np.ptp(q[:, 2]), len(q)))
    print("ESQUELETO %s" % ("sí: %s huesos" % info["huesos"] if info["huesos"] else "no"))
    print("CLIPS     %s" % (", ".join(info["clips"]) if info["clips"] else "ninguno"))
    print("TEXTURAS  %s" % ("; ".join(info["texturas"]) if info["texturas"] else "ninguna"))
    if not 1 <= numero <= n:
        raise ErrorRig("El GLB trae %d modelo(s) y se pide el %d" % (n, numero))
    q = P[et == numero - 1]
    Sm = M.muestras(P, Tr[et[Tr[:, 0]] == numero - 1])
    tipo, por = M.tipo_de(Sm)
    giro = M.giro_bipedo(Sm) if tipo == "bipedo" else M.giro_cuadrupedo(Sm)
    ext = np.ptp(q, axis=0)
    print("MODELO %d  alto %.3f | ancho x %.3f | fondo y %.3f | pies en z %.3f %s"
          % (numero, ext[2], ext[0], ext[1], q[:, 2].min(), "(bien)" if abs(q[:, 2].min()) < 0.01 * ext[2] else "(se apoyará en 0 al hacer la ficha)"))
    print("TIPO      %s (%s)" % (tipo, por))
    print("MIRA A    %s" % ("-Y (bien)" if giro == 0 else "hay que girarlo %d grados en Z (estimado; compruébalo en la imagen)" % giro))
    print("SIMETRÍA  %.2f %% del alto de error medio con su espejo" % M.simetria(M.girar(q, giro)))

    lo, hi = P.min(axis=0), P.max(axis=0)
    paso = V.paso_de(float((hi - lo).max()))

    def numeros(v, img):
        for i in range(n):
            x, y = v.px((P[et == i].min(axis=0) + P[et == i].max(axis=0)) / 2)
            T.texto(img, x - 8, y - 8, str(i + 1), escala=4)

    entero = V.vistas_de(P, [("ARCHIVO ENTERO, desde -Y", V.FRENTE), ("ARCHIVO ENTERO, planta (abajo = -Y)", V.PLANTA)],
                         700, marcas=[numeros])
    if n > 1:
        M.quedarse_con(obj, et == numero - 1)
    k = 1.0 if tipo != "bipedo" else 0.95 / max(ext[2], 1e-9)
    Q = M.centrar(M.girar(M.vertices(obj), giro)) * k
    M.poner_vertices(obj, Q)
    u = "unidades de ficha (alto 0.95)" if tipo == "bipedo" else "unidades del archivo, centrado"
    solo = V.vistas_de(Q, [("FRENTE | " + u, V.FRENTE), ("LADO (cara a la izquierda)", V.LADO),
                           ("ESPALDA", V.ESPALDA), ("PLANTA (abajo = delante)", V.PLANTA)], 760)
    r = os.path.join(carpeta(nombre), "mirar.png")
    T.guardar(r, T.apilar([V.juntar(entero, 2), V.juntar(solo, 2)]))
    print("IMAGEN    %s" % r)
    return {"modelos": n, "tipo": tipo, "giro": giro}


# ------------------------------------------------------------------ ficha
def hacer_ficha(glb, nombre, numero=None, tipo=None, forzar=False):
    valida_nombre(nombre)
    if os.path.isfile(os.path.join(carpeta(nombre), "ficha.json")) and not forzar:
        raise ErrorRig("Ya hay ficha de %s (quizá corregida a mano); --forzar para rehacerla" % nombre)
    ruta = ruta_abs(glb)
    if tipo == "rigido" and numero is None:
        numero = 0
    elif numero is None:
        numero = 1
    obj, info, n = M.elegir(ruta, numero)
    P, Tr = M.vertices(obj), M.triangulos(obj)
    S = M.muestras(P, Tr)
    if tipo is None:
        tipo = M.tipo_de(S)[0]
    if info["huesos"]:
        print("AVISO el GLB ya trae esqueleto: se tira y se hace de nuevo")
    f = {"nombre": nombre, "tipo": tipo, "entrada": relativa(ruta), "modelo": numero, "modelos_detectados": n, "textura_max": 1024}
    avisos = []
    if tipo == "bipedo":
        giro = M.giro_bipedo(S)
        alto = 0.95
        Q = M.centrar(M.girar(P, giro))
        k = alto / float(np.ptp(Q[:, 2]))
        Sq = M.muestras(Q * k, Tr)
        par, avisos = B.estimar(Sq, alto)
        f.update({"giro_z": giro, "alto": alto, "escala_final": 1.0, "donante": DONANTES["bipedo"], "corte_donante": 0.89})
        f.update(par)
        f.update({"derecha": {}, "clips": ["idle", "walk", "hablar"], "clips_mixamo": {}, "reglas": [],
                  "estimadas": list(par["tronco"]) + list(par["extremidades"]) + ["umbral_cabeza", "giro_z"]})
    elif tipo == "cuadrupedo":
        giro = M.giro_cuadrupedo(S)
        M.poner_vertices(obj, M.girar(P, giro))
        donante = os.path.join(RAIZ, DONANTES["cuadrupedo"])
        par, k, avisos = C.estimar(obj, donante)
        ymed = (par["medidas"]["ydel"] + par["medidas"]["ytra"]) / 2
        f.update({"giro_z": giro, "escala": round(k, 6), "ymed_patas": round(ymed, 4), "donante": DONANTES["cuadrupedo"],
                  "escalar_traslaciones": False})
        f.update(par)
        f["estimadas"] = ["medidas", "patas", "orejas", "giro_z"]
    elif tipo == "rigido":
        Q = M.centrar(P)
        et = M.piezas_sueltas(Q, Tr)
        ids, cuantos = np.unique(et, return_counts=True)
        orden = ids[np.argsort(-cuantos)]
        piezas = [{"nombre": "base", "pivote": [0.0, 0.0, 0.0]}]
        for j, i in enumerate(orden[1:6]):
            lo, hi = Q[et == i].min(axis=0), Q[et == i].max(axis=0)
            piezas.append({"nombre": "pieza%d" % (j + 1), "padre": "base",
                           "caja": [round(float(v), 4) for k_ in range(3) for v in (lo[k_] - 0.002, hi[k_] + 0.002)],
                           "pivote": [round(float((lo[0] + hi[0]) / 2), 4), round(float(hi[1]), 4), round(float(lo[2]), 4)],
                           "eje": [1, 0, 0], "angulo": 90, "por_vertice": False})
        if len(piezas) == 1:
            avisos.append("la malla es de UNA sola pieza: añade a mano las piezas móviles con \"caja\" y \"por_vertice\": true")
        f.update({"giro_z": 0, "alto": None, "piezas": piezas, "estimadas": ["piezas"]})
    else:
        raise ErrorRig("--tipo: bipedo, cuadrupedo o rigido")
    for a in avisos:
        print("AVISO " + a)
    print("FICHA %s (%s, modelo %d de %d) -> %s" % (nombre, tipo, numero, n, escribir_ficha(f)))
    print("Lo que hay en \"estimadas\" NO lo ha mirado nadie: ahora `huesos %s`." % nombre)
    return f


# ------------------------------------------------------------------ preparar, huesos y rigear
def preparar_bipedo(f):
    obj, _, _ = M.elegir(ruta_abs(f["entrada"]), int(f.get("modelo", 1)))
    Q = M.centrar(M.girar(M.vertices(obj), float(f.get("giro_z", 0))))
    Q *= float(f.get("alto", 0.95)) / float(np.ptp(Q[:, 2]))
    M.poner_vertices(obj, Q)
    B.validar(f, Q)
    return obj


def preparar_rigido(f):
    obj, _, _ = M.elegir(ruta_abs(f["entrada"]), int(f.get("modelo", 0)))
    Q = M.centrar(M.girar(M.vertices(obj), float(f.get("giro_z", 0))))
    if f.get("alto"):
        Q *= float(f["alto"]) / float(np.ptp(Q[:, 2]))
    M.poner_vertices(obj, Q)
    piezas = f.get("piezas")
    if not piezas or piezas[0].get("padre"):
        raise ErrorRig("Ficha mala: \"piezas\" necesita primero la base (sin \"padre\")")
    nombres = [p.get("nombre") for p in piezas]
    for p in piezas[1:]:
        if p.get("padre") not in nombres or not p.get("caja") or not p.get("pivote"):
            raise ErrorRig("Ficha mala: la pieza \"%s\" necesita \"padre\" existente, \"caja\" y \"pivote\"" % p.get("nombre"))
    return obj, Q, piezas


def huesos(nombre):
    f = leer_ficha(nombre)
    lista = []
    if f["tipo"] == "bipedo":
        obj = preparar_bipedo(f)
        t, e, d = f["tronco"], f["extremidades"], f.get("derecha") or {}
        cadena = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End"]
        for a, b in zip(cadena, cadena[1:] + [None]):
            lista.append((a, t[a], t[b] if b else None, 0))
        for lado, s in (("L", 1), ("R", -1)):
            p = {n: (d[n] if s < 0 and n in d else [v[0] * s, v[1], v[2]]) for n, v in e.items()}
            for ch in (("Shoulder", "Arm", "ForeArm", "Hand"), ("UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")):
                for a, b in zip(ch, ch[1:] + (None,)):
                    lista.append((a, p[a], p[b] if b else None, s))
        Q = M.vertices(obj)
    elif f["tipo"] == "cuadrupedo":
        obj = C.preparar(f, ruta_abs(f["entrada"]))
        Q = M.vertices(obj)
        arm, _, _, basura, _ = C.ajustar_huesos(obj, f, ruta_abs(f.get("donante", DONANTES["cuadrupedo"])))
        for b in arm.data.bones:
            if b.use_deform:
                c = b.name[-1]
                rot = b.name.replace(".L", "") if not b.name.endswith(".R") else ""
                if rot.startswith("Ear") and rot != "Ear1":
                    rot = ""
                lista.append((rot, tuple(arm.matrix_world @ b.head_local), tuple(arm.matrix_world @ b.tail_local),
                              1 if b.name.endswith(".L") else (-1 if c == "R" and b.name.endswith(".R") else 0)))
        for o in basura + [arm]:
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        obj, Q, piezas = preparar_rigido(f)
        for p in piezas:
            pv, eje = np.array(p.get("pivote", (0, 0, 0)), float), np.array(p.get("eje", (0, 0, 1)), float)
            lista.append((p["nombre"], pv, pv + eje * 0.15 * float(np.ptp(Q[:, 2])), 1 if p.get("padre") else 0))
    lados = [("FRENTE (rojo = izquierda del personaje, +x)", V.FRENTE), ("LADO (cara a la izquierda)", V.LADO)]
    if f["tipo"] == "cuadrupedo":
        lados = [("LADO (cara a la izquierda)", V.LADO), ("FRENTE", V.FRENTE), ("PLANTA", V.PLANTA)]
    ims = V.vistas_de(Q, lados, 1400 if f["tipo"] == "bipedo" else 1200, marcas=[V.dibujar_huesos(lista)])
    r = os.path.join(carpeta(nombre), "huesos.png")
    T.guardar(r, V.juntar(ims, 2 if f["tipo"] == "bipedo" else 1))
    print("HUESOS -> %s" % r)


def rigear_rigido(f, salida):
    obj, Q, piezas = preparar_rigido(f)
    Tr = M.triangulos(obj)
    et = M.piezas_sueltas(Q, Tr)
    de_quien = np.zeros(len(Q), int)
    centros = {i: (Q[et == i].min(axis=0) + Q[et == i].max(axis=0)) / 2 for i in np.unique(et)}
    puesto = np.zeros(len(Q), bool)
    for k, p in enumerate(piezas[1:], 1):
        c = np.array(p["caja"], float).reshape(3, 2)
        dentro = lambda q: np.all((q >= c[:, 0]) & (q <= c[:, 1]), axis=-1)
        if p.get("por_vertice"):
            m = dentro(Q) & ~puesto
        else:
            suyas = [i for i, q in centros.items() if dentro(q)]
            m = np.isin(et, suyas) & ~puesto
        if not m.any():
            raise ErrorRig("La pieza \"%s\" no coge ningún vértice: revisa su caja" % p["nombre"])
        de_quien[m] = k
        puesto |= m
    arm = bpy.data.armatures.new("Armature")
    ao = bpy.data.objects.new("Armature", arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for p in piezas:
        b = arm.edit_bones.new(p["nombre"])
        b.head = Vector(p.get("pivote", (0, 0, 0)))
        b.tail = b.head + Vector((0, 0, 0.1 * float(np.ptp(Q[:, 2]))))
    for p in piezas[1:]:
        arm.edit_bones[p["nombre"]].parent = arm.edit_bones[p["padre"]]
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.vertex_groups.clear()
    for k, p in enumerate(piezas):
        obj.vertex_groups.new(name=p["nombre"]).add(np.where(de_quien == k)[0].tolist(), 1.0, "REPLACE")
        print("pieza %-12s %d vértices" % (p["nombre"], (de_quien == k).sum()))
    obj.parent = ao
    obj.modifiers.new("Armature", "ARMATURE").object = ao
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    ao.select_set(True)
    bpy.ops.export_scene.gltf(filepath=salida, export_format="GLB", use_selection=True, export_animations=False,
                              export_skins=True, export_image_format="AUTO")


def rigear(nombre):
    f = leer_ficha(nombre)
    salida = salida_de(f)
    if os.path.normcase(salida).startswith(os.path.normcase(os.path.join(RAIZ, "arte") + os.sep)):
        raise ErrorRig("La salida no puede ir a arte/: cópiala tú cuando esté aprobada")
    os.makedirs(os.path.dirname(salida), exist_ok=True)
    if f["tipo"] == "bipedo":
        obj = preparar_bipedo(f)
        obj.name = "preparado"
        preparado = os.path.join(carpeta(nombre), "preparado.glb")
        M.exportar_malla(obj, preparado)
        B.rigear(f, preparado, salida, RAIZ)
    elif f["tipo"] == "cuadrupedo":
        C.validar(f)
        C.rigear(f, ruta_abs(f["entrada"]), salida, RAIZ)
    else:
        rigear_rigido(f, salida)
    print("RIG -> %s (%.1f MB)" % (salida, os.path.getsize(salida) / 1e6))
    return salida


def glb_de(que):
    """nombre de ficha o ruta de un GLB -> (ruta, tipo, carpeta de salida, piezas)."""
    if que.lower().endswith(".glb"):
        ruta = ruta_abs(que)
        arm, _ = V.abrir_rig(ruta)
        tipo = "cuadrupedo" if "Ear1.L" in arm.data.bones else "bipedo"
        return ruta, tipo, carpeta(re.sub(r"[^a-z0-9_]", "_", os.path.splitext(os.path.basename(ruta))[0].lower())), None
    f = leer_ficha(que)
    return salida_de(f), f["tipo"], carpeta(que), f.get("piezas")


def poses(que):
    ruta, tipo, dir_, piezas = glb_de(que)
    r = os.path.join(dir_, "poses.png")
    tabla = V.hoja_poses(ruta, r, tipo, piezas)
    print("\n".join(tabla))
    with open(os.path.join(dir_, "poses.txt"), "w", encoding="utf-8") as h:
        h.write("\n".join(tabla) + "\n")
    print("POSES -> %s" % r)
    return tabla


def revisar(que):
    ruta, _, dir_, _ = glb_de(que)
    res = V.revisar(ruta)
    lineas = ["%s %s" % ("OK   " if ok else "FALLO", t) for ok, t in res]
    print("\n".join(lineas))
    os.makedirs(dir_, exist_ok=True)
    with open(os.path.join(dir_, "revisar.txt"), "w", encoding="utf-8") as h:
        h.write("\n".join(lineas) + "\n")
    n = sum(not ok for ok, _ in res)
    print("REVISAR: %d FALLO de %d" % (n, len(res)))
    return n


def main(argv):
    pos, op = [], {}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--modelo", "--tipo", "--nombre"):
            if i + 1 >= len(argv):
                raise ErrorRig("Falta el valor de %s" % a)
            op[a[2:]] = argv[i + 1]
            i += 1
        elif a == "--forzar":
            op["forzar"] = True
        elif a.startswith("--"):
            raise ErrorRig("Opción desconocida %s. %s" % (a, USO))
        else:
            pos.append(a)
        i += 1
    if not pos:
        raise ErrorRig(USO)
    accion, resto = pos[0], pos[1:]
    esperan = {"mirar": 1, "ficha": 2, "huesos": 1, "rigear": 1, "poses": 1, "revisar": 1}
    if accion not in esperan or len(resto) != esperan[accion]:
        raise ErrorRig(USO)
    numero = int(op["modelo"]) if "modelo" in op else None
    if accion == "mirar":
        mirar(resto[0], op.get("nombre"), numero or 1)
    elif accion == "ficha":
        hacer_ficha(resto[0], resto[1], numero, op.get("tipo"), op.get("forzar", False))
    elif accion == "huesos":
        huesos(resto[0])
    elif accion == "rigear":
        rigear(resto[0])
    elif accion == "poses":
        poses(resto[0])
    elif revisar(resto[0]):
        return 1
    return 0


if __name__ == "__main__":
    argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    try:
        codigo = main(argumentos)
    except ErrorRig as x:
        print("ERROR:", x)
        codigo = 1
    if codigo:
        sys.exit(codigo)
