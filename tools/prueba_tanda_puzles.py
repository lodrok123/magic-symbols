# -*- coding: utf-8 -*-
"""Prueba de tools/tanda_puzles.py: python tools\\prueba_tanda_puzles.py

Las reglas se prueban contra un proyecto de mentira en una carpeta temporal (así no cambian cuando cambie la ruta); al final, `etapas`
y el ejemplo de `nueva` contra el proyecto de verdad. Necesita Microsoft Edge. No escribe nada en el repositorio.
OK/FALLO por comprobación, «FALLOS: n» al final y código de salida 1 si hay alguno.
"""
import contextlib
import copy
import hashlib
import io
import json
import os
import shutil
import sys
import tempfile
import time
import xml.dom.minidom
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import tanda_puzles as tp  # noqa: E402

fallos = total = 0


def ok(texto, bien, detalle=""):
    global fallos, total
    total += 1
    fallos += 0 if bien else 1
    print(("OK    " if bien else "FALLO ") + texto + ("" if bien or not detalle else "  → " + str(detalle)[:600]))


def orden(*args):
    salida = io.StringIO()
    with contextlib.redirect_stdout(salida):
        codigo = tp.main(list(args))
    return codigo, salida.getvalue()


def escribir(ruta, texto):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(texto, encoding="utf-8", newline="\n")


def proyecto_de_mentira(r):
    escribir(r / "nucleo/niveles.gd", """const RUTA_DEMO: Array = [
\t["Cueva_Terrafina", "a", "Bosque01Prototipo01:inicio"],
\t["Bosque01Prototipo01", "a", "BosqueProto02:x"],
\t["BosqueProto02", "a", "PuestoLeonardo:x"],
\t["PuestoLeonardo", "a", "CuevaCanouro:x"],
\t["CuevaCanouro", "a", "MonteSumicio:x"],
\t["MonteSumicio", "a", "Ruinas_01:x"],
]
const HECHIZOS_RUTA: Dictionary = {
\t# comentario con "comillas" y {llaves}
\t"Cueva_Terrafina": {"sellos": ["fuego"], "glifos": ["flecha", "haz", "raido"]},
\t"Bosque01Prototipo01": {"glifos": ["muro"]},
\t"Ruinas_01": {"sellos": ["agua"]},
}
const SUBNIVELES: Dictionary = {"GondTorre": "Ruinas_01"}
""")
    escribir(r / "nucleo/sigils.gd", """const CATEGORIAS: Array = [
\t{"id": "forma", "titulo": "Forma", "glifos": ["haz", "muro", "pulso", "altura"]},
\t{"id": "lugar", "titulo": "Lugar", "glifos": ["suelo", "posicion"]},
\t{"id": "viaje", "titulo": "Viaje", "glifos": ["flecha", "rebote", "buscar"]},
\t{"id": "tiempo", "titulo": "Tiempo", "glifos": ["permanencia", "retardo"]},
\t{"id": "eco", "titulo": "Eco", "glifos": ["raido"]},
]
""")
    escribir(r / "nucleo/repertoire.gd", 'const GLIFOS_FUERA_DE_DEMO: PackedStringArray = ["barrera", "altura", "levitacion"]\n')
    escribir(r / "nucleo/hechizo.gd", "const MAX_GLIFOS: int = 6\n")
    escribir(r / "magia/lanzador/lanzador_datos.gd", "const HUECOS_RUTA_DEMO: int = 2\n")
    escribir(r / "magia/lanzador/lanzador_progresion.gd", """\tMejoras.minimo_huecos_ruta = 3 if ruta and nombre.trim_prefix(PREFIJO_RUTA) in ["Bosque01Prototipo01", "BosqueProto02", "PuestoLeonardo", "CuevaCanouro", "Ruinas_01"] else 0
""")
    escribir(r / "laboratorios/lab_revision_conceptos.gd", 'const REC: Dictionary = {"aceptar": "aceptado", "cambiar": "cambiar", "rechazar": "rechazado"}\n')
    escribir(r / "docs/DECISIONES_VIGENTES.md", "- **Fuera de la ruta** (criba): `rele_braseros` y `dragon_brasero`. No volver a ponerlos.\n")
    escribir(r / "docs/RUTA_DEMO.md", "# Ruta\nEl agua se gana en Monte Sumicio.\n")
    escribir(r / "escenas/monte_sumicio_visita.gd", "func _abrir():\n\tEncargoMarimanta.dar_sello_agua()\n")
    m = r / "mundo/datos_nivel/mapas"
    escribir(m / "Cueva_Terrafina.txt", "; pieza c1 cofre 1 1 modelo=legendario glifo=muro\n; pieza jefe1 elemental_jefe 7 4\n")
    escribir(m / "Bosque01Prototipo01.txt", "; pieza c2 cofre 1 1 glifo=rebote\n")
    escribir(m / "PuestoLeonardo.txt", "; pieza c3 cofre 1 1 glifo=suelo\n; pieza c4 cofre 2 2 glifo=retardo\n")
    escribir(m / "GondTorre.txt", "; pieza c5 cofre 1 1 sello=tierra\n")
    (r / "tools").mkdir(exist_ok=True)


