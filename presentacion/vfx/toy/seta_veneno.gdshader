shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// SETA VENENOSA (27/12/2026, lámina docs/conceptos/chaman_druida/lamina_seta.png). Un shader para sus cuatro piezas (parte: 0 sombrero, 1 pie, 2 láminas, 3 mota) con los estados:
// carbon (quemada: negro-marrón con grietas de brasa), mojado (brillo y canto azulado), mustio (parda y arrugada) y disuelve (se deshace a puntos). Luz falsa en dos bandas.
uniform int parte = 0;
uniform vec3 color_base : source_color = vec3(0.37, 0.17, 0.39);
uniform vec3 color_sombra : source_color = vec3(0.19, 0.08, 0.23);
uniform vec3 color_borde : source_color = vec3(0.55, 0.29, 0.55);
uniform vec3 color_mustio : source_color = vec3(0.42, 0.30, 0.17);
uniform vec3 color_agua : source_color = vec3(0.34, 0.74, 0.72);
uniform float alto = 0.9;
uniform float brillo = 0.0;      // emisión propia (motas y láminas)
uniform float carbon = 0.0;
uniform float brasa = 0.0;
uniform float mojado = 0.0;
uniform float mustio = 0.0;
uniform float arruga = 0.0;
uniform float disuelve = 0.0;
uniform float cae = 0.0;          // alto × esto: el borde del sombrero marchito cuelga (parte 0 y 2)
uniform vec4 motas[10];           // centro (modelo) y radio de cada mota: la piel se hunde y se oscurece alrededor
uniform int n_motas = 0;
uniform vec3 color_reflejo : source_color = vec3(0.70, 0.90, 0.05);
uniform float reflejo = 0.0;      // luz lima rebotada en el pie y en el labio del sombrero
varying vec3 pm;                 // posición en el modelo
varying vec3 nw;                 // normal en el mundo

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.23));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// distancia al borde entre las dos celdas más cercanas (las grietas)
float grieta(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = vec3(hash3(i + g), hash3(i + g + 19.7), hash3(i + g + 7.3));
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return d2 - d1;
}

// Pliegues de cuero seco: 13 surcos radiales de sitio, ancho y hondura desiguales (±50 %) que serpentean. Devuelve (hondura del surco aquí 0..1, ángulo torcido).
vec3 pliegue_seco(float ang, float rad, vec3 q) {
	float torc = ang + 0.11 * sin(ang * 3.0 + 1.3) + 0.07 * sin(ang * 5.0 + 4.0) + 0.085 * sin(rad * 13.0 + ang * 4.0) + 0.30 * (ruido(q * 6.0) - 0.5);
	float x = torc * 13.0 / TAU;
	float id = mod(floor(x + 0.5), 13.0);
	float azar = fract(sin(id * 12.9898 + 4.1) * 43758.5453);
	float azar2 = fract(sin(id * 78.233 + 1.7) * 43758.5453);
	float ancho = 0.27 * (0.5 + azar);
	float surco = (1.0 - smoothstep(0.0, ancho, abs(x - floor(x + 0.5)))) * (0.5 + azar2);
	float lado = x - floor(x + 0.5);
	float lomo = smoothstep(ancho * 0.6, ancho * 1.3, lado) * (1.0 - smoothstep(ancho * 1.3, ancho * 2.6, lado)) * (0.5 + azar2);      // el canto que coge la luz, a un lado del surco
	float nace = smoothstep(0.04 + 0.10 * azar, 0.20 + 0.10 * azar, rad);
	return vec3(surco * nace, torc, lomo * nace);
}

