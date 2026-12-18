# -*- coding: utf-8 -*-
"""15/12/2026 · Monta el nivel DemoNovedades: una demo pequeña que reúne, en un solo recorrido, un ejemplo de cada componente nuevo
(física de la tanda fisica_totk, señuelos y reactivos de la tanda reactivos_totk) con la jugadora actual y el kit de la demo (fuego, agua, tierra).

Cada estación copia la geometría de la sala donde la pieza ya está probada (PuenteTablas, MazoColgado, TornoContrapeso, BalsaViga, PruebaSenuelos)
y este guion solo la desplaza y la une con las demás. El recorrido va de este a oeste:

    CLARO (reactivos) → FOSO con puente de tablas → CAMPAMENTO goblin (campana, caldera, colmena) → TORNO con contrapeso → sala final
    Desvíos con cofre: MAZO colgado (al sur del campamento) y BALSA bajo la viga (al sur del claro).

Uso, desde la raíz del repo:   python herramientas/montar_demo_novedades.py
Escribe mundo/datos_nivel/mapas/DemoNovedades.txt. La escena es escenas/PruebaDemoNovedades.tscn y la prueba herramientas/escenario_demo_novedades.gd.
"""
import io
import os
import re

ANCHO, ALTO = 49, 49      # cuadrado: lo pide el aspecto piloto (laboratorios/piloto_gen/piloto_arte_gen.gd); las filas de abajo son masa
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Cada bloque: (ox, oy, filas, líneas de pieza con coordenadas LOCALES, casillas que se abren en su borde).
TORNO = (0, 6, [
    "###########",
    "#####.#####",
    "#####R#####",
    "#.........#",
    "#.........#",
    "#.cc......#",
    "#.........#",
    "#.........#",
    "###########",
], [
    "pieza t_foso cuenca 2 5 celdas=2,5..3,5",
    "pieza t_molino molino 3 5 hechizo=si",
    "pieza t_reja puerta 5 2 modelo=reja",
    "pieza t_cesta colgante 7 4 tipo=cesta alto=si pide=2 lado=n molino=t_molino ayuda=1",
    "puzle t_abre cuando=t_cesta.tira hace=t_reja.abrir",
    "puzle t_cierra cuando=t_cesta.suelta hace=t_reja.cerrar",
], [(10, 6), (10, 7), (5, 0)])

FINAL = (0, 0, [
    "###########",
    "#.........#",
    "#.........#",
    "#.........#",
    "#.........#",
    "#.........#",
], [
    "pieza fin_cofre cofre 5 2 da=oro:200",
], [])

CAMPAMENTO = (10, 7, [
    "###############",
    "#.............#",
    "#.............#",
    "#.....#.......#",
    "#.....#.......#",
    "#.....#.......#",
    "#.....###.....#",
    "#.............#",
    "#.............#",
    "#.............#",
    "###############",
], [
    "pieza c_campana pulsador 8 2 modo=magia rearme=3",
    "pieza c_suelto goblin 4 3",
    "pieza c_puesto goblin 2 5 quieto=si",
    "pieza c_colmena colmena 2 4",
    "pieza c_caldera caldera 5 8 niebla=si",
], [(0, 5), (0, 6), (14, 4), (14, 5), (10, 10), (11, 10)])

PUENTE = (24, 7, [
    "#############",
    "####........#",
    "###Lu.......#",
    "###-........#",
    "#..cc.......#",
    "#..cc.......#",
    "#..cc.......#",
    "#..cc.......#",
    "#..cc.......#",
    "#############",
], [
    "giro 4 2 180",
    "giro 3 2 90",
    "giro 3 3 90",
    "pieza p_foso cuenca 3 4 celdas=3,4..3,8+4,4..4,8",
    "pieza p_tinaja tinaja 4 2 canal=3,2+3,3",
    "puzle p_vierte cuando=p_tinaja.agua_llega hace=p_tinaja.abrir_cauce(3.0,54)",
    "pieza p_puente puente_tablas 3 6 celdas=3,6+4,6 margen=0.2",
    "pieza p_cofre cofre 1 8 abre_si=p_puente.a_ras da=oro:40",
], [(0, 4), (0, 5), (12, 4), (12, 5)])

CLARO = (36, 7, [
    "############",
    "#..........#",
    "#.....T....#",
    "#..........#",
    "#.......S..#",
    "#..........#",
    "#z...u.....#",
    "#....T.....#",
    "############",
], [
    "pieza r_nido nido 2 1",
    "pieza r_comida nido 5 1",
    "pieza r_comida_b brasero 6 2 encendido=si",
    "pieza r_seta seta 9 1 riego=6",
    "pieza r_brote brote 10 3 planta=bayas crece=6",
    "pieza r_resina tronco_resina 2 6",
    "pieza r_tinaja tinaja 5 6 vuelca=si",
    "pieza r_tinaja_b brasero 5 7 encendido=si",
    "pieza r_tocon arbol 8 6 modelo=pino talable=si rebrota=8",
], [(0, 4), (0, 5), (9, 8), (10, 8)])

MAZO = (18, 17, [
    "###########",
    "#.........#",
    "#.........#",
    "#.....#...#",
    "#......#..#",
    "#.....#...#",
    "#.........#",
    "#.........#",
    "###########",
], [
    "pieza m_mazo mazo_colgado 5 4",
    "pieza m_tinaja tinaja_fragil 6 4",
    "pieza m_placa pulsador 5 4 modo=presencia peso=2",
    "pieza m_cofre cofre 2 6 abre_si=m_placa.activo da=oro:40",
    "muros_ruina 6 3 7 5",
], [(2, 0), (3, 0)])