def sol(*glifos, sello="fuego"):
    return {"sello": sello, "glifos": list(glifos), "como": "x"}


SIN = {"sin_hechizo": True, "como": "con una roca"}
BASE = {
    "id": "base", "titulo": "Sala de prueba", "nivel": "Bosque 01", "etapa": "bosque01",
    "filas": ["#######", "#..C..#", "###P###", "#..J.B#", "#######"],
    "textos": [["Qué enseña", ["Una cosa."]]], "flechas": [{"de": [3, 3], "a": [5, 3], "color": "naranja", "que": "tiro"}],
    "objetivo": "o", "antes": "a", "solucion": "s", "fallo": "f",
    "soluciones": [sol("flecha"), sol("haz"), SIN],
    "analisis": {"existe": "e", "falta": "nada", "riesgo": "r", "mejora": "m", "coste": "bajo", "recomendacion": "aceptar"},
}


def puzle(**cambios):
    p = copy.deepcopy(BASE)
    p.update(cambios)
    return p


def comprobar(*puzles):
    return tp.comprobar({"titulo": "t", "puzles": list(puzles)})


def caso(nombre, trozo, *puzles, error=True):
    e, a = comprobar(*puzles)
    donde, otro = (e, a) if error else (a, e)
    bien = any(trozo in x for x in donde) and (error or not e)
    ok(("error: " if error else "aviso: ") + nombre, bien, {"errores": e, "avisos": a})


