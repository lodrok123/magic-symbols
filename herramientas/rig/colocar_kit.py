"""COLOCA una pieza suelta de un kit de oficio (Meshy, malla densa, sin esqueleto) sobre un cuerpo, lista para `encajar_ropa.py`.

    blender -b -P herramientas/rig/colocar_kit.py -- <pieza.glb> <cuerpo_encaje.glb> <salida.glb> <kit.json> <pieza>

Por qué existe: `encajar_ropa.py` coloca por ALTURAS alrededor del eje del cuerpo (una túnica, una capa). Las piezas de un kit por oficio
(1/1/2027, el cantero) vienen cada una en su archivo y varias no van en el eje: una bota va en un pie, un brazal a lo largo del antebrazo.
Este paso reduce la pieza, la lleva a su sitio en el espacio del cuerpo y escribe un .glb; después `encajar_ropa.py` (con `ya_colocada`)
la saca de la piel, le pasa los pesos y la exporta como cualquier otra prenda.

Antes de colocarla suelda las costuras, la reduce a `tris` triángulos y le hace una textura PROPIA de `textura` píxeles (1024): ver
`rehacer_textura`.

`kit.json`: {"<pieza>": {"tris": N, "modo": ..., ...}}. Modos (medidas en metros, en el espacio de Blender del cuerpo: Z arriba, −Y delante):

  "caja"    la caja de la pieza va a una caja del cuerpo: "z": [abajo, arriba]; "ancho" y "fondo" (tamaño en X y en Y; sin ellos, la misma
            escala que en Z); "centro": [x, y]. Con "de": [a, b] la caja se mide solo con la franja de la pieza entre esas alturas (0 = su
            punto más bajo, 1 = el más alto): el cinturón se coloca por su aro y la correa y el martillo van detrás.
            "mangas": {"x0", "x1"}: gira cada manga alrededor del hombro hasta la dirección del brazo del cuerpo (rampa de |x| = x0 a x1).
            Con "bajo": [[x, z], [x, z]] (un vestido, cuya falda también pasa de x0): lo que queda por debajo de esa raya no es manga.
            "mangas": true pone los tres números desde el hombro del cuerpo.
            "arriba": [ancho, fondo] (una falda, un pantalón, un delantal de cintura): el ancho y el fondo los da la CINTURILLA de la pieza
            (su 6 % de arriba, o "arriba_franja"), que va a esas medidas y al centro; el resto la sigue.
            "vuelo": [z, factor]: estrecha (o abre) la falda en X e Y, desde nada a la altura z hasta `factor` en el bajo.
  "espalda_del_frente": true (2/1/2027): la espalda toma la tela del frente (ver `espalda_del_frente`), para los vestidos de un lote a los que
            Meshy les pintó la espalda con la tela de otra pieza.
  "recorte": "<ruta.png>" (2/1/2027, ronda de pulido de las mouras): la pieza se PINTA con el dibujo de la referencia (el recorte del que salió),
            proyectado de frente: ver `pintar_con_recorte`. Con trece piezas por lámina Meshy mezcló telas y emborronó el dibujo; la forma sí vale.
            "recorte_espalda": "frente" (por omisión: la espalda repite el frente), "lisa" (la tela dominante del recorte, con el claroscuro de
            Meshy), "meshy" (se queda la de Meshy) o una ruta .png (otro dibujo para la espalda, visto desde atrás).
            "recorte_lados": "lisa": los COSTADOS (lo que mira de lado, donde el dibujo sale estirado en rayas) van en la tela dominante;
                             "vuelta": el dibujo da la vuelta a la pieza (una cenefa sigue por el costado, sin rayas);
                             "meshy": los costados se quedan con la textura generada (una piel, un cuero que ya salió bien).
            "recorte_tela": "#rrggbb" o [x, z] (un punto del recorte, de 0 a 1, z hacia arriba): el color de la tela LISA para
                             "recorte_espalda"/"recorte_lados" = "lisa". Sin él, la mediana del recorte entero.
            "recorte_caja": [x0, z0, x1, z1] (fracciones de la caja del dibujo, 0 0 1 1 = entera) si la malla no ocupa todo el dibujo.
            No sirve con "giro" ni "uno_del_par" (la pieza ya no está como en el dibujo).
  "subdividir": n (cualquier modo; 2/1/2027, piezas de `meshy-t3`, que llegan con 2 000 a 6 000 triángulos): antes de nada, pasa los
            triángulos a cuadrados y subdivide n veces. La silueta deja de verse a facetas; el color no cambia.
  "giro": [x, y, z] (grados, cualquier modo; antes de colocar): una mochila mira hacia atrás, una bandolera hacia el costado.
  "solo_frente": f (un delantal que Meshy cerró como un tubo): se tira lo que queda detrás de esa fracción de su fondo (0 = delante).
  "cortar_sobre": z (ya colocada): se tira lo que queda por encima de esa altura (unos bombachos bajo un vestido: solo la pernera).
  "uno_del_par": true (unas botas que llegaron las dos en una pieza): se queda con la del lado +X.
  "pie"     una bota: la suela al suelo, "alto" hasta donde sube, la caña centrada en el tobillo (hueso Foot) y la puntera hacia delante.
            "ancho" estrecha o ensancha en X y "largo" en Y (1 = proporcional); "puntera": cuánto sobresale de la punta del pie.
            Un zapato: "largo_pie" (metros del talón a la puntera) manda en el tamaño, y "alto" solo en su altura. Se hace la del lado +X y se refleja la otra.
  "hueso"   un tubo a lo largo de un hueso: "de" y "a" (nombres de hueso del lado izquierdo, sin prefijo), "tramo": [t0, t1] sobre ese
            segmento (0 = "de"), "radio": escala de la sección respecto al largo (1 = proporcional). La boca ANCHA de la pieza va hacia "a"
            si "ancha_hacia_a" es cierto. Se hace el lado +X y se refleja el otro.

  "cabeza"  una cabeza de recambio (1/1/2027, caras para los vecinos): busto de Meshy con su cara, sus orejas y su pelo. Se corta por donde el
            cuello es más estrecho (se tira el busto), se escala por "escala" (metros por unidad del modelo: sale de la lámina, para que todas las
            cabezas guarden entre sí el tamaño con que están dibujadas), se apoya el corte en el ANILLO del cuello del cuerpo ("anillo": altura,
            1,36 en habitante_varon; "cuello": [ancho, fondo, x, y] si el del cuerpo no se puede medir solo) y el cuello de la cabeza se va
            cerrando hasta ese anillo. "melena": true para una cabeza con pelo o trenzas junto al cuello: el cuello se busca por delante
            (`cuello_por_delante`; pide "barbilla" y admite "cara_x"), el corte va "cuello_visto" metros bajo la barbilla y solo se cierra el
            cuello, no el pelo. La textura se lleva a los colores de partida del
            cuerpo (pelo naranja y su tono de piel), que es lo que el juego sabe recolorear: ver `colores_de_partida`.

Blender 5.x, modo fondo.
"""
import json
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector


def importar(ruta: str) -> list:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ruta)
    return [o for o in bpy.data.objects if o not in antes]


def reducir(o, tris_objetivo: int) -> None:
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if tris <= tris_objetivo:
        return
    m = o.modifiers.new("reducir", 'DECIMATE')
    m.decimate_type = 'COLLAPSE'
    m.ratio = tris_objetivo / float(tris)
    m.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


PELO_BASE = (1.0, 0.32, 0.145)        # el naranja del pelo de los cuerpos base (lineal), a valor 1
PIEL_BASE = (0.973, 0.509, 0.347)     # su tono de piel (lineal)


def rodeado_de_pelo(pos, es_pelo, validos, n: int = 40, radio: int = 1):
    """Por texel: qué parte de lo que tiene alrededor EN LA CABEZA (no en la textura, que está en mil islas) es pelo. `pos`: la posición de
    cada texel en la caja de la pieza (0..1). Se cuenta en una rejilla de n³ celdas, cada una con sus vecinas a `radio`."""
    idx = np.clip((pos * n).astype(int), 0, n - 1)
    lin = (idx[:, :, 0] * n + idx[:, :, 1]) * n + idx[:, :, 2]
    m = n + 2 * radio

    def rejilla(pesos):
        g = np.bincount(lin[validos], weights=pesos[validos].astype(float), minlength=n ** 3).reshape(n, n, n)
        g = np.pad(g, radio)
        for eje in range(3):
            g = sum(np.roll(g, d, eje) for d in range(-radio, radio + 1))
        return g[radio:m - radio, radio:m - radio, radio:m - radio]
    total = rejilla(np.ones(es_pelo.shape))
    pelo = rejilla(es_pelo)
    parte = pelo / np.maximum(total, 1.0)
    return parte.reshape(-1)[lin]


