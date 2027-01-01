"""Pruebas reproducibles sin perfiles personales. --reales contrasta dos registros locales."""
from pathlib import Path
import collections
import sys
import metricas_partida as m
from ruta_validacion import destinos
import preparar_demo as p
import recursos_ruta as r

def validar():
    rutas = destinos()
    assert len(rutas) >= 12 and len(set(rutas)) == len(rutas)
    assert [n for n, _ in rutas] == r.niveles_de_la_tabla()
    assert rutas == p.niveles_de_la_ruta()
    usados = set(Path(p.USADOS_TXT).read_text(encoding="utf8").splitlines())
    for _, escena in rutas:
        assert escena[6:] in usados and (Path(p.REPO) / escena[6:]).exists(), escena
    golpe = dict(evento="golpe_objeto", objeto="cat2_tapa", reacciona=False, elemento="agua")
    abre = dict(evento="puzle_logro", pieza="cat2_rj", senal="puzle_resuelto")
    serie = [golpe, dict(abre, pieza="cat1_rj"), golpe, abre, golpe, dict(evento="nivel_info"), golpe]
    assert m.impactos(serie) == {("cat2_tapa","agua","antes"):3, ("cat2_tapa","agua","después"):1}
    assert m.impactos([abre,dict(golpe, objeto="cuenco", pieza="cat2_lb")]) == {("cuenco","agua","después"):1}
    viaje = dict(evento="transicion",de="A",a="B",t=1)
    error = dict(evento="consola",tipo="error",t=2)
    assert [len(v["errores"]) for v in m.diagnostico([viaje,error,viaje,dict(evento="inicio_partida"),error])] == [1,0]
    assert m.forma_de(["linea_x"]*2) == "haz"
    print("OK rutas, inventario, formas, aperturas y transiciones")

def reales():
    def leer(hora):
        return m.leer(str(Path(m.CARPETA) / ("run_2026-12-25T" + hora + ".jsonl")))
    ev = leer("17-06-02")
    formas = collections.Counter(m.hechizo(e["elemento"],e["glifos"]) for e in ev if e["evento"] == "cast")
    assert formas == {"haz de agua":16,"flecha de fuego":9,"flecha de agua":4}, formas
    golpes = m.impactos(ev)
    assert golpes["cat2_tapa","agua","antes"] == 1 and golpes["cat2_tapa","agua","después"] == 2, golpes
    assert golpes["cuenco","fuego","antes"] == 3, golpes
    grupos = [len(v["errores"]) for v in m.diagnostico(leer("14-19-25")) if v["a"] == "Ruinas_01"]
    assert grupos == [4]*4, grupos
    print(formas, golpes, grupos)

if __name__ == "__main__":
    validar()
    if "--reales" in sys.argv:
        reales()