def probar_reglas():
    e, a = comprobar(puzle())
    ok("el puzle de control no da errores ni avisos", not e and not a, e + a)
    caso("glifo que no se tiene en la etapa", "Buscar no se tiene en bosque01", puzle(soluciones=[sol("buscar"), sol("haz"), SIN]))
    caso("sello que no se tiene en la etapa", "el sello agua no se tiene", puzle(soluciones=[sol("flecha", sello="agua"), sol("haz"), SIN]))
    caso("más glifos que huecos", "4 glifos y en bosque01 hay 3 huecos", puzle(soluciones=[sol(*["flecha"] * 4), sol("haz"), SIN]))
    caso("los huecos de la cueva son 2 y el tercero se gana dentro", "necesita 3 huecos",
         puzle(etapa="cueva", soluciones=[sol("flecha", "flecha", "flecha"), sol("haz"), SIN]), error=False)
    caso("dos formas distintas (haz + muro)", "dos formas en el mismo hechizo", puzle(soluciones=[sol("haz", "muro"), sol("flecha"), SIN]))
    e, _ = comprobar(puzle(soluciones=[sol("muro", "muro"), sol("flecha"), SIN]))
    ok("repetir la misma forma (muro + muro) sí vale", not e, e)
    caso("más de 6 glifos", "7 glifos y un hechizo lleva 6", puzle(soluciones=[sol(*["flecha"] * 7), sol("haz"), SIN]))
    caso("barrera", "Barrera está fuera de la demo", puzle(soluciones=[sol("barrera"), sol("haz"), SIN]))
    caso("altura", "Altura está fuera de la demo", puzle(soluciones=[sol("altura"), sol("haz"), SIN]))
    caso("filas de distinto ancho", "las filas no miden lo mismo", puzle(filas=["#####", "#.J.#", "###"], flechas=[]))
    caso("letra sin leyenda", "letras sin leyenda: ?", puzle(filas=["#####", "#?J.#", "#####"], flechas=[]))
    caso("sin jugadora", "no hay jugadora", puzle(filas=["#####", "#...#", "#####"], flechas=[]))
    caso("recomendación que el laboratorio no entiende", "no entiende la recomendación «probar»",
         puzle(analisis=dict(BASE["analisis"], recomendacion="probar")))
    caso("id repetido", "id repetido", puzle(), puzle())
    caso("id de «Fuera de la ruta»", "Fuera de la ruta", puzle(id="dragon_brasero"))
    caso("etapa desconocida", "etapa «pantano» desconocida", puzle(etapa="pantano"))
    caso("glifo que no existe", "glifo «flexa» desconocido", puzle(soluciones=[sol("flexa"), sol("haz"), SIN]))
    caso("sello que no existe", "sello «lava» desconocido", puzle(soluciones=[sol("flecha", sello="lava"), sol("haz"), SIN]))
    caso("flecha fuera del plano", "fuera del plano", puzle(flechas=[{"de": [0, 0], "a": [20, 1]}]))
    caso("más de 4 bloques de texto", "caben 4", puzle(textos=[["t", ["l"]]] * 5))
    caso("menos de 3 soluciones distintas", "solo 2 solución(es)", puzle(soluciones=[sol("flecha"), sol("haz")]), error=False)
    caso("cambiar solo el número de glifos no cuenta", "solo 2 solución(es)", puzle(soluciones=[sol("flecha"), sol("flecha", "flecha"), SIN]), error=False)
    caso("la misma forma en más de la mitad de la tanda", "la forma «Flecha» está en",
         puzle(soluciones=[sol("flecha"), sol("flecha", "rebote"), sol("haz")]), error=False)
    caso("todas las soluciones con el mismo glifo", "todas las soluciones llevan Flecha",
         puzle(soluciones=[sol("flecha"), sol("flecha", "rebote"), sol("flecha", "muro")]), error=False)
    caso("falta «fallo»", "falta «fallo»", puzle(fallo=""), error=False)
    caso("textos que no caben de ancho", "no caben en un renglón", puzle(textos=[["T", ["palabra " * 30]]]), error=False)
    caso("textos que no caben de alto", "no caben a lo alto", puzle(textos=[["T", ["línea"] * 9]] * 4), error=False)
    caso("premio al que no se llega", "no se llega", puzle(filas=["#######", "#..C..#", "#######", "#..J..#", "#######"], flechas=[]), error=False)
    e, a = comprobar(puzle(filas=["#######", "#..C..#", "###P###", "#_____#", "#..J.B#", "#######"], flechas=[],
                           leyenda={"_": {"color": "#b0acb4", "texto": ""}}))
    ok("una letra común redefinida como fondo (sin texto) se pisa", not e and not a, e + a)
    caso("glifo que se gana dentro de la etapa", "Rebote, que se gana dentro", puzle(soluciones=[sol("flecha", "rebote"), sol("haz"), SIN]), error=False)
    caso("sello que se gana dentro (agua en sumicio)", "sello agua, que se gana dentro",
         puzle(etapa="sumicio", soluciones=[sol("flecha", sello="agua"), sol("haz"), SIN]), error=False)


