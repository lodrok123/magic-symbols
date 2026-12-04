/* Datos originales para la adaptación experimental. No ajusta valores. */
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const raiz=path.resolve(__dirname,'..'),base=path.join(raiz,'referencias/norn_elementales');
const m=JSON.parse(fs.readFileSync(path.join(base,'manifest.json')));
if(m.commit!=='e057f26b961dcdab327f138689d92c53608f4272')throw Error('Commit inesperado');
const salida={};
for(const x of m.materiales.filter(x=>x.ruta.startsWith('Assets/_Project/Art/Elemental/'))){
 const bytes=fs.readFileSync(path.join(base,'originales',x.ruta));
 if(crypto.createHash('sha256').update(bytes).digest('hex')!==x.sha256)throw Error('Original alterado: '+x.ruta);
 salida[x.nombre.replace('.mat','')]={ruta:x.ruta,colores:x.colores,numeros:x.numeros};
}
fs.writeFileSync(path.join(raiz,'presentacion/elementos/norn/parametros.gd'),'extends RefCounted\n## Valores extraídos sin ajustar de los .mat originales, commit '+m.commit+'.\nconst MATERIALES: Dictionary = '+JSON.stringify(salida,null,'\t')+'\n');
console.log('Parámetros originales verificados: '+Object.keys(salida).length+' materiales.');
