#!/usr/bin/env python3
"""Catalogo de las pruebas de herramientas/ por area del juego (27/12/2026).

    python -X utf8 tools/catalogo_pruebas.py                          escribe tools/pruebas_areas.tsv y docs/pruebas/CATALOGO.md
    python -X utf8 tools/catalogo_pruebas.py --bateria output/arq/X   ademas anade veredicto y segundos de X/_resumen.csv
    python -X utf8 tools/catalogo_pruebas.py --comprobar              no escribe: sale con 1 si hay pruebas sin fila o filas sin prueba

Areas: nucleo, mundo, magia, objetos, enemigos, jugador, vfx, ui, presentacion, niveles, herramientas y sin_clasificar.
Lanzar un area:  powershell -NoProfile -File tools\\pruebas_paralelo.ps1 -Area magia[,objetos] [-SinCuarentena] [-SoloListar]

Como se decide el area (de que TRATA la prueba), sobre el codigo sin comentarios:
  1. Se cuentan las referencias a cada carpeta del juego, por ruta (res://magia/...) y por class_name. Una clase o un
     archivo pesa menos cuantas mas pruebas lo usan (el andamio: Terreno3D, Lanzador3D... apenas cuenta) y se cuenta
     como mucho 4 veces por prueba. Lo de laboratorios/ no cuenta (es el escenario, no el asunto).
  2. El nombre del archivo es una pista fuerte (tabla NOMBRES): suma PESO_NOMBRE al reparto (0..1) de las referencias.
     La primera regla que casa manda.
  3. Si la mejor area no llega a MINIMO y la prueba hereda de otra prueba, toma el area del padre; si aun asi no hay
     nada, sin_clasificar.
  4. A_MANO corrige las pocas que el metodo no puede adivinar (se revisaron abriendolas).
No editar a mano el .tsv ni el .md: cambiar estas reglas y relanzar.
"""
import csv, io, math, os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRUEBAS = os.path.join(RAIZ, "herramientas")
TSV = os.path.join(RAIZ, "tools", "pruebas_areas.tsv")
MD = os.path.join(RAIZ, "docs", "pruebas", "CATALOGO.md")

AREAS = ("nucleo", "mundo", "magia", "objetos", "enemigos", "jugador", "vfx", "ui", "presentacion", "niveles",
         "herramientas", "sin_clasificar")
CARPETAS = ("nucleo", "mundo", "magia", "objetos", "enemigos", "jugador", "presentacion", "escenas")
# prefijo de ruta -> area; gana el primero que casa
RUTAS = (("mundo/datos_nivel/", "niveles"), ("presentacion/ui/", "ui"), ("presentacion/vfx", "vfx"),
         ("escenas/", "niveles"), ("tools/", "herramientas"), ("herramientas/", "herramientas"),
         ("nucleo/", "nucleo"), ("mundo/", "mundo"), ("magia/", "magia"), ("objetos/", "objetos"),
         ("enemigos/", "enemigos"), ("jugador/", "jugador"), ("presentacion/", "presentacion"))

PESO_NOMBRE = 1.05    # mas que todo el reparto: si el nombre casa con una regla, manda el nombre
PESO_NUCLEO = 0.5     # nucleo/ son datos que usa todo el mundo (BD, Hechizo, Partida...)
MINIMO = 0.20