void vertex() {
	pm = VERTEX;
	if (mustio > 0.001 && (parte == 0 || parte == 2)) {
		// el borde cuelga en ondas; por delante se levanta en arco y asoman las láminas (viñeta 6)
		float delante = smoothstep(0.35, 0.97, VERTEX.z / max(length(VERTEX.xz), 0.001));
		float fuera = smoothstep(0.20, 0.53, length(VERTEX.xz) / alto);
		float am = atan(VERTEX.z, VERTEX.x);
		float onda = 0.55 * sin(am * 7.0 + 0.6) + 0.45 * sin(am * 4.0 + 2.1);
		VERTEX.y -= fuera * cae * alto * mustio * (1.0 - 1.0 * delante);
		VERTEX.y += fuera * fuera * alto * mustio * (0.055 * onda + 0.10 * delante);
		// surcos radiales en la piel, del centro al borde
		if (parte == 0) {
			vec3 pl = pliegue_seco(am, length(VERTEX.xz) / alto, VERTEX / alto);
			VERTEX += NORMAL * (0.35 - pl.x) * 0.034 * alto * mustio * smoothstep(0.04, 0.22, length(VERTEX.xz) / alto);
		}
	}
	if (arruga > 0.001) {
		float a = atan(VERTEX.z, VERTEX.x);
		float k = sin(a * 9.0 + VERTEX.y * 11.0) * 0.5 + ruido(VERTEX * 9.0) - 0.5;
		VERTEX += NORMAL * k * arruga * 0.045 * alto;
		VERTEX.y -= (sin(a * 5.0) * 0.5 + 0.5) * arruga * 0.05 * alto * smoothstep(0.2, 0.5, length(VERTEX.xz) / alto);
	}
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (disuelve > 0.0 && hash3(floor(pm * 55.0)) < disuelve) {
		discard;
	}
	if (mustio > 0.5 && (parte == 0 || parte == 2)) {
		// borde irregular y tres desgarros en V
		float am = atan(pm.z, pm.x);
		float lim = 0.575 + 0.030 * (ruido(vec3(am * 5.0, 1.0, 1.0)) - 0.5) + 0.020 * (ruido(vec3(am * 17.0, 3.0, 1.0)) - 0.5);
		lim -= 0.095 * max(1.0 - abs(mod(am - 0.62 + PI, TAU) - PI) / 0.20, 0.0);
		lim -= 0.065 * max(1.0 - abs(mod(am - 2.30 + PI, TAU) - PI) / 0.14, 0.0);
		lim -= 0.080 * max(1.0 - abs(mod(am - 4.30 + PI, TAU) - PI) / 0.17, 0.0);
		if (length(pm.xz) / alto > lim) {
			discard;
		}
	}
	vec3 n = normalize(nw);
	if (!FRONT_FACING) {
		n = -n;
	}
	vec3 vista = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 luz = normalize(vec3(-0.35, 0.85, 0.40));
	float d = dot(n, luz);
	float h = pm.y / alto;
	vec3 col = mix(color_sombra, color_base, smoothstep(-0.05, 0.45, d));
	float emi = brillo;
	if (parte == 0) {
		col = mix(col, color_borde, (1.0 - smoothstep(0.50, 0.62, h)) * 0.75);
		col *= 0.93 + 0.14 * ruido(pm * 9.0 / alto);
		// arrugas suaves de cuero: pliegues oscuros entre placas y vetas que bajan de la cima
		vec3 torcido = pm * 6.0 / alto + 0.6 * vec3(ruido(pm * 11.0 / alto), ruido(pm * 11.0 / alto + 5.0), ruido(pm * 11.0 / alto + 9.0));
		float pliegue = (1.0 - smoothstep(0.0, 0.16, grieta(torcido))) * smoothstep(0.30, 0.65, ruido(pm * 4.0 / alto + 2.0));
		col *= 1.0 - 0.20 * pliegue;
		float veta = ruido(vec3(atan(pm.z, pm.x) * 9.0, h * 9.0, 2.0));
		col *= 1.0 - 0.18 * smoothstep(0.58, 0.78, veta);
		// lustre ancho y liso (sin ruido)
		float esp = pow(max(dot(n, normalize(luz + vista)), 0.0), 9.0);
		col += vec3(0.085, 0.045, 0.095) * smoothstep(0.25, 1.0, esp) * (1.0 - 0.5 * pliegue) * (1.0 - mustio);
		col += color_borde * pow(1.0 - max(dot(n, vista), 0.0), 3.0) * 0.22;
		// cada mota va engastada: reborde oscuro y, por fuera, un labio de piel algo más claro
		float aro = 0.0;
		float labio = 0.0;
		for (int i = 0; i < n_motas; i++) {
			float dm = length(pm - motas[i].xyz) / motas[i].w;
			aro = max(aro, 1.0 - smoothstep(1.14, 1.42, dm));
			labio = max(labio, smoothstep(1.34, 1.48, dm) * (1.0 - smoothstep(1.52, 1.76, dm)));
		}
		col = mix(col, color_sombra * 0.45, aro * 0.82);
		col = mix(col, color_borde * 1.15, labio * 0.45);
		// el filo lima es el de DENTRO (junto a las láminas); por fuera el borde grueso sigue morado
		col = mix(col, color_reflejo, (1.0 - smoothstep(0.470, 0.492, length(pm.xz) / alto)) * (1.0 - step(0.60, h)) * reflejo);
		col = mix(col, color_reflejo, (1.0 - smoothstep(0.482, 0.494, h)) * reflejo * 0.5);
		emi = 0.0;
	} else if (parte == 1) {
		float a = atan(pm.z, pm.x);
		float veta = ruido(vec3(a * 9.0, h * 4.0, 0.0));
		col *= 0.86 + 0.26 * veta;
		col = mix(col, color_sombra * 0.75, (1.0 - smoothstep(0.02, 0.14, h + (ruido(pm * 18.0 / alto) - 0.5) * 0.1)) * 0.8);
		// manchas pardas de tierra en la base
		float mancha = smoothstep(0.60, 0.72, ruido(pm * 36.0 / alto + 4.0) * 0.6 + ruido(pm * 15.0 / alto) * 0.4) * (1.0 - smoothstep(0.08, 0.24, h));
		col = mix(col, vec3(0.085, 0.045, 0.018), mancha * 0.9);
		col = mix(col, color_reflejo, clamp(pow(1.0 - abs(dot(n, vista)), 2.5) + smoothstep(0.42, 0.70, h), 0.0, 1.0) * reflejo);
		emi = 0.0;
	} else if (parte == 2) {
		float a = atan(pm.z, pm.x);
		float rad = length(pm.xz) / alto;
		float t = ruido(pm * 9.0 / alto);
		float hoja = abs(fract(a * 26.0 / TAU + 0.22 * t) - 0.5) * 2.0;
		float media = abs(fract(a * 52.0 / TAU + 0.44 * t + 0.25) - 0.5) * 2.0;      // laminillas cortas que solo llegan a media distancia
		float g = smoothstep(0.10, 0.80, hoja) * mix(1.0, smoothstep(0.0, 0.55, media), smoothstep(0.24, 0.34, rad) * 0.7);
		col = mix(color_sombra * 0.72, color_base, g);
		col = mix(col, color_base * 1.35, (1.0 - smoothstep(0.15, 0.30, rad)) * 0.6);      // claras junto al pie
		col = mix(col, color_sombra * 0.55, smoothstep(0.34, 0.45, rad) * 0.55);            // y hondas junto al borde
	} else {
		col = mix(color_sombra, color_base, smoothstep(-0.3, 0.5, d));
		col = mix(col, color_borde, smoothstep(0.80, 0.97, dot(n, normalize(vec3(-0.3, 0.8, 0.55)))));
		col = mix(col, color_sombra * 0.8, smoothstep(0.55, 0.95, 1.0 - abs(dot(n, vista))) * 0.6);
		col = mix(col, vec3(1.0, 1.0, 0.85), smoothstep(0.975, 0.992, dot(n, normalize(vec3(-0.25, 0.65, 0.72)))) * (1.0 - mustio) * (1.0 - carbon));
	}
	// emisión (motas y láminas encendidas)
	col *= 1.0 + emi * (parte == 2 ? 0.55 : 0.85);
	col += color_base * emi * 0.25;
	// mustia: cuero seco con pliegues RADIALES (surcos del centro al borde)
	if (mustio > 0.0) {
		float ang = atan(pm.z, pm.x);
		float rad = length(pm.xz) / alto;
		vec3 pl = pliegue_seco(ang, rad, pm / alto);
		// arrugas secundarias: cortas, cruzadas y solo a trozos, entre los pliegues
		float corta = grieta(vec3(pl.y * 6.0 + 1.2 * ruido(pm * 9.0 / alto), rad * 17.0, 2.0));
		float fino = (1.0 - smoothstep(0.02, 0.11, corta)) * smoothstep(0.16, 0.30, rad) * smoothstep(0.42, 0.62, ruido(pm * 8.0 / alto + 3.0));
		vec3 p = color_mustio * (0.55 + 0.68 * smoothstep(-0.2, 0.65, d));
		p = mix(p, vec3(dot(p, vec3(0.299, 0.587, 0.114))), 0.12);          // pardo grisáceo, apagado
		if (parte == 1) {
			float a1 = atan(pm.z, pm.x);
			float canal = 1.0 - smoothstep(0.0, 0.45, abs(sin(a1 * 9.0 + 2.0 * ruido(pm * 7.0 / alto))));
			p = vec3(0.23, 0.165, 0.095) * (0.60 + 0.75 * smoothstep(-0.2, 0.6, d));
			p *= (1.0 - 0.45 * canal * smoothstep(0.02, 0.12, h)) * (0.82 + 0.36 * ruido(pm * vec3(30.0, 7.0, 30.0) / alto));
		} else if (parte == 2) {
			float g2 = smoothstep(0.25, 0.85, abs(fract(ang * 24.0 / TAU + 0.2 * ruido(pm * 7.0 / alto)) - 0.5) * 2.0);
			p = vec3(0.012, 0.006, 0.004) + vec3(0.085, 0.048, 0.024) * g2 * (1.0 - 0.4 * smoothstep(0.30, 0.45, rad));
		} else if (parte == 3) {
			p = vec3(0.205, 0.160, 0.092) * (0.62 + 0.50 * smoothstep(-0.2, 0.6, d));       // beige apagado
			p = mix(p, vec3(0.028, 0.017, 0.010), smoothstep(0.27, 0.36, UV.y));              // con el borde oscuro (la mota es una esfera: UV.y = 0 en su cima)
		} else {
			p *= (1.0 - 0.68 * clamp(pl.x, 0.0, 1.0)) * (1.0 - 0.28 * fino) * (1.0 + 0.30 * clamp(pl.z, 0.0, 1.0));
			p *= 0.84 + 0.32 * ruido(pm * 5.0 / alto + 7.0);               // manchas de cuero, no tela
			p *= 0.93 + 0.14 * ruido(pm * 12.0 / alto);
			p = mix(p, p * 1.30, (1.0 - smoothstep(0.50, 0.57, h)) * 0.8);
		}
		col = mix(col, p, mustio);
	}
	// carbonizada
	if (carbon > 0.0) {
		float zona = smoothstep(0.0, 0.35, carbon * 1.35 - (1.0 - clamp(h, 0.0, 1.0)) * (parte == 1 ? 0.95 : 0.35));
		if (parte == 1) {
			// el pie sigue claro, con desconchones quemados
			zona *= smoothstep(0.46, 0.66, ruido(pm * 9.0 / alto + 2.0) + 0.25 * smoothstep(0.30, 0.65, h));
		}
		float grano = ruido(pm * 22.0 / alto);
		vec3 negro = mix(vec3(0.014, 0.008, 0.009), vec3(0.062, 0.030, 0.028), smoothstep(-0.1, 0.8, d) * grano);
		float g = (1.0 - smoothstep(0.01, 0.075, grieta(pm * 3.6 / alto + grano * 0.25))) * smoothstep(0.42, 0.62, ruido(pm * 5.0 / alto + 3.0));
		if (parte == 3) {
			g = 0.0;
		}
		negro += vec3(0.035, 0.016, 0.016) * smoothstep(0.1, 0.5, grieta(pm * 3.6 / alto)) * smoothstep(0.2, 0.9, d) * (parte == 3 ? 0.0 : 1.0);
		if (parte == 3) {
			negro = mix(vec3(0.010, 0.006, 0.006), vec3(0.035, 0.018, 0.015), smoothstep(-0.1, 0.8, d));
		}
		if (parte == 1) {
			negro = mix(negro, vec3(0.16, 0.09, 0.05), 0.55 * smoothstep(0.55, 0.3, grano));
		}
		vec3 rojo = vec3(0.95, 0.20, 0.01) * (1.15 + 0.35 * sin(TIME * 7.0 + grano * 20.0));
		negro = mix(negro, rojo, g * brasa * (parte == 1 ? 0.55 : 1.0));
		if (parte == 2) {
			// por dentro del sombrero las láminas quedan al rojo, más junto al pie
			float a2 = atan(pm.z, pm.x);
			float hoja2 = smoothstep(0.15, 0.85, abs(fract(a2 * 26.0 / TAU + 0.25 * ruido(pm * 9.0 / alto)) - 0.5) * 2.0);
			negro = mix(vec3(0.05, 0.012, 0.004), vec3(0.95, 0.24, 0.01), hoja2 * (1.0 - smoothstep(0.16, 0.44, length(pm.xz) / alto)) * brasa + hoja2 * 0.22 * brasa);
		}
		col = mix(col, negro, zona);
	}
	// mojada
	if (mojado > 0.0) {
		col *= 1.0 - 0.16 * mojado;
		float esp2 = pow(max(dot(n, normalize(luz + vista)), 0.0), 60.0);
		// un reflejo ALARGADO que sigue la curva del sombrero (arriba a la izquierda), no manchas
		vec3 vn = normalize(NORMAL);
		float arco = smoothstep(0.050, 0.010, abs(length(vn.xy - vec2(0.10, -0.05)) - 0.66)) * smoothstep(0.0, 0.35, -vn.x) * smoothstep(0.05, 0.45, vn.y);
		col += vec3(0.55, 0.70, 0.90) * (smoothstep(0.5, 0.9, esp2) * 0.25 * float(parte != 0) + arco * 0.60 * float(parte == 0)) * mojado * (parte == 1 ? 0.3 : (parte == 2 ? 0.1 : 1.0));
		col = mix(col, color_agua, pow(1.0 - max(dot(n, vista), 0.0), 3.0) * 0.40 * mojado * (parte == 2 ? 0.2 : 1.0));
	}
	ALBEDO = col;
}
