extends SceneTree

## Cambios repartidos por todo el ciclo. Mide el salto de fase y el
## desplazamiento en mundo de la punta sustentante durante el fundido.
func _initialize() -> void:
	_medir.call_deferred()

func _medir() -> void:
	var pj := Pj3D.new()
	root.add_child(pj)
	if not pj.cargar("jugadora_intermedia"):
		quit(1)
		return
	pj.set_alto(1.0)
	await process_frame
	await process_frame
	pj.set_process(false)
	var a := pj._arbol
	a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for modo in [false, true]:
		pj.enlazar_zancada = modo
		print("enlazar=", modo)
		if not _comparar(pj, a):
			quit(1)
			return
	quit()

func _comparar(pj: Pj3D, a: ArbolAnimPj) -> bool:
	for fps in [30, 60]:
		for origen in ["walk", "run"]:
			var saltos: Array[float] = []
			var desliz: Array[float] = []
			for i in 20:
				pj.jugar("idle")
				for k in 12:
					a.avanzar(1.0 / 30.0)
				pj.jugar(origen)
				a.avanzar(0.0)
				for k in 18:
					a.avanzar(1.0 / 30.0)
				if a.estado_real() != Pj3D.estado_de(origen) or a.largo() <= 0.0:
					push_error("No llegó a " + origen + " desde " + a.estado_real())
					return false
				var hasta := fposmod(0.005 + i / 20.0 - a.posicion() / a.largo(), 1.0)
				var dt := hasta * a.largo() / (20.0 * a.vel_estado)
				for k in 20:
					a.avanzar(dt)
				var f := a.posicion() / a.largo()
				var pie := "LeftToeBase" if f >= 0.26 and f < 0.76 else "RightToeBase"
				var tr: Transform3D = pj.hueso_ahora(pie)
				var inicio := tr.origin
				pj.jugar("run" if origen == "walk" else "walk")
				var salto := absf(f - a.posicion()/a.largo())
				saltos.append(minf(salto, 1.0 - salto))
				# Muestra de cuatro entradas, dos por pie, durante los primeros 100 ms.
				if (f >= 0.29 and f <= 0.39) or (f >= 0.79 and f <= 0.89):
					for j in int(fps / 10.0):
						a.avanzar(1.0 / fps)
					tr = pj.hueso_ahora(pie)
					desliz.append(absf(tr.origin.z - inicio.z + 0.1 * (3.0 if origen == "walk" else 1.6 * Pj3D.RITMO_ANDAR_INT)))
			saltos.sort()
			desliz.sort()
			if desliz.size() < 4:
				push_error("Muestra insuficiente")
				return false
			print(origen, " fps=", fps, " salto p95=", saltos[18], " deslizamiento=", desliz)
			if pj.enlazar_zancada and (saltos[18] > 0.05 or desliz[3] > 0.12):
				return false
	return true
