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
    P=lambda **k:dict(dict(road=1,short=1,dist=0),**k)
    d=dict(ok=True,off=0,mode='A',auto='C',c=P(),h=P(dist=3000),touch=1,warn=0,pending=False); assert get('get.js?id=1&_=123')==d,get('get.js?id=1')
    w('/tmp/hud-menu/auto','H\n'); d['auto']='H'
    for q in 'ch':
        for k,v in(('road',0),('short',0),('dist',200),('dist',10000)):
            d[q][k]=v; assert get(f'set.js?k={q}{k}&v={v}&id=2&_=9')==d,(q,k)
    assert live()
    for v,x in((2,'H'),(1,'C'),(0,'A')): d['mode']=x; assert get(f'set.js?k=mode&v={v}&id=2')==d
    d['off']=1; assert get('set.js?k=off&v=1&id=2')==d and rd(cfg)=='v2XA 10010 10000 10010 10000\n'
    d['off']=0; assert get('set.js?k=off&v=0&id=2')==d and rd(cfg)=='v2 A 10010 10000 10010 10000\n' and os.stat(T+cfg).st_mode&0o777==0o644
    w(cfg,'n=1 r=0 d=500 s=1\n'); d.update(c=P(road=0,dist=500),h=P(road=0,dist=500)); assert get('get.js?id=1')==d
    assert rd(cfg)[0]=='n'; init(); assert rd(cfg)=='v2 A 10110 00500 10110 00500\n' and live() and get('get.js?id=1')==d
    os.remove(T+'/tmp/hud-menu/hud.cfg'); t0=os.stat(T+cfg).st_ino; init(); assert live() and os.stat(T+cfg).st_ino==t0 and os.stat(T+'/tmp/hud-menu/hud.cfg').st_mode&0o777==0o644
    # an older file with guidance or the sign switched off: both are on again
    for s in('v2 H 00001 00300 01101 05000\n','n=0 r=0 d=300 s=0\n'):
        w(cfg,s); init(); assert live() and rd(cfg)==('v2 H 10010 00300 11110 05000\n' if s[0]=='v' else 'v2 A 10110 00300 10110 00300\n'),rd(cfg)
    w(cfg,'junk'); d['mode']='A'; d.update(c=P(),h=P(dist=3000)); assert get('get.js?id=1')==d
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
    # failures are reported, with the real state
    w('/jci/scripts/set_lvds_speed_restriction_config.sh','#!/bin/sh\nexit 1\n',0o755); r=get('set.js?k=touch&v=0&id=7'); assert r['ok'] is False and r['touch']==1
    os.remove(T+'/jci/gui/apps/system/js/systemApp.js'); r=get('set.js?k=warn&v=1&id=8'); assert r['ok'] is False and r['warn'] is None
    for bad in('set.js?k=cdist&v=700&id=1','set.js?k=croad&v=2&id=1','set.js?k=cnav&v=0&id=1','set.js?k=hspl&v=0&id=1','set.js?k=cquiet&v=1&id=1','set.js?k=mode&v=3&id=1','set.js?k=nav&v=1&id=1','set.js?k=foo&v=1&id=1','set.js?k=croad&v=1;reboot&id=1','get.js?id=1);alert(1','get.js','../etc/passwd','get.js?id=1234567890123','set.js?k=croad&v=1'):
        assert req('GET /'+bad+' HTTP/1.1')==(400,''),bad
    assert req('POST /get.js?id=1 HTTP/1.1')[0]==400 and req('')[0]==400
    before=rd('/log').count('reboot'); get('reboot.js?id=9'); import time; time.sleep(1.6); assert rd('/log').count('reboot')==before+1
    print('service ok')
