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
await shot('menu-7-khoi-dong-lai','tap("Tắt toàn bộ mod HUD",2);back();tap("Cho phép chạm khi xe chạy",2);setTimeout(function(){cur.foc=5;cur.draw()},400)');
await shot('menu-8-nhat-ky','tap("Nhật ký chuyến đi")');
await shot('menu-9-chuyen-di','tap("Giá xăng");tap("20.500 đ/lít");back();tap(cur.dataList.items[4].text1)');
await shot('menu-10-suc-khoe','back();back();tap("Sức khỏe xe")');
await shot('menu-11-nhac-ac-quy','tap("Nhắc khi ắc quy dưới")');
await shot('menu-12-30-ngay','back();back();tap("Nhật ký chuyến đi");setTimeout(function(){tap("30 ngày qua")},900)');
await shot('menu-13-gia-xang','back();tap("Giá xăng")');
const hud=JSON.parse(readFileSync('shots/hud.json','utf8')); await size(800,300);
await cmd('Runtime.evaluate',{expression:`document.body.innerHTML='<div id=h></div>'`});
for(let i=0;i<hud.length;i++){const f=hud[i]; await shot('hud-'+(i+1),`h.innerHTML=${JSON.stringify(`<div style="position:absolute;inset:0;height:300px;background:linear-gradient(#26323b,#14191d 60%,#1d1f20)"><div style="position:absolute;left:70px;top:70px;font-size:100px;line-height:1">${f.kmh}<span style="font-size:26px"> km/h</span></div>${f.nav?`<svg style="position:absolute;left:400px;top:52px" width="110" height="120" viewBox="0 0 110 120"><path d="M25 115V60Q25 40 45 40H70V15L108 52L70 90V64H50V115Z" fill="#fff"/></svg><div style="position:absolute;left:525px;top:92px;font-size:46px">${f.dist}</div><div style="position:absolute;left:70px;right:30px;top:215px;font-size:36px;text-align:center">${f.name}</div>`:''}${f.spl?`<div style="position:absolute;right:40px;top:60px;width:72px;height:72px;line-height:72px;border:10px solid #d8230f;border-radius:50%;background:#fff;color:#111;text-align:center;font-weight:700;font-size:${f.spl>99?34:42}px">${f.spl}</div>`:''}</div>`)}`)}
c.kill(); process.exit(0);
