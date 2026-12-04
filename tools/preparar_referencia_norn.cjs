/* Copia verificable de los originales: no convierte materiales Unity a Godot. */
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),cp=require('node:child_process');
const raiz=path.resolve(__dirname,'..'), repo=path.join(raiz,'output/referencias/norn-lost-spells');
const destino=path.join(raiz,'referencias/norn_elementales');
const commit='e057f26b961dcdab327f138689d92c53608f4272';
if(cp.execFileSync('git',['-C',repo,'rev-parse','HEAD'],{encoding:'utf8'}).trim()!==commit)throw Error('Commit inesperado');
function archivos(d){return fs.readdirSync(d,{withFileTypes:true}).flatMap(e=>e.isDirectory()?archivos(path.join(d,e.name)):[path.join(d,e.name)]);}
const relativo=p=>path.relative(repo,p).replaceAll('\\','/');
const metas=new Map();
for(const p of archivos(path.join(repo,'Assets')).filter(p=>p.endsWith('.meta'))){const g=fs.readFileSync(p,'utf8').match(/^guid: (\w+)/m);if(g)metas.set(g[1],relativo(p.slice(0,-5)));}
const elemental='Assets/_Project/Art/Elemental/';
const semillas=archivos(path.join(repo,elemental)).filter(p=>!p.endsWith('.meta')).map(relativo);
const pendientes=[...semillas,...archivos(path.join(repo,'Assets/_Project/Art/Shaders')).filter(p=>!p.endsWith('.meta')).map(relativo)];
const vistos=new Set(),faltan=new Set(),sinResolver=new Set(),datos=[];
while(pendientes.length){const p=pendientes.shift();if(vistos.has(p))continue;vistos.add(p);const local=path.join(repo,p);if(!fs.existsSync(local)){faltan.add(p);continue;}
 const contenido=fs.readFileSync(local),texto=contenido.toString('utf8');const deps=[];
 if(/\.(mat|prefab|asset|shadergraph|shader|hlsl|compute)$/.test(p)){
  for(const m of texto.matchAll(/guid:\s*([a-f0-9]{32})|"guid"\s*:\s*"([a-f0-9]{32})"/g)){
   const guid=m[1]||m[2];if(/^0{16}/.test(guid))continue;const ruta=metas.get(guid);deps.push({guid,ruta:ruta||null});if(ruta)pendientes.push(ruta);else sinResolver.add(guid);
  }
  for(const m of texto.matchAll(/#include\s+"([^"\n]+)"/g)){if(m[1].startsWith('Packages/')||m[1]==='UnityIndirect.cginc')continue;const ruta=path.posix.normalize(path.posix.join(path.posix.dirname(p),m[1]));pendientes.push(ruta);}
 }
 datos.push({ruta:p,sha256:crypto.createHash('sha256').update(contenido).digest('hex'),bytes:contenido.length,dependencias:deps});
}
fs.mkdirSync(destino,{recursive:true});fs.writeFileSync(path.join(destino,'.gdignore'),'');
fs.writeFileSync(path.join(destino,'pendientes.json'),JSON.stringify([...faltan],null,2));
if(faltan.size){console.log(JSON.stringify({descargar:[...faltan],guids_sin_resolver:[...sinResolver]},null,2));process.exit(2);}
for(const d of datos){for(const suf of ['', '.meta']){const p=path.join(repo,d.ruta+suf);if(!fs.existsSync(p))continue;const out=path.join(destino,'originales',d.ruta+suf);fs.mkdirSync(path.dirname(out),{recursive:true});fs.copyFileSync(p,out);}}
const materiales=datos.filter(d=>d.ruta.endsWith('.mat')).map(d=>{
 const texto=fs.readFileSync(path.join(repo,d.ruta),'utf8'), colores={},numeros={};
 for(const m of texto.matchAll(/- (_\w+): \{r: ([^,]+), g: ([^,]+), b: ([^,]+), a: ([^}]+)\}/g))colores[m[1]]=m.slice(2).map(Number);
 for(const m of texto.matchAll(/- (_\w+): (-?[\d.]+)\s*$/gm))numeros[m[1]]=Number(m[2]);
 return {...d,nombre:path.basename(d.ruta),colores,numeros,texto};
});
const prefabs=datos.filter(d=>d.ruta.startsWith(elemental)&&d.ruta.endsWith('.prefab')).map(d=>{
 const texto=fs.readFileSync(path.join(repo,d.ruta),'utf8');return {...d,nombre:path.basename(d.ruta),mallas:[...texto.matchAll(/m_Mesh: \{([^}]+)\}/g)].map(m=>m[1]),texto};
});
const casos=[
 ['Agua: volumen','2026-10-03-liquid-seam-performance/continuous-lab-bulk-tick30.png','Superficie continua generada por el sistema de líquidos.'],
 ['Baba naranja','2026-10-03-liquid-seam-performance/continuous-lab-sticky-tick30.png','Sticky: líquido naranja brillante. No es un enemigo ni una textura pintada.'],
 ['Veneno','2026-10-03-liquid-seam-performance/continuous-lab-poison-tick30.png','Misma familia de superficie con otros parámetros de material.'],
 ['Líquidos superpuestos','2026-10-03-liquid-seam-performance/continuous-lab-layered-tick30.png','Prueba de materiales líquidos en contacto.'],
 ['Agua: contacto con suelo','2026-10-03-liquid-seam-performance/continuous-lab-lake-contact-tick30.png','Referencia de borde, profundidad y brillo.'],
 ['Agua: capa fina','2026-10-03-liquid-seam-performance/continuous-lab-thin-cpu-tick30.png','Geometría fina sobre superficie.'],
 ['Unión de volúmenes','2026-10-03-liquid-seam-performance/continuous-lab-join60-tick30.png','Prueba de unión de superficies.'],
 ['Fuego cercano','2026-10-03-fire-unified-soft/fire-soft-preview-near-0.png','Captura de desarrollo del fuego en Unity.'],
 ['Fuego lejano','2026-10-03-fire-unified-soft/fire-soft-preview-forced-far-lod.png','Prueba forzada de representación lejana; no es una comparación cronometrada.'],
 ['Fuego en escena','2026-10-03-fire-unified-soft/fire-soft-stress-game.png','Prueba de desarrollo con varios emisores.'],
 ['Líquidos en el juego','2026-10-04-liquid-visibility/liquid-visibility-final-live-game.png','Vista original de contexto, sin adaptación a nuestro juego.']
];
const capturas=casos.map(([nombre,ruta,nota],i)=>{const origen='docs/superpowers/validation/'+ruta;const archivo=String(i+1).padStart(2,'0')+'.png';const p=path.join(repo,origen);const out=path.join(destino,'capturas',archivo);fs.mkdirSync(path.dirname(out),{recursive:true});fs.copyFileSync(p,out);return {nombre,origen,archivo,nota,sha256:crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex')};});
const texturas=datos.filter(d=>/\.(png|jpg|tga)$/.test(d.ruta));
const manifest={repositorio:'https://github.com/uuh8/Norn-The-Lost-Spells',commit,nota:'Originales sin modificar. Capturas históricas incluidas por Norn; no son renders nuevos del commit ni de Godot. Dependencias de Packages/Unity no se distribuyen aquí.',archivos:datos,materiales,prefabs,texturas,capturas,guids_sin_resolver:[...sinResolver]};
fs.writeFileSync(path.join(destino,'manifest.json'),JSON.stringify(manifest,null,2));
const plantilla=fs.readFileSync(path.join(__dirname,'referencia_norn_plantilla.html'),'utf8');
fs.writeFileSync(path.join(raiz,'docs/REFERENCIA_ORIGINAL_NORN_2026-12-02.html'),plantilla.replace('/* DATOS_NORN */',JSON.stringify(manifest).replaceAll('<','\\u003c')));
fs.writeFileSync(path.join(destino,'LEEME.txt'),`Originales de Norn, commit ${commit}.\nVer manifest.json para rutas, dependencias y SHA256.\nNo se han convertido a Godot ni se cargan en campaña.\nLas capturas son pruebas históricas de su repositorio.\nNo se incluye el runtime Unity ni Packages.\n`);
console.log(JSON.stringify({originales:datos.length,materiales:materiales.length,prefabs:prefabs.length,capturas:capturas.length,guids_sin_resolver:[...sinResolver]}));
