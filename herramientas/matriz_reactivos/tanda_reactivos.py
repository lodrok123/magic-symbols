# -*- coding: utf-8 -*-
"""TANDA «reactivos» DEL LABORATORIO DE CONCEPTOS (12/12/2026, docs/PLAN_REACTIVOS_2026-12-12.md, fase 3).

    python herramientas/matriz_reactivos/tanda_reactivos.py

Escribe docs/conceptos/reactivos/conceptos.json y analisis.json: una ficha por sello del muestrario, con lo que hace la pieza con cada estímulo
(output/matriz_reactivos/matriz.json, la matriz medida) y lo que dice de ella la hoja maestra (docs/BD_INTERACTUABLES.xlsx). No toca revision.json.
Las fotos las hace herramientas/captura_tanda_reactivos.gd. Orden: primero lo que Claude propone cambiar, después lo que no reacciona a nada, al final el resto.
"""
import datetime
import json
import os
import sys

import openpyxl

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from volcar_matriz import FILA_HOJA, RAIZ, SALIDA, HOJA  # noqa: E402

TANDA = os.path.join(RAIZ, "docs", "conceptos", "reactivos")
NOMBRE_EST = {"fuego": "Fuego", "agua": "Agua", "tierra": "Tierra", "E": "Tecla E", "pulso": "Pulso"}
# Lo que no reacciona a una flecha, a E ni a un pulso porque se usa de otra manera: no es un fallo, es un límite de la medida.
OTRA_VIA = {"bloque": "se empuja", "roca_empujable": "se empuja", "vagoneta": "se empuja por los raíles", "balsa": "la lleva la corriente",
            "pulsador": "se pisa (modo presencia)", "placa": "se pisa", "puerta": "la abren las reglas del puzle", "nivel": "lee el nivel del agua",
            "contador": "cuenta otras piezas", "receptor": "recibe el haz de un cristal o prisma", "veta": "conduce un pulso con elemento",
            "mural": "se limpia apagando sus braseros", "vena": "la llena el tintero", "puente": "lo tienden las reglas o una semilla",
            "bancal": "pide una semilla (tierra con glifo)", "mecanismo": "trampa que funciona sola o al pisar", "colgante": "pide peso o cortar su cuerda",
            "mamoa": "se entra andando", "totem": "pide su elemento", "charca": "es agua: se moja y conduce", "hierba": "se siega con viento o golpe",
            "arbol": "se sacude con un golpe cuerpo a cuerpo (F)", "cofre": "pide llave"}


