import subprocess,os,shutil,json,re,sys
B=os.getcwd(); T=B+'/menu/test/root'; shutil.rmtree(T,ignore_errors=True)
def w(p,s,m=0o644): p=T+p; os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(s); os.chmod(p,m)
K='/sys/class/nvram/nv-config/keys/'
for d in ('/data_persist/hud-menu','/tmp/hud-menu',K,'/bin'): os.makedirs(T+d,exist_ok=True)
for f in os.listdir('menu/pkg/hud-menu'): shutil.copy('menu/pkg/hud-menu/'+f,T+'/data_persist/hud-menu/'+f)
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
for n,s in(('mount','echo "mount $*" >> %s/log'),('reboot','echo reboot >> %s/log'),('sync',':'),('id','echo 0')): w('/bin/'+n,'#!/bin/sh\n'+(s%T if '%s' in s else s)+'\n',0o755)
s=open('menu/pkg/hud-menu/warn.sh').read()
for a in('/jci/gui/','/data_persist/','/proc/self','/proc/uptime'): s=s.replace(a,T+a)
s=s.replace('/tmp/startup',T+'/tmp/startup').replace('/usr/bin/lua',B+'/menu/test/lua51.py').replace('PATH=/usr/bin','PATH='+T+'/bin:/opt/homebrew/bin:/usr/bin')
w('/data_persist/hud-menu/warn.sh',s)
env=dict(os.environ,HUDMENU_TEST_ROOT=T,PATH=T+'/bin:'+os.environ['PATH'])
def req(line,extra='Host: x\r\n\r\n'):
    r=subprocess.run([B+'/menu/test/lua51.py',T+'/data_persist/hud-menu/menu.lua'],input=(line+'\r\n'+extra).encode(),capture_output=True,env=env); assert r.returncode==0 and not r.stderr,r.stderr
    h,b=r.stdout.split(b'\r\n\r\n',1); assert int(re.search(rb'Content-Length: (\d+)',h)[1])==len(b); return int(h.split()[1]),b.decode()
def get(p):
    c,b=req('GET /'+p+' HTTP/1.1'); assert c==200,(p,c); m=re.fullmatch(r'if\(window\.HUDMENU_REPLY\)\{HUDMENU_REPLY\((\d+),(\{.*\})\);\}\n',b); assert m,b; return json.loads(m[2])
if __name__=='__main__':
    rd=lambda p:open(T+p).read(); cfg='/data_persist/hud-menu/hud.cfg'
    w('/tmp/hud-menu/touch-boot','disable\n'); w(K+'lvds_speed_restriction','disable\0\n')
    d=dict(ok=True,nav=1,road=1,dist=0,spl=1,touch=1,warn=0,pending=False); assert get('get.js?id=1&_=123')==d,get('get.js?id=1')
    for k,v in(('nav',0),('road',0),('spl',0),('dist',500),('dist',5000),('nav',1)):
        d[k]=v; assert get(f'set.js?k={k}&v={v}&id=2&_=9')==d
    assert rd(cfg)=='n=1 r=0 d=5000 s=0\n' and os.stat(T+cfg).st_mode&0o777==0o644
    d.update(touch=0,pending=True); assert get('set.js?k=touch&v=0&id=3')==d; assert rd(K+'bus_bcm_speed_restriction')=='enable\n'
    d.update(touch=1,pending=False); assert get('set.js?k=touch&v=1&id=3')==d
    d['warn']=1; assert get('set.js?k=warn&v=1&id=4')==d; assert 'NotifyDisclaimerEnd' in rd('/jci/gui/apps/system/js/systemApp.js') and '"SystemWarning"' in rd('/jci/gui/apps/system/js/systemApp.js')
    assert get('set.js?k=warn&v=1&id=4')==d
    d['warn']=0; assert get('set.js?k=warn&v=0&id=5')==d; assert rd('/jci/gui/apps/system/js/systemApp.js')==SYS
    log=rd('/log'); assert log.count('remount,rw')==2==log.count('remount,ro') and 'reboot' not in log
    # the user's own pack hid it first: the menu can still bring it back
    o=open('mcp/nodisc/run.sh').read()
    for a in('/jci/gui/','/data_persist/','/proc/self','/proc/uptime'): o=o.replace(a,T+a)
    o=o.replace('/tmp/startup',T+'/tmp/startup').replace('/usr/bin/lua',B+'/menu/test/lua51.py').replace('PATH=/usr/bin','PATH='+T+'/bin:/opt/homebrew/bin:/usr/bin').replace('sleep 5','sleep 0')
    w('/orig.sh',o); r=subprocess.run(['dash',T+'/orig.sh','enable'],capture_output=True); assert r.returncode==0,r
    d['warn']=1; assert get('get.js?id=6')==d; d['warn']=0; assert get('set.js?k=warn&v=0&id=5')==d and rd('/jci/gui/apps/system/js/systemApp.js')==SYS
    # failures are reported, with the real state
    w('/jci/scripts/set_lvds_speed_restriction_config.sh','#!/bin/sh\nexit 1\n',0o755); r=get('set.js?k=touch&v=0&id=7'); assert r['ok'] is False and r['touch']==1
    os.remove(T+'/jci/gui/apps/system/js/systemApp.js'); r=get('set.js?k=warn&v=1&id=8'); assert r['ok'] is False and r['warn'] is None
    for bad in('set.js?k=dist&v=700&id=1','set.js?k=nav&v=2&id=1','set.js?k=foo&v=1&id=1','set.js?k=nav&v=1;reboot&id=1','get.js?id=1);alert(1','get.js','../etc/passwd','get.js?id=1234567890123','set.js?k=nav&v=1'):
        assert req('GET /'+bad+' HTTP/1.1')==(400,''),bad
    assert req('POST /get.js?id=1 HTTP/1.1')[0]==400 and req('')[0]==400
    before=rd('/log').count('reboot'); get('reboot.js?id=9'); import time; time.sleep(1.6); assert rd('/log').count('reboot')==before+1
    print('service ok')
