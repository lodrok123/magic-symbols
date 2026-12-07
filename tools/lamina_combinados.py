# -*- coding: utf-8 -*-
"""Lámina de la contrapropuesta de salas combinadas (6/12/2026).
Lee propuestas/combinados_demo_2026-12-06.json (lo escribe combinar_puzles.py) y, si existe, output/combinados_demo/resultados.json
(prueba → OK/FALLO, sacado de la salida de comprobar_puzles_agua.gd con --resultados <archivo>) y escribe docs/CONTRAPROPUESTA_PUZLES_COMBINADOS_2026-12-06.html.
  python tools/lamina_combinados.py [--resultados salida_del_comprobador.txt]
"""
import html, json, os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATOS = os.path.join(RAIZ, "herramientas", "generador_mapas", "propuestas", "combinados_demo_2026-12-06.json")
RES = os.path.join(RAIZ, "output", "combinados_demo", "resultados.json")
SALIDA = os.path.join(RAIZ, "docs", "CONTRAPROPUESTA_PUZLES_COMBINADOS_2026-12-06.html")
COLOR = {"puerta": ("#6d7380", "╪", "Reja"), "brasero": ("#c8622e", "♨", "Brasero"), "pulsador": ("#3f7f9a", "A", "Pila / placa"), "receptor": ("#8a5fb0", "O", "Receptor"),
         "mecanismo": ("#a06a41", "^", "Peligro"), "muro": ("#8c4b3c", "▣", "Roca térmica"), "pared_hueca": ("#677889", "≈", "Pared hueca"), "veta": ("#d5a649", "", "Veta"), "cuenca": ("", "", "Grieta"),
         "cuerda": ("#b08a4a", "§", "Cuerda"), "trampa_flechas": ("#7a4a4a", "➤", "Mascarón de flechas")}
RUNA = {"fuego": "#c8622e", "agua": "#3f7f9a", "tierra": "#7d8a4a", "flecha": "#59656c", "linea": "#59656c", "raido": "#8a5fb0", "suelo": "#59656c"}


INTRO_T2 = """<p><strong>Tanda 2: diez salas nuevas.</strong> Las de la primera tanda no salen aquí (las aceptadas y las que quedaron con ajustes siguen en el catálogo). Lo que cambia según tu playtest:
la placa de peso se pulsa con <em>cualquier</em> tierra que esté en su casilla; el receptor escucha un pulso de cualquier elemento; no hay dos módulos iguales sin tiempo de por medio;
y aparecen los <em>cortes</em>: una segunda manera de quitar el peligro (quemar la cuerda, encender su brasero, poner un contrapeso) además de atascarlo con tierra, para no forzar la solución.
Piezas que se estrenan: el brasero que ya arde y hay que apagar, el mascarón de flechas y la reja que vuelve a cerrarse cuando la pila se seca.</p>"""


INTRO_T3 = """<p><strong>Tanda 3: cadenas de dos o tres acciones.</strong> Pediste puzles más elaborados, que no se resuelvan con un solo gesto. Cada sala tiene ahora dos cámaras separadas por un <em>paso</em>
(reja interior, pinchos, prensa o grieta): lo que haces en la primera abre o quita el paso, y lo que abre la salida está en la del fondo y no se alcanza desde fuera. Cada ficha cita de dónde sale la idea (Zelda, Mystralia o una sala tuya ya aceptada).
Reglas de tus dos playtests que se aplican: el pulso solo aparece donde una flecha no llega; nada de dos módulos iguales; donde hay peligro hay más de una manera de quitarlo, y tierra + suelo ya lo atasca.
Lo que <em>no</em> resuelve esta tanda: los indicadores visuales que pediste (que la sala diga qué hay que hacer). Eso es arte y está en el tablero.</p>"""


def leer_resultados(ruta):
    """Líneas del comprobador «OK/FALLO  <plantilla> · <prueba> …» → {plantilla: {prueba: [ok, nota]}}."""
    res = {}
    lineas = []
    for r in ruta.split(","):
        lineas += open(r, encoding="utf-8-sig", errors="replace").readlines()
    for l in lineas:
        m = re.match(r"(OK|FALLO)\s+(c[bd]_\w+) (\S+) ancho \d+:\s*(.*)", l)
        if m:
            nombre = m.group(3) if m.group(3).startswith("nada") else "solucion " + m.group(3)
            res.setdefault(m.group(2), {})[nombre] = [m.group(1) == "OK", m.group(4).strip()]
    return res


