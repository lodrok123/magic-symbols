// Decodifica los vídeos locales con Chrome y conserva muestras temporales en output/.
const fs = require('node:fs');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const deps = 'C:/Program Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules';
const {chromium} = require(deps+'/playwright');
const sharp = require(deps+'/sharp');
const raiz = path.resolve(__dirname,'..');
const out = path.join(raiz,'output/referencias_lanzables_2026-11-30');
const origen = 'C:/Users/pablo/AppData/Local/Packages/Microsoft.ScreenSketch_8wekyb3d8bbwe/TempState/Recordings';
const archivos = ['20261130-1116-08.7707092.mp4','20261130-1120-48.9495912.mp4','20261130-1124-53.7134298.mp4','20261130-1130-11.4460408.mp4'];
(async()=>{
  fs.mkdirSync(out,{recursive:true});
  fs.writeFileSync(path.join(out,'lector.html'),'<video id="v" muted preload="auto"></video>');
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--allow-file-access-from-files']});
  try {
    const page=await browser.newPage();
    await page.goto(pathToFileURL(path.join(out,'lector.html')).href);
    const datos=[];
    for(let n=0;n<archivos.length;n++){
      const fuente=path.join(origen,archivos[n]);
      const meta=await page.evaluate(async src=>{
        const v=document.getElementById('v');
        await new Promise((resolve,reject)=>{v.onloadeddata=resolve;v.onerror=()=>reject(Error(v.error?.message));v.src=src;v.load()});
        return {duracion:v.duration,ancho:v.videoWidth,alto:v.videoHeight};
      },pathToFileURL(fuente).href);
      const capas=[];
      for(let i=0;i<8;i++){
        const tiempo=Math.min(meta.duracion-0.05,0.1+(meta.duracion-0.2)*i/7);
        const png=await page.evaluate(async t=>{
          const v=document.getElementById('v');
          await new Promise(resolve=>{v.onseeked=resolve;v.currentTime=t});
          const c=document.createElement('canvas');c.width=v.videoWidth;c.height=v.videoHeight;
          c.getContext('2d').drawImage(v,0,0);return c.toDataURL('image/png').split(',')[1];
        },tiempo);
        const buffer=Buffer.from(png,'base64');
        fs.writeFileSync(path.join(out,`ref${n+1}_${i}.png`),buffer);
        const mini=await sharp(buffer).resize(480,270,{fit:'contain',background:'#141b22'}).png().toBuffer();
        capas.push({input:mini,left:(i%4)*480,top:Math.floor(i/4)*300+30});
        capas.push({input:Buffer.from(`<svg width="480" height="30"><text x="10" y="22" fill="white" font-size="18">${archivos[n]} · ${tiempo.toFixed(2)} s</text></svg>`),left:(i%4)*480,top:Math.floor(i/4)*300});
      }
      await sharp({create:{width:1920,height:600,channels:4,background:'#141b22'}}).composite(capas).png().toFile(path.join(out,`referencia_${n+1}.png`));
      datos.push({archivo:archivos[n],fuente,...meta});
      console.log(JSON.stringify(datos.at(-1)));
    }
    fs.writeFileSync(path.join(out,'videos.json'),JSON.stringify(datos,null,2));
  } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
