import subprocess,os,shutil,json,re,sys
B=os.getcwd(); T=B+'/test/root'; shutil.rmtree(T,ignore_errors=True)
def w(p,s,m=0o644): p=T+p; os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(s); os.chmod(p,m)
K='/sys/class/nvram/nv-config/keys/'
for d in ('/data_persist/hud-menu','/tmp/hud-menu',K,'/bin'): os.makedirs(T+d,exist_ok=True)
for f in os.listdir('pkg/hud-menu'): shutil.copy('pkg/hud-menu/'+f,T+'/data_persist/hud-menu/'+f)
for n,k in(('set_lvds_speed_restriction_config.sh','lvds_speed_restriction'),('set_speed_restriction_config.sh','bus_bcm_speed_restriction')):
    w('/jci/scripts/'+n,f'#!/bin/sh\necho noise\necho "$1" > "{T}{K}{k}"\n',0o755)
SYS='''this._contextTable = {
    "Applications": {
        "template": "List2Tmplt",
    },
    "Disclaimer": {
        "template": "DisclaimerTmplt",
        "controlProperties": { "x": { "a": "b" } },
    },
    "SystemWarning": {
        "template": "Dialog3Tmplt",
    },
};
'''
w('/jci/gui/apps/system/js/systemApp.js',SYS); w('/proc/self/mountinfo','1 0 8:1 / / ro,relatime - ext3 /dev/root ro\n'); w('/proc/uptime','100.00 1\n')
for n,s in(('mount','echo "mount $*" >> %s/log'),('reboot','echo reboot >> %s/log'),('sync','echo sync >> %s/log'),('fsync','echo fsync >> %s/log'),('id','echo 0')): w('/bin/'+n,'#!/bin/sh\n'+(s%T if '%s' in s else s)+'\n',0o755)
s=open('pkg/hud-menu/warn.sh').read()
for a in('/jci/gui/','/data_persist/','/proc/self','/proc/uptime'): s=s.replace(a,T+a)
s=s.replace('/tmp/startup',T+'/tmp/startup').replace('/usr/bin/lua',B+'/test/lua51.py').replace('PATH=/usr/bin','PATH='+T+'/bin:/opt/homebrew/bin:/usr/bin')
w('/data_persist/hud-menu/warn.sh',s)
env=dict(os.environ,HUDMENU_TEST_ROOT=T,PATH=T+'/bin:'+os.environ['PATH'])
def req(line,extra='Host: x\r\n\r\n'):
    r=subprocess.run([B+'/test/lua51.py',T+'/data_persist/hud-menu/menu.lua'],input=(line+'\r\n'+extra).encode(),capture_output=True,env=env); assert r.returncode==0 and not r.stderr,r.stderr
    h,b=r.stdout.split(b'\r\n\r\n',1); assert int(re.search(rb'Content-Length: (\d+)',h)[1])==len(b); return int(h.split()[1]),b.decode()
def get(p):
    c,b=req('GET /'+p+' HTTP/1.1'); assert c==200,(p,c); m=re.fullmatch(r'if\(window\.HUDMENU_REPLY\)\{HUDMENU_REPLY\((\d+),(\{.*\})\);\}\n',b); assert m,b; return json.loads(m[2])