# (area, expresion sobre el nombre sin prueba_/escenario_). El orden importa: de lo mas concreto a lo mas general.
NOMBRES = (
    ("herramientas", r"^(generador|generados|compila|capas$|errores_consola|control_materiales|reprocesado|conexion_blender|"
                     r"propuesta_sustituciones|base$|hornear|rig_|rigs_|mixamo|piezas_sin_duplicar|rf01_inspector|"
                     r"malla_reducida|triangulos)"),
    ("presentacion", r"(sonidos?_|^sonido|^sfx|_sfx|^mezcla_a$)"),
    ("ui", r"(libro|_hud|^hud|menu|tienda_ui|interfaz|inventario|^bolsa|mochila|morral|grimorio|iconos|paginas?$|_ui$|"
           r"barra_vida|logros|laminas|textos_objetos|pieza_escritura|escritura|mapa_natural|cifras|"
           r"tema_|dibujo|teclas)"),
    ("vfx", r"(vfx|_toy|toy_|^haz_gas|effekseer|destello|estela|humo_regla|piezas_fuego|fases_fuego|niebla)"),
    ("enemigos", r"(goblin|golem|chaman|canouro|elemental_(jefe|pesado|v2)|secuencia_jefe|limo|enemigo|jefe|coca|loberno|gatopedro|mouro|santa_compana|"
                 r"vibora|verraco|jabali|esqueleto|asesino|bestias|biosbardo|marimanta(?!.*encargo)|norn|"
                 r"lesmas|combate|sale_al_encuentro|patrulla)"),
    ("niveles", r"(nivel(?!_agua)|bosque|cueva|gondemunde|sumicio|ruinas|fraga|terra_?fina|ruta|ptlogica|^pt|demo$|^demo_|"
                r"laberinto|titan|pallozas|torre_plantas|santuario|siete_caminos|sala_central|pasadizo|barrio|"
                r"final_|campamento|lugar|partida_entera|muralla|capilla|aserradero|puesto|prototipo)"),
    ("jugador", r"(jugadora|guardia|cast_|casteo|ropa|vestuario|anim|marcha(?!_animales|s$)|voltereta|caminar|nado|salto|"
                r"andar|arquero_equipo|elfo|personaje|rigging|^mano_libro|brazal|golpe|reintentar|muerte(?!_elemento)|"
                r"carga_apuntar|apuntado|buffer|movimiento|conjuro_ual|galeria_ual|recoger_lanzar)"),
    ("magia", r"(hechizo|receta|glifo|sintesis|formas|haz|^pulso|proyectil|trayectoria|conjuro|prevision_casteo|"
              r"tamano_proyectil|lanzamiento|barrera|^geometria|rebote|materia_lanzador|piedra_tierra|tierra_(losa|columna|sima|se_hunde)|"
              r"ejecucion_combinaciones|en_punto|fantasmas|gestos|toque_basico|posicion)"),
    ("nucleo", r"(trazo|^bd$|flags|^partida|guardado|misiones|hilo_demo|input_map|contacto|dano|calor_reloj|tinta|"
               r"estadisticas|botin|consumibles|constantes|encargo|reglas|ajustes|logica$|loot|recursos_elementales)"),
    ("mundo", r"(^agua_|estados_(suelo|mundo)|suelo|terreno|caminos?|microclima|quimica|cobertura_vapor|humedad|"
              r"recolectables|cauce|cuestas|pendiente|rocas_estilizadas|reacciones_entorno_suelo|^mundo|veneno)"),
    ("objetos", r"(puente|cofre|trampa|balsa|barril|puzle|cuerda|colmena|compuerta|jarron|lanzable|molino|torno|mazo|"
                r"mecanism|cristal|mural|vagoneta|flotador|tinaja|muro|puerta|reja|brasero|pesos?_|rocas_empuj|"
                r"tronco|embudo|gotera|cerrojos|vasos_comunicantes|torno|vena_recta|recogibles|objeto|arbol|enredadera|zarcillo|raices|totem|rostro|senuelos|sala_)"),
    ("presentacion", r"(camara|albedos|biomas|hierba|orilla|paleta|panel_luz|contorno|presentacion|sensacion|gamefeel|"
                     r"arte_entorno|joints|elementos|acabado|estilo|material|variantes|viento_(mascara|troncos)|calentador|shader|look_|visual|"
                     r"rendimiento|relieve|terrazas|linde|visuales|realce|assets|sombra|texturas)"),
)

