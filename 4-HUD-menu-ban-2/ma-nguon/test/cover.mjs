// the start-up cover, tick by tick on a made-up clock
import {readFileSync} from 'node:fs'; import vm from 'node:vm'; import assert from 'node:assert';
const src=readFileSync('pkg/hud-menu/menu.js','utf8'); let n=0;
function boot({fw=true}={}){
  const L={},timers=[],head={kids:[],appendChild(e){e.parentNode=head;head.kids.push(e);if(e.src&&e.src.includes('8767'))c.sent.push(e.src)},removeChild(e){head.kids.splice(head.kids.indexOf(e),1);e.parentNode=null}};
  const c={now:1e12,ctx:null,sent:[],knob:[],on(){return head.kids.some(e=>e.text&&e.text.includes('.MainMenuCtrl:after'))},
    run(ms,step=100){for(let i=0;i<ms;i+=step){c.now+=step;timers.slice().forEach(t=>{if(t.live&&t.ms<=500)t.f()})}},
    alive(){return timers.filter(t=>t.live).length},fire(t){(L[t]||[]).slice().forEach(f=>f())}};
  class D extends Date{constructor(...a){a.length?super(...a):super(c.now)}}
  const app={_contextTable:{Applications:{controlProperties:{List2Ctrl:{selectCallback(){}}}}},_buildApplicationsDataList(){return{items:[]}}};
  const w={Date:D,Math,setInterval(f,ms){const t={f,ms,live:1};timers.push(t);return t},clearInterval(t){if(t)t.live=0},setTimeout(){return 0},clearTimeout(){},
    document:{body:{},getElementsByTagName:()=>[head],createElement:()=>({appendChild(t){this.text=t}}),createTextNode:t=>t,addEventListener(t,f){(L[t]=L[t]||[]).push(f)},removeEventListener(t,f){L[t]=(L[t]||[]).filter(x=>x!==f)}}};
  w.window=w; if(fw)w.framework={common:{handleControllerEvent(e){c.knob.push(e);return 'stock'}},getAppInstance:()=>app,getCurrentApp:()=>'system',getCurrCtxtId:()=>c.ctx};
  vm.runInNewContext(src,w); c.w=w; c.listeners=()=>Object.values(L).flat().length; n++; return c}
let c=boot(); assert(c.on()); c.run(3000); c.ctx='Disclaimer'; c.run(1000); assert(c.on()); c.ctx='HomeScreen'; c.run(3000); assert(c.on()); c.ctx='CarPlayUI'; c.run(1900); assert(c.on()); c.run(300); assert(!c.on());   // the usual start
c.ctx='HomeScreen'; c.run(1000); assert(!c.on(),'home pressed later is not covered'); c.run(90000); assert.match(c.sent.at(-1),/log\.js\?d=n1d31h41c71h93&id=/); assert.equal(c.alive(),0); assert.equal(c.listeners(),0); const k=c.sent.length; c.run(60000); assert.equal(c.sent.length,k);
c=boot(); c.ctx='HomeScreen'; c.run(1000); c.ctx='CarPlayUI'; c.run(500); c.ctx='HomeScreen'; c.run(600); assert(c.on()); c.ctx='CarPlayUI'; c.run(2000); assert(!c.on());   // CarPlay, a flash of home, CarPlay
c=boot(); c.ctx='HomeScreen'; c.run(4900); assert(c.on()); c.run(200); assert(!c.on());   // no phone in the car
for(const x of['BackupParking','InCall','AndroidAutoUI','Applications']){c=boot(); c.ctx='HomeScreen'; c.run(500); c.ctx=x; c.run(100); assert(!c.on(),x)}
c=boot(); c.ctx='HomeScreen'; c.run(1000); c.fire('mousedown'); assert(!c.on());
c=boot(); c.ctx='HomeScreen'; c.run(1000); c.w.framework.common.handleControllerEvent('touchActive'); assert(c.on()); assert.equal(c.w.framework.common.handleControllerEvent('cw'),'stock'); assert(!c.on()); assert.deepEqual(c.knob,['touchActive','cw']);
c=boot(); assert(c.on()); assert.equal(c.sent.length,0);
c=boot({fw:false}); c.run(91000); assert(!c.on());                                         // the car's framework never comes up
c=boot(); c.ctx='HomeScreen'; c.run(1000); c.now+=1e9; c.run(500); assert(c.on()); c.run(3200); assert(!c.on());   // the clock is set meanwhile
c=boot(); for(let i=0;i<300;i++){c.ctx=i%2?'HomeScreen':'CarPlayUI'; c.run(200)} c.run(90000); assert(c.sent.at(-1).match(/d=([a-z0-9]+)/)[1].length<=400);
console.log('cover ok',n,'starts');
