# the real menu.js in Chrome against the real menu.lua, over HTTP
import sys,socketserver,subprocess,threading,os; sys.path.insert(0,'test'); import svc
svc.w('/tmp/hud-menu/touch-boot','disable\n'); svc.w(svc.K+'lvds_speed_restriction','disable\n'); assert svc.get('set.js?k=warn&v=1&id=1')['warn']==1
N=1798250000; w=svc.w; w('/sys/class/rtc/rtc0/since_epoch','%d\n'%N); w('/tmp/hud-menu/speed','1\n')
w('/data_persist/hud-menu/trips',''.join('1 %d %d %d %d %d %d %d %d\n'%t for t in((N-12*86400,N-12*86400+4600,61800,4000,600,96,0,0),(N-200000,N-196100,42360,3300,600,88,3010,42500),(N-90000,N-88080,12400,1500,420,62,1054,12400)))); w('/tmp/hud-menu/trip','1 %d %d 8250 900 240 58 742 8240\n'%(N-1140,N))
w('/jci/smdb/smdb-read','#!/bin/sh\ncase "$4" in Battery_StateOfCharge) echo 157;; EngClnt_Te_Actl) echo 128;; Out-CarTemperature) echo 71;; esac\n',0o755)
w('/bin/timeout','#!/bin/sh\nshift 2; exec "$@"\n',0o755)
class H(socketserver.BaseRequestHandler):
    def handle(s):
        d=b''
        while b'\r\n\r\n' not in d:
            x=s.request.recv(4096)
            if not x: return
            d+=x
        r=subprocess.run([svc.B+'/test/lua51.py',svc.T+'/data_persist/hud-menu/menu.lua'],input=d,capture_output=True,env=svc.env)
        if r.returncode or b' 200 ' not in r.stdout[:20] or r.stderr: print('BAD REPLY',d.split(b'\r\n')[0],r.returncode,r.stdout[:60],r.stderr[-400:],flush=True)
        try: s.request.sendall(r.stdout)
        except OSError as e: print('SEND FAILED',d.split(b'\r\n')[0],e,flush=True)
class S(socketserver.ThreadingTCPServer): allow_reuse_address=True; daemon_threads=True
s=S(('127.0.0.1',8767),H); threading.Thread(target=s.serve_forever,daemon=True).start()
sys.exit(subprocess.run(['node','test/web_run.mjs']).returncode)