def probar_ordenes(r):
    c = r / "docs/conceptos"
    codigo, s = orden("nueva", "mia", "Título con «comillas» y ñ")
    ok("nueva crea tanda.json", codigo == 0 and (c / "mia/tanda.json").is_file(), s)
    antes = (c / "mia/tanda.json").read_bytes()
    codigo, s = orden("nueva", "mia", "otra")
    ok("nueva no sobrescribe", codigo == 1 and (c / "mia/tanda.json").read_bytes() == antes, s)
    codigo, s = orden("comprobar", "mia")
    ok("el ejemplo de nueva no tiene errores ni avisos", codigo == 0 and "0 errores, 0 avisos" in s, s)

    raro = "Ñandú «sí» \"dobles\" 'simples' <b>&amp; ¿qué? \\ 100%"
    datos = {"titulo": raro, "nota": raro, "puzles": [puzle(titulo=raro, antes=raro, textos=[[raro, [raro]]]), puzle(id="otro")]}
    escribir(c / "rara/tanda.json", json.dumps(datos, ensure_ascii=False))
    svg = tp.lamina(datos["puzles"][0])[0]
    try:
        xml.dom.minidom.parseString(svg.encode("utf-8"))
        bien = "&lt;b&gt;&amp;amp;" in svg
    except Exception as e:  # noqa: BLE001
        bien, svg = False, str(e)
    ok("comillas y signos: la lámina es un SVG válido", bien, svg)
    t0 = time.time()
    codigo, s = orden("generar", "rara")
    seg = time.time() - t0
    ok("generar sale bien (%.1f s)" % seg, codigo == 0, s)
    jpg = c / "rara/base.jpg"
    ok("las láminas son JPG", jpg.is_file() and jpg.read_bytes()[:2] == b"\xff\xd8" and (c / "rara/otro.jpg").is_file())
    con = json.loads((c / "rara/conceptos.json").read_text(encoding="utf-8"))
    ana = json.loads((c / "rara/analisis.json").read_text(encoding="utf-8"))
    ok("acentos y comillas llegan enteros a los dos JSON", con["puzzles"][0]["titulo"] == raro and con["puzzles"][0]["antes"] == raro and ana["titulo"] == raro)
    ok("conceptos.json lleva lo que lee el laboratorio", all(k in con["puzzles"][0] for k in
       ("id", "titulo", "nivel", "sala", "receta", "objetivo", "antes", "solucion", "reutilizacion_y_trabajo_pendiente")) and set(ana["puzles"]) == {"base", "otro"})
    cmd = (r / "tools/revisar_conceptos_rara.cmd").read_bytes()
    ok("el .cmd es ASCII y abre el laboratorio con su tanda", all(b < 128 for b in cmd) and b"LabRevisionConceptos.tscn -- res://docs/conceptos/rara" in cmd, cmd)

    rev = c / "rara/revision.json"
    escribir(rev, json.dumps({"puzles": {"base": {"decision": "cambiar", "comentario": "más pequeño «ya»", "fecha": "x"},
                                          "otro": {"decision": "aceptado", "comentario": "", "fecha": "x"}}}, ensure_ascii=False))
    escribir(c / "rara/revision_historial.jsonl", '{"id": "base"}\n')

    def huellas():
        return [hashlib.sha1((c / "rara" / n).read_bytes()).hexdigest() for n in ("revision.json", "revision_historial.jsonl")]
    h = huellas()
    codigo, s = orden("generar", "rara")
    ok("regenerar sin cambios no toca la revisión ni avisa", codigo == 0 and huellas() == h and "OJO" not in s, s)
    datos["puzles"][0]["filas"] = ["#######", "#..C..#", "###P###", "#.J..B#", "#######"]
    escribir(c / "rara/tanda.json", json.dumps(datos, ensure_ascii=False))
    codigo, s = orden("generar", "rara")
    ok("un puzle ya decidido que cambia se avisa y no se pisa la revisión",
       codigo == 0 and huellas() == h and "OJO    base" in s and "OJO    otro" not in s, s)

    codigo, s = orden("estado", "rara")
    ok("estado cuenta y enseña los comentarios", codigo == 0 and "más pequeño «ya»" in s and any(
        l.split()[:5] == ["rara", "1", "1", "0", "0"] for l in s.split("\n")), s)
    antes = rev.read_bytes()
    escribir(rev, json.dumps({"puzles": {"base": {"decision": "rechazado"}}, "puzles_juego": {"base": {"decision": "aceptado"}}}))
    codigo, s = orden("estado", "rara")
    ok("lo decidido en el juego manda en la cuenta", codigo == 0 and any(l.split()[:5] == ["rara", "1", "0", "0", "1"] for l in s.split("\n")), s)
    rev.write_bytes(antes)
    codigo, s = orden("estado")
    ok("estado sin tanda lista todas", codigo == 0 and "mia" in s and "rara" in s and "(sin generar)" in s, s)

    escribir(c / "mala/tanda.json", json.dumps({"titulo": "m", "puzles": [puzle(fallo="", soluciones=[sol("barrera")])]}))
    codigo, s = orden("generar", "mala")
    ok("con errores no se genera nada y sale 1", codigo == 1 and sorted(p.name for p in (c / "mala").iterdir()) == ["tanda.json"], s)
    escribir(c / "avisada/tanda.json", json.dumps({"titulo": "a", "puzles": [puzle(fallo="")]}))
    codigo, s = orden("generar", "avisada")
    ok("con solo avisos sí se genera", codigo == 0 and "AVISO" in s and (c / "avisada/base.jpg").is_file(), s)
    escribir(c / "rota/tanda.json", "{ esto no")
    codigo, s = orden("comprobar", "rota")
    ok("un JSON roto se explica sin reventar", codigo == 1 and "no es un JSON válido" in s, s)

    codigo, s = orden("etapas")
    ok("etapas distingue al entrar y ganado durante", codigo == 0 and "al entrar" in s and "ganado durante" in s and "hueco 3" in s, s)
    escribir(r / "escenas/monte_sumicio_visita.gd", "func _abrir():\n\t# dar_sello_agua()\n\tpass\n")
    codigo, s = orden("etapas")
    ok("lo que no se deduce se dice con su línea de RUTA_DEMO", "no se puede deducir" in s and "RUTA_DEMO.md, línea 2" in s, s)