# Lo que ya se cambió por un «A cambiar» de Pablo: la ficha lo dice arriba del todo y la pieza pasa al principio de la lista, para que la vuelva a juzgar.
HECHO = {
    "l_seta": "13/12 · ya se recoge con E (da una seta) y el fuego o el agua la transforman antes de cogerla. Conserva su modelo.",
    "l_flor": "13/12 · ya se recoge con E (da una flor de luna) y el fuego o el agua la transforman antes de cogerla. Conserva su modelo.",
    "l_setas": "13/12 · el corro de setas ya se recoge con E (da una seta) y el fuego o el agua lo transforman antes.",
    "nido": "13/12 · el nido va en lo alto de un árbol; un golpe de tierra en el tronco lo sacude y caen 1-2 huevos (objeto nuevo «huevo»), como mucho cada 45 s.",
    # 14/12 · segunda tanda: las 45 peticiones «A cambiar» atendidas (l_charca queda aparcada).
    "colgante_balanza": "14/12 · la roca estaba delante del platillo equivocado. Ahora empujas la roca al platillo que manda y sube la reja.",
    "colgante_cesta": "14/12 · sello con reja y roca delante: empuja la roca a la cesta, la cesta baja y la reja sube.",
    "colgante_cubo": "14/12 · sello con reja y una pila: lanza agua a la pila, el cubo se llena, baja y sube la reja; luego gotea y vuelve.",
    "nivel": "14/12 · sello nuevo: una tinaja llena la cuenca (agua) y una compuerta la vacía (fuego); la bola se pone verde al llegar al nivel.",
    "l_placa": "14/12 · la placa descansa 11 cm más alta (se ve entera) y baja con el peso. Al pisarla tú cede un poco, se tiñe y suena, pero solo la roca la activa.",
    "espadana": "14/12 · en el juego salía justo en seco; ahora solo sale pegada al agua y la mata se arrima a la orilla.",
    "guardian": "14/12 · las dos marcas están a los lados, a la vista. Lanza fuego al tótem: se enciende y sube las barreras.",
    "mural": "14/12 · riégalo de cerca (agua sin glifo, página 2): se limpia y enseña el orden 1-2-3.",
    "puente_losas": "14/12 · tiene un pulsador de magia: lánzale fuego y el puente se tiende.",
    "puente_raices": "14/12 · faltaba la regla: riega el bancal de cerca y el puente de raíces se tiende.",
    "vena": "14/12 · demostración nueva: lanza fuego al pulsador y la savia corre por la vena.",
    "puente_zarcillos": "14/12 · faltaba la regla y la flecha de agua pasaba por encima: riega el bancal de cerca y se tiende.",
    "bancal_surco": "14/12 · ahora hay un río y un puente de zarcillos: riega el bancal y forma el puente. En todo el juego el bancal germina también con agua de verdad en su casilla.",
    "tinaja": "14/12 · girada hacia el canal: al regarla vierte al canal y llena la balsa de al lado.",
    "cuerda": "14/12 · ya no abre un puente: sostiene una compuerta abierta; al quemarla, la compuerta cae y corta el agua.",
    "colmena": "14/12 · cuelga de un árbol. Tierra en el tronco: cae el panal y sale un enjambre que te pica 5 s. Fuego: arde arriba con nube de veneno.",
    "ramas": "14/12 · montón de ramas del pack. El fuego las prende 3 s y quedan carbonizadas; recogidas dan carbón en vez de corteza.",
    "roca_magma": "14/12 · quema a quien está pegado o la empuja (2 de daño cada medio segundo), con luz roja y ascuas.",
    "caldera": "14/12 · el fuego la pone al rojo y se enfría sola en 10 s; agua sobre caliente da el doble de vapor.",
    "aguja": "14/12 · el tramo de vía gira físicamente hacia el ramal activo, con rebote y polvo.",
    "caja": "14/12 · enderezada (el modelo venía torcido 20°) y ahora arde con fuego 2,6 s antes de soltar su botín.",
    "caja_pequena": "14/12 · enderezada y ahora arde con fuego 2,6 s antes de soltar su botín.",
    "jarron_humo": "14/12 · al romperse deja una nube gris de humo del tamaño y la duración del efecto.",
    "l_torre_goblin": "14/12 · al consumirse cruje, cae de lado con polvo y astillas, reposa y entonces se deshace.",
    "respiradero": "14/12 · llama rehecha con el fuego oficial (5 lenguas) y la seta queda chamuscada. El centro de la llama sigue algo claro.",
    "nube_veneno": "14/12 · mancha del suelo más oscura con aro marcado y bocanadas más opacas. Sobre hierba sigue siendo discreta: dime si basta.",
    "pulsador_presencia": "14/12 · al pisarla ya no enciende la runa amarilla: la losa se hunde y el aro del clic es blanco piedra.",
    "bancal_tocon": "14/12 · agua sobre las raíces secas: brota. Fuego sobre el vivo: arde y vuelve a raíces secas; se puede repetir. Recién regado no prende (está mojado).",
    "puerta": "14/12 · arco de piedra con hoja de tablas y aldabón, en vez de la losa marrón.",
    "puerta_llave": "14/12 · el arco se ponía dos veces (el segundo, en espejo, salía negro): ahora un solo arco con la hoja de cerradura.",
    "l_cofre": "14/12 · ya se ve el cofre normal cerrado (solo en el muestrario; es visual). Lo de «3 cofres, ninguno con llave» está anotado, sin borrar nada.",
    "bloque_hielo": "14/12 · usa el modelo de cubo de hielo con textura y aristas redondeadas en vez de la caja azul.",
    "brote_chispa": "14/12 · ahora es una mata con tres tallos y una chispa encendida en cada punta, con luz. Sigue siendo pequeña.",
    "l_raiz": "14/12 · raíz más grande con vetas de savia carmesí que laten, charco de savia al pie y luz roja suave.",
    "mamoa": "14/12 · fondo de tierra oscura que tapa la hierba del agujero y brocal entonado hacia piedra y musgo.",
    "tronco_resina": "14/12 · tocón limpio con un charco de resina ámbar en el corte y regueros por la corteza, sin costras.",
    "baba_seca": "14/12 · sustituto provisional: un terrón con piedras teñido de oliva seco. La pieza definitiva está pedida como asset.",
    "bayas": "14/12 · sin cambio en el juego, como pediste: ninguna pieza de los packs vale; la petición del arbusto nuevo está anotada.",
    "nexo": "14/12 · es la pila de piedra con dos bornes de cobre, con el agua aprobada, que se enciende con la descarga.",
    "puente_arde": "14/12 · cada casilla es un tramo de pasarela de madera con postes y cuerdas; se chamusca al arder.",
    "pulsador_magia": "14/12 · pasa a ser el pórtico de piedra con campana, que se balancea al acertar. Dime si se lee como «dispárame».",
    "trampa_flechas": "14/12 · la flecha es la del arquero goblin (asta, punta de piedra y plumas) en vez de un palo.",
    "tintero": "14/12 · sombreador nuevo de savia líquida: carmesí que se remueve, hilos claros que laten y menisco oscuro.",
    "l_cuenco": "14/12 · el agua es una lámina hecha a la medida del hueco de la pila, con el agua aprobada: ya no asoma ni deja rendija.",
    "helecho": "14/12 · ya tiene icono 2D en la bolsa, recortado de tu lámina de ingredientes.",
}


