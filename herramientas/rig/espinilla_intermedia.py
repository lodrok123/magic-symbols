"""Espinilla más corta de jugadora_intermedia (3/12/2026, decisión de Pablo: «Sí, con espinilla corta»).

Medido sobre el cuerpo de Meshy (alto 1,0): cadera 0,525, rodilla 0,32, tobillo 0,06; la espinilla medía 1,27 veces el muslo (una persona, ~1,05–1,1).
Se acorta un 3 % del alto comprimiendo SOLO la espinilla en vertical, entre la parte alta del tobillo (0,09) y la rodilla (0,32): el pie no cambia y todo lo
que queda por encima de la rodilla baja ACORTE entero (sin deformarse). La aplica al cuerpo tools/autorig_jugadora_intermedia.py, que deja además
jugadora_intermedia_encaje.glb (el mismo cuerpo SIN acortar). La ropa se sigue encajando y partiendo en zonas sobre ese cuerpo sin acortar (todas las
alturas de ropa_intermedia_*.json y zonas_intermedia_*.json están medidas en él) y la acorta al final herramientas/montar_ropa_glb.gd (argumento
`espinilla`, con una copia de acortar()). mascara_tapado.py la deshace (alargar) al leer una prenda ya montada. Todo lo lanza tools/encajar_ropa_intermedia.ps1.

Alturas en unidades de alto 1,0; `escala` pasa a otras (el GLB mide 1,7)."""

Z_TOBILLO = 0.09     # por debajo, nada se mueve (pie y tobillo)
Z_RODILLA = 0.32     # hueso LeftLeg/RightLeg; por encima, todo baja ACORTE
ACORTE = 0.03        # 3 % del alto: la espinilla pasa de 1,27 a 1,12 veces el muslo


def acortar(z: float, escala: float = 1.0) -> float:
    """Altura en el cuerpo sin acortar -> altura en el cuerpo del juego."""
    a, k, d = Z_TOBILLO * escala, Z_RODILLA * escala, ACORTE * escala
    if z <= a:
        return z
    if z >= k:
        return z - d
    return a + (z - a) * (k - d - a) / (k - a)


def alargar(z: float, escala: float = 1.0) -> float:
    """La inversa: altura en el cuerpo del juego -> altura en el cuerpo sin acortar (el de encajar la ropa)."""
    a, k, d = Z_TOBILLO * escala, Z_RODILLA * escala, ACORTE * escala
    if z <= a:
        return z
    if z >= k - d:
        return z + d
    return a + (z - a) * (k - a) / (k - d - a)
