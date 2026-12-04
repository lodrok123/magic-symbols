const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '..');
const folder = 'conceptos_ruinas_2026-12-03';
const report = path.join(root, 'docs/ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html');
const escape = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));

function publicar() {
  const manifest = JSON.parse(fs.readFileSync(path.join(root,'docs',folder,'manifest.json'),'utf8'));
  let html = fs.readFileSync(report,'utf8');
  // Only replace our own marked blocks, preserving the original audit and concurrent edits.
  html = html.replace(/<!-- conceptos_ruinas_inicio -->[\s\S]*?<!-- conceptos_ruinas_fin -->/g,'');
  const top = `<!-- conceptos_ruinas_inicio --><section class="panel" id="conceptos-nuevos"><p class="tag">Actualización de color · 3/12/2026</p><h2>Conceptos con el color actual de las ruinas</h2><p>La captura aportada por Pablo sustituye las imágenes antiguas como referencia de color: <b>piedra gris desaturada con matiz violáceo, musgo oliva apagado y hierro casi negro</b>. La madera pasa a marrón grisáceo envejecido. Las previsualizaciones de assets de abajo sirven para comparar formas; su iluminación cálida no fija la paleta final.</p><p>Se han generado cinco conceptos: tres mecanismos nuevos —pinchos, mazo y prensa— y dos conjuntos que necesitan diseño de montaje —indicador de nivel y balsa—. Las placas, pilas, rejas, hielo y roca rodante ya disponen de candidatos; no requieren una imagen nueva para decidir su forma básica.</p><nav>${manifest.conceptos.map(c=>`<a href="#${c.id}">${escape(c.titulo)}</a>`).join('')}</nav><details><summary>Referencia de color actual aportada por Pablo</summary><img class="wide" src="${folder}/${manifest.referencia}" alt="Captura actual de ruinas: piedra gris, matiz violáceo y musgo oliva"></details><p class="note">Conceptos 2D, no modelos listos para el juego. La iluminación de presentación deja ver las piezas; el color se ha corregido respecto a la primera tanda cálida. Los pequeños suelos o estanques de las imágenes aportan contexto: no obligan a añadir plataformas o piscinas a los assets.</p><p><a href="${folder}/manifest.json">Prompts completos y procedencia · image_gen integrada</a></p></section><!-- conceptos_ruinas_fin -->`;
  const anchor = '<div class="stats">';
  if (!html.includes(anchor)) throw Error('No se encuentra la cabecera del informe');
  html = html.replace(anchor, top + anchor);
  for (const c of manifest.conceptos) {
    const marker = `<article id="${c.id}">`;
    const start = html.indexOf(marker);
    const insertion = html.indexOf('</header>',start) + '</header>'.length;
    if (start < 0 || insertion < start) throw Error(`Falta sección ${c.id}`);
    const src = `${folder}/${c.imagen}`;
    if (!fs.existsSync(path.join(root,'docs',src))) throw Error(src);
    const block = `<!-- conceptos_ruinas_inicio --><figure><a href="${src}"><img class="wide" src="${src}" alt="Concepto actualizado: ${escape(c.titulo)}"></a><figcaption><b>Concepto nuevo · 3/12/2026 · color revisado con la captura actual.</b> ${escape(c.estado)}</figcaption></figure><!-- conceptos_ruinas_fin -->`;
    html = html.slice(0,insertion) + block + html.slice(insertion);
  }
  html = html.replace('Capturas actuales de las salas y las trampas','Capturas históricas del 1/12: distribución y geometría, no referencia actual de color');
  html = html.replace('Compartir piedra clara, hierro oscuro y musgo moderado con el vestido de ruinas.','Compartir piedra gris con matiz violáceo, hierro casi negro y musgo oliva apagado con el vestido actual de ruinas.');
  fs.writeFileSync(report,html);
  const reread = fs.readFileSync(report,'utf8');
  const refs = [...reread.matchAll(/(?:src|href)="([^"]+)"/g)].map(m=>m[1]).filter(x=>!x.startsWith('#'));
  const broken = [...new Set(refs)].filter(x=>!fs.existsSync(path.resolve(root,'docs',x)));
  if (broken.length) throw Error(`Referencias rotas: ${broken.join(', ')}`);
  console.log(JSON.stringify({conceptos:manifest.conceptos.length,referencias_locales:[...new Set(refs)].length,enlaces_rotos:0,paleta_actual:reread.includes('musgo oliva apagado')}));
}
module.exports = {publicar};
if (require.main === module) publicar();
