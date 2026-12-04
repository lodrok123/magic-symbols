/* Inventario de lectura: no modifica datos ni assets del juego.
 * Ejecutar desde cualquier carpeta: node tools/inventario_objetos.cjs
 * Las coincidencias de nombre y etiquetas son candidatos, nunca asignaciones.
 */
const fs = require('node:fs');
const path = require('node:path');
const raiz = path.resolve(__dirname, '..');
const salida = 'docs/inventario_objetos_2026-11-30';
const leer = p => fs.readFileSync(path.join(raiz, p), 'utf8').replace(/^\uFEFF/, '');
const existe = p => fs.existsSync(path.join(raiz, p));
function archivos(dir) {
  return fs.readdirSync(path.join(raiz, dir), {withFileTypes: true}).flatMap(e =>
    e.isDirectory() ? archivos(`${dir}/${e.name}`) : [`${dir}/${e.name}`]).sort();
}
const incidencias = [];
function tabla(nombre) {
  const p = `nucleo/datos/${nombre}.tsv`;
  const lineas = leer(p).split(/\r?\n/);
  const cabecera = lineas.shift().split('\t');
  return lineas.flatMap((s, i) => {
    if (!s.trim() || s.startsWith('#')) return [];
    const vals = s.split('\t');
    if (vals.length !== cabecera.length) incidencias.push({tipo:'columnas', id:p, detalle:`Línea ${i+2}: ${vals.length}/${cabecera.length}`});
    return [{...Object.fromEntries(cabecera.map((c,j)=>[c,vals[j] || ''])), linea:i+2}];
  });
}
const limpio = x => x && x !== '-' ? x : '';
const lista = x => limpio(x).split(',').filter(Boolean);
const unicos = xs => [...new Set(xs)].sort();
const contar = (xs, campo) => Object.fromEntries(unicos(xs.map(x=>x[campo])).map(c=>[c,xs.filter(x=>x[campo]===c).length]));
const objetos = tabla('objetos'), fuentes = tabla('fuentes'), recetas = tabla('recetas');
const mejoras = tabla('mejoras'), botin = tabla('botin_tablas'), reactivos = tabla('reactivos_mapa'), tiendas = tabla('tiendas');
const ids = new Set(objetos.map(x=>x.id)), mids = new Set(mejoras.map(x=>x.id));
for (const x of fuentes.concat(botin,tiendas)) if (limpio(x.objeto) && !ids.has(x.objeto) && x.objeto!=='nada') incidencias.push({tipo:'objeto no catalogado',id:x.objeto,detalle:JSON.stringify(x)});
for (const r of recetas) {
  const [tipo, dest] = r.da.split(':');
  if (!(tipo==='mejora' ? mids.has(dest) : ids.has(tipo))) incidencias.push({tipo:'salida de receta desconocida',id:r.id,detalle:r.da});
  if (limpio(r.ancla) && !ids.has(r.ancla)) incidencias.push({tipo:'ancla desconocida',id:r.id,detalle:r.ancla});
}
for (const x of objetos) if (objetos.filter(o=>o.id===x.id).length>1) incidencias.push({tipo:'id duplicado',id:x.id,detalle:'objetos.tsv'});
const arte = archivos('arte');
const modelos = arte.filter(p=>/\.(glb|gltf|obj|fbx|blend|tscn)$/i.test(p));
const porNombre = new Map();
for (const p of modelos) { const k=path.basename(p,path.extname(p)); if (!porNombre.has(k)) porNombre.set(k,[]); porNombre.get(k).push(p); }
// Grafo de referencias literales. No interpreta load() construido con cadenas, ni garantiza uso en partida.
const carpetas = ['arte','presentacion','escenas','mundo','objetos','nucleo','magia','jugador','enemigos'];
const refs = new Map();
for (const p of carpetas.flatMap(archivos).filter(p=>/\.(gd|tscn|tres|json)$/.test(p))) {
  for (const m of leer(p).matchAll(/res:\/\/([^"'\s)\]]+\.(?:glb|gltf|obj|fbx|blend|tscn|tres))/g)) {
    if (!refs.has(m[1])) refs.set(m[1],new Set()); refs.get(m[1]).add(p);
  }
}
const fuenteTexto = f => `${f.de} → ${f.via} → ${f.objeto} [${f.fuente}; zona=${f.zona}; condición=${f.condicion}; prob=${f.prob}; cantidad=${f.min}..${f.max}]`;
const fichas = objetos.map(o => {
  const etiquetas=lista(o.etiquetas), ff=fuentes.filter(f=>f.objeto===o.id);
  const porEtiquetas=recetas.filter(r=>lista(r.requiere).some(q=>etiquetas.includes(q.split('>=')[0])));
  const anclas=recetas.filter(r=>r.ancla===o.id);
  const produce=recetas.filter(r=>r.da.split(':')[0]===o.id);
  const rutas=porNombre.get(o.modelo)||[];
  return {...o, icono:existe(`arte/iconos/${o.id}.png`)?`arte/iconos/${o.id}.png`:'',
    escenas_modelo:rutas.join(' | '), resolucion_modelo:rutas.length?'Coincidencia exacta de nombre; comprobar enlace efectivo':limpio(o.modelo)?'Sin archivo homónimo; puede ser alias, biblioteca o dibujo por código':'Sin modelo declarado; revisar representación por código/equipo',
    fuentes_declaradas:ff.map(fuenteTexto).join(' | '), tablas_botin:unicos(botin.filter(b=>b.objeto===o.id).map(b=>b.tabla)).join(' | '),
    tiendas:tiendas.filter(t=>t.objeto===o.id).map(t=>`${t.tienda}: ${t.precio} oro, stock ${t.existencias}, ${t.se_desbloquea}`).join(' | '),
    recetas_producen:produce.map(r=>r.id).join(' | '), ancla_en:anclas.map(r=>r.id).join(' | '),
    recetas_etiquetas_candidatas:porEtiquetas.map(r=>r.id).join(' | '),
    mejoras_candidatas:unicos(porEtiquetas.concat(anclas).filter(r=>r.da.startsWith('mejora:')).map(r=>r.da.slice(7))).join(' | '),
    asignacion_futura:'Pendiente de diseño'};
});
function familia(p) {
  const n=path.basename(p).toLowerCase();
  if (/(?:anim|clips|skeleton)/.test(n)) return 'animación/personaje';
  if (/(?:cofre|chest|arcon|barril|barrel|caja|crate|jarr|jar_|pot_|anfora)/.test(n)) return 'contenedor';
  if (/(?:cristal|crystal|geoda|mineral|veta|gem)/.test(n)) return 'mineral/cristal';
  if (/(?:seta|mushroom|fung|hongo)/.test(n)) return 'hongo';
  if (/(?:flor|flower|baya|berry|herb|lavanda|helecho|fern|musgo|moss|alga|plant|root|raiz)/.test(n)) return 'planta/ingrediente potencial';
  if (/(?:ropa|tunica|capucha|capa_|helmet|armor|sword|shield|espada|arco|escudo)/.test(n)) return 'equipo/ornamento';
  if (/(?:pocion|potion|frasco|tintero|savia|glifo|runa|libro|book|scroll|amuleto)/.test(n)) return 'magia/recipiente';
  if (/(?:colmena|nido|nest|web|telarana|panal|pluma)/.test(n)) return 'recurso animal';
  return 'escenario/otro';
}
let anteriores=new Set();
if(existe('output/revision_assets/inventario_3d.csv')) anteriores=new Set(leer('output/revision_assets/inventario_3d.csv').split(/\r?\n/).slice(1).map(l=>l.split(';')[0].replace(/^"|"$/g,'')));
const assets=modelos.map(p=>({ruta:p,pack:p.split('/')[1],tipo:path.extname(p).slice(1),familia_orientativa:familia(p),
  capa:p.endsWith('.tscn')?'escena preparada':p.endsWith('.blend')?'fuente editable':'modelo/fuente 3D',
  bytes:fs.statSync(path.join(raiz,p)).size,comparacion_24_11:anteriores.has(p)?'ruta presente en inventario anterior':'ruta no presente en inventario anterior',
  referencias_literales:[...(refs.get(p)||[])].join(' | '),
  objetos_por_nombre:fichas.filter(o=>limpio(o.modelo) && path.basename(p,path.extname(p))===o.modelo).map(o=>o.id).join(' | '),
  asignacion_futura:'Pendiente; la familia inferida por nombre no implica comportamiento'}));
const piezas=arte.filter(p=>p.startsWith('arte/piezas/')&&p.endsWith('.tscn')).map(p=> {
  const txt=leer(p), id=path.basename(p,'.tscn');
  const ff=fuentes.filter(f=>f.de===id);
  return {id,ruta:p,familia_orientativa:familia(p),metadatos:[...txt.matchAll(/metadata\/(\w+) = ([^\r\n]+)/g)].map(m=>`${m[1]}=${m[2]}`).join(' | '),
    reglas_declaradas:reactivos.filter(r=>r.pieza.split('|').includes(id)).map(r=>`${r.llega}: ${r.hace} → ${r.botin} [estado TSV=${r.estado}]`).join(' | '),
    fuentes_declaradas:ff.map(fuenteTexto).join(' | '),
    objetos_por_modelo:fichas.filter(o=>o.modelo===id).map(o=>o.id).join(' | '),
    referencias_literales:[...(refs.get(p)||[])].join(' | ')};
});
const sinIcono=fichas.filter(o=>!o.icono), sinVia=fichas.filter(o=>!o.fuentes_declaradas&&!o.tablas_botin&&!o.tiendas&&!o.recetas_producen);
const resumen={fecha:'2026-11-30',objetos:objetos.length,categorias:contar(objetos,'categoria'),fuentes:fuentes.length,recetas:recetas.length,mejoras:mejoras.length,
  tablas_botin:unicos(botin.map(b=>b.tabla)).length,filas_botin:botin.length,reglas_reactivos:reactivos.length,filas_tiendas:tiendas.length,
  archivos_3d:assets.length,por_pack:contar(assets,'pack'),por_tipo:contar(assets,'tipo'),piezas_propias:piezas.length,
  rutas_ausentes_en_inventario_anterior:assets.filter(a=>!anteriores.has(a.ruta)).length,sin_icono:sinIcono.map(o=>o.id),sin_via_en_tablas:sinVia.map(o=>o.id),incidencias};
fs.mkdirSync(path.join(raiz,salida),{recursive:true});
function guardarTSV(nombre, rows) {
  const ks=Object.keys(rows[0]||{id:''});
  fs.writeFileSync(path.join(raiz,salida,nombre),[ks.join('\t'),...rows.map(r=>ks.map(k=>String(r[k]??'').replace(/[\t\r\n]/g,' ')).join('\t'))].join('\n')+'\n','utf8');
}
guardarTSV('objetos.tsv',fichas); guardarTSV('assets_3d.tsv',assets); guardarTSV('piezas_mundo.tsv',piezas);
guardarTSV('fuentes.tsv',fuentes); guardarTSV('recetas.tsv',recetas); guardarTSV('mejoras.tsv',mejoras); guardarTSV('reactivos_declarados.tsv',reactivos);
fs.writeFileSync(path.join(raiz,salida,'resumen.json'),JSON.stringify(resumen,null,2)+'\n');
const esc=x=>String(x??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function htmlTabla(rows,campos){return `<div class="scroll"><table><thead><tr>${campos.map(c=>`<th>${esc(c)}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${campos.map(c=>`<td>${esc(r[c])}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;}
const familias=[
 ['Hongos','Seta + fuego/agua/hielo/rayo/viento; pulso y segunda transformación resonante.','vital, calor, agua, frío, eléctrico, viento, resonancia','objetos/recolectable_3d.gd; fuentes.tsv'],
 ['Flores, bayas, lavanda, helechos, raíces y algas','Recogida y transformación según la fila de fuente; misma especie visual puede dar varios ingredientes.','curas, tinta, protección, síntesis por etiquetas','nucleo/objetos.gd; objetos/recolectable_3d.gd'],
 ['Árboles, madera y resina','Sacudir, quemar y recoger son funciones de componentes; un árbol de Pure Nature necesita ese enlace.','corteza, resina, carbón; tierra/calor/protección','objetos/objetos_3d.gd; reactivos_mapa.tsv'],
 ['Colmena, nido y telaraña','Viento en colmena/nido; hielo permite recoger seda; el fuego puede destruir el recurso.','panal, pluma, seda; cebo y protección','objetos/colmena_3d.gd; objetos/nido_3d.gd; objetos/objetos_3d.gd'],
 ['Cristal, veta y geoda','Extracción por golpe/tierra/pulso y carga elemental, según el controlador.','mineral, esquirla, polvo; resonancia/tinta/tierra','objetos/mineral_pulso.gd; objetos/geoda_pulso_3d.gd; objetos/veta_pulso_3d.gd'],
 ['Lava y roca enfriada','Agua permite basalto; hielo permite obsidiana.','ingredientes de tierra/frío/calor','objetos/lava_3d.gd; objetos/recolectable_3d.gd'],
 ['Cajas, ánforas, jarrones y barriles','Contenedor rompible, barril abrible y barril explosivo tienen funciones diferentes; la apariencia sola no las asigna.','soporte de botín, sin mejora inherente','objetos/rompible_3d.gd; objetos/barril_3d.gd; objetos/interaccion_blender_3d.gd'],
 ['Cofres','El contenido se asigna por datos del puzle/tabla. El cofre es la entrega de la recompensa.','hitos, secretos, llaves y piezas de mejora','objetos/cofre_magico.gd; escenas/puzle.gd; nucleo/botin.gd'],
 ['Brasero, fogata, molino, tótem y tinaja','Fuentes elementales y mecanismos; no son ingredientes por tener un modelo.','pruebas que justifican una recompensa posterior','objetos/objetos_3d.gd; objetos/molino_3d.gd; escenas/puzle.gd'],
 ['Placas, botones, compuertas, puentes y vagoneta','Peso, activación, paso y transporte.','acceso o resolución de puzle','objetos/pulsador_3d.gd; objetos/compuerta_3d.gd; objetos/vagoneta_3d.gd'],
 ['Ropa y atuendos','Prendas con ranura/efectos; atuendo agrupa prendas. No sumar ambos como premios distintos sin intención.','aspecto, defensa e inmunidades declaradas','nucleo/atuendos.gd; arte/modelos/ropa.json; objetos.tsv'],
 ['Savia, tintero, frasco, engarce y hoja','Piezas aplicadas al recoger: 3 savias / 3 fragmentos de tintero; las otras requieren 1.','vida, tinta máxima, reserva, huecos y páginas','nucleo/estado.gd:_pieza_al_coger; nucleo/mejoras.gd'],
 ['Consumibles, pigmentos y lanzables','Tres usos distintos: beber/activar, aplicar pigmento y lanzar.','supervivencia, estados y herramientas temporales','nucleo/consumibles.gd; nucleo/lanzables.gd; objetos.tsv'],
 ['Pure Nature, Stylescape, Lost Cave, SH y Provençal','Bibliotecas de escenario y atrezo; cada modelo requiere clasificación y conexión antes de ser recurso.','candidatos futuros, pendientes de diseño','assets_3d.tsv; piezas_mundo.tsv']
].map(([familia,logica,afinidad,evidencia])=>({familia,logica,afinidad,evidencia}));
const html=`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Inventario de objetos · 30/11/2026</title>
<style>body{font:16px/1.55 system-ui;margin:0;background:#111720;color:#e6edf5}main{max-width:1500px;margin:auto;padding:30px}h1,h2{color:#a9d8bd}a{color:#98caff}p{max-width:1050px}nav,article{padding:18px;background:#1c2633;border-radius:10px;margin:16px 0}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(330px,1fr));gap:12px}.grid article{margin:0}img{width:64px;height:64px;object-fit:contain;float:right}.scroll{overflow:auto;max-height:640px}table{border-collapse:collapse;width:100%;font-size:13px}td,th{padding:9px;border:1px solid #384558;vertical-align:top;min-width:105px;overflow-wrap:anywhere}th{position:sticky;top:0;background:#24374a}input{width:95%;padding:12px;background:#202e40;color:white;border:1px solid #718298;border-radius:6px}small{color:#b6c2d1}code{color:#e8c98f}</style><main>
<h1>Objetos, assets y lógica para futuras recompensas</h1><p>Inventario del disco y del código · 30 de noviembre de 2026. Esta revisión prepara el diseño: las afinidades son candidatas y no asignan recompensas, estadísticas ni probabilidades nuevas.</p>
<nav><a href="#objetos">106 objetos</a> · <a href="#logica">Lógica por familia</a> · <a href="#assets">Bibliotecas 3D</a> · <a href="#mejoras">Mejoras</a> · <a href="#huecos">Pendientes</a><p>Descargas: <a href="inventario_objetos_2026-11-30/objetos.tsv">Objetos y relaciones</a> · <a href="inventario_objetos_2026-11-30/assets_3d.tsv">Todos los archivos 3D</a> · <a href="inventario_objetos_2026-11-30/piezas_mundo.tsv">Piezas del mundo</a> · <a href="inventario_objetos_2026-11-30/recetas.tsv">Recetas</a> · <a href="inventario_objetos_2026-11-30/resumen.json">Resumen verificable</a></p></nav>
<h2>Qué se ha contado</h2><p><b>${objetos.length} objetos de bolsa</b>, ${fuentes.length} fuentes declaradas, ${recetas.length} recetas, ${mejoras.length} mejoras y ${resumen.tablas_botin} tablas de botín (${botin.length} filas). <b>${assets.length} archivos 3D</b> en arte/, incluidos ${piezas.length} escenarios propios de arte/piezas/. Un archivo no equivale a un objeto: un GLB, su escena TSCN, sus versiones de trabajo y una variante optimizada pueden representar la misma pieza.</p>
<p>${resumen.rutas_ausentes_en_inventario_anterior} rutas 3D no figuran en el inventario del 24/11. Esto incluye bibliotecas que aquel barrido pudo omitir; no significa que todos sean assets creados desde entonces. La tabla conserva esa comparación por ruta, sin inferir antigüedad a partir de fechas del sistema.</p>
${htmlTabla(Object.entries(resumen.categorias).map(([categoria,cantidad])=>({categoria,cantidad})),['categoria','cantidad'])}
<h2 id="logica">Lógica que puede orientar el diseño</h2><p>La conexión útil es <b>objeto del mundo → acción/reacción → recurso → etiquetas y potencia → uso/mejora</b>. El aspecto visual aporta la identidad; la función necesita datos y controlador. Estas familias resumen el código inspeccionado; la ficha de cada objeto conserva sus fuentes y recetas concretas.</p>${htmlTabla(familias,['familia','logica','afinidad','evidencia'])}
<h2 id="objetos">Catálogo de objetos de bolsa</h2><p>Buscar por nombre, zona, elemento, modelo o receta. «Recetas por etiquetas» significa que el ingrediente aporta al menos una etiqueta, no que baste por sí solo ni que sea obligatorio. La columna estado viene del TSV y conserva valores históricos como nuevo: no demuestra que falte implementación.</p><input id="buscar" placeholder="Buscar en las 106 fichas…" aria-label="Buscar objetos"><p id="cuenta"></p><div class="grid" id="fichas">${fichas.map(o=>`<article>${o.icono?`<img loading="lazy" src="../${esc(o.icono)}" alt="${esc(o.nombre)}">`:''}<h3>${esc(o.nombre)} <small>· ${esc(o.id)}</small></h3><p>${esc(o.desc)}</p><p>${esc(o.categoria)} · ${esc(o.calidad)} · ${esc(o.uso)} · zona: ${esc(o.zona)}<br>Etiquetas: <b>${esc(o.etiquetas)}</b> · potencia ${esc(o.potencia)}<br>Efecto: ${esc(o.efecto)}</p><details><summary>Fuentes, representación y usos</summary><p>Modelo declarado: ${esc(o.modelo)}<br>${esc(o.resolucion_modelo)}<br>${esc(o.escenas_modelo)}</p><p>Fuentes: ${esc(o.fuentes_declaradas||'Sin fila en fuentes.tsv')}<br>Botín: ${esc(o.tablas_botin||'—')}<br>Tiendas: ${esc(o.tiendas||'—')}<br>Recetas que lo producen: ${esc(o.recetas_producen||'—')}</p><p>Ancla obligatoria en: ${esc(o.ancla_en||'—')}<br>Recetas por etiquetas: ${esc(o.recetas_etiquetas_candidatas||'—')}<br>Mejoras compatibles por etiquetas/ancla: ${esc(o.mejoras_candidatas||'—')}</p><small>objetos.tsv:${o.linea} · estado de la tabla: ${esc(o.estado)} · asignación futura pendiente</small></details></article>`).join('')}</div>
<h2 id="assets">Bibliotecas y variantes 3D</h2>${htmlTabla(Object.entries(resumen.por_pack).map(([pack,archivos_3d])=>({pack,archivos_3d,escenas_tscn:assets.filter(a=>a.pack===pack&&a.tipo==='tscn').length})),['pack','archivos_3d','escenas_tscn'])}<p>El listado completo incluye modelos, escenas y fuentes editables; las familias se infieren del nombre y requieren revisión visual. Una referencia literal demuestra un enlace de archivo, no que el asset aparezca en la ruta jugable. No se han renderizado de nuevo todas las bibliotecas ni se ha comprobado la alcanzabilidad de cada premio.</p><p>Referencias visuales anteriores: <a href="REVISION_ASSETS_2026-11-24.html">revisión renderizada del 24/11</a> · <a href="REVISION_ASSETS_CUEVA_RUINAS_2026-11-27.md">muestrarios de cueva y ruinas del 27/11</a> · <a href="INVENTARIO_ATREZO_SH.md">atrezo SH</a>. Los estados de aquellas revisiones no sustituyen este recuento del disco.</p><input id="buscarAssets" placeholder="Buscar asset, pack, familia o referencia…" aria-label="Buscar assets">${htmlTabla(assets,['ruta','familia_orientativa','capa','comparacion_24_11','objetos_por_nombre','referencias_literales'])}
<h2 id="mejoras">Mejoras existentes y límites declarados</h2>${htmlTabla(mejoras,['id','nombre','tope','por_nivel','campo','nota'])}<p>Las cinco piezas de mejora se tramitan en Estado._pieza_al_coger. Las recetas de síntesis usan etiquetas y anclas; no confundir una receta compatible con un vínculo exclusivo. La mejora paginas necesita revisar su alcance visible: el lanzador aún limita la selección con PAGES. Las cifras aquí son las existentes, no una propuesta de balance.</p>
<h2 id="huecos">Huecos y precauciones concretas para la siguiente fase</h2><ul><li>${sinIcono.length} objetos sin PNG propio en arte/iconos/: ${esc(sinIcono.map(o=>o.id).join(', '))}. Pueden dibujarse por código; no se consideran automáticamente invisibles.</li><li>${sinVia.length} objetos sin vía en las tablas de fuentes, botín, tiendas o salidas de receta: ${esc(sinVia.map(o=>o.id).join(', '))}. Algunos se entregan directamente por mapas o código; esta lista no afirma que sean inaccesibles.</li><li>Los modelos declarados son identificadores, no rutas. Un nombre sin archivo homónimo puede resolverse por alias, biblioteca o dibujo por código. El TSV conserva las coincidencias sin presentarlas como resolución definitiva.</li><li>Las reglas de reactivos_mapa.tsv conservan estados históricos. El comportamiento vigente se debe confirmar en el controlador; la tabla se adjunta como declaración, no como auditoría de implementación.</li><li>Los packs nuevos amplían sobre todo el escenario. Antes de repartir premios conviene elegir una identidad por recurso y decidir qué variantes comparten función; evitar fabricar un ingrediente distinto por cada color de cristal o modelo de seta.</li><li>Para cada recompensa futura faltará fijar: fuente y acción, resultado, relación con mejora, cantidad/rareza, primera aparición y límite de repetición. No se han creado asignaciones nuevas.</li></ul><p>Validación estática: ${incidencias.length} incidencias de formato/identificadores detectadas. Detalle en resumen.json. No se ha ejecutado el juego: el trabajo modifica únicamente el generador y la documentación.</p>
<p>Fuentes: nucleo/datos/*.tsv; nucleo/objetos.gd, estado.gd, mejoras.gd, sintesis.gd, botin.gd, consumibles.gd y atuendos.gd; controladores de objetos/; escenas en arte/; inventario previo output/revision_assets/inventario_3d.csv. Regenerar: <code>node tools/inventario_objetos.cjs</code>.</p>
<script>function filtrar(input, selector, contador){let el=document.getElementById(input);function f(){let q=el.value.toLocaleLowerCase('es'),n=0;document.querySelectorAll(selector).forEach(a=>{let ok=a.textContent.toLocaleLowerCase('es').includes(q);a.hidden=!ok;if(ok)n++});if(contador)document.getElementById(contador).textContent=n+' objetos visibles'}el.addEventListener('input',f);f()}filtrar('buscar','#fichas article','cuenta');filtrar('buscarAssets','#assets ~ .scroll:last-of-type tbody tr');</script></main></html>`;
// Identificador explícito: el filtro de assets no debe alcanzar la tabla de mejoras.
const corregido=html.replace(htmlTabla(assets,['ruta','familia_orientativa','capa','comparacion_24_11','objetos_por_nombre','referencias_literales']),htmlTabla(assets,['ruta','familia_orientativa','capa','comparacion_24_11','objetos_por_nombre','referencias_literales']).replace('<table>','<table id="tablaAssets">')).replace("'#assets ~ .scroll:last-of-type tbody tr'","'#tablaAssets tbody tr'");
fs.writeFileSync(path.join(raiz,'docs/INVENTARIO_OBJETOS_2026-11-30.html'),corregido);
console.log(JSON.stringify(resumen,null,2));