def colores_de_partida(px, guia=None, cana: bool = False, por_saturacion: bool = False, todo_pelo_atras: bool = False, saturacion_piel=None):
    """La textura de una cabeza, a los colores de partida de los cuerpos. El juego cambia el color de pelo y de piel de cada vecino midiendo el texel
    (MaterialPersonaje3D, RECOLOR): pelo = muy saturado y a media luz, piel = poco saturada y clara. Una cabeza de Meshy trae su propio castaño y su
    propio moreno, con sombras pintadas: ni se recolorearía ni casaría con el cuello del cuerpo. Aquí cada texel se clasifica (pelo / piel / blanco /
    línea oscura) y el pelo y la piel toman el color base, conservando parte de su claroscuro (mechones, arrugas, pecas). Lo blanco o gris (ojos,
    canas) y las líneas oscuras (pestañas, pupila) se quedan como están. `px`: alto × ancho × 4, lineal.
    `guia`: {"sombra": oclusión (1 = al aire), "normal": hacia dónde mira cada texel, "alto": 0 en el corte del cuello y 1 en la coronilla}. El
    cuerpo se dibuja con luz PLANA (Pj3D, modo de luz 0): sin sombra pintada, una cara esculpida se queda en un óvalo liso con ojos, sin nariz
    ni boca. Con la guía, la piel lleva pintada su sombra (luz de arriba y de frente + pliegues), y se desvanece hacia el cuello para que el
    borde tenga exactamente el color del cuello del cuerpo.
    `cana` ("cana": true en el kit): el pelo es gris claro, más claro que la piel, y la regla de arriba lo tomaría por piel y a la piel por
    pelo. Aquí se separan por saturación: lo menos saturado es pelo (se deja gris, sin el tinte cálido, para que el shader no lo tiña como
    piel) y el resto piel. Una cabeza cana no cambia de color de pelo con el vecino.
    `por_saturacion` ("pelo_por_saturacion": true en el kit): un pelo cobrizo claro tiene la misma luz que la piel y la regla de arriba lo
    parte por la mitad (lo claro a piel). Con esto los dos grupos se separan sobre todo por saturación: el más saturado es el pelo.
    `todo_pelo_atras`: ver más abajo."""
    rgb = px[:, :, :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    lleno = mx > 0.004
    blanco = lleno & (sat < 0.25)
    cand = lleno & (sat >= 0.25) & (mx > 0.012)
    if cand.sum() < 100:
        return px, "sin color que clasificar"
    # Dos grupos por luz y saturación: el oscuro y saturado es el pelo; el claro, la piel.
    f = np.stack([np.log(mx[cand]), sat[cand] * 1.5], axis=1)
    orden = np.argsort(f[:, 0])
    if por_saturacion:
        f = np.stack([np.log(mx[cand]) * 0.3, sat[cand] * -4.0], axis=1)      # el grupo 0 (el «oscuro») es el más saturado
        orden = np.argsort(f[:, 1])
    c = np.array([f[orden[: len(orden) // 4]].mean(axis=0), f[orden[-(len(orden) // 4):]].mean(axis=0)])
    for _ in range(12):
        d = ((f[:, None, :] - c[None, :, :]) ** 2).sum(axis=2)
        g = d.argmin(axis=1)
        for i in (0, 1):
            if (g == i).any():
                c[i] = f[g == i].mean(axis=0)
    separados = por_saturacion or math.exp(c[1, 0]) / math.exp(c[0, 0]) > 1.7
    pelo = np.zeros(mx.shape, dtype=bool)
    piel = np.zeros(mx.shape, dtype=bool)
    if separados:
        pelo[cand] = g == 0
        piel[cand] = g == 1
    else:
        piel[cand] = True      # solo hay un color con tono: la piel (una cabeza cana)
    gris = np.zeros(mx.shape, dtype=bool)
    if cana:
        base = lleno & (mx > 0.05)
        x = sat[base]
        c0, c1 = float(np.percentile(x, 20)), float(np.percentile(x, 80))
        for _ in range(12):
            bajo = np.abs(x - c0) < np.abs(x - c1)
            c0, c1 = float(x[bajo].mean()), float(x[~bajo].mean())
        gris = base & (sat < (c0 + c1) * 0.5)
        pelo[:] = False
        piel = base & ~gris
        if guia is not None and piel.any() and gris.any():
            # La nuca en sombra viene pintada de castaño oscuro: lo oscuro que mira hacia atrás es pelo, y se pone del gris del resto.
            nuca = piel & (mx < 0.72 * float(np.median(mx[piel]))) & (guia["normal"][:, :, 1] > 0.15) & (guia["pos"][:, :, 1] > 0.55)
            piel &= ~nuca
            px = px.copy()
            px[nuca, :3] = float(np.median(mx[gris])) * 0.8
            rgb = px[:, :, :3]
            mx = rgb.max(axis=2)
            gris |= nuca
    if guia is not None and "pos" in guia:
        # Un mechón claro tiene el color de la piel (más aún en una cabeza morena) y un pliegue oscuro de la nuca no parece cana: lo que
        # salió piel pero está rodeado de pelo en la cabeza, es pelo. Sin esto, al teñir el pelo de negro quedaban mechas de color carne.
        # Donde en una cabeza con pelo solo hay pelo (la coronilla, lo que mira hacia arriba, detrás de las orejas por encima de la nuca)
        # basta con un tercio de pelo alrededor; en el resto hacen falta dos tercios, o se comería la frente y las cejas a bloques.
        p, nz = guia["pos"], guia["normal"][:, :, 2]
        zona = (p[:, :, 2] > 0.88) | ((p[:, :, 2] > 0.72) & (nz > 0.45)) | ((p[:, :, 1] > 0.62) & (p[:, :, 2] > 0.38))
        cuanto = rodeado_de_pelo(p, pelo | gris, lleno)
        vuelta = piel & ((cuanto > 0.66) | (zona & (cuanto > 0.30)))
        # Un mechón ancho se come desde sus bordes, en varias pasadas; solo detrás y lejos de las orejas o en la coronilla, donde no hay
        # cara que estropear (en la frente, las pasadas se comían la línea del pelo a bloques).
        atras = ((p[:, :, 1] > 0.62) & (p[:, :, 2] > 0.38) & (np.abs(p[:, :, 0] - 0.5) < 0.36)) | (p[:, :, 2] > 0.92)
        for _ in range(3):
            vuelta |= piel & atras & (rodeado_de_pelo(p, pelo | gris | vuelta, lleno) > 0.25)
        piel &= ~vuelta
        if cana:
            px = px.copy()
            px[vuelta, :3] = float(np.median(mx[gris])) * 0.85
            rgb = px[:, :, :3]
            mx = rgb.max(axis=2)
            gris |= vuelta
        else:
            pelo |= vuelta
    # El iris es tan oscuro y saturado como el pelo: lo que toca el blanco del ojo no se cuenta como pelo.
    ojo = blanco & (mx > 0.45)
    cerca = ojo.copy()
    for _ in range(max(2, mx.shape[0] // 90)):
        cerca = cerca | np.roll(cerca, 1, 0) | np.roll(cerca, -1, 0) | np.roll(cerca, 1, 1) | np.roll(cerca, -1, 1)
    pelo &= ~cerca
    med_pelo = float(np.median(mx[pelo])) if pelo.any() else 0.0
    luz = mx.copy()      # la luz con la que se pinta el pelo: la de la textura, salvo lo que se aclara aquí
    if guia is not None and "pos" in guia:
        p, n = guia["pos"], guia["normal"]
        if por_saturacion and piel.any():
            # La cara: pecas, colorete y labios son tan saturados como un pelo cobrizo. En el óvalo de la cara, lo que salió pelo y no es
            # oscuro (cejas, pestañas) vuelve a ser piel.
            cara = (n[:, :, 1] < -0.35) & (np.abs(p[:, :, 0] - 0.5) < 0.2) & (p[:, :, 2] > 0.22) & (p[:, :, 2] < 0.78) & (p[:, :, 1] < 0.42)
            vuelve = pelo & cara & (mx > 0.6 * float(np.median(mx[piel])))
            pelo &= ~vuelve
            piel |= vuelve
        # LO DE ATRÁS, A OSCURAS (1/1/2027, las doce de mujer): de una lámina de frente, Meshy pinta la parte de atrás del pelo mucho más
        # oscura (casi negra), con un corte seco de perfil. Detrás de las orejas y en la coronilla no hay más que pelo: lo oscuro de ahí
        # es pelo, y se sube a la luz del resto conservando sus mechones.
        atras = ((p[:, :, 1] > 0.48) | (p[:, :, 2] > 0.90)) & lleno & ~cerca
        if cana and gris.any():
            claro = float(np.percentile(mx[gris], 75))
            osc = atras & (mx < 0.5 * claro)
            if osc.sum() > 50:
                px = px.copy()
                px[osc, :3] = (mx[osc] * (0.8 * claro / float(np.median(mx[osc]))))[:, None]
                rgb = px[:, :, :3]
                mx = rgb.max(axis=2)
                piel &= ~osc
                gris |= osc
        elif pelo.any():
            # Lo oscuro de atrás es pelo aunque la cuenta de arriba lo diera por piel (un castaño oscuro satura menos que un cobrizo)...
            osc = atras & (mx < 0.6 * med_pelo)
            if osc.sum() > 50:
                luz[osc] = mx[osc] * (0.85 * med_pelo / float(np.median(mx[osc])))
                piel &= ~osc
                pelo |= osc
            # ...y lo que ahí no tiene color y no es claro (un negro sin saturar), también: las mechas canas y los adornos claros se quedan.
            pelo |= atras & ~piel & ~gris & (sat < 0.25) & (mx < 0.9 * med_pelo)
            if todo_pelo_atras:
                # "todo_pelo_atras": true en el kit, para un recogido de pelo oscuro con brillos anchos que salen piel y no se tiñen: detrás
                # de la cara, por encima de la nuca y entre las orejas, todo lo que salió piel es pelo.
                brillo = piel & (p[:, :, 1] > 0.55) & (p[:, :, 2] > 0.45) & (np.abs(p[:, :, 0] - 0.5) < 0.33)
                piel &= ~brillo
                pelo |= brillo
    res = px.copy()
    nota = "piel %d %%" % round(100.0 * piel.sum() / max(1, lleno.sum()))
    if gris.any():
        res[gris, :3] = mx[gris][:, None] * np.array((1.0, 0.95, 0.90))[None, :]
        nota += ", canas %d %%" % round(100.0 * gris.sum() / max(1, lleno.sum()))
    if pelo.any():
        med = med_pelo
        linea = pelo & (luz < med * 0.25)
        pelo &= ~linea
        k = np.clip(luz[pelo] / med, 0.8, 1.5) * 0.52      # el pelo de los cuerpos base ronda 0,50 de luz; el shader lo da por pelo desde 0,40
        res[pelo, :3] = np.array(PELO_BASE)[None, :] * k[:, None]
        nota += ", pelo %d %%" % round(100.0 * pelo.sum() / max(1, lleno.sum()))
    if piel.any():
        # Lo mucho más oscuro que la piel (pupila, pestañas, la línea de la boca) no es piel: se queda como está.
        piel &= mx > 0.5 * float(np.median(mx[piel]))
        med = float(np.median(mx[piel]))
        # El color de cada texel respecto al de su piel (labios más rosas, mejillas, pecas) se conserva sobre el tono base.
        media = np.median(rgb[piel], axis=0)
        col = np.array(PIEL_BASE)[None, :] * np.clip(rgb[piel] / media[None, :], 0.4, 1.3) ** 0.8
        if guia is not None:
            n = guia["normal"][piel]
            s = n[:, 1] * -0.45 + n[:, 2] * 0.89      # luz de frente (−Y) y de arriba
            t = np.clip((s + 0.15) / 0.55, 0.0, 1.0)
            luz = 1.0 - 0.20 * (1.0 - t * t * (3.0 - 2.0 * t))
            oc = 1.0 - 0.30 * np.clip((0.90 - guia["sombra"][piel]) / 0.5, 0.0, 1.0)
            col = col * (luz * oc)[:, None]
            w = np.clip((guia["alto"][piel] - 0.08) / 0.14, 0.0, 1.0)
            col = np.array(PIEL_BASE)[None, :] * (1.0 - w)[:, None] + col * w[:, None]
        # Por debajo de 0,7 de luz el shader deja de tenerla por piel y no la tiñe: las sombras se quedan por encima.
        tope = col.max(axis=1)
        col = col * np.clip(np.maximum(1.0, 0.70 / np.maximum(tope, 1e-4)), None, 3.0)[:, None]
        if saturacion_piel is not None:
            # "saturacion_piel": [0.40, 0.60] en el kit (1/1/2027, las caras de mujer): el shader solo tiñe del todo la piel con saturación
            # entre 0,38 y 0,62. Un pómulo pálido o un colorete vivo quedan fuera y, con un tono de piel moreno, la cara sale a manchas. Se
            # lleva la saturación de cada texel a ese tramo, sin cambiarle el tono ni la luz.
            col = np.clip(col, 0.0, 1.0)
            tope = col.max(axis=1)
            sat_c = (tope - col.min(axis=1)) / np.maximum(tope, 1e-5)
            nueva = np.clip(sat_c, float(saturacion_piel[0]), float(saturacion_piel[1]))
            col = tope[:, None] - (tope[:, None] - col) * (nueva / np.maximum(sat_c, 1e-5))[:, None]
        res[piel, :3] = np.clip(col, 0.0, 1.0)
    return res, nota


def espalda_del_frente(px, guia, n: int = 320):
    """La ESPALDA de la pieza, con la tela de su frente (2/1/2027, vestidos de un lote de `meshy-t3`). Meshy solo ve el frente en la lámina y
    se inventa la espalda; con trece vestidos juntos, a varios les puso la tela del vecino (frente morado, espalda naranja). Cada texel que
    mira hacia atrás toma el color del texel del frente que tiene delante (misma X y misma altura): el bordado del frente sale repetido
    detrás, que en un vestido no choca. `px` en lineal; la pieza, como llega de Meshy: el frente mira a −Y."""
    nor, pos = guia["normal"], guia["pos"]
    valido = np.abs(np.linalg.norm(nor, axis=2) - 1.0) < 0.25
    frente = valido & (nor[:, :, 1] < -0.3)
    ix = np.clip((pos[:, :, 0] * n).astype(int), 0, n - 1)
    iz = np.clip((pos[:, :, 2] * n).astype(int), 0, n - 1)
    rej = np.zeros((n, n, 3), dtype=np.float32)
    llena = np.zeros((n, n), dtype=bool)
    # De atrás adelante: en cada celda se queda el texel más adelantado (la manga por delante del costado).
    orden = np.argsort(-pos[:, :, 1][frente])
    rej[iz[frente][orden], ix[frente][orden]] = px[:, :, :3][frente][orden]
    llena[iz[frente], ix[frente]] = True
    for _ in range(n):      # las celdas sin frente (el hueco entre manga y falda) toman la media de sus vecinas llenas
        if llena.all():
            break
        suma = np.zeros_like(rej)
        cuantas = np.zeros((n, n), dtype=np.float32)
        for dz, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            suma += np.roll(rej * llena[:, :, None], (dz, dx), axis=(0, 1))
            cuantas += np.roll(llena, (dz, dx), axis=(0, 1))
        nuevas = (~llena) & (cuantas > 0)
        rej[nuevas] = suma[nuevas] / cuantas[nuevas][:, None]
        llena |= nuevas
    t = np.clip((nor[:, :, 1] + 0.05) / 0.35, 0.0, 1.0)
    peso = (t * t * (3.0 - 2.0 * t)) * valido
    px[:, :, :3] = px[:, :, :3] * (1.0 - peso[:, :, None]) + rej[iz, ix] * peso[:, :, None]
    return px, "espalda con la tela del frente en el %d %% de la pieza" % round(100.0 * float(peso.sum()) / max(1.0, float(valido.sum())))


def dibujo_de(ruta: str, margen: int = 2):
    """El dibujo de un recorte de la referencia, listo para proyectar: (colores en lineal, fila 0 abajo; caja [x0, y0, x1, y1] del dibujo).
    El fondo es lo crema que toca el borde; se rellena con el color del dibujo más cercano, para que un texel que cae un poco fuera de la
    silueta (la malla no es exactamente el dibujo) no salga blanco."""
    img = bpy.data.images.load(ruta)
    w, h = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[:, :, :3].copy()
    bpy.data.images.remove(img)
    crema = np.abs(a - a[1, 1]).sum(axis=2) < 0.16
    fondo = np.zeros((h, w), dtype=bool)
    fondo[0, :], fondo[-1, :], fondo[:, 0], fondo[:, -1] = crema[0, :], crema[-1, :], crema[:, 0], crema[:, -1]
    for _ in range(w + h):
        n = fondo.copy()
        n[1:, :] |= fondo[:-1, :]
        n[:-1, :] |= fondo[1:, :]
        n[:, 1:] |= fondo[:, :-1]
        n[:, :-1] |= fondo[:, 1:]
        n &= crema
        if (n == fondo).all():
            break
        fondo = n
    dib = ~fondo
    ys, xs = np.where(dib)
    caja_d = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
    llena = dib.copy()
    for _ in range(margen):       # el filo del dibujo está mezclado con el fondo: no se usa
        m = llena.copy()
        m[1:, :] &= llena[:-1, :]
        m[:-1, :] &= llena[1:, :]
        m[:, 1:] &= llena[:, :-1]
        m[:, :-1] &= llena[:, 1:]
        llena = m
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    for _ in range(w + h):
        if llena.all():
            break
        suma = np.zeros_like(a)
        cuantas = np.zeros((h, w), dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            suma += np.roll(a * llena[:, :, None], (dy, dx), axis=(0, 1))
            cuantas += np.roll(llena, (dy, dx), axis=(0, 1))
        nuevas = (~llena) & (cuantas > 0)
        a[nuevas] = suma[nuevas] / cuantas[nuevas][:, None]
        llena |= nuevas
    return a, caja_d, dib


def muestrear(a, caja_d, u, v, sub=(0.0, 0.0, 1.0, 1.0)):
    """El color del dibujo en (u, v) de la caja de la pieza (0..1), con interpolación bilineal."""
    h, w = a.shape[:2]
    x0, y0, x1, y1 = caja_d
    fx = np.clip(x0 + (sub[0] + u * (sub[2] - sub[0])) * (x1 - x0), 0, w - 1.001)
    fy = np.clip(y0 + (sub[1] + v * (sub[3] - sub[1])) * (y1 - y0), 0, h - 1.001)
    ix, iy = fx.astype(int), fy.astype(int)
    tx, ty = (fx - ix)[:, :, None], (fy - iy)[:, :, None]
    return (a[iy, ix] * (1 - tx) + a[iy, ix + 1] * tx) * (1 - ty) + (a[iy + 1, ix] * (1 - tx) + a[iy + 1, ix + 1] * tx) * ty


def tela_de(a, dib, c: dict):
    """El color de la tela lisa (lineal): "recorte_tela" si viene ("#rrggbb", o [x, z] de 0 a 1 sobre el dibujo, con z hacia arriba: el color de
    ese punto del recorte), y si no la mediana del dibujo entero (que en una prenda de dos colores da un tono que no es ninguno)."""
    t = c.get("recorte_tela")
    if isinstance(t, str) and t.startswith("#") and len(t) == 7:
        srgb = np.array([int(t[i:i + 2], 16) / 255.0 for i in (1, 3, 5)])
        return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)
    if isinstance(t, (list, tuple)) and len(t) == 2:
        ys, xs = np.where(dib)
        x = int(round(xs.min() + float(t[0]) * (xs.max() - xs.min())))
        y = int(round(ys.min() + float(t[1]) * (ys.max() - ys.min())))      # la fila 0 es la de abajo
        trozo = a[max(0, y - 3):y + 4, max(0, x - 3):x + 4].reshape(-1, 3)
        return np.median(trozo, axis=0)
    return np.median(a[dib].reshape(-1, 3), axis=0)


def pintar_con_recorte(px, guia, c: dict):
    """La pieza, PINTADA CON EL DIBUJO DE LA REFERENCIA (2/1/2027, Pablo: «lo segundo es arreglable por Blender»). Meshy da bien la forma pero,
    con trece piezas parecidas en una lámina, les mezcla las telas y emborrona el dibujo. Cada texel toma el color del recorte en su misma X y
    su misma altura (la caja de la pieza sobre la caja del dibujo): lo que mira al frente queda como el dibujo; los costados, estirados.
    La espalda, según `recorte_espalda`. `px` en lineal; la pieza como llega de Meshy (el frente mira a −Y)."""
    nor, pos = guia["normal"], guia["pos"]
    valido = np.abs(np.linalg.norm(nor, axis=2) - 1.0) < 0.25
    a, caja_d, _dib = dibujo_de(c["recorte"])
    sub = tuple(c.get("recorte_caja", (0.0, 0.0, 1.0, 1.0)))
    frente = muestrear(a, caja_d, pos[:, :, 0], pos[:, :, 2], sub)
    modo = c.get("recorte_espalda", "frente")
    t = np.clip((nor[:, :, 1] + 0.10) / 0.40, 0.0, 1.0)          # 0 = mira al frente o de lado, 1 = mira atrás
    atras = (t * t * (3.0 - 2.0 * t))[:, :, None]
    if modo == "frente":
        nuevo = frente
    elif modo == "meshy":
        nuevo = frente * (1.0 - atras) + px[:, :, :3] * atras
    elif modo == "lisa":
        tela = tela_de(a, _dib, c)
        luz = px[:, :, :3].mean(axis=2)
        media = float(np.median(luz[valido & (atras[:, :, 0] > 0.5)])) if (valido & (atras[:, :, 0] > 0.5)).any() else 1.0
        lisa = tela[None, None, :] * np.clip(luz / max(media, 1e-4), 0.6, 1.4)[:, :, None]
        nuevo = frente * (1.0 - atras) + lisa * atras
    else:                                                          # otro dibujo, visto desde atrás: la X va al revés
        b, caja_b, _d = dibujo_de(modo)
        espalda = muestrear(b, caja_b, 1.0 - pos[:, :, 0], pos[:, :, 2])
        nuevo = frente * (1.0 - atras) + espalda * atras
    if c.get("recorte_lados") == "meshy":                          # los costados, como los generó Meshy
        t2 = np.clip((0.50 - np.abs(nor[:, :, 1])) / 0.30, 0.0, 1.0)
        lado = (t2 * t2 * (3.0 - 2.0 * t2))[:, :, None]
        nuevo = nuevo * (1.0 - lado) + px[:, :, :3] * lado
    if c.get("recorte_lados") == "vuelta":                         # el dibujo DA LA VUELTA a la pieza en vez de estirarse en los costados
        # Cada texel del costado toma el dibujo a la distancia que hay, rodeando la pieza, desde el centro del frente (la sección, como una elipse
        # de la caja de la pieza); lo que se sale del recorte vuelve hacia dentro, en espejo. Una cenefa del bajo sigue alrededor sin rayas.
        ancho_p, fondo_p = guia.get("tam", (1.0, 1.0, 1.0))[0], guia.get("tam", (1.0, 1.0, 1.0))[1]
        ang = np.arctan2((pos[:, :, 0] - 0.5) * ancho_p, (0.5 - pos[:, :, 1]) * fondo_p)
        u = 0.5 + ang * math.sqrt((ancho_p * ancho_p + fondo_p * fondo_p) / 8.0) / max(ancho_p, 1e-5)
        u = np.abs(np.mod(u + 1.0, 2.0) - 1.0)                     # espejo en 0 y en 1
        t2 = np.clip((0.55 - np.abs(nor[:, :, 1])) / 0.30, 0.0, 1.0)
        lado = (t2 * t2 * (3.0 - 2.0 * t2))[:, :, None]
        nuevo = nuevo * (1.0 - lado) + muestrear(a, caja_d, u, pos[:, :, 2], sub) * lado
    if c.get("recorte_lados") == "lisa":
        tela = tela_de(a, _dib, c)
        luz = px[:, :, :3].mean(axis=2)
        t2 = np.clip((0.50 - np.abs(nor[:, :, 1])) / 0.30, 0.0, 1.0)      # 1 = mira de lado
        lado = (t2 * t2 * (3.0 - 2.0 * t2))[:, :, None]
        media = float(np.median(luz[valido & (lado[:, :, 0] > 0.5)])) if (valido & (lado[:, :, 0] > 0.5)).any() else 1.0
        nuevo = nuevo * (1.0 - lado) + (tela[None, None, :] * np.clip(luz / max(media, 1e-4), 0.6, 1.4)[:, :, None]) * lado
    px[:, :, :3] = np.where(valido[:, :, None], nuevo, px[:, :, :3])
    return px, "pintada con el recorte %s (espalda: %s)" % (c["recorte"].split("/")[-1], modo if modo in ("frente", "meshy", "lisa") else "otro dibujo")


def rehacer_textura(o, lado: int, temporal: str, ajuste=None) -> None:
    """Una textura PROPIA para la pieza. Un lote de Meshy trae todas las piezas en un atlas común, en miles de islas pegadas unas a otras: al reducirlo
    y filtrarlo, cada costura coge el color de la isla vecina (rayas claras sobre el cuero) y cada pieza carga con la textura de las demás. Aquí se
    despliega la pieza de nuevo y se hornean en ese despliegue el color y el relieve del atlas."""
    me = o.data
    vieja = me.uv_layers.active.name
    nueva = me.uv_layers.new(name="kit")
    me.uv_layers.active = nueva
    nueva.active_render = True
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.004)
    bpy.ops.object.mode_set(mode='OBJECT')
    esc = bpy.context.scene
    esc.render.engine = 'CYCLES'
    esc.cycles.device = 'CPU'
    esc.cycles.samples = 1
    mat = me.materials[0]
    nt = mat.node_tree
    uv = nt.nodes.new('ShaderNodeUVMap')
    uv.uv_map = vieja
    color = None
    for n in [x for x in nt.nodes if x.type == 'TEX_IMAGE']:
        nt.links.new(uv.outputs['UV'], n.inputs['Vector'])
        if any(l.to_socket.name == 'Base Color' for l in n.outputs['Color'].links):
            color = n
    salida = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
    bsdf = salida.inputs['Surface'].links[0].from_node
    hechas = {}
    guia = None
    if ajuste is not None:
        # Oclusión de corto alcance (un 6 % del alto de la pieza): los pliegues de la cara, no la sombra general del pelo.
        img = bpy.data.images.new("kit_sombra", lado, lado, alpha=False)
        img.colorspace_settings.name = 'Non-Color'
        destino = nt.nodes.new('ShaderNodeTexImage')
        destino.image = img
        for n in nt.nodes:
            n.select = False
        destino.select = True
        nt.nodes.active = destino
        if esc.world is None:
            esc.world = bpy.data.worlds.new("mundo")
        esc.world.light_settings.distance = 0.06 * max(o.dimensions)
        esc.cycles.samples = 48
        bpy.ops.object.bake(type='AO', margin=8, use_clear=True)
        esc.cycles.samples = 1
        guia = {"sombra": np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)[:, :, 0]}
        # Hacia dónde mira y a qué altura está cada texel: la geometría, horneada como emisión.
        geo = nt.nodes.new('ShaderNodeNewGeometry')
        emite = nt.nodes.new('ShaderNodeEmission')
        nt.links.new(emite.outputs['Emission'], salida.inputs['Surface'])
        suma = nt.nodes.new('ShaderNodeVectorMath')
        suma.operation = 'MULTIPLY_ADD'
        z0 = min(v.co.z for v in me.vertices)
        z1 = max(v.co.z for v in me.vertices)
        mn = [min(v.co[i] for v in me.vertices) for i in range(3)]
        tam = [max(max(v.co[i] for v in me.vertices) - mn[i], 1e-6) for i in range(3)]
        for nombre, toma, mul, mas in (("normal", 'Normal', (0.5, 0.5, 0.5), (0.5, 0.5, 0.5)),
                                       ("pos", 'Position', tuple(1.0 / t for t in tam), tuple(-mn[i] / tam[i] for i in range(3)))):
            nt.links.new(geo.outputs[toma], suma.inputs[0])
            suma.inputs[1].default_value = mul
            suma.inputs[2].default_value = mas
            nt.links.new(suma.outputs['Vector'], emite.inputs['Color'])
            bpy.ops.object.bake(type='EMIT', margin=8, use_clear=True)
            a = np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)
            guia[nombre] = a[:, :, :3] * 2.0 - 1.0 if nombre == "normal" else a[:, :, :3].copy()
        guia["alto"] = guia["pos"][:, :, 2]
        guia["tam"] = tuple(tam)
        nt.links.new(bsdf.outputs[0], salida.inputs['Surface'])
        for nodo in (geo, emite, suma, destino):
            nt.nodes.remove(nodo)
        bpy.data.images.remove(img)
    for tipo in ("color", "normal"):
        img = bpy.data.images.new("kit_" + tipo, lado, lado, alpha=False)
        img.colorspace_settings.name = 'sRGB' if tipo == "color" else 'Non-Color'
        destino = nt.nodes.new('ShaderNodeTexImage')
        destino.image = img
        for n in nt.nodes:
            n.select = False
        destino.select = True
        nt.nodes.active = destino
        if tipo == "color":
            # Como emisión: el paso de color difuso sale negro donde Meshy pone metal (hebillas, tachuelas).
            emite = nt.nodes.new('ShaderNodeEmission')
            nt.links.new(color.outputs['Color'], emite.inputs['Color'])
            nt.links.new(emite.outputs['Emission'], salida.inputs['Surface'])
            bpy.ops.object.bake(type='EMIT', margin=8, use_clear=True)
            nt.links.new(bsdf.outputs[0], salida.inputs['Surface'])
            nt.nodes.remove(emite)
        else:
            bpy.ops.object.bake(type='NORMAL', margin=8, use_clear=True)
        if tipo == "color" and ajuste is not None:
            # Una imagen de 8 bits guarda sus píxeles en sRGB: a lineal para medir como mide el shader del juego, y de vuelta.
            px = np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)
            c = px[:, :, :3]
            px[:, :, :3] = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
            px, nota = ajuste(px, guia)
            c = np.clip(px[:, :, :3], 0.0, 1.0)
            px[:, :, :3] = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1.0 / 2.4) - 0.055)
            img.pixels = px.reshape(-1).tolist()
            print("COLORES de partida: " + nota)
        img.filepath_raw = "%s_%s.png" % (temporal, tipo)
        img.file_format = 'PNG'
        img.save()
        nt.nodes.remove(destino)
        hechas[tipo] = img
    m2 = bpy.data.materials.new("kit")
    m2.use_nodes = True
    n2 = m2.node_tree
    b2 = next(n for n in n2.nodes if n.type == 'BSDF_PRINCIPLED')
    b2.inputs['Metallic'].default_value = 0.0
    b2.inputs['Roughness'].default_value = 0.85
    tc = n2.nodes.new('ShaderNodeTexImage')
    tc.image = hechas["color"]
    n2.links.new(tc.outputs['Color'], b2.inputs['Base Color'])
    tn = n2.nodes.new('ShaderNodeTexImage')
    tn.image = hechas["normal"]
    mapa = n2.nodes.new('ShaderNodeNormalMap')
    n2.links.new(tn.outputs['Color'], mapa.inputs['Color'])
    n2.links.new(mapa.outputs['Normal'], b2.inputs['Normal'])
    me.materials.clear()
    me.materials.append(m2)
    me.uv_layers.remove(me.uv_layers[vieja])
    print("TEXTURA propia de %d px" % lado)


def caja(puntos: list) -> tuple:
    mn = Vector((min(p.x for p in puntos), min(p.y for p in puntos), min(p.z for p in puntos)))
    mx = Vector((max(p.x for p in puntos), max(p.y for p in puntos), max(p.z for p in puntos)))
    return mn, mx


def suave(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def articulaciones(objs: list) -> dict:
    """Posición en el mundo de cada hueso (sin el prefijo mixamorig_). El lado izquierdo del personaje es +X."""
    arm = next(o for o in objs if o.type == 'ARMATURE')
    return {b.name.replace("mixamorig_", "").replace("mixamorig:", ""): arm.matrix_world @ b.head_local for b in arm.data.bones}


def reflejar(o) -> None:
    """Añade a la malla su copia reflejada en X (la pieza del otro lado), con las caras dadas la vuelta."""
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.duplicate()
    copia = bpy.context.view_layer.objects.active
    for v in copia.data.vertices:
        v.co.x = -v.co.x
    copia.data.flip_normals()
    copia.data.update()
    bpy.ops.object.select_all(action='DESELECT')
    copia.select_set(True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


def modo_caja(o, c: dict, art: dict) -> None:
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    alto = mx.z - mn.z
    if "de" in c:
        a, b = mn.z + alto * float(c["de"][0]), mn.z + alto * float(c["de"][1])
        franja = [p for p in pts if a <= p.z <= b]
        mn, mx = caja(franja)
    ez = (float(c["z"][1]) - float(c["z"][0])) / (mx.z - mn.z)
    ex = float(c["ancho"]) / (mx.x - mn.x) if "ancho" in c else ez
    ey = float(c["fondo"]) / (mx.y - mn.y) if "fondo" in c else ex
    cen = (mn + mx) * 0.5
    if "arriba" in c:       # una falda, un pantalón: manda la cinturilla, que tiene que abrazar el talle
        tope = [p for p in pts if p.z > mx.z - (mx.z - mn.z) * float(c.get("arriba_franja", 0.06))]
        tmn, tmx = caja(tope)
        ex, ey = float(c["arriba"][0]) / (tmx.x - tmn.x), float(c["arriba"][1]) / (tmx.y - tmn.y)
        cen.x, cen.y = (tmn.x + tmx.x) * 0.5, (tmn.y + tmx.y) * 0.5
    dest = Vector((float(c.get("centro", [0, 0])[0]), float(c.get("centro", [0, 0])[1]), (float(c["z"][0]) + float(c["z"][1])) * 0.5))
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - cen.x) * ex, (v.co.y - cen.y) * ey, (v.co.z - cen.z) * ez)) + dest
    z_bajo = float(c["z"][0])
    print("CAJA escalas x %.3f y %.3f z %.3f" % (ex, ey, ez))
    if "vuelo" in c:
        zv, fv = float(c["vuelo"][0]), float(c["vuelo"][1])
        for v in o.data.vertices:
            if v.co.z < zv:
                k = 1.0 + (fv - 1.0) * suave((zv - v.co.z) / (zv - z_bajo))
                v.co.x = dest.x + (v.co.x - dest.x) * k
                v.co.y = dest.y + (v.co.y - dest.y) * k
    mangas = c.get("mangas")
    if mangas is not None:
        if mangas is True:      # lo de siempre en un vestido: del hombro del cuerpo hacia fuera, y la raya que deja fuera la falda
            hx = art["LeftArm"].x
            mangas = {"x0": hx - 0.03, "x1": hx + 0.04, "bajo": [[hx - 0.03, art["LeftArm"].z - 0.13], [hx + 0.65, art["LeftArm"].z - 0.75]]}
        x0, x1 = float(mangas["x0"]), float(mangas["x1"])
        bajo = mangas.get("bajo")

        def es_manga(p, lado: float) -> bool:
            if bajo is None:
                return True
            (xa, za), (xb, zb) = bajo
            return p.z >= za + (zb - za) * (p.x * lado - xa) / (xb - xa)
        for lado, nombre in ((1.0, "Left"), (-1.0, "Right")):
            hombro, codo = art[nombre + "Arm"], art[nombre + "ForeArm"]
            de_manga = [v.co for v in o.data.vertices if v.co.x * lado > x1 and es_manga(v.co, lado)]
            if len(de_manga) < 8:
                print("MANGA %s: no hay" % nombre)
                continue
            tope = max(p.x * lado for p in de_manga)
            boca = [p for p in de_manga if p.x * lado > tope - 0.03]
            cb = sum(boca, Vector()) / len(boca)
            # Ángulo en el plano X/Z (de frente) de la manga y del brazo; y cuánto hay que moverla en Y para centrarla en el brazo.
            ang_manga = math.atan2(cb.z - hombro.z, (cb.x - hombro.x) * lado)
            ang_brazo = math.atan2(codo.z - hombro.z, (codo.x - hombro.x) * lado)
            giro = ang_brazo - ang_manga
            dy = (hombro.y + codo.y) * 0.5 - cb.y
            for v in o.data.vertices:
                t = suave((v.co.x * lado - x0) / (x1 - x0))
                if t <= 0.0 or not es_manga(v.co, lado):
                    continue
                r = Vector(((v.co.x - hombro.x) * lado, v.co.z - hombro.z))
                g = giro * t
                rx, rz = r.x * math.cos(g) - r.y * math.sin(g), r.x * math.sin(g) + r.y * math.cos(g)
                v.co = Vector((hombro.x + rx * lado, v.co.y + dy * t, hombro.z + rz))
            print("MANGA %s: girada %.1f grados, %.3f en Y" % (nombre, math.degrees(giro), dy))