def probar_correcciones(r, tmp):
    c = r / "docs/conceptos"
    # 1 · raíz que no existe
    os.environ["MS_RAIZ"] = str(tmp / "no_existe")
    codigo, s = orden("estado")
    ok("1 · estado con una raíz que no existe lo dice sin traceback", codigo == 1 and "No encuentro la carpeta de tandas" in s, s)
    os.environ["MS_RAIZ"] = str(r)
    os.environ["MS_CONCEPTOS"] = str(tmp / "ensayo_que_no_esta")
    codigo, s = orden("estado")
    ok("1 · con la raíz de ensayo sin crear avisa y enseña las reales", codigo == 0 and "no existe" in s and "rara" in s, s)
    # 2 · con MS_CONCEPTOS se ven las reales y las de ensayo
    os.environ["MS_CONCEPTOS"] = str(tmp / "ensayo2")
    codigo, s = orden("nueva", "solo_ensayo", "Ensayo")
    ok("2 · nueva sigue en la raíz de ensayo", codigo == 0 and (tmp / "ensayo2/solo_ensayo/tanda.json").is_file() and not (c / "solo_ensayo").exists(), s)
    codigo, s = orden("estado")
    ok("2 · estado enseña las reales y las de ensayo marcadas", codigo == 0 and "rara " in s and "solo_ensayo [ensayo]" in s
       and "rara [ensayo]" not in s, s)
    codigo, s = orden("parecidos", "fuego")
    ok("2 · parecidos también", codigo == 0 and " rara · " in s and "solo_ensayo [ensayo] · " in s, s)
    codigo, s = orden("comprobar", "rara")
    ok("2 · comprobar mira solo la de ensayo", codigo == 1 and "No existe" in s, s)
    os.environ.pop("MS_CONCEPTOS")
    # 3 · espacio en filas
    caso("3 · hueco en blanco en filas, con fila y columna", "fila 1 columna 1",
         puzle(filas=["#######", "# .C..#", "###P###", "#..J.B#", "#######"]), error=False)
    # 4 · varios hechizos
    pasos = {"pasos": [sol("flecha"), dict(SIN)]}
    e, a = comprobar(puzle(soluciones=[{"pasos": [sol("flecha"), sol("haz")]}, sol("muro"), SIN]))
    ok("4 · solución por pasos sin errores ni avisos", not e and not a, e + a)
    ok("4 · se lee «A, y después B» en la receta", tp.receta_de(puzle(soluciones=[{"pasos": [sol("flecha"), sol("haz")]}]))
       == "Fuego + Flecha, y después Fuego + Haz.")
    ok("4 · y en la lámina", "y después" in tp.lamina(puzle(soluciones=[pasos]))[0] and "y después" not in tp.lamina(puzle())[0])
    caso("4 · cada paso se comprueba", "solución 1, paso 2: Buscar no se tiene",
         puzle(soluciones=[{"pasos": [sol("flecha"), sol("buscar")]}, sol("haz"), SIN]))
    caso("4 · huecos por paso", "paso 2: 4 glifos", puzle(soluciones=[{"pasos": [sol("flecha"), sol(*["flecha"] * 4)]}, sol("haz"), SIN]))
    caso("4 · distintas según las formas de todos los pasos", "solo 2 solución(es)",
         puzle(soluciones=[{"pasos": [sol("flecha"), sol("haz")]}, {"pasos": [sol("haz"), sol("flecha", "flecha")]}, SIN]), error=False)
    caso("4 · paso obligatorio común", "mismo paso obligatorio (Flecha)",
         puzle(soluciones=[{"pasos": [sol("flecha"), sol("haz")]}, {"pasos": [sol("flecha"), sol("muro")]}, {"pasos": [sol("flecha"), dict(SIN)]}]),
         error=False)
    caso("4 · «pasos» mal escrito", "«pasos» es una lista", puzle(soluciones=[{"pasos": []}, sol("haz"), SIN]))
    # 5 · parecidos
    escribir(r / "herramientas/generador_mapas/catalogo/vieja_antorcha.txt",
             "; catalogo vieja_antorcha\n; titulo Antorcha tras el pretil\n; necesita fuego+linea_x\n; validacion rechazado\n"
             "; nota_playtest 6/12 Pablo: «no se entiende»\n; pide fuego sostenido\n#..#\n")
    escribir(r / "herramientas/generador_mapas/catalogo/sin_decidir.txt",
             "; catalogo sin_decidir\n; titulo Antorcha nueva\n; necesita fuego+muro\n; validacion pendiente\n#..#\n")
    codigo, s = orden("parecidos", "HAZ")
    ok("5 · haz encuentra linea_x, con decisión y comentario", codigo == 0 and "[rechazado] catálogo · vieja_antorcha" in s
       and "no se entiende" in s and "idea: fuego sostenido" in s and "sin_decidir" not in s, s)
    codigo, s = orden("parecidos", "linea_z")
    ok("5 · linea_z es muro", codigo == 0 and "sin_decidir" in s and "vieja_antorcha" not in s, s)
    codigo, s = orden("parecidos", "ántorcha")
    ok("5 · sin acentos ni mayúsculas y primero lo decidido", codigo == 0 and 0 <= s.find("vieja_antorcha") < s.find("sin_decidir"), s)
    escribir(c / "vieja/conceptos.json", json.dumps({"puzzles": [{"id": 7, "titulo": "Molino", "objetivo": "Mover el MOLINO con fuego.",
                                                                  "receta": "Fuego + Flecha"}]}))
    escribir(c / "vieja/revision.json", json.dumps({"puzles": {"7": {"decision": "cambiar", "comentario": "más grande"}}}))
    codigo, s = orden("parecidos", "molino", "flecha")
    ok("5 · tandas antiguas, con varias palabras", codigo == 0 and "[a cambiar] vieja · 7 · Molino" in s and "«más grande»" in s and "1 parecidos" in s, s)


