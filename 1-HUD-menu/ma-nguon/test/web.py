# the real menu.js in Chrome against the real menu.lua, over HTTP
import sys,socketserver,subprocess,threading,os; sys.path.insert(0,'menu/test'); import svc
svc.w('/tmp/hud-menu/touch-boot','disable\n'); svc.w(svc.K+'lvds_speed_restriction','disable\n'); assert svc.get('set.js?k=warn&v=1&id=1')['warn']==1
class H(socketserver.BaseRequestHandler):
    def handle(s):
        d=b''
        while b'\r\n\r\n' not in d:
            x=s.request.recv(4096)
            if not x: return
            d+=x
        s.request.sendall(subprocess.run([svc.B+'/menu/test/lua51.py',svc.T+'/data_persist/hud-menu/menu.lua'],input=d,capture_output=True,env=svc.env).stdout)
class S(socketserver.ThreadingTCPServer): allow_reuse_address=True; daemon_threads=True
s=S(('127.0.0.1',8767),H); threading.Thread(target=s.serve_forever,daemon=True).start()
sys.exit(subprocess.run(['node','menu/test/web_run.mjs']).returncode)