def uno_del_par(o) -> None:
    """Un par de botas que llegó en una sola pieza: se queda con la del lado +X (el pie izquierdo del personaje), que es la que `modo_pie`
    coloca y refleja. Las islas de malla se reparten por el lado en que cae su centro."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    medio = sum((v.co.x for v in bm.verts), 0.0) / len(bm.verts)
    vistos, fuera = set(), []
    for v in bm.verts:
        if v.index in vistos:
            continue
        isla, cola = [v], [v]
        vistos.add(v.index)
        while cola:
            for e in cola.pop().link_edges:
                for w in e.verts:
                    if w.index not in vistos:
                        vistos.add(w.index)
                        isla.append(w)
                        cola.append(w)
        if sum(w.co.x for w in isla) / len(isla) < medio:
            fuera += isla
    print("PAR: se quitan %d de %d vértices (la otra bota)" % (len(fuera), len(bm.verts)))
    bmesh.ops.delete(bm, geom=fuera, context='VERTS')
    bm.to_mesh(o.data)
    bm.free()


def eje_principal(pts: list) -> Vector:
    """La dirección en la que más se alarga una nube de puntos (el eje de un tubo, la línea talón-puntera de una suela)."""
    m = np.array([[p.x, p.y, p.z] for p in pts])
    _, vec = np.linalg.eigh(np.cov((m - m.mean(axis=0)).T))
    return Vector(vec[:, -1].tolist()).normalized()


def modo_pie(o, c: dict, art: dict) -> None:
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    # Las botas de una lámina vienen giradas hacia fuera: la suela se endereza hasta que la puntera mira adelante (−Y). La puntera es el
    # extremo de la suela más lejos de la caña.
    suela = [Vector((p.x, p.y, 0.0)) for p in pts if p.z < mn.z + (mx.z - mn.z) * 0.2]
    boca0 = [p for p in pts if p.z > mx.z - (mx.z - mn.z) * 0.12]
    cana = sum(boca0, Vector()) / len(boca0)
    d = eje_principal(suela)
    centro_suela = sum(suela, Vector()) / len(suela)
    if d.dot(centro_suela - Vector((cana.x, cana.y, 0.0))) < 0.0:
        d = -d
    giro = Matrix.Rotation(math.atan2(d.x, -d.y) * -1.0, 4, 'Z') if False else Matrix.Rotation(-(math.atan2(d.y, d.x) + math.pi * 0.5), 4, 'Z')
    for v in o.data.vertices:
        v.co = giro @ (v.co - cana) + cana
    print("PIE enderezado %.1f grados" % math.degrees(-(math.atan2(d.y, d.x) + math.pi * 0.5)))
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    # Una bota se mide por su alto; un zapato, que no sube del tobillo, por su largo ("largo_pie": del talón a la puntera).
    e = float(c["largo_pie"]) / (mx.y - mn.y) if "largo_pie" in c else float(c["alto"]) / (mx.z - mn.z)
    ez = float(c["alto"]) / (mx.z - mn.z) if "largo_pie" in c and "alto" in c else e
    ex = e * float(c.get("ancho", 1.0))
    # La caña: el centro de la boca de arriba va sobre el tobillo.
    boca = [p for p in pts if p.z > mx.z - (mx.z - mn.z) * 0.12]
    cb = sum(boca, Vector()) / len(boca)
    tobillo = art["LeftFoot"]
    # En Y manda la puntera: la de la bota queda `puntera` por delante de la del pie (hueso Toe_End). La caña cae donde caiga y se mira.
    y_punta = art["LeftToe_End"].y - float(c.get("puntera", 0.03))
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - cb.x) * ex + tobillo.x + float(c.get("dx", 0.0)), (v.co.y - mn.y) * e * float(c.get("largo", 1.0)) + y_punta,
                       (v.co.z - mn.z) * ez + float(c.get("suelo", 0.0))))
    print("PIE escala %.3f (x %.3f); la caña queda en y %.3f y el tobillo está en %.3f" % (e, ex, (cb.y - mn.y) * e + y_punta, tobillo.y))
    reflejar(o)


def modo_hueso(o, c: dict, art: dict) -> None:
    a, b = art["Left" + c["de"]], art["Left" + c["a"]]
    t0, t1 = float(c["tramo"][0]), float(c["tramo"][1])
    p0, p1 = a.lerp(b, t0), a.lerp(b, t1)
    # El tubo de una lámina viene inclinado (dibujado en perspectiva): primero se pone de pie sobre su eje.
    pts = [v.co.copy() for v in o.data.vertices]
    d = eje_principal(pts)
    if d.z < 0.0:
        d = -d
    derecho = d.rotation_difference(Vector((0.0, 0.0, 1.0))).to_matrix()
    medio = sum(pts, Vector()) / len(pts)
    for v in o.data.vertices:
        v.co = derecho @ (v.co - medio)
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    alto = mx.z - mn.z
    # ¿Qué boca es la ancha? Se mira el radio medio del 15 % de arriba y del de abajo.
    cen = (mn + mx) * 0.5

    def radio(lo: float, hi: float) -> float:
        f = [p for p in pts if lo <= (p.z - mn.z) / alto <= hi]
        return sum(math.hypot(p.x - cen.x, p.y - cen.y) for p in f) / len(f)
    ancha_arriba = radio(0.85, 1.0) > radio(0.0, 0.15)
    hacia_a = bool(c.get("ancha_hacia_a", True))
    # El pie de la pieza (z = 0) va a `origen` y su cima a `fin`.
    arriba_en_a = ancha_arriba == hacia_a
    origen, fin = (p0, p1) if arriba_en_a else (p1, p0)
    eje = (fin - origen).normalized()
    largo = (fin - origen).length
    e = largo / alto
    er = e * float(c.get("radio", 1.0))
    # Base: Z de la pieza -> eje; el −Y de la pieza (su frente) se queda lo más hacia delante y hacia fuera que deja el eje.
    frente = Vector((0.35, -1.0, 0.0)).normalized()
    y_loc = -(frente - eje * frente.dot(eje)).normalized()
    x_loc = y_loc.cross(eje).normalized()
    m = Matrix((x_loc, y_loc, eje)).transposed()
    for v in o.data.vertices:
        l = Vector(((v.co.x - cen.x) * er, (v.co.y - cen.y) * er, (v.co.z - mn.z) * e))
        v.co = origen + m @ l
    print("HUESO largo %.3f escala %.3f radial %.3f ancha arriba %s" % (largo, e, er, ancha_arriba))
    reflejar(o)


def cuello_por_delante(o, c: dict):
    """EL CUELLO DE UNA CABEZA CON MELENA (1/1/2027, las doce de mujer): trenzas y melenas cuelgan junto al cuello, y el ancho de la malla a
    cada altura mide el pelo, no el cuello. El kit dice dónde está la barbilla ("barbilla": fracción de la altura del modelo, mirada en una
    vista de frente) y, si la cara no está en el centro de la pieza, dónde está la nariz ("cara_x", en unidades del modelo). El corte va
    "cuello_visto" metros (0,045) por debajo de la barbilla, y ahí el cuello se mide por delante con rayos: el tramo seguido de superficie
    alrededor de "cara_x", hasta el primer salto hacia atrás (el hueco entre el cuello y el pelo).
    Devuelve (z del corte, x del centro, y del frente, ancho) en unidades del modelo.
    Se probó a encontrar la barbilla sola (por el ensanche del tramo): falla con trenzas por delante y con barbillas en punta."""
    from mathutils.bvhtree import BVHTree
    arbol = BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    z0, alto = m[:, 2].min(), m[:, 2].max() - m[:, 2].min()
    y_lejos = m[:, 1].min() - 1.0
    cx = float(c.get("cara_x", 0.0))
    paso = alto * 0.008
    z_corte = z0 + alto * float(c["barbilla"]) - float(c.get("cuello_visto", 0.045)) / float(c.get("escala", 1.65))

    def frente(x):
        pto = arbol.ray_cast(Vector((x, y_lejos, z_corte + alto * 0.004)), Vector((0.0, 1.0, 0.0)))[0]
        return None if pto is None else pto.y

    y_c = frente(cx)
    if y_c is None:
        sys.exit("cuello_por_delante: no hay cuello en x %.3f a la altura del corte; revisa `barbilla` y `cara_x`" % cx)
    lados = []
    for sentido in (-1.0, 1.0):
        x, y_ant = cx, y_c
        while abs(x - cx) < alto * 0.45:
            y = frente(x + sentido * paso)
            if y is None or y - y_ant > paso * 2.5 or y_ant - y > paso * 2.5 or y - y_c > alto * 0.16:
                break
            x, y_ant = x + sentido * paso, y
        lados.append(x)
    if "cuello_ancho" in c:      # a mano (unidades del modelo): unas trenzas pegadas al cuello siguen la superficie sin salto
        lados = [cx - float(c["cuello_ancho"]) * 0.5, cx + float(c["cuello_ancho"]) * 0.5]
    print("CUELLO por delante: corte a %.2f de la altura; cuello de %.3f de ancho, centro x %.3f" % ((z_corte - z0) / alto, lados[1] - lados[0],
                                                                                                    (lados[0] + lados[1]) * 0.5))
    return (z_corte, (lados[0] + lados[1]) * 0.5, y_c, lados[1] - lados[0])


def quitar_sueltos(o) -> None:
    """Un lote partido por rejilla deja en cada celda algún rizo del vecino, suelto y lejos. Los vértices se agrupan por cercanía (celdas de
    un 3,5 % de la altura que se tocan: la malla de Meshy viene en muchas islas aunque sea una pieza) o por arista, y se tiran los grupos
    (de menos de un quinto de los vértices) que no tocan al mayor."""
    import bmesh
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    lado = (m[:, 2].max() - m[:, 2].min()) * 0.035
    padre = list(range(len(m)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    # Unidos por arista (las caras grandes del pelo tienen los vértices más separados que una celda)...
    for ar in o.data.edges:
        a, b = raiz(ar.vertices[0]), raiz(ar.vertices[1])
        if a != b:
            padre[a] = b
    # ...o por cercanía: celdas vecinas.
    celdas = {}
    for i, q in enumerate(np.floor(m / lado).astype(int)):
        celdas.setdefault((int(q[0]), int(q[1]), int(q[2])), []).append(i)
    for x, suyos in celdas.items():
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    otros = celdas.get((x[0] + dx, x[1] + dy, x[2] + dz))
                    if otros:
                        a, b = raiz(suyos[0]), raiz(otros[0])
                        if a != b:
                            padre[a] = b
        for i in suyos[1:]:
            a, b = raiz(i), raiz(suyos[0])
            if a != b:
                padre[a] = b
    grupos = {}
    for i in range(len(m)):
        grupos.setdefault(raiz(i), []).append(i)
    orden = sorted(grupos.values(), key=len, reverse=True)
    fuera = [i for g in orden[1:] if len(g) < len(m) * 0.2 for i in g]
    if fuera:
        print("SUELTOS: %d vértices en %d grupos que no tocan la cabeza, fuera" % (len(fuera), len(orden) - 1))
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.verts[i] for i in fuera], context='VERTS')
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()


def cortar_cuello(o, c: dict) -> None:
    """Quita el busto: corta por la sección más estrecha de la mitad de abajo (el cuello). Deja apuntada la altura del corte."""
    import bmesh
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    z0, z1 = m[:, 2].min(), m[:, 2].max()
    alto = z1 - z0
    visto = cuello_por_delante(o, c) if c.get("melena") else None
    if visto is not None:
        o["cuello_x"], o["cuello_y"], o["cuello_w"] = visto[1], visto[2], visto[3]
    anchos = {}
    for i in range(6, 50):
        a, b = z0 + alto * i / 100.0, z0 + alto * (i + 1) / 100.0
        f = m[(m[:, 2] >= a) & (m[:, 2] < b)]
        if len(f) >= 6:
            anchos[i] = f[:, 0].max() - f[:, 0].min()
    if not anchos:      # una malla de muy pocas caras: sin cortes que medir, a un quinto de la altura salvo que el kit diga otra cosa
        anchos[20] = 0.0
    i_min = min(anchos, key=anchos.get)
    mejor = anchos[i_min]
    # Del punto más estrecho hacia abajo mientras siga siendo cuello (hasta un 12 % más ancho): se conserva el cuello entero, hasta donde
    # empiezan los hombros. Una cara afilada es tan estrecha bajo la barbilla como el cuello: cortar en el mínimo la dejaba sin cuello.
    i = i_min
    while i - 1 in anchos and anchos[i - 1] <= mejor * 1.12:
        i -= 1
    z_corte = z0 + alto * (i + 0.5) / 100.0 + alto * float(c.get("corte", 0.0))
    if visto is not None:
        z_corte = visto[0]
    if "corte_en" in c:
        # A mano (fracción de la altura del modelo): un cuello que acaba en redondo, sin hombros, es más estrecho en la punta que en el cuello.
        z_corte = z0 + alto * float(c["corte_en"])
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector((0.0, 0.0, z_corte)), plane_no=Vector((0.0, 0.0, 1.0)),
                           clear_inner=True)
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()
    o["corte_z"] = z_corte
    print("CUELLO cortado a %.3f de la altura (ancho %.3f)" % ((z_corte - z0) / alto, mejor))


def modo_cabeza(o, c: dict, art: dict, cuerpo_pts) -> None:
    z_anillo = float(c.get("anillo", 1.36))
    f = cuerpo_pts[np.abs(cuerpo_pts[:, 2] - z_anillo) < 0.008]
    ax, ay = (f[:, 0].min() + f[:, 0].max()) * 0.5, (f[:, 1].min() + f[:, 1].max()) * 0.5
    wb, db = f[:, 0].max() - f[:, 0].min(), f[:, 1].max() - f[:, 1].min()
    if "cuello" in c:
        # A mano: [ancho, fondo, x, y] del cuello del cuerpo en el anillo. En jugadora_intermedia la melena cae hasta el anillo y la medida de
        # arriba cogería el pelo con el cuello.
        wb, db, ax, ay = [float(x) for x in c["cuello"]]
    z_c = float(o["corte_z"])
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    # "escala" (m por unidad, de la lámina) o "alto_cabeza" (m del corte del cuello a la coronilla, para una cabeza sin lámina con que medirla).
    e = float(c["escala"]) if "escala" in c else float(c["alto_cabeza"]) / (m[:, 2].max() - z_c)
    alto = m[:, 2].max() - z_c
    borde = m[m[:, 2] < z_c + alto * 0.025]
    cx, cy = (borde[:, 0].min() + borde[:, 0].max()) * 0.5, (borde[:, 1].min() + borde[:, 1].max()) * 0.5
    wh, dh = (borde[:, 0].max() - borde[:, 0].min()) * e, (borde[:, 1].max() - borde[:, 1].min()) * e
    con_melena = "cuello_w" in o.keys()
    if con_melena:
        # El cuello medido por delante (cuello_por_delante): el borde del corte lleva también el pelo. Se supone de sección casi redonda.
        wh = float(o["cuello_w"]) * e
        dh = wh * float(c.get("fondo_cuello", 0.85))
        cx, cy = float(o["cuello_x"]), float(o["cuello_y"]) + dh * 0.5 / e
    solape, banda, holgura = float(c.get("solape", 0.012)), float(c.get("banda", 0.05)), float(c.get("holgura", 1.05))
    fx0, fy0 = wb * holgura / wh, db * holgura / dh
    for v in o.data.vertices:
        p = Vector(((v.co.x - cx) * e, (v.co.y - cy) * e + float(c.get("dy", 0.0)), (v.co.z - z_c) * e - solape))
        t = suave((p.z + solape) / banda)
        if con_melena:
            # Solo se cierra el cuello: el pelo que cuelga a su lado se queda donde está (de 1,25 a 1,9 radios se va soltando).
            r = math.hypot(p.x / (wh * 0.5), (p.y - float(c.get("dy", 0.0))) / (dh * 0.5))
            t = 1.0 - (1.0 - t) * (1.0 - suave((r - 1.25) / 0.65))
        p.x *= fx0 + (1.0 - fx0) * t
        p.y = (p.y - float(c.get("dy", 0.0)) * (1.0 - t)) * (fy0 + (1.0 - fy0) * t) if t < 1.0 else p.y
        v.co = Vector((ax + p.x, ay + p.y, z_anillo + p.z))
    print("CABEZA escala %.4f; cuello de %.3f x %.3f al anillo del cuerpo %.3f x %.3f (centro %.3f, %.3f)" % (e, wh, dh, wb, db, ax, ay))


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    ruta_pieza, ruta_cuerpo, salida, ruta_kit, nombre = a[0], a[1], a[2], a[3], a[4]
    with open(ruta_kit) as f:
        c = json.load(f)[nombre]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cuerpo = importar(ruta_cuerpo)
    art = articulaciones(cuerpo)
    malla_cuerpo = max((x for x in cuerpo if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    cuerpo_pts = np.array([list(malla_cuerpo.matrix_world @ v.co) for v in malla_cuerpo.data.vertices])
    for o in cuerpo:
        bpy.data.objects.remove(o)
    objs = importar(ruta_pieza)
    o = max((x for x in objs if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    for x in objs:
        if x is not o:
            bpy.data.objects.remove(x)
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Meshy parte los vértices en cada costura de UV: soldados, la malla se reduce sin abrirse y se puede desplegar de nuevo en islas grandes.
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.00002)
    bpy.ops.object.mode_set(mode='OBJECT')
    if c.get("uno_del_par"):
        uno_del_par(o)
    if "giro" in c:             # grados en X, Y, Z alrededor del centro de la pieza: una mochila mira hacia atrás
        mn, mx = caja([v.co for v in o.data.vertices])
        m = Matrix.Rotation(math.radians(c["giro"][2]), 4, 'Z') @ Matrix.Rotation(math.radians(c["giro"][1]), 4, 'Y') @ Matrix.Rotation(math.radians(c["giro"][0]), 4, 'X')
        for v in o.data.vertices:
            v.co = m @ (v.co - (mn + mx) * 0.5)
    if "solo_frente" in c:      # un delantal que llegó como un tubo cerrado: se le quita la espalda
        mn, mx = caja([v.co for v in o.data.vertices])
        corte = mn.y + (mx.y - mn.y) * float(c["solo_frente"])
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > corte], context='VERTS')
        bm.to_mesh(o.data)
        bm.free()
    if int(c.get("subdividir", 0)) > 0:
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.tris_convert_to_quads(uvs=True, seam=True, sharp=True)
        bpy.ops.object.mode_set(mode='OBJECT')
        m = o.modifiers.new("subdividir", 'SUBSURF')
        m.levels = int(c["subdividir"])
        m.uv_smooth = 'PRESERVE_BOUNDARIES'
        bpy.ops.object.modifier_apply(modifier=m.name)
        for cara in o.data.polygons:
            cara.use_smooth = True
        print("SUBDIVIDIDA: %d caras" % len(o.data.polygons))
    if c["modo"] == "cabeza":
        if c.get("melena"):
            quitar_sueltos(o)
        cortar_cuello(o, c)
        # Sombreado suave: la sombra pintada de la cara sale de las normales, y una malla de pocas caras la dejaría a facetas.
        for cara in o.data.polygons:
            cara.use_smooth = True
    reducir(o, int(c["tris"]) // (2 if c["modo"] in ("pie", "hueso") else 1))
    ajuste = None
    if c["modo"] == "cabeza":
        ajuste = lambda px, guia: colores_de_partida(px, guia, bool(c.get("cana", False)), bool(c.get("pelo_por_saturacion", False)),
                                                     bool(c.get("todo_pelo_atras", False)), c.get("saturacion_piel"))
    elif c.get("recorte"):
        ajuste = lambda px, guia: pintar_con_recorte(px, guia, c)
    elif c.get("espalda_del_frente"):
        ajuste = espalda_del_frente
    rehacer_textura(o, int(c.get("textura", 1024)), salida[:-4], ajuste)
    if c["modo"] == "cabeza":
        modo_cabeza(o, c, art, cuerpo_pts)
    else:
        {"caja": modo_caja, "pie": modo_pie, "hueso": modo_hueso}[c["modo"]](o, c, art)
    if "cortar_sobre" in c:     # unos bombachos que van bajo un vestido: de la pieza solo hace falta la pernera (el muslo asomaría al andar)
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > float(c["cortar_sobre"])], context='VERTS')
        bm.to_mesh(o.data)
        bm.free()
    o.data.update()
    mn, mx = caja([v.co for v in o.data.vertices])
    print("COLOCADA %s: %d triángulos, caja %s .. %s" % (nombre, len(o.data.polygons), [round(v, 3) for v in mn], [round(v, 3) for v in mx]))
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=salida, export_format='GLB', use_selection=True, export_apply=True)


if __name__ == "__main__":      # pano_sobre.py toma de aquí `dibujo_de`
    main()
