/* Veinte mapas de concepto independientes. Datos y planos antes que código de campaña.
   Regenerar: node herramientas/disenar_puzles_concepto.cjs
   Solo escribe los archivos de esta colección; nunca modifica mapas anteriores. */
const fs = require('fs');
const path = require('path');
const raiz = path.resolve(__dirname, '..');
const conceptos = [];
function guardar(rel, texto) {
  const destino = path.resolve(raiz, rel);
  if (!destino.startsWith(raiz + path.sep)) throw Error('Fuera del proyecto');
  fs.mkdirSync(path.dirname(destino), {recursive:true});
  if (!fs.existsSync(destino) || fs.readFileSync(destino,'utf8') !== texto) fs.writeFileSync(destino,texto,'utf8');
}
function nuevo(n, titulo, verbo, objetivo, pista, desarrollo='Composición de piezas existentes') {
  const c={n,titulo,verbo,objetivo,pista,desarrollo,ancho:21,alto:19,inicio:[10,16],premio:[10,3],
    filas:Array.from({length:19},(_,y)=>Array.from({length:21},(_,x)=>x<2||x>18||y<2||y>16?'#':'.')),
    piezas:[],extras:[],marcas:[],datos:{}};
  c.rect=(x0,y0,x1,y1,t='#')=>{for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++)c.filas[y][x]=t;};
  c.pieza=(id,tipo,x,y,param='')=>{c.piezas.push({id,tipo,x,y,param});return id;};
  c.extra=(id,tipo,x,y,texto='',params={})=>{c.extras.push({id,tipo,celda:[x,y],texto,...params});};
  c.marca=(x,y,texto)=>c.marcas.push({celda:[x,y],texto});
  c.rect(2,5,18,5);c.rect(10,5,10,5,'.');
  c.pieza('salida','puerta',10,5,'modelo=reja');
  conceptos.push(c);return c;
}
let c;
c=nuevo(1,'El circuito que se borra','Conectar y aislar','Lleva un pulso al receptor sin despertar la geoda.','Moja la pila seca del camino largo y seca la pila del ramal de la geoda. Después golpea el cristal o usa tu pulso.','Nexos, vetas y pulso nativos; comprobación local del ramal peligroso');
c.pieza('origen','cristal',4,11,'cada=0 alcance=20');
c.pieza('red','veta',5,11,'celdas=5,11..8,11+10,11..15,11+11,10+11,8');
c.pieza('enlace','nexo',9,11);c.pieza('ramal','nexo',11,9);
c.pieza('riesgo','geoda',11,7);c.pieza('receptor','receptor',16,11,'elemento=fuego');
c.rect(15,9,18,9);c.rect(15,13,18,13);c.rect(18,9,18,13);
c.marca(9,12,'Pila seca');c.marca(12,9,'Ramal húmedo');c.marca(4,12,'Cristal');

c=nuevo(2,'La esclusa','Trasvasar y recorrer','Visita los fondos secos de las dos cámaras.','Activa la válvula con E o con magia. Pasa el agua de una cámara a otra, baja a la vacía y cambia el sentido.','Válvula de trasvase experimental: conserva el volumen retirado');
c.rect(3,8,7,12,'c');c.rect(13,8,17,12,'c');
c.pieza('vaso_a','cuenca',3,8,'celdas=3,8..7,12 nivel=0.70 estable=si');
c.pieza('vaso_b','cuenca',13,8,'celdas=13,8..17,12 nivel=0.02 estable=si');
c.extra('valvula','valvula',10,10,'Trasvase');c.marca(5,10,'A');c.marca(15,10,'B');
c.datos={a:[3,8,7,12],b:[13,8,17,12],visitas:[[5,10],[15,10]]};