if __name__=='__main__':
    rd=lambda p:open(T+p).read(); cfg='/data_persist/hud-menu/hud.cfg'
    w('/tmp/hud-menu/touch-boot','disable\n'); w(K+'lvds_speed_restriction','disable\0\n')
    live=lambda:rd('/tmp/hud-menu/hud.cfg')==rd(cfg)
    init=lambda:subprocess.run([B+'/test/lua51.py',T+'/data_persist/hud-menu/menu.lua','init'],env=env,capture_output=True)
    P=lambda **k:dict(dict(arrow=1,num=1,road=1,short=1,dist=0),**k)
    d=dict(ok=True,off=0,mode='A',auto='C',c=P(),h=P(dist=5000),touch=1,warn=0,battery=50,low=False,pending=False); assert get('get.js?id=1&_=123')==d,get('get.js?id=1')
    w('/tmp/hud-menu/auto','H\n'); d['auto']='H'
    for q in 'ch':
        for k,v in(('arrow',0),('num',0),('arrow',1),('num',1),('road',0),('short',0),('dist',200),('dist',10000)):
            d[q][k]=v; assert get(f'set.js?k={q}{k}&v={v}&id=2&_=9')==d,(q,k)
    assert live()
    for v,x in((2,'H'),(1,'C'),(0,'A')): d['mode']=x; assert get(f'set.js?k=mode&v={v}&id=2')==d
    d['off']=1; assert get('set.js?k=off&v=1&id=2')==d and rd(cfg)=='v2XA 10000 10000 10000 10000\n'
    d['off']=0; assert get('set.js?k=off&v=0&id=2')==d and rd(cfg)=='v2 A 10000 10000 10000 10000\n' and os.stat(T+cfg).st_mode&0o777==0o644
    # mode "always": only the copy the HUD reads changes, the sets stay and can still be changed
    lv=lambda:rd('/tmp/hud-menu/hud.cfg'); was=rd(cfg); full='/data_persist/hud-menu/full'
    d['mode']='F'; assert get('set.js?k=mode&v=3&id=2')==d and rd(cfg)==was and lv()=='v2 C 11000 00000 11000 00000\n',lv()
    d['h'].update(short=1,arrow=0,dist=5000)
    for k,v in(('hshort',1),('harrow',0),('hdist',5000)): r=get(f'set.js?k={k}&v={v}&id=2')
    assert r==d and lv()=='v2 C 11000 00000 11000 00000\n' and rd(cfg)=='v2 A 10000 10000 10110 05000\n',rd(cfg)
    d['c']['short']=1; assert get('set.js?k=cshort&v=1&id=2')==d and lv()=='v2 C 11100 00000 11100 00000\n'
    os.remove(T+'/tmp/hud-menu/hud.cfg'); init(); assert lv()=='v2 C 11100 00000 11100 00000\n' and get('get.js?id=2')==d
    d['off']=1; assert get('set.js?k=off&v=1&id=2')==d and lv()[:4]=='v2XC'; d['off']=0; assert get('set.js?k=off&v=0&id=2')==d
    i0=os.stat(T+full).st_ino; assert get('set.js?k=mode&v=3&id=2')==d and os.stat(T+full).st_ino==i0    # chosen again: flash not written
    for v,x in((2,'H'),(1,'C'),(0,'A')):
        d['mode']=x; assert get(f'set.js?k=mode&v={v}&id=2')==d and live() and rd(full)=='0\n' and rd(cfg)=='v2 %s 10100 10000 10110 05000\n'%x
        d['mode']='F'; assert get('set.js?k=mode&v=3&id=2')==d and lv()=='v2 C 11100 00000 11100 00000\n'
    # the switch of the version before this one, left on: the same mode; a damaged file is none
    w(full,'2;x\n'); assert get('get.js?id=2')['mode']=='A'; w(full,'1\n'); init(); assert get('get.js?id=2')==d
    w(full,'0\n'); w(cfg,was); init(); d['mode']='A'
    w(cfg,'n=1 r=0 d=500 s=1\n'); d.update(c=P(road=0,dist=500),h=P(road=0,dist=500)); assert get('get.js?id=1')==d
    assert rd(cfg)[0]=='n'; init(); assert rd(cfg)=='v2 A 10100 00500 10100 00500\n' and live() and get('get.js?id=1')==d
    os.remove(T+'/tmp/hud-menu/hud.cfg'); t0=os.stat(T+cfg).st_ino; init(); assert live() and os.stat(T+cfg).st_ino==t0 and os.stat(T+'/tmp/hud-menu/hud.cfg').st_mode&0o777==0o644
    # an older file with guidance off or both parts hidden: guidance is on
    for s in('v2 H 00011 00300 01101 05000\n','n=0 r=0 d=300 s=0\n'):
        w(cfg,s); init(); assert live() and rd(cfg)==('v2 H 10011 00300 11101 05000\n' if s[0]=='v' else 'v2 A 10100 00300 10100 00300\n'),rd(cfg)
    w(cfg,'junk'); d['mode']='A'; d.update(c=P(),h=P(dist=5000)); assert get('get.js?id=1')==d
    d.update(touch=0,pending=True); assert get('set.js?k=touch&v=0&id=3')==d; assert rd(K+'bus_bcm_speed_restriction')=='enable\n'
    d.update(touch=1,pending=False); assert get('set.js?k=touch&v=1&id=3')==d
    d['warn']=1; assert get('set.js?k=warn&v=1&id=4')==d; assert 'NotifyDisclaimerEnd' in rd('/jci/gui/apps/system/js/systemApp.js') and '"SystemWarning"' in rd('/jci/gui/apps/system/js/systemApp.js')
    assert get('set.js?k=warn&v=1&id=4')==d
    d['warn']=0; assert get('set.js?k=warn&v=0&id=5')==d; assert rd('/jci/gui/apps/system/js/systemApp.js')==SYS
    log=rd('/log'); assert log.count('remount,rw')==2==log.count('remount,ro') and 'reboot' not in log
    # the user's own pack hid it first: the menu can still bring it back
    o=open('../mcp/nodisc/run.sh').read()
    for a in('/jci/gui/','/data_persist/','/proc/self','/proc/uptime'): o=o.replace(a,T+a)
    o=o.replace('/tmp/startup',T+'/tmp/startup').replace('/usr/bin/lua',B+'/test/lua51.py').replace('PATH=/usr/bin','PATH='+T+'/bin:/opt/homebrew/bin:/usr/bin').replace('sleep 5','sleep 0')
    w('/orig.sh',o); r=subprocess.run(['dash',T+'/orig.sh','enable'],capture_output=True); assert r.returncode==0,r
    d['warn']=1; assert get('get.js?id=6')==d; d['warn']=0; assert get('set.js?k=warn&v=0&id=5')==d and rd('/jci/gui/apps/system/js/systemApp.js')==SYS
    assert get('log.js?d=n1d20h45c98&id=5')==d and rd('/tmp/hud-menu/start')=='n1d20h45c98\n'
    # failures are reported, with the real state
    w('/jci/scripts/set_lvds_speed_restriction_config.sh','#!/bin/sh\nexit 1\n',0o755); r=get('set.js?k=touch&v=0&id=7'); assert r['ok'] is False and r['touch']==1
    os.remove(T+'/jci/gui/apps/system/js/systemApp.js'); r=get('set.js?k=warn&v=1&id=8'); assert r['ok'] is False and r['warn'] is None
    for bad in('log.js?d=x1&id=1','log.js?d=&id=1','log.js?d=h1;reboot&id=1','log.js?d='+'h1'*201+'&id=1','set.js?k=cover&v=0&id=1','set.js?k=carrow&v=2&id=1','set.js?k=num&v=0&id=1','set.js?k=battery&v=55&id=1','health.js','health.js?id=1;x','set.js?k=price&v=20500&id=1','set.js?k=price&v=0&id=1','set.js?k=cdist&v=700&id=1','set.js?k=croad&v=2&id=1','set.js?k=cnav&v=0&id=1','set.js?k=hspl&v=0&id=1','set.js?k=cquiet&v=1&id=1','set.js?k=mode&v=4&id=1','set.js?k=full&v=1&id=1','set.js?k=nav&v=1&id=1','set.js?k=foo&v=1&id=1','set.js?k=croad&v=1;reboot&id=1','get.js?id=1);alert(1','get.js','trips.js','trips.js?id=1234567890123','trips.js?id=1;x','../etc/passwd','get.js?id=1234567890123','set.js?k=croad&v=1'):
        assert req('GET /'+bad+' HTTP/1.1')==(400,''),bad
    assert req('POST /get.js?id=1 HTTP/1.1')[0]==400 and req('')[0]==400
    # the trip log
    N=1798250000; tr=lambda:get('trips.js?id=3&_=5'); F='/data_persist/hud-menu/'
    assert tr()==dict(ok=True,live=False,speed=True,d7=None,d30=None,trips=[])
    w('/sys/class/rtc/rtc0/since_epoch','%d\n'%N); w('/tmp/hud-menu/speed','0\n'); assert tr()['speed'] is False; w('/tmp/hud-menu/speed','1\n')
    L=[[N-40*86400,N-40*86400+600,5000,500,100,60],[N-9*86400,N-9*86400+600,7000,500,100,70],[N-90000,N-89000,9000,900,100,80]]
    j=lambda t:'1 '+' '.join(map(str,t))+'\n'
    w(F+'trips','junk\n'+j(L[0])+'1 2 3\n'+j(L[1])+'1 99999999999 1 1 1 1 1\n'+j(L[2])+'half'); r=tr(); assert r['trips']==[x+[0,0] for x in L[::-1]] and r['d7']==[1,9000,900,100,0,0,0] and r['d30']==[2,16000,1400,200,0,0,0],r
    w(F+'trip.cur',j(L[2])); assert tr()==r                                        # filed, power lost before the next one was saved
    X=[N-3000,N-2000,299,900,100,20]; w(F+'trip.cur',j(X)); assert tr()==r         # too short
    X[2]=4000; w(F+'trip.cur',j(X)); q=tr(); assert q['trips'][0]==X+[0,0] and not q['live'] and q['d7'][0]==2
    X[2]=4500; w('/tmp/hud-menu/trip',j(X)); q=tr(); assert q['trips'][0]==X+[0,0] and q['live'] and len(q['trips'])==4
    w('/tmp/hud-menu/trip',''); assert tr()['trips'][0][2]==4000                    # caught while being written
    w(F+'trips',''.join(j([N-i*4000,N-i*4000+600,5000,500,100,60]) for i in range(200,0,-1))); q=tr(); assert len(q['trips'])==30 and q['d30'][0]==201
    for f in(F+'trips',F+'trip.cur','/tmp/hud-menu/trip'): os.remove(T+f)
    # fuel: believed only when the car's distance agrees with ours
    fu=lambda *t:(w(F+'trips',j([N-9000,N-8000,10000,900,60,60,*t])),tr()['trips'][0][6:])[1]
    assert fu(800,10100)==[800,10100] and fu(800,8000)==[0,0]==fu(800,12000)==fu(0,10000)==fu(50,10000)==fu(11000,10000)
    assert w(F+'trips',j([N-9000,N-8000,10000,900,60,60,800,10000])+j([N-7000,N-6000,5000,900,60,60])) or tr()['d7']==[2,15000,1800,120,800,10000,1]
    # the car's values, with a stand-in for smdb-read
    w('/bin/timeout','#!/bin/sh\nshift 2; exec "$@"\n',0o755); hl=lambda:get('health.js?id=4&_=7')
    assert hl()==dict(ok=True,health=[None]*3)
    sm=lambda a,b,c:w('/jci/smdb/smdb-read','#!/bin/sh\n[ "$1 $2 $3" = "-n vdm_vdt_current_data -e" ] || exit 1\ncase "$4" in Battery_StateOfCharge) echo "%s";; EngClnt_Te_Actl) echo "%s";; Out-CarTemperature) echo "%s";; esac\n'%(a,b,c),0o755)
    sm(157,128,71); assert hl()['health']==[78.5,88,31]; sm(255,0,30); assert hl()['health']==[None,None,-10]; sm('','error 5','99999'); assert hl()['health']==[None]*3
    w('/tmp/hud-menu/battery','80\n'); assert get('get.js?id=2')['low'] is True; os.remove(T+'/tmp/hud-menu/battery')
    assert get('set.js?k=battery&v=70&id=2')['battery']==70 and rd(F+'battery')=='70\n'; assert get('set.js?k=battery&v=50&id=2')['battery']==50
    os.remove(T+F+'trips')
    before=rd('/log').count('reboot'); get('reboot.js?id=9'); import time; time.sleep(1.6); assert rd('/log').count('reboot')==before+1
    print('service ok')