# nombre sin extension -> area (revisadas a mano; ver cabecera, punto 4)
_A_MANO = {
    "vfx": "prueba_carga_apuntar",
    "mundo": "prueba_impacto_arbusto",
    "herramientas": "prueba_receta_glifos prueba_lamina_puzle prueba_muros_finos prueba_salas_combate prueba_hook_camino prueba_esqueleto prueba_lab_revision_conceptos",
    "objetos": "escenario_catalogo_demo escenario_matriz_reactivos prueba_buscar_vaiven prueba_trampas_mecanicas_ruinas prueba_fase7 prueba_fase5",
    "magia": "prueba_prevision_casteo escenario_prevision_casteo prueba_cobro_sin_efecto prueba_escudo_barrera prueba_grimorio prueba_bloque_c prueba_activacion escenario_barrera",
    "ui": "prueba_huecos_libro prueba_mano_pluma_3d",
    "nucleo": "prueba_fase6 prueba_kit prueba_piezas_mejora",
    "niveles": "prueba_biosbardo prueba_trenza escenario_revision_zona_blender escenario_playtest_eow",
    "enemigos": "prueba_aviso_carga prueba_ataques_avisados prueba_linea_mira prueba_lab_gato_marcha prueba_lab_dummy_estados",
    "presentacion": "prueba_personaje_juguete prueba_material_personaje prueba_laboratorio_elementos_integrados",
}
A_MANO = {n: a for a, v in _A_MANO.items() for n in v.split()}


def leer(p):
    with io.open(p, "r", encoding="utf-8-sig", errors="replace") as h:
        return h.read()


_SIN = re.compile(r'("""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\')|#[^\n]*')


def sin_comentarios(t):
    return _SIN.sub(lambda m: m.group(1) or "", t)


def area_ruta(r):
    for pref, a in RUTAS:
        if r.startswith(pref):
            if a == "presentacion" and re.search(r"/vfx\w*\.", r, re.I):
                return "vfx"
            return a
    return None


def mapa_clases():
    """class_name -> ruta relativa del guion del juego que lo define."""
    m = {}
    for c in CARPETAS:
        for d, _, fs in os.walk(os.path.join(RAIZ, c)):
            for f in fs:
                if f.endswith(".gd"):
                    n = re.search(r"^class_name\s+(\w+)", leer(os.path.join(d, f)), re.M)
                    if n and len(n.group(1)) > 2:
                        m[n.group(1)] = os.path.relpath(os.path.join(d, f), RAIZ).replace("\\", "/")
    return m


def nombres_pruebas():
    return sorted(f[:-3] for f in os.listdir(PRUEBAS)
                  if f.endswith(".gd") and f.startswith(("prueba_", "escenario_")) and f != "escenario_base.gd")


def padre_de(codigo):
    m = re.search(r'^extends\s+(?:"([^"]+)"|([\w.]+))', codigo, re.M)
    if not m:
        return "RefCounted"
    return os.path.basename(m.group(1))[:-3] if m.group(1) else m.group(2)


def referencias(codigo, clases, patron):
    """{ruta o clase: (area, veces)}"""
    refs = {}
    for r in re.findall(r"res://([\w\-./%]+)", codigo):
        if re.match(r"herramientas/(prueba_|escenario_|base_prueba)", r):
            continue
        a = area_ruta(r)
        if a:
            refs[r] = (a, refs.get(r, (a, 0))[1] + 1)
    for c in patron.findall(codigo):
        a = area_ruta(clases[c])
        if a:
            # la clase y la ruta de su guion son la misma cosa
            k = clases[c]
            refs[k] = (a, refs.get(k, (a, 0))[1] + 1)
    return refs