c=nuevo(3,'El nivel justo','Dosificar','Mantén el agua entre las dos marcas para abrir la reja.','Riega la pila para llenar. Si te pasas, evapora con fuego directamente en el vaso.','Detector de banda y fuente nativos; ventana de salida local');
c.rect(8,9,10,9,'c');c.pieza('vaso','cuenca',8,9,'celdas=8,9..10,9 estable=si');
c.pieza('fuente','manantial',8,9,'caudal=4 volumen=0 inicia=no rampa=no');
c.pieza('riego','pulsador',6,11,'modo=agua rearme=1');
c.pieza('marca','nivel',9,9,'objetivo=0.40 banda=0.08');
c.piezas.push({regla:'; puzle llena cuando=riego.pulsado hace=fuente.abrir_cauce(4,12)'});
c.marca(9,10,'Banda 0,32–0,48');

c=nuevo(4,'Inundar el peligro','Inundar y desaguar','Sumerge las trampas, abre el desagüe de la otra orilla y vuelve.','El agua de la pila alimenta el canal. Con suficiente profundidad, los dragones quedan ahogados. La válvula está al norte.','Reacción experimental: el agua profunda apaga las trampas hasta vaciarse');
c.rect(2,9,18,10,'c');c.pieza('canal','cuenca',2,9,'celdas=2,9..18,10 estable=si');
c.pieza('dragon_a','trampa_dragon',1,9,'mira=e ciclo=90,1 alcance=18');
c.pieza('dragon_b','trampa_dragon',19,10,'mira=o ciclo=90,1 alcance=18');
c.extra('llenar','pila',8,14,'Alimentación');c.extra('vaciar','valvula',14,7,'Desagüe');
c.datos={canal:[2,9,18,10]};

c=nuevo(5,'La planta que necesitas conservar','Cultivar o quemar','Cruza la instalación vegetal y alcanza el jardín del norte.','El agua hace crecer el paso derecho; el fuego despeja el sendero izquierdo. Puedes volver a regar para recuperar el puente.','Vegetación reversible experimental; puente y obstáculo locales');
c.rect(2,10,18,10);c.rect(5,10,5,10,'.');c.pieza('zarza','puerta',5,10,'modelo=reja');
c.rect(14,9,16,11,' ');c.rect(15,8,15,8,'.');
c.extra('planta','planta',12,13,'Raíz viva');
c.rect(4,7,12,7);c.rect(4,8,4,9);c.rect(8,8,8,9);
c.datos={puente:[[15,11],[15,10],[15,9]]};c.marca(5,12,'Sendero bajo');c.marca(16,12,'Paso vegetal');

c=nuevo(6,'El muro mal puesto','Proteger dejando espacio','Activa el pulsador del norte y llega a la salida.','Pon el muro en el tiro del dragón, dejando sitio para rodearlo y disparar al pulsador. También puedes buscar una ventana con agua.');
c.pieza('dragon','trampa_dragon',1,10,'mira=e ciclo=90,1 alcance=18');
c.rect(8,7,8,9);c.rect(12,7,12,9);c.pieza('boton','pulsador',15,8,'modo=magia rearme=2');
c.marca(10,12,'El muro también tapa tu tiro');

c=nuevo(7,'Construir para poder apuntar','Construir y posicionarse','Alcanza el saliente central y activa el puente definitivo.','Tierra + suelo + flecha tiende un tramo desde el borde. Desde el saliente puedes regar el mecanismo lateral.','Suelo nativo y puente definitivo local');
c.rect(2,9,18,11,' ');c.rect(10,10,10,10,'.');c.rect(12,10,13,10,'.');
c.rect(11,10,11,10,'b'); // Pasarela vieja: el motor corta los disparos sobre casillas de vacío.
c.pieza('riego','pulsador',12,10,'modo=agua rearme=1');
c.rect(11,12,18,13);c.rect(2,12,8,13);c.datos={puente:[[5,9],[5,10],[5,11]]};
c.rect(5,12,5,13,'.');
c.marca(10,12,'Borde de lanzamiento');c.marca(10,10,'Saliente');