def probar_de_verdad(tmp):
    os.environ.pop("MS_RAIZ", None)
    os.environ["MS_CONCEPTOS"] = str(tmp / "ensayo")
    codigo, s = orden("etapas")
    ok("etapas lee el proyecto de verdad", codigo == 0 and all(("\n%s · " % e) in s for e, _ in tp.ETAPAS), s)
    et = tp.etapas()
    # 28/12 (Pablo): «entras a la cueva de terrafina con flecha y consigues haz y muro en la cueva»
    ok("en la cueva de verdad se entra con fuego y flecha, y dentro se ganan haz y muro", "fuego" in et["cueva"]["entrar"]["sellos"]
       and set(et["cueva"]["entrar"]["glifos"]) == {"flecha"} and {"haz", "muro"} <= set(et["cueva"]["durante"]["glifos"]), et["cueva"])
    orden("nueva", "ejemplo", "Ensayo")
    codigo, s = orden("comprobar", "ejemplo")
    ok("el ejemplo de nueva vale con las reglas de hoy", codigo == 0 and "0 errores, 0 avisos" in s, s)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    t0 = time.time()
    tmp = Path(tempfile.mkdtemp(prefix="prueba_tanda_"))
    previo = {k: os.environ.pop(k, None) for k in ("MS_RAIZ", "MS_CONCEPTOS")}
    try:
        proyecto_de_mentira(tmp / "repo")
        os.environ["MS_RAIZ"] = str(tmp / "repo")
        probar_reglas()
        probar_ordenes(tmp / "repo")
        probar_correcciones(tmp / "repo", tmp)
        probar_de_verdad(tmp)
    finally:
        for k, v in previo.items():
            os.environ.pop(k, None)
            if v is not None:
                os.environ[k] = v
        shutil.rmtree(tmp, ignore_errors=True)
    print("TOTAL: %d comprobaciones en %.1f s" % (total, time.time() - t0))
    print("FALLOS: %d" % fallos)
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
