// the request queue when an answer is lost: nothing may stay on "Đang đọc..." for ever
import {readFileSync} from 'node:fs'; import vm from 'node:vm'; import assert from 'node:assert';
const src=readFileSync('pkg/hud-menu/menu.js','utf8'); let n=0;
const ST={ok:true,off:0,mode:'A',auto:'C',c:{road:1,short:1,arrow:1,num:1,dist:0},h:{road:1,short:1,arrow:1,num:1,dist:5000},touch:1,warn:1,battery:50,low:false,pending:false};
function boot(){
  let now=1e12,timers=[],reqs=[],app={_contextTable:{Applications:{controlProperties:{List2Ctrl:{selectCallback(){}}}}},_buildApplicationsDataList:()=>({itemCount:0,items:[]})};
  const el=t=>({tag:t,style:{},kids:[],appendChild(e){if(typeof e==='string'){this.text=e;return}e.parentNode=this;this.kids.push(e);if(e.src&&!e.seen){e.seen=1;reqs.push(e)}},removeChild(e){this.kids=this.kids.filter(x=>x!==e);e.parentNode=null},setAttribute(){},addEventListener(){},removeEventListener(){}});
  const head=el('head'),body=el('body'); class D extends Date{constructor(...a){a.length?super(...a):super(now)}}
  const add=(f,ms,r)=>{const t={f,at:now+(ms||0),every:r?ms:0,live:1};timers.push(t);return t},off=t=>{if(t)t.live=0};
  const w={Date:D,Math,setTimeout:(f,ms)=>add(f,ms),setInterval:(f,ms)=>add(f,ms,1),clearTimeout:off,clearInterval:off,document:{body,documentElement:body,getElementsByTagName:()=>[head],createElement:el,createTextNode:t=>t,addEventListener(){},removeEventListener(){},querySelector:()=>null}};
  let cur; w.List2Ctrl=function(u,p,id,o){cur=this;this.o=o;this.dataList=o.dataList;this._topItem=0}; w.List2Ctrl.prototype={cleanUp(){},updateItems(){},setToggleValue(i,v){this.dataList.items[i].value=v},setCheckBox(){},handleControllerEvent(){}};
  w.LeftBtnCtrl=function(){this.cleanUp=()=>{};this.handleControllerEvent=()=>''}; w.utility={loadCss(){},loadScript(){}};
  w.framework={common:{handleControllerEvent(){},_leftBtnSelectEvent(){}},getAppInstance:()=>app,getCurrentApp:()=>'system',getCurrCtxtId:()=>'Applications'}; w.window=w;
  vm.runInNewContext(src,w);
  const c={reqs,run(ms){const end=now+ms;for(;;){timers=timers.filter(t=>t.live);const t=timers.filter(t=>t.at<=end).sort((a,b)=>a.at-b.at)[0];if(!t)break;now=Math.max(now,t.at);if(t.every)t.at+=t.every;else t.live=0;t.f()}now=end},
    open(){app._contextTable.Applications.controlProperties.List2Ctrl.selectCallback({},{appName:'hudmenu'})},
    rows:()=>cur.dataList.items.map(i=>i.text1),tap(t,v){const i=cur.dataList.items.find(x=>x.text1===t);assert(i,'no row '+t+': '+c.rows());cur.o.selectCallback(cur,i.appData,v?{additionalData:v}:{})},back(){w.framework.common.handleControllerEvent('goBack')},
    pending:()=>reqs.length?reqs[0].src.split('8767/')[1].split('id=')[0]:'',lose(){const s=reqs.shift();for(let i=0;i<500&&s.parentNode;i++)c.run(100);assert(!s.parentNode,'never given up')},
    answer(d){const s=reqs.shift(),id=+/id=(\d+)/.exec(s.src)[1];w.HUDMENU_REPLY(id,d||(s.src.includes('trips')?{ok:true,trips:[],speed:true}:s.src.includes('health')?{ok:true,health:[79,88,31]}:JSON.parse(JSON.stringify(ST))))}};
  c.run(3000); while(reqs.length)c.answer(); n++; return c}
const bad=[]; const t=(name,f)=>{try{f();console.log('  ok:',name)}catch(e){bad.push(name);console.log('FAIL:',name,'-',e.message.split('\n')[0])}};
const settle=c=>{for(let i=0;i<10&&c.reqs.length;i++)c.answer()};
const stuck=c=>c.rows().some(r=>r.startsWith('Đang đọc'));
for(const [page,want] of [['Nhật ký chuyến đi','Chưa có chuyến nào'],['Sức khỏe xe','Mức sạc ắc quy']]){
  t(page+': a lost save before it, menu closed and opened again',()=>{const c=boot();c.open();settle(c);c.tap('Cho phép chạm khi xe chạy',2);c.back();c.open();c.tap(page);assert(c.pending().startsWith('set.js'),c.pending());c.lose();settle(c);assert(!stuck(c),'stuck on: '+c.rows());assert(c.rows().includes(want),c.rows()+'')});
  t(page+': its own answer lost, tap to retry',()=>{const c=boot();c.open();settle(c);c.tap(page);c.lose();const r=c.rows()[0];assert(r.startsWith('Chưa kết nối'),r);c.tap(r);settle(c);assert(c.rows().includes(want),c.rows()+'')});
  t(page+': a lost save before it',()=>{const c=boot();c.open();settle(c);c.tap('Cho phép chạm khi xe chạy',2);c.tap(page);c.lose();const r=c.rows()[0];assert(r.startsWith('Chưa kết nối'),r);c.tap(r);settle(c);assert(c.rows().includes(want),c.rows()+'')})}
t('everything lost ends in the retry row',()=>{const c=boot();c.open();settle(c);c.tap('Cho phép chạm khi xe chạy',2);c.back();c.open();c.tap('Nhật ký chuyến đi');for(let i=0;i<6&&c.reqs.length;i++)c.lose();assert.equal(c.reqs.length,0);assert(c.rows()[0].startsWith('Chưa kết nối'),c.rows()+'')});
t('a lost save is not shown as saved',()=>{const c=boot();c.open();settle(c);c.tap('Cho phép chạm khi xe chạy',2);c.back();c.open();c.lose();settle(c);assert(!stuck(c));assert(c.rows().includes('Cài đặt HUD'))});
console.log(bad.length?'QUEUE FAIL '+bad.length:'queue ok '+n+' starts'); process.exit(bad.length?1:0);