c=nuevo(8,'Un haz demasiado largo','Ajustar longitud y posición','Moja las dos pilas a la vez sin alcanzar la tercera.','Las dos primeras pilas deben coincidir en una ventana de 0,35 s. La tercera desarma el circuito. Ajusta la longitud de tu línea.','Pilas de prueba experimentales; simultaneidad comprobada en impactos reales');
c.extra('a','pila',7,10,'I');c.extra('b','pila',9,10,'II');c.extra('exceso','pila',12,10,'Desagüe', {color:'rojo'});
c.rect(6,8,13,8);c.rect(6,12,13,12);c.marca(4,10,'Eje de riego');

c=nuevo(9,'El refugio de dos caras','Rodear la protección','Visita los dos descansillos y sal de la galería.','Usa las caras del pilar para protegerte de cada dirección. Puedes añadir muros o apagar temporalmente un tirador.');
c.rect(9,9,11,11);c.pieza('este','trampa_flechas',1,8,'mira=e cada=1 alcance=18 elemento=ninguno');
c.pieza('norte','trampa_flechas',14,17,'mira=n cada=1 alcance=13 elemento=ninguno');
c.pieza('pa','pulsador',6,7,'modo=presencia');c.pieza('pb','pulsador',16,12,'modo=presencia');
c.marca(6,7,'Descansillo A');c.marca(16,12,'Descansillo B');

c=nuevo(10,'Cerrar el camino al perseguidor','Desviar y ganar distancia','Activa el mecanismo dejando al perseguidor a distancia.','El anillo alrededor del pilar permite separarte de él. Un muro en un corredor cambia el recorrido disponible.','Perseguidor nativo; distancia al mecanismo medida en el prototipo');
c.rect(8,8,12,12);c.pieza('perseguidor','goblin_escudo',10,7);c.pieza('boton','pulsador',17,7,'modo=magia rearme=1');
c.marca(17,8,'Activa con el perseguidor lejos');

c=nuevo(11,'El barril con trayecto','Transportar y detonar','Lleva la pólvora hasta el muro y abre el paso.','Recoge el barril pequeño, llévalo por el recodo, déjalo junto al muro y enciéndelo desde fuera del radio. R repone la pólvora.');
c.rect(8,8,12,8);c.rect(8,9,8,13);c.rect(12,9,12,13);
c.rect(10,8,10,8,'.');c.pieza('muro','muro',10,8,'golpes=3');
c.pieza('barril','barril',5,14,'tam=pequeno');c.marca(10,10,'Zona de voladura');

c=nuevo(12,'La roca itinerante','Proteger y reutilizar','Visita la cámara norte y lleva después la roca a la placa.','La roca puede cortar el chorro. Después necesitas retirarla del tiro y empujarla a la placa de peso 2.');
c.pieza('dragon','trampa_dragon',1,10,'mira=e ciclo=90,1 alcance=18');
c.pieza('roca','roca_empujable',4,13,'tam=mediana');c.pieza('placa','pulsador',14,12,'modo=presencia peso=2');
c.pieza('visita','pulsador',4,7,'modo=presencia');c.marca(4,11,'Protección');

c=nuevo(13,'El relevo de pesos','Sustituir y transportar','Sostén la primera reja y lleva la roca a la segunda placa.','La placa sur pide peso 1; la norte pide peso 2. La tierra puede sustituir la roca en la primera, pero no basta en la segunda.');
c.rect(2,10,18,10);c.rect(10,10,10,10,'.');c.pieza('relevo','puerta',10,10,'modelo=reja');
c.pieza('roca','roca_empujable',10,12,'tam=mediana');c.pieza('pa','pulsador',10,12,'modo=presencia peso=1');
c.pieza('pb','pulsador',10,7,'modo=presencia peso=2');

c=nuevo(14,'El tapón que quieres recuperar','Preparar antes de retirar','Vacía la cámara y recupera la roca para la placa de salida.','Mientras la roca esté en la boca, no entra agua. Abre primero el desagüe alternativo desde la cámara, luego lleva la roca a la placa.','Acoplamiento experimental entre roca y entrada de agua');
c.rect(3,8,7,11,'c');c.pieza('vaso','cuenca',3,8,'celdas=3,8..7,11 estable=si');
c.pieza('roca','roca_empujable',5,12,'tam=mediana');c.extra('desague','valvula',5,9,'Desagüe alternativo');
c.pieza('placa','pulsador',15,9,'modo=presencia peso=2');c.datos={vaso:[3,8,7,11],tapon:[5,12]};
c.marca(5,13,'Boca de alimentación');