def clasificar():
    clases = mapa_clases()
    patron = re.compile(r"(?<![\w])(" + "|".join(sorted(map(re.escape, clases), key=len, reverse=True)) + r")(?![\w])")
    nombres = nombres_pruebas()
    codigo = {n: sin_comentarios(leer(os.path.join(PRUEBAS, n + ".gd"))) for n in nombres}
    refs = {n: referencias(codigo[n], clases, patron) for n in nombres}
    usos = {}
    for n in nombres:
        for k in refs[n]:
            usos[k] = usos.get(k, 0) + 1
    total = float(len(nombres))
    area, punt, pista = {}, {}, {}
    for n in nombres:
        s = {}
        for k, (a, v) in refs[n].items():
            s[a] = s.get(a, 0.0) + min(v, 4) * math.log(total / usos[k]) ** 2 * (PESO_NUCLEO if a == "nucleo" else 1.0)
        t = sum(s.values())
        s = {a: v / t for a, v in s.items()} if t else {}
        base = re.sub(r"^(prueba|escenario)_", "", n)
        for a, rx in NOMBRES:
            if re.search(rx, base):
                s[a] = s.get(a, 0.0) + PESO_NOMBRE
                pista[n] = a
                break
        punt[n] = s
        area[n] = max(s, key=lambda a: (s[a], a == pista.get(n))) if s and max(s.values()) >= MINIMO else None
    padres = {n: padre_de(codigo[n]) for n in nombres}

    def resolver(n, visto=()):
        if n in A_MANO:
            return A_MANO[n]
        if area.get(n):
            return area[n]
        p = padres.get(n)
        if p in area and p not in visto and p != "escenario_base":
            return resolver(p, visto + (n,))
        return "sin_clasificar"

    def es_escenario(n, visto=()):
        if n.startswith("escenario_"):
            return True
        p = padres.get(n)
        return p == "escenario_base" or (p in padres and p not in visto and es_escenario(p, visto + (n,)))

    filas = []
    for n in nombres:
        comp = len(re.findall(r"(?<!func )(?<![\w])_ok\(", codigo[n]))
        filas.append({"prueba": n, "area": resolver(n), "tipo": "escenario" if es_escenario(n) else "pieza",
                      "padre": padres[n], "comprobaciones": comp, "_punt": punt[n]})
    return filas


def lista(archivo):
    p = os.path.join(RAIZ, "tools", archivo)
    if not os.path.exists(p):
        return []
    return [l.strip() for l in leer(p).splitlines() if l.strip() and not l.lstrip().startswith("#")]


def bateria(carpeta):
    """nombre -> (veredicto, segundos). Una prueba repartida en casos: suma los tiempos y se queda con el peor."""
    res = {}
    with io.open(os.path.join(carpeta, "_resumen.csv"), "r", encoding="utf-8-sig") as h:
        for f in csv.DictReader(h):
            n = re.sub(r"\.gd$", "", f["Prueba"].split(" -- ")[0].strip())
            v, s = f["Veredicto"], int(float((f["S"] or "0").replace(",", ".")))
            if n in res:
                v = res[n][0] if res[n][0] != "BIEN" else v
                s += res[n][1]
            res[n] = (v, s)
    return res


def comprobar():
    if not os.path.exists(TSV):
        print("FALLO: no existe tools/pruebas_areas.tsv; lanza  python -X utf8 tools/catalogo_pruebas.py")
        return 1
    en_tsv = {l.split("\t")[0] for l in leer(TSV).splitlines()[1:] if l.strip()}
    hay = set(nombres_pruebas())
    for n in sorted(hay - en_tsv):
        print("FALLO: sin fila en el catalogo: %s" % n)
    for n in sorted(en_tsv - hay):
        print("FALLO: fila de una prueba que ya no existe: %s" % n)
    if hay ^ en_tsv:
        print("lanza  python -X utf8 tools/catalogo_pruebas.py")
        return 1
    print("OK    el catalogo tiene las %d pruebas" % len(hay))
    return 0


