import subprocess,os,shutil
B=os.getcwd(); T=B+'/menu/test/iroot'; n=0
def rd(p): return open(T+p).read() if os.path.exists(T+p) else None
def fresh(hook=None,hud=0):
    shutil.rmtree(T,ignore_errors=True)
    for d in('/data_persist','/data','/usr/bin','/proc','/bin','/usb','/tmp'): os.makedirs(T+d)
    shutil.copytree('menu/usb/hud-menu',T+'/usb/hud-menu'); os.makedirs(T+'/usb/hud')
    open(T+'/usb/hud/run.sh','w').write(f'echo "hud $*" >> {T}/log\nexit {hud}\n')
    s=open('menu/usb/run.sh').read(); assert s.count('\nroot=\n')==1
    s=s.replace('\nroot=\n',f'\nroot={T}\n').replace('PATH=/usr/sbin',f'PATH={T}/bin:/usr/sbin').replace('/tmp/hud-menu-hook',T+'/tmp/hud-menu-hook')
    open(T+'/usb/run.sh','w').write(s); open(T+'/proc/uptime','w').write('100.00 5\n')
    for x,c in(('id','echo 0'),('mount',':'),('sync',':'),('sleep',':'),('reboot',f'echo reboot >> {T}/log'),('tcpsvd',':'),('setsid',':')):
        open(T+'/bin/'+x,'w').write('#!/bin/sh\n'+c+'\n'); os.chmod(T+'/bin/'+x,0o755)
    shutil.copy(T+'/bin/sync',T+'/usr/bin/lua')
    if hook is not None: os.makedirs(T+'/data/integration'); open(T+H,'w').write(hook)
H='/data/integration/developer_mode_GuiConfig.js'; M='/data_persist/hud-menu'
def go(a,code=0):
    global n; n+=1; r=subprocess.run(['dash',T+'/usb/run.sh',a],capture_output=True,text=True); assert r.returncode==code,(a,r); return r.stdout
L=open('menu/usb/hud-menu/loader.js').read(); O='/* tpms-loader begin */\nvar a=1;\n/* tpms-loader end */\n'
for h in(None,O,O+'x=2;'):
    fresh(h); go('--install'); base=(h or '')+('\n' if h and not h.endswith('\n') else ''); assert rd(H)==base+L
    assert rd(M+'/hud.cfg')=='n=1 r=1 d=0 s=1\n' and rd('/log')=='hud --install\nreboot\n' and os.stat(T+M+'/hud.cfg').st_mode&0o777==0o644
    open(T+M+'/hud.cfg','w').write('n=0 r=1 d=500 s=1\n'); go('--install'); assert rd(H)==base+L and rd(M+'/hud.cfg')=='n=0 r=1 d=500 s=1\n'
    assert not [f for f in os.listdir(T+M) if f.endswith('.new')]
    go('--uninstall'); assert not os.path.exists(T+M) and rd(H)==(base or None)
    assert 'chua duoc cai' in go('--uninstall')
fresh(O,hud=1); go('--install',1); assert rd(H)==O and not os.path.exists(T+M) and 'reboot' not in rd('/log')
fresh(None,hud=1); go('--install',1); assert rd(H) is None
bad='/* hud-menu-loader begin */\nfoo\n'; fresh(bad); go('--install',1); assert rd(H)==bad and not os.path.exists(T+M); go('--uninstall',1); assert rd(H)==bad
fresh(O); os.remove(T+'/usb/hud-menu/menu.js'); go('--install',1); assert rd(H)==O and not os.path.exists(T+M)
print('installer ok',n,'runs')