c=nuevo(15,'La mecha que da tiempo','Elegir un recorrido temporal','Haz llegar el fuego al terminal mientras ocupas el descansillo.','Moja la conexión del camino corto. Prende el inicio y usa el tiempo del camino largo para llegar al descansillo. R prepara otro intento.','Propagación experimental visible, casilla a casilla; no es un temporizador invisible');
const corto=[[10,13],[10,12],[10,11],[10,10],[10,9],[10,8],[10,7]];
const largo=[[10,13],[11,13],[12,13],[13,13],[14,13],[15,13],[16,13],[16,12],[16,11],[16,10],[16,9],[16,8],[16,7],[15,7],[14,7],[13,7],[12,7],[11,7],[10,7]];
const unicos=new Map([...corto,...largo].map(p=>[p.join(','),p]));
for(const p of unicos.values())c.extra('mecha_'+p.join('_'),'mecha',...p,'');
c.pieza('placa','pulsador',4,7,'modo=presencia');c.datos={inicio:[10,13],terminal:[10,7],mecha:[...unicos.values()]};
c.rect(6,9,8,12);c.marca(4,7,'Descansillo');c.marca(10,14,'Inicio de la mecha');

c=nuevo(16,'La vuelta se prepara antes','Anticipar el regreso','Recoge la reliquia y regresa al punto de entrada.','La reliquia activa el agua y cierra el paso central. Puedes abrir el desagüe antes de cogerla o preparar el paso lateral de tierra sobre el vacío.','Reliquia, cierre hidráulico y fuente de prototipo');
c.rect(2,10,18,12);c.rect(9,10,11,12,'c');c.rect(16,10,16,12,' ');
c.pieza('cauce','cuenca',9,10,'celdas=9,10..11,12 estable=si');
c.pieza('retorno','puerta',10,11,'modelo=reja');c.extra('reliquia','reliquia',10,7,'Reliquia');
c.extra('desague','valvula',5,13,'Desagüe de retorno');c.datos={canal:[9,10,11,12]};
c.premio=[10,15];
c.marca(16,13,'Anclaje lateral');

c=nuevo(17,'Las huellas bajo el barro','Revelar y deducir','Cruza el patio de barro siguiendo las huellas ocultas.','El agua descubre los grabados. Los números trazan un camino seguro; el resto del barro oculta pinchos.','Losas revelables y daño local de pinchos; pista visual experimental');
c.rect(2,10,18,10);c.rect(10,10,10,10,'.');
const camino=[[10,9],[10,8],[11,8],[12,8],[12,7],[13,7],[14,7],[14,6]];
c.rect(2,6,6,9);c.rect(17,6,18,9);c.rect(10,5,10,5);c.rect(14,5,14,5,'.');
c.piezas.find(p=>p.id==='salida').x=14;c.premio=[14,3];
c.datos={patio:[7,6,16,9],camino};
for(let y=6;y<=9;y++)for(let x=7;x<=16;x++){
 const i=camino.findIndex(p=>p[0]===x&&p[1]===y);
 c.extra(`barro_${x}_${y}`,'barro',x,y,i<0?'×':String(i+1),{seguro:i>=0});
}
c.marca(10,11,'Limpia el suelo');

c=nuevo(18,'Escuchar desde distintos sitios','Explorar mediante el eco','Encuentra la pared que comunica con la cámara del tesoro.','El pulso provoca un eco doble en la pared con galería. Acércate a esa pared y pulsa E para abrirla. Los ecos también se indican visualmente.','Paredes de escucha experimentales con respuesta sonora y visual equivalente');
c.rect(2,8,18,8);for(const x of [5,10,15]){c.rect(x,8,x,8,'.');c.pieza('pared_'+x,'puerta',x,8,'modelo=reja');c.extra('eco_'+x,'eco',x,9,'Escuchar',{verdadero:x===15});}
c.rect(7,6,7,7);c.rect(12,6,12,7);c.datos={correcta:'eco_15'};

