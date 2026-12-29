import {spawn} from 'node:child_process'; import {readFileSync,existsSync,rmSync} from 'node:fs';
// Chrome on this computer leaves by itself after 33 s: the page is run in two halves
async function half(hash){
const dir=process.cwd()+'/test/chrome'; rmSync(dir,{recursive:true,force:true});
const c=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless=new','--user-data-dir='+dir,'--no-first-run','--remote-debugging-port=0','file://'+process.cwd()+'/test/page.html'+hash],{stdio:'ignore'});
const z=ms=>new Promise(r=>setTimeout(r,ms)); let port;
for(let i=0;i<60&&!port;i++){await z(250); if(existsSync(dir+'/DevToolsActivePort')) port=readFileSync(dir+'/DevToolsActivePort','utf8').split('\n')[0]}
let t; for(let i=0;i<40&&!t;i++){await z(250); try{t=(await(await fetch(`http://127.0.0.1:${port}/json`)).json()).find(x=>x.url.includes('page.html'))}catch{}}
const ws=new WebSocket(t.webSocketDebuggerUrl); await new Promise(r=>ws.onopen=r); let id=0; const w={}; ws.onclose=()=>gone('CHROME LEFT'); let gone; const left=new Promise(r=>gone=r); ws.onmessage=m=>{m=JSON.parse(m.data); w[m.id]?.(m.result)};
const ev=e=>new Promise(r=>{w[++id]=r; ws.send(JSON.stringify({id,method:'Runtime.evaluate',params:{expression:e}}))});
let o='RUNNING'; for(let i=0;i<120&&o.startsWith('RUNNING');i++){await z(500); o=await Promise.race([left,ev('document.getElementById("out").textContent').then(x=>x.result.value)])}
c.kill(); await z(500); return o}
const r=[await half(''),await half('#2')]; console.log(r.join(' | ')); process.exit(r.every(o=>o==='MENU OK')?0:1);
