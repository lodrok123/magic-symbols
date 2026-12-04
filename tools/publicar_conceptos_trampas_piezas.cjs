const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname,'..');
const relative = '../arte/conceptos/ruinas_trampas_piezas_2026-12-03/';
const folder = path.join(root,'arte/conceptos/ruinas_trampas_piezas_2026-12-03');
const data = JSON.parse(fs.readFileSync(path.join(folder,'manifest.json'),'utf8'));
const escape = s => String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const notes = {
 pinchos_losa:'Una superficie plana, nueve alojamientos en rejilla 3 × 3 y sin reborde levantado. La profundidad interior de 0,9 u se debe construir y verificar en 3D.',
 pinchos_punta:'Punta individual sin aro ni casquillo: el casquillo pertenece a la losa.',
 prensa_bloque:'Bloque de planta cuadrada, cara superior legible y dos patines laterales. El tamaño final se valida en el GLB.',
 prensa_pilar:'Un solo pilar esbelto con guía ranurada. Sin dintel ni bloque móvil.',
 mazo_soporte:'Un solo pilar con voladizo corto y eje delantero. Sin brazo ni cabeza colgados.',
 mazo_brazo:'Brazo largo en reposo, con buje superior y collar inferior. Sin cabeza de piedra.',
 mazo_cabeza:'Cabeza compacta separada, con dos cinchas y encaje superior vacío. Sin brazo.',
 balsa_tesoro:'Cubierta despejada de cinco tablones, dos travesaños y cuatro amarres. Sin cofre ni agua.',
 nivel_poste:'Poste desnudo, cuatro marcas y alojamiento superior vacío. Banda y testigo se añaden por código.'
};
if(data.piezas.length!==9 || new Set(data.piezas.map(x=>x.id)).size!==9)throw Error('Se esperan nueve piezas distintas');
const cards=data.piezas.map(p=>{
 if(!fs.existsSync(path.join(folder,p.imagen)))throw Error(p.imagen);
 return `<article id="${p.id}"><a class="preview" href="${relative+p.imagen}"><img src="${relative+p.imagen}" alt="${escape(p.id)}"></a><div class="body"><h2>${escape(p.id)}</h2><p>${escape(notes[p.id])}</p><p class="muted">${escape(p.spec)}</p><details><summary>Prompt original de la pieza</summary><p>${escape(p.prompt)}</p></details><p><a download href="${relative+p.imagen}">Abrir / descargar PNG</a></p></div></article>`;
}).join('');
const html=`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Ruinas · nueve conceptos por pieza · 3/12/2026</title><style>*{box-sizing:border-box}body{margin:0;background:#25262b;color:#eeeef1;font:16px/1.6 system-ui,sans-serif}main{max-width:1300px;padding:35px 24px;margin:auto}h1{font-size:clamp(28px,4vw,43px);line-height:1.2}h2{font-size:20px;margin-top:0}a{color:#c6d6ef}header{max-width:1000px}nav{display:flex;flex-wrap:wrap;gap:6px 20px;margin:25px 0}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:22px}article{min-width:0;background:#34363c;border:1px solid #52545b;border-radius:10px;overflow:hidden}.body{padding:20px}.preview{display:flex;align-items:center;justify-content:center;height:420px;padding:18px;background-color:#dedee0;background-image:linear-gradient(45deg,#cdced0 25%,transparent 25%),linear-gradient(-45deg,#cdced0 25%,transparent 25%),linear-gradient(45deg,transparent 75%,#cdced0 75%),linear-gradient(-45deg,transparent 75%,#cdced0 75%);background-size:24px 24px;background-position:0 0,0 12px,12px -12px,-12px 0}.preview img{max-width:100%;max-height:100%;object-fit:contain;display:block}.muted{color:#c1c3cc;font-size:13px}summary{cursor:pointer}details p{font-size:13px}footer{margin-top:30px;color:#c1c3cc}.note{border-left:3px solid #b5aac4;padding-left:16px}</style><main><header><p>3 de diciembre de 2026 · Conceptos de producción</p><h1>Nueve piezas independientes para las trampas de ruinas</h1><p>Generadas a partir de <a href="../arte/meshy/PROMPTS_RUINAS_TRAMPAS.md">PROMPTS_RUINAS_TRAMPAS.md</a>. Cada imagen contiene un solo componente, sin rótulos ni vistas extra, con canal alfa. Piedra gris de matiz violáceo, hierro carbón, madera envejecida y musgo oliva apagado.</p><p class="note">Estas imágenes sustituyen los conceptos de conjunto como guía de forma: prensa sin dintel, soporte del mazo de un pilar, balsa sin cofre y poste sin banda ni testigo. Los recortes antiguos se conservan como referencia histórica. Son conceptos 2D; medidas exactas, cavidades, pivotes y articulaciones se validarán en los GLB. No se han generado modelos ni integrado cambios en juego.</p><p><a href="${relative}manifest.json">Prompts completos y procedencia · image_gen integrada</a> · <a href="conceptos_ruinas_2026-12-03/referencia_color_actual.png">Referencia actual de color</a></p></header><nav>${data.piezas.map(p=>`<a href="#${p.id}">${escape(p.id)}</a>`).join('')}</nav><section class="grid">${cards}</section><footer>El patrón de cuadros es el fondo de la galería; no está incorporado a las imágenes.</footer></main></html>`;
const target=path.join(root,'docs/CONCEPTOS_RUINAS_TRAMPAS_PIEZAS_2026-12-03.html');
let publishedHtml = html;
const sheetManifest = path.join(folder,'laminas/manifest.json');
if (fs.existsSync(sheetManifest)) {
 const sheets = JSON.parse(fs.readFileSync(sheetManifest,'utf8')).laminas;
 if (sheets.some(s=>s.piezas.length>3) || new Set(sheets.flatMap(s=>s.piezas)).size!==9) throw Error('Revisar agrupación de láminas');
 const section = `<section id="laminas"><h2>Láminas · máximo tres elementos</h2><p>Tres láminas con tres piezas separadas en cada una. Compuestas con image_gen a partir de los conceptos individuales; sin rótulos ni montaje de los mecanismos. La escala de presentación permite ver cada pieza y no representa su tamaño relativo real.</p>${sheets.map(s=>`<figure style="margin:20px 0"><a href="${relative}laminas/${s.imagen}"><img style="display:block;width:100%;height:auto;background:#777" src="${relative}laminas/${s.imagen}" alt="${escape(s.id)}"></a><figcaption>${escape(s.piezas.map(p=>p.replace(/_v\d+\.png$/,'')).join(' · '))} · <a download href="${relative}laminas/${s.imagen}">Abrir PNG</a></figcaption></figure>`).join('')}<p><a href="${relative}laminas/manifest.json">Agrupaciones y prompts de las láminas</a></p></section>`;
 publishedHtml = html.replace('</header>','</header>'+section);
}
fs.writeFileSync(target,publishedHtml);
const saved=fs.readFileSync(target,'utf8');
const refs=[...saved.matchAll(/(?:src|href)="([^"]+)"/g)].map(m=>m[1]).filter(x=>!x.startsWith('#'));
const broken=[...new Set(refs)].filter(x=>!fs.existsSync(path.resolve(root,'docs',x)));
if(broken.length)throw Error(broken.join(', '));
console.log(JSON.stringify({piezas:data.piezas.length,referencias:[...new Set(refs)].length,enlaces_rotos:0}));