def plano(s):
    c = 56
    w = len(s["filas"][0])
    alto = len(s["filas"])
    p = ['<svg viewBox="0 0 %d %d" role="img" aria-label="Plano de %s">' % (w * c, alto * c + 22, html.escape(s["titulo"]))]
    for y, fila in enumerate(s["filas"]):
        for x, ch in enumerate(fila):
            col = "#27333e" if ch == "#" else ("#0b1014" if ch == "c" else "#c6c0a9")
            p.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s" stroke="#0003"/>' % (x * c, y * c, c, c, col))
    # una pieza por casilla; si dos comparten casilla (veta bajo el mazo), la veta va de fondo y la otra encima, más pequeña
    for pz in sorted(s["piezas"], key=lambda q: 0 if q["tipo"] == "veta" else 1):
        col, sig, nom = COLOR.get(pz["tipo"], ("#555", "?", pz["tipo"]))
        cx, cy = pz["x"] * c + c // 2, pz["y"] * c + c // 2
        if pz["tipo"] == "cuenca":
            continue
        if pz["tipo"] == "veta":
            p.append('<rect x="%d" y="%d" width="%d" height="%d" rx="4" fill="none" stroke="%s" stroke-width="5"><title>veta de pulso</title></rect>' % (cx - c // 2 + 5, cy - c // 2 + 5, c - 10, c - 10, col))
            continue
        if pz["tipo"] == "pulsador" and (pz["id"].startswith("placa") or pz["id"] == "peso"):
            sig = "1"
        if pz["tipo"] == "brasero" and pz["id"].startswith("brasa"):
            col, sig, nom = "#e8a13a", "♨", "Brasero ENCENDIDO"
        if pz["tipo"] == "mecanismo":
            sig = {"pi": "^", "pr": "P", "mazo": "M"}.get(pz["id"], "^")
            if pz["id"] == "pp":
                sig = "P" if "prensa" in s.get("formula", "").lower() else "^"
        if pz["tipo"] == "puerta" and pz["id"] == "ri":
            nom = "Reja interior"
        p.append('<g><title>%s · %s</title><circle cx="%d" cy="%d" r="19" fill="%s"/><text x="%d" y="%d" font-size="22" text-anchor="middle" fill="#fff">%s</text></g>' % (pz["id"], nom, cx, cy, col, cx, cy + 8, sig))
    p.append('<text x="%d" y="%d" font-size="13" text-anchor="middle" fill="#92b9ad">▲ entrada (sur)</text></svg>' % (w * c // 2, alto * c + 16))
    return "".join(p)


def main():
    global RES, SALIDA
    d = json.load(open(DATOS, encoding="utf-8"))
    tanda = int(d.get("tanda", 1))
    if tanda > 1:      # cada tanda tiene su lámina y sus resultados: la de la tanda 1 no se pisa
        RES = RES.replace("resultados.json", "resultados_t%d.json" % tanda)
        SALIDA = SALIDA.replace("COMBINADOS_", "COMBINADOS_T%d_" % tanda)
    if "--resultados" in sys.argv:
        os.makedirs(os.path.dirname(RES), exist_ok=True)
        json.dump(leer_resultados(sys.argv[sys.argv.index("--resultados") + 1]), open(RES, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    res = json.load(open(RES, encoding="utf-8")) if os.path.exists(RES) else {}
    tarjetas = []
    tot_ok = tot = 0
    for i, s in enumerate(d["salas"], 1):
        r = res.get(s["id"], {})
        filas = []
        for n in s["pruebas"]:
            ok = r.get(n)
            tot += 1
            tot_ok += 1 if ok and ok[0] else 0
            marca = '<b class="ok">pasa</b>' if ok and ok[0] else ('<b class="mal">falla</b>' if ok else '<b class="pend">sin pasar</b>')
            filas.append("<tr><td><code>%s</code></td><td>%s</td></tr>" % (html.escape(n), marca))
        if s["sin_prueba"]:
            filas.append('<tr><td colspan="2"><b class="pend">sin prueba automática</b>: el comprobador no aplica el post-paso de la grieta. Solo playtest.</td></tr>')
        runas = " ".join('<span class="runa" style="border-color:%s">%s</span>' % (RUNA.get(x, "#666"), x) for x in s["runas"])
        notas = "".join('<p class="nota">%s</p>' % html.escape(n) for n in s["notas"])
        notas += "".join('<p class="nota"><b>Playtest (%s):</b> %s</p>' % (s.get("validacion", "pendiente"), html.escape(n)) for n in s.get("notas_playtest", []))
        notas += "".join('<p class="nota"><b>Referencia:</b> %s</p>' % html.escape(n) for n in s.get("refs", []))
        rehace = '<p class="nota">Rehace a mano: <code>%s</code>.</p>' % s["rehace"] if s["rehace"] else ""
        tarjetas.append("""<article data-n="%d"><div class="plano">%s</div><div class="texto"><small>%02d · dificultad %d · <code>%s</code></small><h2>%s</h2>
<p class="formula">%s</p><p>%s</p><ol>%s</ol>%s%s<table>%s</table>
<div class="voto"><label><input type="radio" name="v%d" value="pasa"> Pasa</label><label><input type="radio" name="v%d" value="no pasa"> No pasa</label><label><input type="radio" name="v%d" value="con cambios"> Con cambios</label><input type="text" placeholder="nota" data-nota="%d"></div></div></article>"""
                        % (i, plano(s), i, s["dificultad"], s["id"], html.escape(s["titulo"]), html.escape(s["formula"]), runas,
                           "".join("<li>%s</li>" % html.escape(x[0].upper() + x[1:]) for x in s["dice"]), notas, rehace, "".join(filas), i, i, i, i))
    mods = []
    for g, tit in [("condiciones", "Condiciones (dan una señal)"), ("peligros", "Peligros (ocupan el paso)"), ("cierres", "Cierres (lo que se abre)"), ("cortes", "Cortes (otra manera de quitar el peligro)")]:
        if g not in d["modulos"]:
            continue
        mods.append("<div><h3>%s</h3><ul>%s</ul></div>" % (tit, "".join("<li><b>%s</b> %s</li>" % (m["nombre"], " + ".join(m["runas"])) for m in d["modulos"][g].values())))
    estado = "%d de %d pruebas automáticas pasan" % (tot_ok, tot) if res else "pruebas automáticas todavía sin pasar"
    doc = """<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Contrapropuesta · salas combinadas</title><style>
*{box-sizing:border-box}body{margin:0;background:#111b23;color:#e6e9e9;font:16px/1.5 system-ui}header,section,footer{max-width:1220px;margin:auto;padding:24px}h1{font-size:clamp(26px,4.5vw,42px);margin:6px 0;text-wrap:balance}h2{font-size:21px;margin:4px 0 8px}h3{font-size:15px;color:#b6d6cf;margin:0 0 6px}
p{max-width:86ch;color:#bdcbd0;margin:8px 0}small{color:#92b9ad}code{color:#f1c47d;overflow-wrap:anywhere}.estado{padding:12px 16px;border-left:4px solid #d5ac55;background:#25343c}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%%,350px),1fr));gap:18px}article{border:1px solid #3b505b;border-radius:14px;overflow:hidden;background:#1a2933}.plano{height:%dpx;display:flex;justify-content:center;background:#0d171e;padding:12px}svg{height:100%%;max-width:100%%}.texto{padding:16px 18px}
.formula{color:#e6e9e9;font-weight:600}.runa{display:inline-block;border:1px solid;border-left-width:5px;border-radius:6px;padding:1px 8px;margin:0 4px 4px 0;font-size:13px}ol{margin:8px 0;padding-left:20px;color:#bdcbd0}.nota{font-size:14px;color:#acbec6}
table{border-collapse:collapse;width:100%%;font-size:13px;margin:10px 0}td{padding:5px 6px;border-bottom:1px solid #2f424c}.ok{color:#8fd19e}.mal{color:#f08a7c}.pend{color:#d5ac55}
.voto{display:flex;flex-wrap:wrap;gap:10px;align-items:center;border-top:1px solid #38505a;padding-top:10px}.voto label{cursor:pointer}input[type=text],button{padding:7px 11px;background:#25343e;color:inherit;border:1px solid #536a74;border-radius:8px;font:inherit}input[type=text]{flex:1;min-width:120px}button{cursor:pointer}
.mods{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:18px}.mods ul{margin:0;padding-left:18px;color:#bdcbd0}nav{position:sticky;top:0;z-index:2;background:#111b23ef;padding:10px 24px;display:flex;gap:12px;align-items:center;flex-wrap:wrap}</style>
<header><small>MAGIC SYMBOLS · CONTRAPROPUESTA DEL 6 DE DICIEMBRE DE 2026 · %s</small><h1>Piezas que se combinan, no salas que se escriben</h1>
<p>Estas salas no están escritas a mano. Salen de <code>tools/combinar_puzles.py</code>, que lee una lista de módulos y una línea por combinación (<code>herramientas/generador_mapas/modulos/modulos.json</code>) y escribe plantillas nativas del catálogo con su plano, sus reglas y sus pruebas. Añadir una sala nueva es añadir una línea.</p>
%s<p class="estado">Primera pasada, en lámina: marca en cada sala <strong>Pasa</strong>, <strong>No pasa</strong> o <strong>Con cambios</strong> y pulsa «Copiar veredicto». Estado: %s. Todas llevan <code>solo_mano si</code> y <code>validacion pendiente</code>: nada entra en mapas oficiales hasta el playtest.</p></header>
<section><h2>Los módulos</h2><div class="mods">%s</div>
<p>Reglas del combinador: las condiciones se unen con Y y abren el cierre; un peligro que bloquea el centro obliga a que los lados sean sólidos (lo que no lo es baja a la esquina de entrada, para que no se rodee); dos pilas con ventana más corta que la recarga se ponen en fila y piden línea. Las pruebas «solo A no abre», «sin proteger hiere» y «elemento equivocado» se generan solas.</p></section>
<nav><button id="copiar">Copiar veredicto</button><span id="cuenta"></span></nav>
<section class="grid">%s</section>
<footer><p><strong>Probar en juego:</strong> <code>tools/probar_combinados_demo.cmd</code> (Alt + número lleva a cada sala; R reinicia). Regenerar todo: <code>python tools/combinar_puzles.py</code>, luego <code>herramientas/generar_combinados_demo.gd -- --exportar</code>.</p>
<p>Lo que esta tanda no cubre: piezas que se empujan (rocas), la balsa y las redes de pulso con nexos. Necesitan una huella de maniobra que el combinador aún no calcula.</p></footer>
<script>const clave='combinados-20261206-t%d';let v={};try{v=JSON.parse(localStorage.getItem(clave)||'{}')}catch{}
const arts=[...document.querySelectorAll('article')];function pinta(){document.getElementById('cuenta').textContent=Object.values(v).filter(x=>x.v).length+' de '+arts.length+' salas marcadas'}
arts.forEach(a=>{const n=a.dataset.n;v[n]=v[n]||{};a.querySelectorAll('input[type=radio]').forEach(r=>{r.checked=v[n].v===r.value;r.onchange=()=>{v[n].v=r.value;guarda()}});const t=a.querySelector('[data-nota]');t.value=v[n].nota||'';t.oninput=()=>{v[n].nota=t.value;guarda()}});
function guarda(){try{localStorage.setItem(clave,JSON.stringify(v))}catch{}pinta()}
document.getElementById('copiar').onclick=async()=>{const t=arts.map(a=>{const n=a.dataset.n,x=v[n]||{};return n+'. '+a.querySelector('h2').textContent+': '+(x.v||'sin marcar')+(x.nota?' — '+x.nota:'')}).join('\\n');try{await navigator.clipboard.writeText(t);document.getElementById('copiar').textContent='Veredicto copiado'}catch{prompt('Copia el veredicto',t)}};pinta();</script></html>""" % (300 if tanda >= 3 else 220, "TANDA %d" % tanda, {2: INTRO_T2, 3: INTRO_T3}.get(tanda, ""), estado, "".join(mods), "".join(tarjetas), tanda)
    open(SALIDA, "w", encoding="utf-8", newline="\n").write(doc)
    print("LAMINA:", SALIDA, "·", estado)


if __name__ == "__main__":
    main()
