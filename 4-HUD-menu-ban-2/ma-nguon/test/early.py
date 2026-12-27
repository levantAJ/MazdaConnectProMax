# early.sh: starts the menu service, then leaves the radio alone unless TPMS Next is there
import os,shutil,subprocess,time
T=os.getcwd()+'/test/eroot'
def go(tpms):
    shutil.rmtree(T,ignore_errors=True)
    for d in ['/data_persist/vietmap-ble-radio','/data_persist/hud-menu','/tmp','/bin']+(['/data_persist/tpms-next'] if tpms else []): os.makedirs(T+d)
    s=open('usb/hud/vietmap-ble-radio/early.sh').read().replace('/tmp/','@T/tmp/').replace('/data_persist','@T/data_persist').replace('@T',T).replace('PATH=/usr/sbin','PATH='+T+'/bin:/usr/sbin')
    open(T+'/e.sh','w').write(s); open(T+'/data_persist/vietmap-ble-radio/enable-auto','w').close(); open(T+'/data_persist/hud-menu/boot.sh','w').write('echo up > '+T+'/menu\n')
    for n,c in (('setsid','exec "$@"'),('id','echo 0')): open(T+'/bin/'+n,'w').write('#!/bin/sh\n'+c+'\n'); os.chmod(T+'/bin/'+n,0o755)
    r=subprocess.run(['dash',T+'/e.sh'],capture_output=True,text=True); assert r.returncode==0 and not r.stderr,r
    for _ in range(40):
        if os.path.exists(T+'/menu'): break
        time.sleep(.05)
    assert os.path.exists(T+'/menu'); x=os.path.exists(T+'/tmp/vietmap-ble-radio'); shutil.rmtree(T); return x
assert go(False) is False and go(True) is True
print('early ok')
