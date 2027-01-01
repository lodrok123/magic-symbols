# Medidas del cofre raro, sacadas de las láminas (docs/conceptos/cofre_raro). Ancho total = 1. Blender: Z arriba, frente a -Y (en Godot, +Z).
# Las comparten modelo.py (construir y animar) y hoja.py (poner las poses y ajustar las cámaras).
import math

# Tapa: tejado a cuatro aguas. Cada nivel es (medio ancho X, medio fondo Y, altura Z).
TAPA_BASE = (0.500, 0.247, 0.3495)     # borde de abajo del faldón
TAPA_ALERO = (0.500, 0.247, 0.400)    # arriba del faldón: empieza la pendiente
TAPA_MEDIO = (0.468, 0.147, 0.483)    # junta entre las dos tablas de cada pendiente
TAPA_CUMBRE = (0.433, 0.047, 0.554)
CUMBRERA_Z = 0.573

# Bisagra: eje paralelo a X, detrás.
BISAGRA = (0.0, 0.248, 0.354)
BISAGRA_X = 0.292
ANGULO_ABIERTA = 102.0

# Cuerpo
PARED_Z0, PARED_Z1 = 0.094, 0.292
PARED_X0, PARED_X1 = 0.386, 0.446
PARED_Y0, PARED_Y1 = 0.186, 0.226
MARCO_Z0, MARCO_Z1 = 0.287, 0.350
MARCO_X, MARCO_Y = 0.465, 0.238

# Patines y tacos
PATIN_Y = 0.165
TACO_X = 0.268

# Correas
CORREA_X = 0.272

# Pestillo: origen (su eje de giro) en sus tres poses; `giro` sobre X en grados (negativo = el marco sale hacia delante y arriba).
# Levantado (viñetas 02-04) y caído sobre el canto de la tapa abierta (05-06): ajustados por mínimos cuadrados a las esquinas del marco
# en la lámina, sin atravesar la tapa. Las posiciones son en el espacio de la tapa cerrada.
PEST_CERRADO = dict(pos=(0.0, -0.2715, 0.365), giro=0.0)
PEST_ARRIBA = dict(pos=(0.0, -0.2157, 0.4541), giro=-60.0)
PEST_CAIDO = dict(pos=(0.0, -0.3076, 0.420), giro=22.0)


def pared(z):
    t = (z - PARED_Z0) / (PARED_Z1 - PARED_Z0)
    return PARED_X0 + (PARED_X1 - PARED_X0) * t, PARED_Y0 + (PARED_Y1 - PARED_Y0) * t


def gira_tapa(p, grados):
    """Punto de la tapa (cerrada) tras abrirla `grados` alrededor de la bisagra."""
    a = math.radians(-grados)
    y, z = p[1] - BISAGRA[1], p[2] - BISAGRA[2]
    return (p[0], BISAGRA[1] + y * math.cos(a) - z * math.sin(a), BISAGRA[2] + y * math.sin(a) + z * math.cos(a))
