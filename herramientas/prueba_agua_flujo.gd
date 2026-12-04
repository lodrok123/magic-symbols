extends SceneTree
var fallos: int = 0
func ok(b: bool, s: String) -> void:
	print(("OK " if b else "FALLO ") + s)
	if not b:
		fallos += 1

func _initialize() -> void:
	var nombre: String = String(Sfx3D.AMBIENTES["agua"]["f"])
	ok(nombre == "agua_flujo_referencia_loop.wav", "el ambiente de agua selecciona la referencia nueva")
	var base: AudioStreamWAV = load(Sfx3D.CARPETA + nombre) as AudioStreamWAV
	var flujo: AudioStreamWAV = Sfx3D.bucle("agua") as AudioStreamWAV
	ok(base != null and flujo != null, "se carga como WAV")
	if base == null or flujo == null:
		quit(1)
		return
	ok(base.format == AudioStreamWAV.FORMAT_16_BITS, "PCM de 16 bits sin compresión con pérdida")
	ok(base.loop_mode == AudioStreamWAV.LOOP_DISABLED and flujo.loop_mode == AudioStreamWAV.LOOP_FORWARD, "el bucle se activa en una copia")
	ok(flujo.loop_begin == 0 and flujo.loop_end == roundi(flujo.get_length() * flujo.mix_rate), "se reproduce todo el bucle")
	var playback: AudioStreamPlayback = flujo.instantiate_playback()
	playback.start()
	var total: int = roundi(flujo.get_length() * AudioServer.get_mix_rate() * 3)
	var n: int = 0
	var silencio: int = 0
	var silencio_max: int = 0
	var energia: float = 0.0
	while n < total:
		var mezcla: PackedVector2Array = playback.mix_audio(1.0, mini(4096, total - n))
		if mezcla.is_empty():
			break
		for v in mezcla:
			var muestra: float = (v.x + v.y) * 0.5
			energia += muestra * muestra
			silencio = silencio + 1 if absf(muestra) < 0.00001 else 0
			silencio_max = maxi(silencio_max, silencio)
		n += mezcla.size()
	ok(n == total and playback.is_playing(), "tres vueltas completas sin terminar la reproducción")
	ok(silencio_max < roundi(AudioServer.get_mix_rate() * 0.025), "sin huecos de silencio de 25 ms en las vueltas")
	ok(n > 0 and sqrt(energia / maxf(n, 1)) > 0.001, "las tres vueltas contienen señal distinta de silencio")
	playback.stop()
	print("FALLOS: %d" % fallos)
	quit(1 if fallos else 0)