c=nuevo(19,'La pista desde el mirador','Comprender la instalación','Abre la alimentación correcta después de leer los canales desde la terraza.','Rodea el patio por el este y sube la escalera. Desde la terraza se ve qué canal desemboca en el receptor de salida.','Terraza con alturas nativas; recorrido de canales y válvulas locales');
c.rect(6,8,6,13,'c');c.rect(14,8,14,13,'c');
c.pieza('canal_a','cuenca',6,8,'celdas=6,8..6,13');c.pieza('canal_b','cuenca',14,8,'celdas=14,8..14,13');
c.rect(7,7,13,9);c.extra('va','valvula',6,14,'Boca oeste');c.extra('vb','valvula',14,14,'Boca este');
c.extra('destino','receptor',14,6,'Salida');c.datos={mirador:[16,6,18,8]};
c.piezas.push({regla:'; altura 16 6 18 8 1'});
c.marca(18,10,'Acceso a la terraza');

c=nuevo(20,'Un enemigo como contrapeso','Atraer y aprovechar una pausa','Haz que el gólem pise la losa pesada y cruza la reja.','La losa solo reconoce al gólem. Atráelo y aprovecha la preparación de su golpe: la reja conserva la apertura 8 segundos. R repone al guardián.','Placa experimental que pesa al gólem, con cierre amortiguado de 8 s');
c.rect(8,8,12,10);c.pieza('guardian','golem',15,7);
c.extra('peso','placa',15,9,'Losa pesada');c.marca(15,10,'Gólem: peso suficiente');

