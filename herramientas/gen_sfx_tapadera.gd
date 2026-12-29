extends SceneTree
## 27/12/2026 · Los sonidos de la tapadera del goblin (golpe, bote, repiqueteo, golpe parado y recogida), montados con recortes de Kenney (CC0: `audio/fuentes/`), sin sintetizar nada.
## `metalPot1` es una olla de verdad; los `impactPlate`/`impactTin` dan el cuerpo y el repiqueteo, todos con muy poco agudo (Pablo rechaza lo estridente).
##   tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/gen_sfx_tapadera.gd --log-file <ruta>   (y después `--import`)

const SR: int = 44100
const RPG: String = "res://audio/fuentes/kenney_rpg-audio/Audio/"
const IMP: String = "res://audio/fuentes/kenney_impact-sounds/Audio/"
## nombre -> [rms de los primeros 250 ms, capas]. Capa: [archivo, duración s, tono, dB, paso bajo Hz, retraso s, fundido de salida s].
const MONTAJE: Dictionary = {
	"tapadera_golpe_0": [0.15, [[RPG + "metalPot1.ogg", 0.60, 0.94, 0.0, 3600.0, 0.0, 0.35], [IMP + "impactPlate_medium_001.ogg", 0.20, 0.92, -5.0, 3200.0, 0.0, 0.10]]],
	"tapadera_golpe_1": [0.15, [[RPG + "metalPot1.ogg", 0.60, 1.02, 0.0, 3600.0, 0.0, 0.35], [IMP + "impactPlate_medium_002.ogg", 0.22, 0.96, -5.0, 3200.0, 0.0, 0.10]]],
	"tapadera_bote_0": [0.12, [[IMP + "impactPlate_medium_001.ogg", 0.22, 1.08, 0.0, 3400.0, 0.0, 0.10], [RPG + "metalPot1.ogg", 0.22, 1.12, -8.0, 3000.0, 0.0, 0.14]]],
	"tapadera_tic_0": [0.09, [[IMP + "impactTin_medium_000.ogg", 0.09, 1.0, 0.0, 3200.0, 0.0, 0.05]]],
	"tapadera_tic_1": [0.09, [[IMP + "impactTin_medium_002.ogg", 0.09, 1.04, 0.0, 3200.0, 0.0, 0.05]]],
	"tapadera_tic_2": [0.09, [[IMP + "impactTin_medium_004.ogg", 0.09, 0.96, 0.0, 3200.0, 0.0, 0.05]]],
	"tapadera_para_0": [0.072, [[IMP + "impactPlate_medium_001.ogg", 0.15, 1.16, 0.0, 3600.0, 0.0, 0.09], [IMP + "impactTin_medium_000.ogg", 0.09, 1.10, -7.0, 3200.0, 0.0, 0.05]]],
	"tapadera_para_1": [0.072, [[IMP + "impactPlate_medium_002.ogg", 0.15, 1.20, 0.0, 3600.0, 0.0, 0.09], [IMP + "impactTin_medium_002.ogg", 0.09, 1.14, -7.0, 3200.0, 0.0, 0.05]]],
	"tapadera_coge": [0.09, [[IMP + "impactPlate_light_000.ogg", 0.16, 0.95, 0.0, 3200.0, 0.0, 0.08], [RPG + "metalPot1.ogg", 0.30, 1.18, -9.0, 2600.0, 0.07, 0.18]]],
}


func _initialize() -> void:
	for nombre in MONTAJE:
		var rms: float = MONTAJE[nombre][0]
		var mezcla := PackedFloat32Array()
		for capa in MONTAJE[nombre][1]:
			var x: PackedFloat32Array = _capa(capa)
			var ini: int = int(float(capa[5]) * SR)
			if mezcla.size() < ini + x.size():
				mezcla.resize(ini + x.size())
			var g: float = db_to_linear(float(capa[3]))
			for i in x.size():
				mezcla[ini + i] += x[i] * g
		var suma: float = 0.0
		var n: int = mini(mezcla.size(), int(0.25 * SR))
		for i in n:
			suma += mezcla[i] * mezcla[i]
		var k: float = rms / maxf(sqrt(suma / maxf(n, 1)), 0.0001)
		var pico: float = 0.0
		for v in mezcla:
			pico = maxf(pico, absf(v))
		k = minf(k, 0.82 / maxf(pico, 0.0001))
		var datos := PackedByteArray()
		datos.resize(mezcla.size() * 2)
		suma = 0.0
		for i in mezcla.size():
			datos.encode_s16(i * 2, int(clampf(mezcla[i] * k, -1.0, 1.0) * 32767.0))
			if i < n:
				suma += pow(mezcla[i] * k, 2.0)
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = SR
		w.stereo = false
		w.data = datos
		w.save_to_wav("res://audio/%s.wav" % nombre)
		print("%s · %.2f s · pico %.2f · rms %.3f" % [nombre, mezcla.size() / float(SR), pico * k, sqrt(suma / maxf(n, 1))])
	quit()


## Recorte desde el ataque, a `tono`, con los pasos bajos (dos polos) y los fundidos.
func _capa(c: Array) -> PackedFloat32Array:
	var st: AudioStream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(String(c[0])))
	var pb: AudioStreamPlayback = st.instantiate_playback()
	pb.start(0.0)
	var crudo: PackedVector2Array = pb.mix_audio(float(c[2]), int(st.get_length() / float(c[2]) * AudioServer.get_mix_rate()))
	var paso: float = AudioServer.get_mix_rate() / SR
	var m := PackedFloat32Array()
	var pico: float = 0.0
	for i in int(crudo.size() / paso):
		var v: Vector2 = crudo[int(i * paso)]
		m.append((v.x + v.y) * 0.5)
		pico = maxf(pico, absf(m[i]))
	var ini: int = 0
	for i in m.size():
		if absf(m[i]) > pico * 0.12:
			ini = maxi(i - int(0.002 * SR), 0)
			break
	var n: int = mini(int(float(c[1]) * SR), m.size() - ini)
	var salida := PackedFloat32Array()
	salida.resize(n)
	var a: float = 1.0 - exp(-TAU * float(c[4]) / SR)
	var y1: float = 0.0
	var y2: float = 0.0
	var fin: int = int(float(c[6]) * SR)
	for i in n:
		y1 += a * (m[ini + i] / maxf(pico, 0.0001) - y1)
		y2 += a * (y1 - y2)
		var env: float = minf(1.0, i / (0.002 * SR))
		if i > n - fin:
			env *= pow(float(n - i) / maxf(fin, 1), 1.6)
		salida[i] = y2 * env
	return salida