def main():
    if "--comprobar" in sys.argv:
        return comprobar()
    carpeta = None
    if "--bateria" in sys.argv:
        i = sys.argv.index("--bateria") + 1
        if i >= len(sys.argv):
            print("FALLO: --bateria necesita una carpeta")
            return 1
        carpeta = sys.argv[i]
        if not os.path.exists(os.path.join(carpeta, "_resumen.csv")):
            print("FALLO: no hay _resumen.csv en %s" % carpeta)
            return 1
    filas = clasificar()
    rapidas = {l.split(" -- ")[0].strip() for l in lista("pruebas_rapidas.txt")}
    cuarentena = {}
    for l in lista("pruebas_cuarentena.txt"):
        c = [x.strip() for x in l.split(";")]
        cuarentena[c[0]] = c[1] if len(c) > 1 and c[1] else "MS-?"
    bat = bateria(carpeta) if carpeta else None
    columnas = ["prueba", "area", "tipo", "padre", "comprobaciones", "rapida", "cuarentena"]
    if bat is not None:
        columnas += ["veredicto", "segundos"]
    for f in filas:
        f["rapida"] = "si" if f["prueba"] in rapidas else "no"
        f["cuarentena"] = cuarentena.get(f["prueba"], "-")
        if bat is not None:
            f["veredicto"], f["segundos"] = bat.get(f["prueba"], ("-", "-"))
    filas.sort(key=lambda f: (AREAS.index(f["area"]), f["prueba"]))
    with io.open(TSV, "w", encoding="utf-8", newline="\n") as h:
        h.write("\t".join(columnas) + "\n")
        for f in filas:
            h.write("\t".join(str(f[c]) for c in columnas) + "\n")

    cuenta = {a: sum(f["area"] == a for f in filas) for a in AREAS}
    md = ["# Catálogo de pruebas por área", "",
          "Generado por `tools/catalogo_pruebas.py`; **no se edita a mano**. Se regenera con", "",
          "    python -X utf8 tools/catalogo_pruebas.py [--bateria <carpeta con _resumen.csv>]", "",
          "y `--comprobar` dice si falta o sobra alguna. Para lanzar las de un área (o varias):", "",
          "    powershell -NoProfile -File tools\\pruebas_paralelo.ps1 -Area magia,objetos [-SinCuarentena] [-SoloListar]", "",
          "El área sale del código y del nombre de cada prueba (reglas en la cabecera del script). "
          "La lista para programas es `tools/pruebas_areas.tsv`.", ""]
    if bat is not None:
        md += ["Veredicto y segundos: batería de `%s` (`-`: no iba en ella)." %
               os.path.relpath(os.path.abspath(carpeta), RAIZ).replace("\\", "/"), ""]
    md += ["| área | pruebas | en cuarentena |", "|---|---|---|"]
    for a in AREAS:
        if cuenta[a]:
            md.append("| %s | %d | %d |" % (a, cuenta[a], sum(f["area"] == a and f["cuarentena"] != "-" for f in filas)))
    md.append("| **total** | **%d** | **%d** |" % (len(filas), sum(f["cuarentena"] != "-" for f in filas)))
    cols = ["prueba", "tipo", "comprobaciones", "rapida", "cuarentena"] + (["veredicto", "segundos"] if bat is not None else [])
    titulos = {"rapida": "rápida"}
    for a in AREAS:
        if not cuenta[a]:
            continue
        md += ["", "## %s (%d)" % (a, cuenta[a]), "",
               "| " + " | ".join(titulos.get(c, c) for c in cols) + " |", "|" + "---|" * len(cols)]
        md += ["| " + " | ".join(str(f[c]) for c in cols) + " |" for f in filas if f["area"] == a]
    os.makedirs(os.path.dirname(MD), exist_ok=True)
    with io.open(MD, "w", encoding="utf-8", newline="\n") as h:
        h.write("\n".join(md) + "\n")
    print("escrito: %d pruebas; %s" % (len(filas), ", ".join("%s %d" % (a, cuenta[a]) for a in AREAS if cuenta[a])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