const esc = s => String(s).replace(/[&<>"']/g,t=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[t]));
for(const c of conceptos){
 c.nombre=`PtConcepto${String(c.n).padStart(2,'0')}`;
 c.filas[c.inicio[1]][c.inicio[0]]='S';
 c.pieza('premio','cofre',...c.premio,`abre_si=flag.conceptos.c${c.n}.resuelto da=oro:1`);
 const filas=c.filas.map(f=>f.join(''));
 const texto=filas.join('\n')+`\n; CONCEPTO ${c.n}: ${c.titulo}\n; Kit demo. Pendiente de playtest. Regenerar con herramientas/disenar_puzles_concepto.cjs\n; camara 2,2..18,16\n; zona 2,2..18,16 ruinas mezcla=0.7\n; pieza inicio entrada ${c.inicio.join(' ')} mira=n\n`+c.piezas.map(p=>p.regla||`; pieza ${p.id} ${p.tipo} ${p.x} ${p.y} ${p.param}`).join('\n')+'\n';
 guardar(`mundo/datos_nivel/mapas/${c.nombre}.txt`,texto);
 guardar(`escenas/Prueba${c.nombre}.tscn`,`[gd_scene format=3]\n\n[ext_resource type="Script" path="res://presentacion/prueba_test2.gd" id="1"]\n[ext_resource type="Script" path="res://escenas/puzle.gd" id="2"]\n[ext_resource type="Script" path="res://laboratorios/puzles_concepto/control_concepto.gd" id="3"]\n\n[node name="Prueba${c.nombre}" type="Node3D"]\nscript = ExtResource("1")\nnivel = "${c.nombre}"\nestilo = "ruinas"\nzona_luz = "ruinas"\nkit = "demo"\nagua_fisica = true\nagua_corre = true\nfuego_nuevo = true\nusar_escena = false\ncamara_por_sala = true\nprecalentar_al_inicio = false\n\n[node name="Puzles" type="Node" parent="."]\nscript = ExtResource("2")\n\n[node name="Concepto" type="Node3D" parent="."]\nscript = ExtResource("3")\nnumero = ${c.n}\n`);
 c.filas=filas;delete c.rect;delete c.pieza;delete c.extra;delete c.marca;
}
guardar('laboratorios/puzles_concepto/conceptos.json',JSON.stringify({fecha:'2026-12-05',kit:'demo',conceptos},null,2)+'\n');

function svg(c){
 const tile=24;const colores={'#':'#303b48','.':'#dfd5ba','S':'#65c5a5','c':'#80b7cf','b':'#b49a67',' ':'#101923'};
 let s=`<svg viewBox="0 0 ${c.ancho*tile} ${c.alto*tile}" role="img" aria-label="Plano de ${esc(c.titulo)}">`;
 c.filas.forEach((f,y)=>[...f].forEach((t,x)=>{s+=`<rect x="${x*tile}" y="${y*tile}" width="24" height="24" fill="${colores[t]||colores['.']}" stroke="#0001"/>`;}));
 for(const p of c.piezas.filter(p=>!p.regla&& !['cuenca','veta','manantial','entrada'].includes(p.tipo))){
  const col=p.tipo==='cofre'?'#d19012':p.tipo.includes('trampa')?'#b34040':p.tipo==='puerta'?'#5c6873':'#79643c';
  const t=p.tipo==='cofre'?'★':p.tipo==='puerta'?'╪':p.tipo.includes('trampa')?'!':p.tipo==='roca_empujable'?'●':p.tipo==='golem'||p.tipo==='goblin'?'E':p.tipo==='barril'?'B':p.tipo==='nexo'?'N':p.tipo==='cristal'?'C':'•';
  s+=`<g><title>${esc(p.id+': '+p.tipo)}</title><circle cx="${p.x*tile+12}" cy="${p.y*tile+12}" r="10" fill="${col}"/><text x="${p.x*tile+12}" y="${p.y*tile+17}" text-anchor="middle" fill="white" font-size="15">${t}</text></g>`;
 }
 for(const p of c.extras){let [x,y]=p.celda;let t=p.tipo==='barro'?'?':p.tipo==='mecha'?'·':p.tipo==='eco'?'≈':p.tipo==='valvula'?'V':p.tipo==='placa'?'P':'◇';s+=`<g><title>${esc(p.id+': '+p.tipo)}</title><rect x="${x*tile+4}" y="${y*tile+4}" width="16" height="16" rx="3" fill="#477f75"/><text x="${x*tile+12}" y="${y*tile+17}" text-anchor="middle" font-size="14" fill="white">${t}</text></g>`;}
 return s+'</svg>';
}
guardar('docs/MAPAS_CONCEPTOS_PUZLES_2026-12-05.html',`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>20 mapas de concepto · Magic Symbols</title><style>
*{box-sizing:border-box}body{margin:0;background:#111b23;color:#e3e7e8;font:16px/1.5 system-ui}header{max-width:1250px;margin:auto;padding:40px 24px 24px}h1{font-size:clamp(28px,5vw,46px);margin:0}p{max-width:85ch;color:#b9c9cc}nav{display:flex;gap:12px;flex-wrap:wrap;position:sticky;top:0;background:#111b23ed;padding:12px 24px;z-index:2;backdrop-filter:blur(8px)}input,select,button{padding:10px 14px;border:1px solid #53656e;border-radius:8px;background:#1f303a;color:inherit;font:inherit}input{flex:1;min-width:180px}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(360px,1fr));gap:22px;max-width:1250px;margin:auto;padding:24px}article{background:#1b2932;border:1px solid #3c515b;border-radius:16px;overflow:hidden}article>div{padding:20px}h2{font-size:22px;margin:0 0 8px}svg{display:block;width:100%;height:auto;background:#101923}small{color:#92bdb5}details{margin-top:14px}code{overflow-wrap:anywhere;color:#f2c77f}label{cursor:pointer}footer{max-width:1250px;margin:auto;padding:24px}article[hidden]{display:none}</style>
<header><small>MAGIC SYMBOLS · BANCO DE PROTOTIPOS · 5 DICIEMBRE 2026</small><h1>Un mapa por concepto</h1><p>20 escenas independientes con el kit demo: fuego, agua y tierra; flecha, línea, pulso y suelo. Las interacciones nuevas viven solo en esta colección. Los planos muestran las posiciones iniciales, no una partida resuelta. Todos quedan pendientes de playtest.</p><p><strong>Abrir:</strong> <code>tools\\probar_puzles_concepto.cmd</code> (selector), o añade un número del 1 al 20. Dentro del juego: <strong>RePág/AvPág</strong> cambian de concepto, <strong>R</strong> reinicia solo el mapa, <strong>F1</strong> muestra la pista. E usa las válvulas y reliquias cercanas.</p><p>Leyenda: verde S = inicio; ★ = premio; ╪ = reja; ! = trampa; E = enemigo; B = barril; N = nexo; C = cristal; V = válvula; ◇ = interacción experimental; ? = barro sin revelar. Azul = cauce; oscuro = vacío.</p></header>
<nav><input id="buscar" placeholder="Buscar por concepto o acción"><select id="filtro"><option value="todos">Todos</option><option value="favoritos">Solo favoritos</option></select><button id="copiar">Copiar selección</button><span id="cuenta" aria-live="polite"></span></nav><main>
${conceptos.map(c=>`<article data-n="${c.n}" data-buscar="${esc([c.n,c.titulo,c.verbo,c.objetivo].join(' ').toLowerCase())}">${svg(c)}<div><small>${String(c.n).padStart(2,'0')} · ${esc(c.verbo)}</small><h2>${esc(c.titulo)}</h2><p>${esc(c.objetivo)}</p><p><small>${esc(c.desarrollo)}</small></p><label><input type="checkbox" data-favorito="${c.n}"> Conservar para playtest</label><details><summary>Solución prevista y archivo</summary><p>${esc(c.pista)}</p><code>escenas/Prueba${c.nombre}.tscn</code><p><code>tools\\probar_puzles_concepto.cmd ${c.n}</code></p><a href="../mundo/datos_nivel/mapas/${c.nombre}.txt">Abrir plano nativo</a></details></div></article>`).join('')}
</main><footer><p>Validación técnica y resultados del banco: <code>output/puzles_concepto/</code>. La carga de escenas y las pruebas funcionales no sustituyen la revisión de dificultad y lectura en el juego. El selector recuerda tus favoritos en este navegador; no cambia el catálogo ni los estados de aceptación del proyecto.</p></footer><script>
const clave='magic-symbols-conceptos-20261205';let seleccion=[];try{seleccion=JSON.parse(localStorage.getItem(clave)||'[]')}catch{};if(!Array.isArray(seleccion))seleccion=[];
const tarjetas=[...document.querySelectorAll('article')];const buscar=document.getElementById('buscar'),filtro=document.getElementById('filtro');
function filtrar(){const q=buscar.value.toLowerCase().normalize('NFD').replace(/[\\u0300-\\u036f]/g,'');let n=0;tarjetas.forEach(t=>{const texto=t.dataset.buscar.normalize('NFD').replace(/[\\u0300-\\u036f]/g,'');t.hidden=!(texto.includes(q)&&(filtro.value!=='favoritos'||seleccion.includes(+t.dataset.n)));if(!t.hidden)n++});document.getElementById('cuenta').textContent=n+' mapas · '+seleccion.length+' elegidos';}
document.querySelectorAll('[data-favorito]').forEach(x=>{x.checked=seleccion.includes(+x.dataset.favorito);x.onchange=()=>{seleccion=seleccion.filter(n=>n!==+x.dataset.favorito);if(x.checked)seleccion.push(+x.dataset.favorito);try{localStorage.setItem(clave,JSON.stringify(seleccion))}catch{}filtrar()}});buscar.oninput=filtrar;filtro.onchange=filtrar;
document.getElementById('copiar').onclick=async()=>{const t=tarjetas.filter(x=>seleccion.includes(+x.dataset.n)).map(x=>x.dataset.n+' · '+x.querySelector('h2').textContent).join('\\n');try{await navigator.clipboard.writeText(t);document.getElementById('copiar').textContent='Selección copiada'}catch{prompt('Copia tu selección',t)}};filtrar();
</script></html>`);
console.log('20 mapas, 20 escenas y atlas generados.');
