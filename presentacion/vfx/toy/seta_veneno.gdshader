shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// SETA VENENOSA (27/12/2026, lámina docs/conceptos/chaman_druida/lamina_seta.png) sobre las mallas modeladas en `herramientas/blender/vfx_veneno/seta.py`.
// El color sano (y el marchito, y el quemado) viene PINTADO en el vértice (sRGB; A = oclusión): aquí se le da la luz de tres tonos y los estados.
// parte: 0 sombrero, 1 pie, 2 láminas, 3 mota. carbon (negro-marrón con grietas de brasa), mojado (brillo y canto azulado), mustio (pardea), disuelve (se deshace a puntos).
uniform int parte = 0;
uniform vec3 color_sombra : source_color = vec3(0.25, 0.10, 0.28);     // la sombra ciruela (la pone el guion desde la paleta)
uniform vec3 color_mustio : source_color = vec3(0.42, 0.30, 0.17);
uniform vec3 color_agua : source_color = vec3(0.34, 0.74, 0.72);
uniform float brillo = 0.0;      // emisión propia (motas y láminas)
uniform float carbon = 0.0;
uniform float brasa = 0.0;
uniform float mojado = 0.0;
uniform float mustio = 0.0;
uniform float disuelve = 0.0;
uniform vec3 color_reflejo : source_color = vec3(0.70, 0.90, 0.05);
uniform float reflejo = 0.0;      // luz lima rebotada en el pie y en el labio del sombrero
varying vec3 pm;                 // posición en el modelo (la malla mide 1 u de alto)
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

void vertex() {
	pm = VERTEX;
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (disuelve > 0.0 && hash3(floor(pm * 55.0)) < disuelve) {
		discard;
	}
	vec3 n = normalize(nw);
	if (!FRONT_FACING) {
		n = -n;
	}
	vec3 vista = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 luz = normalize(vec3(-0.35, 0.80, 0.48));
	float d = dot(n, luz);
	float h = pm.y;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	if (parte == 0) {
		base *= mix(vec3(0.44, 0.54, 0.33), vec3(1.0), smoothstep(0.02, 0.10, base.g - base.b));     // la piel ciruela, más honda (lámina); lo lima no se toca
	}
	// tres tonos con paso blando: sombra ciruela, el color pintado, y la luz de arriba
	vec3 col = mix(mix(base, color_sombra, 0.55) * 0.62, base, smoothstep(-0.38, 0.22, d));
	col = mix(col, base * (parte == 0 ? 1.22 : 1.45) + vec3(0.012, 0.010, 0.004), smoothstep(0.52, 0.90, d));
	col *= mix(0.42, 1.0, COLOR.a);
	float emi = brillo;
	float fres = pow(1.0 - clamp(dot(n, vista), 0.0, 1.0), 3.0);
	if (parte == 0) {
		float esp = pow(max(dot(n, normalize(luz + vista)), 0.0), 16.0);
		col += vec3(0.105, 0.060, 0.080) * smoothstep(0.25, 0.95, esp) * (1.0 - mustio) * (1.0 - carbon);
		col += base * fres * 0.55;
		col = mix(col, color_reflejo, (1.0 - smoothstep(0.44, 0.57, h)) * reflejo * 0.22);
		emi = 0.0;
	} else if (parte == 1) {
		col = mix(col, color_reflejo, clamp(pow(1.0 - abs(dot(n, vista)), 2.5) + smoothstep(0.42, 0.70, h), 0.0, 1.0) * reflejo);
		emi = 0.0;
	} else if (parte == 2) {
		// las láminas se encienden en lima (más junto al pie) al hincharse y exhalar
		float rad = length(pm.xz);
		vec3 lima = color_reflejo * (0.45 + 1.1 * smoothstep(0.02, 0.45, dot(base, vec3(0.3, 0.6, 0.1))));
		col = mix(col, lima * (1.15 - 0.55 * smoothstep(0.2, 0.46, rad)), clamp(emi, 0.0, 1.0) * (1.0 - mojado) * (1.0 - mustio));
		col *= 1.0 - 0.55 * mojado;
	} else {
		float esp = pow(max(dot(n, normalize(vec3(-0.3, 0.75, 0.6))), 0.0), 40.0);
		col = mix(col, vec3(0.85, 1.0, 0.40), smoothstep(0.35, 0.8, esp) * (1.0 - mustio) * (1.0 - carbon));
		col = mix(col, base * 0.45, fres * 0.6);
		col *= 1.0 + emi * 0.9;
		col += base * emi * 0.3;
		// la mota marchita se queda en un grano beige apagado
		col = mix(col, color_mustio * (0.75 + 0.5 * smoothstep(-0.2, 0.6, d)), mustio);
	}
	// carbonizada
	if (carbon > 0.0) {
		float zona = smoothstep(0.0, 0.35, carbon * 1.35 - (1.0 - clamp(h, 0.0, 1.0)) * (parte == 1 ? 0.95 : 0.35));
		if (parte == 1) {
			zona *= smoothstep(0.46, 0.66, ruido(pm * 9.0 + 2.0) + 0.25 * smoothstep(0.30, 0.65, h));      // el pie sigue claro, con desconchones
		}
		float grano = ruido(pm * 22.0);
		vec3 negro = mix(vec3(0.012, 0.006, 0.010), vec3(0.066, 0.032, 0.030), smoothstep(-0.1, 0.8, d) * grano);
		negro += base * 0.16;
		negro *= mix(0.5, 1.0, COLOR.a);
		float g = (1.0 - smoothstep(0.01, 0.075, grieta(pm * 3.6 + grano * 0.25))) * smoothstep(0.42, 0.62, ruido(pm * 5.0 + 3.0));
		if (parte == 3) {
			// verruga hecha carbón, con su grieta encendida (nada de verde)
			zona = smoothstep(0.0, 0.3, carbon);
			negro = mix(vec3(0.010, 0.005, 0.006), vec3(0.070, 0.030, 0.024), smoothstep(-0.1, 0.8, d) * (0.5 + grano));
			g = (1.0 - smoothstep(0.02, 0.09, grieta(pm * 1.0 + 3.0))) * 0.85;
		}
		vec3 rojo = vec3(0.95, 0.20, 0.01) * (1.15 + 0.35 * sin(TIME * 7.0 + grano * 20.0));
		negro = mix(negro, rojo, g * brasa * (parte == 1 ? 0.55 : 1.0));
		if (parte == 2) {
			float a2 = atan(pm.z, pm.x);
			float hoja2 = smoothstep(0.15, 0.85, abs(fract(a2 * 33.0 / TAU) - 0.5) * 2.0);
			negro = mix(negro, vec3(0.95, 0.24, 0.01), hoja2 * (1.0 - smoothstep(0.18, 0.46, length(pm.xz))) * brasa * 0.8);
		}
		col = mix(col, negro, zona);
	}
	// mojada
	if (mojado > 0.0) {
		col *= 1.0 - 0.16 * mojado;
		float esp2 = pow(max(dot(n, normalize(luz + vista)), 0.0), 45.0);
		col += vec3(0.45, 0.62, 0.85) * smoothstep(0.35, 0.85, esp2) * mojado * (parte == 2 ? 0.1 : (parte == 1 ? 0.25 : 0.8));
		col = mix(col, color_agua, fres * 0.45 * mojado * (parte == 2 ? 0.2 : 1.0));
	}
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}