extends RefCounted
## Configuración única de la base aprobada. La calidad cambia resolución y
## frecuencia de presentación, nunca daño, cantidades ni reglas de puzles.
const PERFILES: Dictionary = {
	"alto": {"subdivision": 3, "presupuesto_us": 2200, "trabajos": 3, "gas_muestras": 16, "chorro_hz": 10.0, "chorro_particulas": 128},
	"medio": {"subdivision": 2, "presupuesto_us": 1400, "trabajos": 2, "gas_muestras": 12, "chorro_hz": 7.0, "chorro_particulas": 96},
	"bajo": {"subdivision": 1, "presupuesto_us": 900, "trabajos": 1, "gas_muestras": 8, "chorro_hz": 4.0, "chorro_particulas": 64},
}
static var activa: bool = true
static var revision: int = 0
static var nombre: String = "alto"
## Orilla del agua dibujada por shader (contorno continuo en la GPU). `-- orilla-cpu` la apaga: contorno triangulado en CPU, como antes (sirve para comparar).
static var orilla_gpu: bool = true
static var _argumentos_leidos: bool = false


static func elegir(perfil: String) -> bool:
	if not PERFILES.has(perfil): return false
	if nombre != perfil:
		nombre = perfil
		revision += 1
	return true


static func valores() -> Dictionary:
	if not _argumentos_leidos:
		_argumentos_leidos = true
		for argumento in OS.get_cmdline_user_args():
			if argumento.begins_with("calidad-elementos="): elegir(argumento.trim_prefix("calidad-elementos="))
			if argumento == "elementos-anteriores": activa = false
			if argumento == "orilla-cpu": orilla_gpu = false
	return PERFILES[nombre].duplicate()


## Valor por defecto de la orilla por shader (lee antes los argumentos de línea de órdenes).
static func orilla_en_gpu() -> bool:
	valores()
	return orilla_gpu