BALSA = (36, 15, [
    "#############",
    "#...........#",
    "#..Lu.......#",
    "#..-...cc...#",
    "#..c....c...#",
    "#..c....c...#",
    "#..c....c...#",
    "#..c....c...#",
    "#..cccccc...#",
    "#...........#",
    "#...........#",
    "#...........#",
    "#############",
], [
    "giro 4 2 180",
    "giro 3 2 90",
    "giro 3 3 90",
    "pieza b_foso cuenca 3 4 celdas=3,4..3,8+4,8..8,8+8,3..8,7+7,3",
    "pieza b_tinaja tinaja 4 2 canal=3,2+3,3",
    "puzle b_vierte cuando=b_tinaja.agua_llega hace=b_tinaja.abrir_cauce(2.0,40)",
    "pieza b_balsa balsa 3 8 ruta=4,8+5,8+6,8+7,8+8,8+8,7+8,6+8,5+8,4+8,3+7,3 calado=0.2 vel=1.5 carga=si",
    "pieza b_viga viga_baja 6 8 eje=z",
    "pieza b_vado vado 8 5",
    "pieza b_cofre cofre 7 2 abre_si=b_balsa.atracada da=oro:40",
], [(9, 0), (10, 0)])

# El orden importa donde dos bloques comparten borde: el último pisa.
BLOQUES = [BALSA, MAZO, FINAL, TORNO, CAMPAMENTO, PUENTE, CLARO]

CABECERA = [
    "DEMO DE NOVEDADES (15/12/2026). Nivel de PRUEBA montado por herramientas/montar_demo_novedades.py: no editar a mano, cambiar el guion.",
    "Lo abre escenas/PruebaDemoNovedades.tscn (tools/probar_demo_novedades.cmd). Lo comprueba herramientas/escenario_demo_novedades.gd.",
    "Recorrido, de este a oeste. CLARO: asa lo que cae del nido con el brasero, riega la seta y el brote, prende la resina, vuelca la tinaja sobre el brasero y tala y riega el árbol.",
    "FOSO: agua a la tinaja; cuando el foso se llena, el puente de tablas queda a ras y se cruza.",
    "CAMPAMENTO: la campana (al otro lado del murete, por el norte) atrae al goblin suelto; fuego y agua a la caldera dan una nube que tapa al de puesto; tierra a la colmena le suelta las abejas.",
    "TORNO: agua al molino y tierra a la cesta bajan el contrapeso y abren la reja; con dos piedras se queda abierta. Detrás, el cofre final.",
    "Desvíos: al sur del campamento, el MAZO colgado (tierra lo balancea, fuego lo suelta sobre la placa); al sur del claro, la BALSA que pasa cargada bajo la viga.",
]


def _mover(linea: str, ox: int, oy: int) -> str:
    partes = linea.split(" ")
    if partes[0] == "puzle":
        return linea
    if partes[0] == "giro":
        return "giro %d %d %s" % (int(partes[1]) + ox, int(partes[2]) + oy, partes[3])
    if partes[0] == "muros_ruina":
        x1, y1, x2, y2 = (int(v) for v in partes[1:5])
        return "muros_ruina %d %d %d %d" % (x1 + ox, y1 + oy, x2 + ox, y2 + oy)
    # pieza <id> <tipo> x y [clave=valor…]: se mueven la casilla y todos los pares «x,y» de los parámetros (celdas, canal, ruta).
    partes[3] = str(int(partes[3]) + ox)
    partes[4] = str(int(partes[4]) + oy)
    par = lambda m: "%d,%d" % (int(m.group(1)) + ox, int(m.group(2)) + oy)
    for i in range(5, len(partes)):
        clave, _, valor = partes[i].partition("=")
        if clave in ("celdas", "canal", "ruta"):
            partes[i] = clave + "=" + re.sub(r"(\d+),(\d+)", par, valor)
    return " ".join(partes)


def montar() -> str:
    plano = [["#"] * ANCHO for _ in range(ALTO)]
    lineas = []
    for ox, oy, filas, piezas, _ in BLOQUES:
        for y, fila in enumerate(filas):
            for x, letra in enumerate(fila):
                plano[oy + y][ox + x] = letra
    for ox, oy, _, piezas, huecos in BLOQUES:      # los huecos, al final: unen bloques que comparten borde
        for x, y in huecos:
            plano[oy + y][ox + x] = "."
        lineas += [_mover(p, ox, oy) for p in piezas]
    inicios = sum(fila.count("S") for fila in plano)
    assert inicios == 1, "el nivel necesita un solo inicio (S) y tiene %d" % inicios
    ids = [l.split(" ")[1] for l in lineas if l.startswith(("pieza", "puzle"))]
    assert len(ids) == len(set(ids)), "hay ids repetidos"
    texto = ["".join(fila) for fila in plano]
    texto += ["; " + l for l in CABECERA]
    texto += ["; " + l for l in lineas]
    return "\n".join(texto) + "\n"


if __name__ == "__main__":
    ruta = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "DemoNovedades.txt")
    with io.open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write(montar())
    print(io.open(ruta, encoding="utf-8").read())
