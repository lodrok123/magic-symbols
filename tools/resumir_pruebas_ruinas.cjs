// Consolida la evidencia por sala y ruta. Las repeticiones corregidas sustituyen
// únicamente ese caso; se conserva el log concreto que demuestra cada resultado.
const fs = require('node:fs');
const path = require('node:path');
const raiz = path.resolve(__dirname, '..');
const carpeta = path.join(raiz, 'output/ruinas_30_2026-12-01');
const config = JSON.parse(fs.readFileSync(path.join(raiz,'mundo/datos_nivel/ruinas_alternativas.json'),'utf8'));
function casos(archivos) {
  const res = new Map();
  for (const archivo of archivos) {
    const texto = fs.readFileSync(path.join(carpeta,archivo),'utf8');
    for (const linea of texto.split(/\r?\n/)) {
      const m = linea.match(/^(OK|FALLO)\s+(rv\d+_\w+)\s+(\w+)\s+ancho\s+(\d+):\s*(.*)$/);
      if (m) res.set(m[2]+'/'+m[3], {ok:m[1]==='OK', log:archivo, nota:m[5]});
    }
  }
  return res;
}
const positivos = casos(['ala_A.log','ala_B.log','ala_C.log','puente.log','correcciones_B.log','correcciones_A2.log']);
const negativos = casos(['negativos_A.log','negativos_B.log','negativos_C.log','puente.log','correcciones_B.log','correcciones_A2.log']);
const resultado = {salas:config.total, salas_nuevas:21, soluciones:0, negativos:0, fallos:[], evidencia:[]};
for (const ala of config.alas) for (const sala of ala.salas) {
  for (let i=0;i<sala.soluciones.length;i++) {
    const letra = String.fromCharCode(65+i);
    const prueba = positivos.get(sala.id+'/'+letra);
    if (!prueba?.ok) resultado.fallos.push(sala.id+' '+letra+': '+(prueba?.nota || 'sin evidencia'));
    else resultado.soluciones++;
    resultado.evidencia.push({sala:sala.numero, id:sala.id, ruta:letra, nombre:sala.soluciones[i].nombre, ...prueba});
  }
  const negativo = negativos.get(sala.id+'/nada');
  if (!negativo?.ok) resultado.fallos.push(sala.id+' nada: '+(negativo?.nota || 'sin evidencia'));
  else resultado.negativos++;
  resultado.evidencia.push({sala:sala.numero, id:sala.id, ruta:'nada', ...negativo});
}
fs.writeFileSync(path.join(carpeta,'resumen_soluciones.json'),JSON.stringify(resultado,null,2)+'\n');
console.log(`${resultado.salas} salas; ${resultado.soluciones} soluciones y ${resultado.negativos} negativos comprobados; ${resultado.fallos.length} pendientes/fallos.`);
if (resultado.fallos.length) {console.log(resultado.fallos.join('\n')); process.exitCode = 1;}