def main():
    matriz = json.load(open(os.path.join(SALIDA, "matriz.json"), encoding="utf-8"))
    wb = openpyxl.load_workbook(HOJA, read_only=True)
    ws = wb["Interactuables"]
    filas = list(ws.iter_rows(values_only=True))
    cab = list(filas[0])
    hoja = {f[0]: dict(zip(cab, f)) for f in filas[1:] if f[0]}
    fichas, analisis = [], {}
    for f in matriz["filas"]:
        nombre, tipo, res = f["nombre"], f["tipo"], f["resumen"]
        h = hoja.get(FILA_HOJA.get(nombre, tipo), {})
        reacciona = [e for e in NOMBRE_EST if not res.get(e, "—").startswith(("—", "NO MEDIDO", "sin medir"))]
        raros = [e for e in NOMBRE_EST if "dice que" in res.get(e, "") or res.get(e, "").startswith("NO MEDIDO")]
        titulo = str(h.get("nombre") or tipo)
        if nombre not in (tipo, FILA_HOJA.get(nombre, tipo)):
            titulo += " · " + nombre
        lineas = ["%s: %s" % (NOMBRE_EST[e], res.get(e, "sin medir")) for e in NOMBRE_EST]
        fichas.append({
            "id": nombre, "titulo": titulo, "nivel": "MuestrarioReactivos", "sala": 0,
            "receta": "pieza `%s`%s · en la demo: %s · vías de la demo según la hoja: %s" % (
                tipo, (" " + f["params"]) if f["params"] else "", h.get("en_demo") or "sin fila en la hoja", h.get("via_demo") or "—"),
            "objetivo": str(h.get("notas") or "(sin descripción en la hoja)"),
            "antes": "MEDIDO (una flecha, una E o un pulso; foto de nivel 2 = después de «%s»):\n%s" % (
                NOMBRE_EST[reacciona[0]] if reacciona else "nada", "\n".join(lineas)),
            "solucion": "La hoja dice que reacciona a: %s" % (h.get("reacciona_a") or "—"),
            "reutilizacion_y_trabajo_pendiente": "Código: %s · fila de la hoja: %s" % (h.get("archivo") or "—", h.get("id") or "no tiene"),
        })
        if raros:
            rec, orden = "cambiar", 0
            falta = "La previsión no cuadra con lo medido en: %s." % ", ".join(NOMBRE_EST[e] for e in raros)
        elif not reacciona:
            rec, orden = "", 1
            via = OTRA_VIA.get(tipo)
            if not via and nombre.startswith("l_"):
                via = "está puesta por letra del mapa y la medida no llega a su nodo (límite de la medida, no de la pieza)"
            falta = ("No reacciona a nada de lo medido. Es lo esperado: %s." % via) if via else "No reacciona a nada de lo medido y no veo por qué: mírala."
            if not via:
                rec = "cambiar"
        else:
            rec, orden = "aceptar", 2
            falta = "Nada que yo vea: reacciona a %s." % ", ".join(NOMBRE_EST[e] for e in reacciona)
        if nombre in HECHO:
            orden = -1
            falta = "HECHO tras tu «A cambiar»: " + HECHO[nombre]
        analisis[nombre] = {
            "existe": "En el muestrario: tools\\probar_muestrario_reactivos.cmd (sello «%s»). Verificado en la hoja: %s." % (nombre, h.get("verificado") or "—"),
            "falta": falta,
            "riesgo": "Lo que juzgas tú: si se lee qué es, si se entiende con qué se usa y si la reacción se ve. La medida no mira el aspecto.",
            "mejora": str(h.get("propuesta_claude") or "Sin propuesta en la hoja."),
            "coste": "montado",
            "recomendacion": rec,
            "_orden": orden,
        }
    fichas.sort(key=lambda p: analisis[p["id"]]["_orden"])          # estable: dentro de cada grupo, el orden del muestrario
    for a in analisis.values():
        del a["_orden"]
    os.makedirs(TANDA, exist_ok=True)
    with open(os.path.join(TANDA, "conceptos.json"), "w", encoding="utf-8", newline="\n") as fo:
        json.dump({"puzzles": fichas}, fo, ensure_ascii=False, indent=1)
    with open(os.path.join(TANDA, "analisis.json"), "w", encoding="utf-8", newline="\n") as fo:
        json.dump({"fecha": datetime.date.today().isoformat(), "autor": "Claude", "titulo": "Elementos reactivos (muestrario medido)", "juego": False,
                   "etiqueta_recomendacion": "Claude, por la medida",
                   "nota": "Generada por herramientas/matriz_reactivos/tanda_reactivos.py desde la matriz medida y la hoja maestra. "
                           "Nivel 1: la pieza al llegar. Nivel 2 (J): después del primer estímulo al que reacciona.",
                   "puzles": analisis}, fo, ensure_ascii=False, indent=1)
    n = {k: sum(1 for a in analisis.values() if a["recomendacion"] == k) for k in ("cambiar", "", "aceptar")}
    sin_foto = [p["id"] for p in fichas if not os.path.exists(os.path.join(TANDA, p["id"] + ".jpg"))]
    print("%d fichas: %d a cambiar, %d sin reaccion esperada, %d a aceptar; sin foto: %d %s" % (len(fichas), n["cambiar"], n[""], n["aceptar"], len(sin_foto), sin_foto[:8]))


if __name__ == "__main__":
    main()
