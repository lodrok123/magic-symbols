extends RefCounted
## 27/12/2026 · BALANCE DEL COMBATE (Pablo: «aceptados tus cambios puedes implementarlos»; docs/REPASO_ENEMIGOS_Y_DANO_2026-12-27.md, R1 a R5). El ÚNICO sitio con los interruptores y los números.
## Sin `class_name` a propósito: se usa con `const Balance = preload("res://nucleo/balance_combate.gd")`. No depende de nada del juego (nada de ciclos).
## R1 ENCENDIDA desde el 30/12/2026 (Pablo, tras jugarla: «se queda así»). R2 a R5, ENCENDIDAS DE SERIE desde el 30/12/2026. PtBalance (tools/probar_balance.cmd, Alt+F3) sigue comparando con y sin ellas.
## P1 (el guerrero corre) sigue en `Combate3D.GUERRERO_CORRE`.

## R1 · Cada llama (todas las zonas de UN lanzamiento) quita como mucho LLAMA_TOPE a cada enemigo común. Los jefes no: al Canouro casi todo el daño le llega por ahí. No cambia lo que se ve, lo que dura ni los puzles.
static var LLAMA_CON_TOPE: bool = true
static var LLAMA_TOPE: float = 12.0

## R2 · Tras levantarse de un derribo, FIRME_S s firme: los golpes ligeros lo hieren y lo empujan, pero ni lo tumban ni le cortan el ataque. Golpe F, guardia perfecta, choques y hechizos de nivel medio, como siempre.
## Con él, los pulsos de la llama son daño continuo (no cortan la acción, decisión del 5/12) y el goblin huye del fuego.
static var DERRIBO_FIRME: bool = true
static var FIRME_S: float = 5.0

## R3 · El agua pega como el fuego, el vapor (fuego sobre mojado, agua sobre quien arde) hiere, y el limo de fuego es débil al agua.
static var AGUA_VALE: bool = true
static var AGUA_E: float = 1.10
static var VAPOR_DANO: float = 12.0            ## tras la defensa; ni jefes ni elemental
static var LIMO_FUEGO_MULT_AGUA: float = 2.0

## R4 · El jabalí choca con el muro que se levanta durante su aviso (antes frenaba) y la barda aguanta más golpes de su debilidad.
static var JABALI_CHOCA: bool = true
static var JABALI_GOLPES_BARDA: int = 4

## R5 · Premio por leerlos. Asesino: oculto recibe la mitad; al revelarlo la luz o el fuego se le corta el ataque y queda sorprendido, con daño de más. Loberno: un golpe ligero no le corta el salto y vendido tras caer recibe más.
static var ASESINO_SORPRENDIDO: bool = true
static var ASESINO_MULT_OCULTO: float = 0.5
static var ASESINO_SORPRESA_S: float = 1.0
static var ASESINO_MULT_SORPRESA: float = 1.5
static var LOBERNO_VENDIDO: bool = true
static var LOBERNO_MULT_VENDIDO: float = 1.5


## Los seis interruptores, en este orden (para guardar y devolver lo que había).
static func valores() -> Array:
	return [LLAMA_CON_TOPE, DERRIBO_FIRME, AGUA_VALE, JABALI_CHOCA, ASESINO_SORPRENDIDO, LOBERNO_VENDIDO]


static func poner(v: Array) -> void:
	LLAMA_CON_TOPE = v[0]
	DERRIBO_FIRME = v[1]
	AGUA_VALE = v[2]
	JABALI_CHOCA = v[3]
	ASESINO_SORPRENDIDO = v[4]
	LOBERNO_VENDIDO = v[5]


static func poner_todos(encendido: bool) -> void:
	poner([encendido, encendido, encendido, encendido, encendido, encendido])
