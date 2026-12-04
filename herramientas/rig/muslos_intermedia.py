"""Muslos y cadera más anchos de jugadora_intermedia (3/12/2026, decisión de Pablo: «Sí, ×1,20 y ×1,06»).

Medido antes (alto 1,0; cabeza de 0,189 de ancho): cadera 0,203, más estrecha que los hombros; muslo arriba 0,096, a media altura 0,078, pantorrilla 0,074.
Referencia: la ficha de Mid del PPTX (Monte-Sumicio.pptx, diapositiva 40), con los muslos un 35 % más anchos respecto a la cabeza.

Es una deformación del ESPACIO (la misma para el cuerpo y para cada prenda, así la ropa sigue a la piel), en el cuerpo SIN acortar la espinilla
(alto 1,0, pies en z = 0, mirando a −Y), coordenadas de Blender:
  1) MUSLO: alrededor del eje de cada pierna (de la cadera a la rodilla, los huesos UpLeg y Leg del autorig) la sección se abre por g(z): ×1,20 de 0,39 a
     0,45 del alto, con rampa desde la rodilla (0,31) y hasta la ingle (0,53). Hacia DENTRO solo el 30 % (si no, los muslos se meten uno en otro). Fuera del
     radio del muslo (R0) el desplazamiento se queda en el del borde y se apaga a R0 + DESVANECE: la tela que cuelga cerca (la falda de la túnica) se
     aparta lo mismo que el muslo y lo que está lejos no se mueve.
  2) CADERA: x se abre ×h(z) desde el centro: ×1,06 de 0,50 a 0,54, con rampas de 0,42 y hasta 0,62.
Los brazos y las manos (que cuelgan a la altura de la cadera) NO se mueven: quien llama pasa `peso_brazo` (suma de pesos Arm/ForeArm/Hand y dedos) y el
efecto se apaga entre 0 y 0,2.

Lo aplican tools/autorig_jugadora_intermedia.py (cuerpo) y herramientas/montar_ropa_glb.gd (`muslos`, copia de esta cuenta en GDScript)."""

K_MUSLO = 1.20
K_CADERA = 1.06
G_MUSLO = [(0.31, 1.0), (0.39, K_MUSLO), (0.45, K_MUSLO), (0.53, 1.0)]
H_CADERA = [(0.42, 1.0), (0.50, K_CADERA), (0.54, K_CADERA), (0.62, 1.0)]
# 3) CINTURA (3/12, decisión de Pablo: «×1,15»): x ×1,15 y el fondo ×(1 + 0,15·0,4) desde el centro, de 0,60 a 0,66 con rampas desde 0,54 y hasta 0,73.
# Probado en el cuerpo del juego a 0,53 / 0,59 / 0,65 / 0,72 de su alto, que en este cuerpo sin acortar son estas alturas (z·0,97 + 0,03).
K_CINTURA = 1.15
FONDO_CINTURA = 0.4
C_CINTURA = [(0.544, 1.0), (0.602, K_CINTURA), (0.661, K_CINTURA), (0.728, 1.0)]
CADERA = (0.052, -0.011, 0.525)   # cabeza de LeftUpLeg (autorig, EXTREMIDADES["UpLeg"])
RODILLA = (0.068, 0.004, 0.320)   # cabeza de LeftLeg
HACIA_DENTRO = 0.3
R0 = 0.05            # radio del muslo (medido: semiancho 0,039–0,048 de la rodilla a la ingle)
DESVANECE = 0.06


def _suave(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def _rampa(z: float, puntos: list) -> float:
    if z <= puntos[0][0]:
        return puntos[0][1]
    for (za, va), (zb, vb) in zip(puntos, puntos[1:]):
        if z <= zb:
            return va + (vb - va) * _suave((z - za) / (zb - za))
    return puntos[-1][1]


def eje_pierna(z: float, lado: float) -> tuple:
    """Centro (x, y) del eje del muslo a la altura z (recta de la cadera a la rodilla, prolongada)."""
    t = (z - RODILLA[2]) / (CADERA[2] - RODILLA[2])
    return (lado * (RODILLA[0] + (CADERA[0] - RODILLA[0]) * t), RODILLA[1] + (CADERA[1] - RODILLA[1]) * t)


def ensanchar(x: float, y: float, z: float, peso_brazo: float = 0.0) -> tuple:
    """(x, y, z) del cuerpo sin ensanchar -> (x, y) ensanchados (z no cambia)."""
    f = 1.0 - _suave(peso_brazo / 0.2)
    if f <= 0.0:
        return x, y
    g = _rampa(z, G_MUSLO)
    if g != 1.0:
        lado = 1.0 if x >= 0.0 else -1.0
        ex, ey = eje_pierna(z, lado)
        dx, dy = x - ex, y - ey
        r = (dx * dx + dy * dy) ** 0.5
        if r > 1e-6:
            # desplazamiento radial: (g−1)·r dentro del muslo; fuera, el del borde, que se apaga en DESVANECE
            d = (g - 1.0) * min(r, R0) * (1.0 - _suave((r - R0) / DESVANECE))
            ux, uy = dx / r, dy / r
            k_dentro = HACIA_DENTRO if dx * lado < 0.0 else 1.0
            x += ux * d * k_dentro * f
            y += uy * d * f
    h = _rampa(z, H_CADERA)
    c = _rampa(z, C_CINTURA)
    x *= (1.0 + (h - 1.0) * f) * (1.0 + (c - 1.0) * f)
    y *= 1.0 + (c - 1.0) * FONDO_CINTURA * f
    return x, y


def cadera_inversa(x: float, y: float, z: float) -> tuple:
    """La cadera y la cintura, deshechas (para la máscara del chaleco, que queda por encima del muslo; sin brazos)."""
    c = _rampa(z, C_CINTURA)
    return x / (_rampa(z, H_CADERA) * c), y / (1.0 + (c - 1.0) * FONDO_CINTURA)
