import {spawn} from 'node:child_process'; import {readFileSync,existsSync,rmSync,writeFileSync} from 'node:fs';
const cwd=process.cwd(),dir=cwd+'/test/chrome'; rmSync(dir,{recursive:true,force:true});
const c=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless=new','--user-data-dir='+dir,'--no-first-run','--hide-scrollbars','--remote-debugging-port=0','file://'+cwd+'/test/render.html'],{stdio:'ignore'});
const z=ms=>new Promise(r=>setTimeout(r,ms)); let port,t;
for(let i=0;i<60&&!port;i++){await z(250); if(existsSync(dir+'/DevToolsActivePort')) port=readFileSync(dir+'/DevToolsActivePort','utf8').split('\n')[0]}
for(let i=0;i<40&&!t;i++){await z(250); try{t=(await(await fetch(`http://127.0.0.1:${port}/json`)).json()).find(x=>x.url.includes('render.html'))}catch{}}
const ws=new WebSocket(t.webSocketDebuggerUrl); await new Promise(r=>ws.onopen=r); let id=0; const w={}; ws.onmessage=m=>{m=JSON.parse(m.data); w[m.id]?.(m.result)};
const cmd=(method,params={})=>new Promise(r=>{w[++id]=r; ws.send(JSON.stringify({id,method,params}))});
const size=(width,height)=>cmd('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false});
const shot=async(n,js)=>{await cmd('Runtime.evaluate',{expression:js}); await z(n[0]==='h'?250:1200); writeFileSync('shots/'+n+'.png',Buffer.from((await cmd('Page.captureScreenshot',{format:'png'})).data,'base64'))};
await size(800,480); await z(1500);
await shot('menu-0-ngoai','sel()'); await shot('menu-1-chinh','tap("Cài đặt HUD")'); await shot('menu-2-che-do','tap("Chế độ")'); await shot('menu-3-trong-pho','back();tap("Chế độ đô thị")');
await shot('menu-4-cao-toc','back();tap("Chế độ cao tốc")'); await shot('menu-5-khoang-cach','tap("Chỉ hiện khi còn dưới")'); await shot('menu-6-tat-het','back();back();tap("Tắt toàn bộ mod HUD",1)');
await shot('menu-13-luon-hien','tap("Tắt toàn bộ mod HUD",2);tap("Chế độ");tap("Luôn hiện");back()'); await shot('menu-15-an-mui-ten','tap("Chế độ");tap("Auto");back();tap("Chế độ cao tốc");tap("Mũi tên",2)');
await shot('menu-7-khoi-dong-lai','back();back();tap("Cho phép chạm khi xe chạy",2);setTimeout(function(){cur.foc=5;cur.draw()},400)');
await shot('menu-8-nhat-ky','tap("Nhật ký chuyến đi")');
await shot('menu-9-chuyen-di','tap(cur.dataList.items[3].text1)');
await shot('menu-10-suc-khoe','back();back();tap("Sức khỏe xe")');
await shot('menu-11-nhac-ac-quy','tap("Nhắc khi ắc quy dưới")');
await shot('menu-12-30-ngay','back();back();tap("Nhật ký chuyến đi");setTimeout(function(){tap("30 ngày qua")},900)');
const hud=JSON.parse(readFileSync('shots/hud.json','utf8')); await size(800,300);
await cmd('Runtime.evaluate',{expression:`document.body.innerHTML='<div id=h></div>'`});
// as on the windscreen: street on top; lane marks, distance, arrow; the speed below
const lane=`<svg width="58" height="84" viewBox="0 0 58 84"><path d="M16 2L4 82M42 2L54 82" stroke="#fff" stroke-width="6" stroke-linecap="round"/></svg>`;
const arrow=`<svg width="84" height="92" viewBox="0 0 110 120"><path d="M25 115V60Q25 40 45 40H70V15L108 52L70 90V64H50V115Z" fill="#fff"/></svg>`;
for(let i=0;i<hud.length;i++){const f=hud[i],row=(top,h,t)=>`<div style="position:absolute;left:0;right:0;top:${top}px;height:${h}px;display:flex;align-items:center;justify-content:center;gap:34px">${t}</div>`;
 await shot('hud-'+(i+1),`h.innerHTML=${JSON.stringify(`<div style="position:absolute;inset:0;height:300px;background:linear-gradient(#26323b,#14191d 60%,#1d1f20);color:#fff">${f.name.trim()?row(14,56,`<span style="font-size:38px">${f.name}</span>`):''}${row(80,100,lane+(f.arrow||f.dist?(f.dist?`<span style="font-size:58px">${f.dist}</span>`:'')+(f.arrow?arrow:''):'<span style="width:290px"></span>'))}${row(190,96,`<span style="font-size:84px;line-height:1">${f.kmh}<span style="font-size:28px"> km/h</span></span>`)}</div>`)}`)}
c.kill(); process.exit(0);
