extends RefCounted
## 2/1/2027 · ECONOMÍA DE PRUEBA EN MONTE SUMICIO (Pablo: «Añadiría una pequeña economía de prueba por tiendas en Monte Sumicio. Con materiales comprables,
## otros recolectables y otros looteables», y «si después lo apagamos por la build no pasa nada»).
##   · comprables: patata y zanahoria en la tienda `sumicio` (nucleo/datos/tiendas.tsv, se desbloquean con `FLAG`);
##   · recolectables: cuatro setas fuera, junto a los corrales;
##   · looteables: la carne, que NO se vende: la suelta el vakamulo en la Fraga.
## Lo que pasa en el pueblo (la olla y las setas) está en `escenas/economia_sumicio.gd`. Aquí solo viven el interruptor y la flag.
## Con `activa = false` Monte Sumicio queda como antes. Para jugarla suelta: tools\probar_economia_sumicio.cmd.
## Sin `class_name`: se usa con `const EconomiaPrueba = preload("res://nucleo/economia_prueba.gd")`.

static var activa: bool = true

const FLAG := "montesumicio.economia.prueba"      ## nivel.sala.hecho: `Flags` no guarda nombres de solo dos trozos


## Deja la flag como diga el interruptor (la visita lo llama al montar: así una partida guardada con la economía puesta se limpia al apagarla).
static func sincronizar() -> void:
	if activa:
		Flags.i().poner(FLAG)
	else:
		Flags.i().quitar(FLAG)
