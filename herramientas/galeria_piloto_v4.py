"""Galería local de los mismos destinos de cámara en V3 y V4."""
from pathlib import Path
from html import escape

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "docs/capturas/piloto_arte_v4_2026-12-05"
VIEWS = ["01_entrada", "02_sendero", "03_bifurcacion", "04_puente", "05_poza", "06_recodo", "07_escalera", "08_terraza",
         "09_santuario", "10_casa_castro", "11_claro_brasero", "12_bosque_norte", "13_panoramica_claro", "14_panoramica_rio"]
cards = []
for name in VIEWS:
    title = name[3:].replace("_", " ").capitalize()
    cards.append(f'''<article id="{name}"><h2>{escape(title)}</h2><div class="comparador" style="--corte:50%">
      <img src="{name}_piloto.png" alt="{title} en V4" loading="lazy">
      <img class="antes" src="../piloto_arte_v3_2026-12-05/{name}_piloto.png" alt="{title} en V3" loading="lazy">
      <span class="marca vieja">V3</span><span class="marca nueva">V4</span><div class="linea"></div></div>
      <label>Comparar V3 y V4 <input type="range" min="0" max="100" value="50" aria-label="Comparar {title}"
      oninput="this.parentElement.previousElementSibling.style.setProperty('--corte',this.value+'%')"></label>
      <p><a href="{name}_piloto.png">Abrir V4 a tamaño completo</a></p></article>''')
controls = "".join(f'<a href="{name}.png">{label}</a>' for name, label in [("control_estados", "Estados del suelo"), ("control_hud", "Con interfaz"),
                       ("control_combate", "Hechizo en juego"), ("control_orto", "Control ortográfico")])
page = '''<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Piloto de arte V4 frente a V3</title><style>
*{box-sizing:border-box}body{margin:0;background:#131d18;color:#e5e9df;font:16px/1.6 system-ui,sans-serif}main{max-width:1260px;margin:auto;padding:32px 24px}
h1{font-size:clamp(28px,4vw,48px);line-height:1.15}h2{font-size:24px;margin:0 0 14px}a{color:#b9d1a2}p{max-width:850px;color:#c0cdbf}
nav{display:flex;flex-wrap:wrap;gap:12px 24px;margin:24px 0 40px}article{margin:0 0 46px;padding:22px;background:#1f2c24;border-radius:12px}
.comparador{position:relative;aspect-ratio:16/9;overflow:hidden;background:#101711}.comparador img{position:absolute;width:100%;height:100%;object-fit:contain;inset:0}
.comparador .antes{clip-path:inset(0 calc(100% - var(--corte)) 0 0)}.linea{position:absolute;left:var(--corte);top:0;bottom:0;width:2px;background:#fff9}
.marca{position:absolute;top:14px;padding:3px 12px;border-radius:5px;background:#142018df;font-weight:700}.vieja{left:14px}.nueva{right:14px}
label{display:flex;align-items:center;gap:24px;margin-top:18px}input{flex:1;accent-color:#c6d6ac}article p{margin:10px 0 0;font-size:14px}
</style><main><h1>Piloto de arte V4 frente a V3</h1>
<p>Integración de piedra y terreno, vegetación con volumen y luz de tarde más selectiva. Referencias: Tiny Glade y Kena. Arrastra los controles para comparar.</p>
<p>Los destinos y preajustes de cámara coinciden. Son ejecuciones distintas: el relieve, el vestido y las fases de animación pueden variar. El control de conservación del agua utiliza una cámara fija independiente.</p>
<nav><a href="#07_escalera">Escalera</a><a href="#09_santuario">Santuario</a><a href="#12_bosque_norte">Bosque</a>
<a href="../../PILOTO_ARTE_V4_2026-12-05.md">Cambios y comprobaciones</a></nav>'''
page += "\n".join(cards) + '<h2>Controles de juego</h2><nav>' + controls + '</nav><p>Agua, lecho y VFX de hechizos conservan sus recursos.</p></main></html>'
DEST.mkdir(parents=True, exist_ok=True)
(DEST / "index.html").write_text(page, encoding="utf-8")
missing = [str(DEST / (name + "_piloto.png")) for name in VIEWS if not (DEST / (name + "_piloto.png")).exists()]
if missing:
    raise SystemExit("Faltan capturas: " + ", ".join(missing))
print("Galería V3/V4 guardada; 14 vistas")
