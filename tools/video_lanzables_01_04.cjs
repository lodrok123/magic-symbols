// Codifica capturas propias con audio del juego. No lee audio de las referencias.
const fs=require('node:fs'),path=require('node:path');
const {pathToFileURL}=require('node:url');
const deps='C:/Program Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules';
const {chromium}=require(deps+'/playwright');
const raiz=path.resolve(__dirname,'..'),dir=path.join(raiz,'docs/capturas/lanzables_blender_01_04_2026-11-30');
const datos=JSON.parse(fs.readFileSync(path.join(dir,'muestras.json'),'utf8'));
const frames=fs.readdirSync(path.join(dir,'frames')).filter(n=>n.endsWith('.png')).sort().map(n=>pathToFileURL(path.join(dir,'frames',n)).href);
const pistas=[[],[{f:'elem_fuego.wav',t:.75,db:-15}],[{f:'oga_congelar_1.wav',t:.75,db:-8},{f:'hielo_quiebra.wav',t:3.15,db:-9}],[{f:'oga_relampago_0.wav',t:.75,db:-20}]];
(async()=>{
  const out=path.join(raiz,'output/lanzables_01_04_2026-11-30');
  fs.writeFileSync(path.join(out,'codificar.html'),'<body>Codificación de muestras locales</body>');
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--allow-file-access-from-files','--autoplay-policy=no-user-gesture-required']});
  try{
    const page=await browser.newPage();
    await page.goto(pathToFileURL(path.join(out,'codificar.html')).href);
    const audios=pistas.map(ps=>ps.map(p=>({...p,b64:fs.readFileSync(path.join(raiz,'audio',p.f)).toString('base64')})));
    const videos=await page.evaluate(async ({frames,audios})=>{
      const imagenes=await Promise.all(frames.map(src=>new Promise((resolve,reject)=>{const im=new Image();im.onload=()=>resolve(im);im.onerror=reject;im.src=src})));
      const audio=new AudioContext();await audio.resume();
      const clips=[];
      for(let i=0;i<4;i++){
        const canvas=document.createElement('canvas');canvas.width=610;canvas.height=382;
        const ctx=canvas.getContext('2d');const x=20+(i%2)*630,y=88+Math.floor(i/2)*395;
        ctx.drawImage(imagenes[0],x,y,610,382,0,0,610,382);
        const stream=canvas.captureStream(15),dest=audio.createMediaStreamDestination();
        if(audios[i].length)stream.addTrack(dest.stream.getAudioTracks()[0]);
        const mime=MediaRecorder.isTypeSupported('video/webm;codecs=vp9,opus')?'video/webm;codecs=vp9,opus':'video/webm';
        const recorder=new MediaRecorder(stream,{mimeType:mime,videoBitsPerSecond:1800000});
        const chunks=[];recorder.ondataavailable=e=>{if(e.data.size)chunks.push(e.data)};
        const terminado=new Promise(resolve=>recorder.onstop=async()=>{
          const blob=new Blob(chunks,{type:'video/webm'});const r=new FileReader();r.onload=()=>resolve(r.result.split(',')[1]);r.readAsDataURL(blob);
        });
        const sonidos=[];
        for(const p of audios[i]){
          const raw=Uint8Array.from(atob(p.b64),c=>c.charCodeAt(0));
          const buffer=await audio.decodeAudioData(raw.buffer);
          const source=audio.createBufferSource();source.buffer=buffer;
          const gain=audio.createGain();gain.gain.value=Math.pow(10,p.db/20);
          source.connect(gain).connect(dest);sonidos.push({source,t:p.t});
        }
        clips.push({ctx,x,y,recorder,terminado,sonidos});
      }
      const a0=audio.currentTime+.08;
      for(const c of clips){c.recorder.start();for(const s of c.sonidos)s.source.start(a0+s.t)}
      await new Promise(resolve=>{
        const inicio=performance.now()+80;
        function pintar(){
          const t=Math.max(0,(performance.now()-inicio)/1000),n=Math.min(imagenes.length-1,Math.floor(t*15));
          for(const c of clips)c.ctx.drawImage(imagenes[n],c.x,c.y,610,382,0,0,610,382);
          if(t<5.0)requestAnimationFrame(pintar);else resolve();
        }pintar();
      });
      for(const c of clips)c.recorder.stop();
      const resultados=await Promise.all(clips.map(c=>c.terminado));await audio.close();return resultados;
    },{frames,audios});
    for(let i=0;i<4;i++)fs.writeFileSync(path.join(dir,datos[i].id+'.webm'),Buffer.from(videos[i],'base64'));
    fs.writeFileSync(path.join(dir,'audio_muestras.json'),JSON.stringify({origen:'Catálogo del juego; sin audio de referencia',pistas:Object.fromEntries(datos.map((d,i)=>[d.id,pistas[i]]))},null,2));
    console.log('OK: cuatro vídeos WebM; hielo con congelación y rotura del juego.');
  }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
