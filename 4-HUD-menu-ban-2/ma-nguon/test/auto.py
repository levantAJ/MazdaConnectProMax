# auto.sh with time and inputs scripted: the stub "sleep" advances one step
import os,shutil,subprocess
B=os.getcwd(); n=0
def drive(steps,cfg='v2 A 11110 00000 11110 03000'):
    """steps: (count, limit|None=dashcam off, speed*100|text); returns the set after each step"""
    global n,calls; n+=1; T=B+'/test/aroot%d'%n; shutil.rmtree(T,ignore_errors=True)
    for d in('/data_persist/hud-menu','/tmp/hud-menu','/tmp/vietmap-ble-radio','/bin','/jci/smdb'): os.makedirs(T+d)
    s=open('pkg/hud-menu/auto.sh').read()
    for a in('/data_persist/','/tmp/hud-menu','/tmp/vietmap','/jci/smdb/smdb-read'): s=s.replace(a,T+a)
    open(T+'/data_persist/hud-menu/auto.sh','w').write(s); open(T+'/tmp/hud-menu/hud.cfg','w').write(cfg+'\n')
    flat=[x for (c,l,v) in steps for x in [(l,v)]*c]
    open(T+'/plan','w').write(''.join('%s %s\n'%('-' if l is None else l,v) for l,v in flat)); open(T+'/i','w').write('0\n')
    def b(p,t): open(T+p,'w').write('#!/bin/sh\n'+t); os.chmod(T+p,0o755)
    b('/bin/sleep',f'''read i < {T}/i; [ "$i" = 0 ] || cat {T}/tmp/hud-menu/auto >> {T}/out; i=$((i+1)); echo $i > {T}/i
l=$(sed -n "${{i}}p" {T}/plan); [ -n "$l" ] || {{ rm {T}/data_persist/hud-menu/auto.sh; exit; }}
set -- $l; echo "$2" > {T}/v; if [ "$1" != - ]; then echo $((i+100)) > {T}/tmp/vietmap-ble-radio/vm_spl_live; if [ "$1" = 0 ]; then : ; else echo "$1"; fi > {T}/tmp/vietmap-ble-radio/spl.txt; fi
'''); b('/bin/timeout','shift 2; exec "$@"\n'); b('/jci/smdb/smdb-read',f'echo x >> {T}/calls; cat {T}/v\n')
    r=subprocess.run(['dash',T+'/data_persist/hud-menu/auto.sh'],env=dict(os.environ,PATH=T+'/bin:'+os.environ['PATH']),capture_output=True,text=True,timeout=60)
    o=''.join(open(T+'/out').read().split())[:len(flat)]; calls=len(open(T+'/calls').read().split()) if os.path.exists(T+'/calls') else 0; shutil.rmtree(T); assert not r.stderr.replace('','').strip() or 'auto.sh' in r.stderr,r.stderr; return o
def eq(a,b): assert a==b,(a,b)
eq(drive([(6,50,4000),(8,120,9500),(3,60,6000),(6,60,5000)]),'C'*6+'CCCHHHHH'+'HHH'+'C'*6)
eq(drive([(5,90,8500),(12,90,1000)]),'CCCHH'+'H'*12)                 # a jam on the motorway
eq(drive([(3,90,8500),(1,50,5000),(3,90,8500)]),'C'*7)                # not long enough
eq(drive([(5,None,9000),(36,None,2000),(2,None,2000)]),'CCCHH'+'H'*35+'CCC') # no dashcam
eq(drive([(8,70,7000),(4,80,7500),(4,70,6500)]),'C'*8+'CCCH'+'HHHH')  # 70 decides nothing
eq(drive([(5,120,'oops'),(5,50,'')]),'CCCHH'+'HHHCC')                 # car speed unreadable
eq(drive([(8,120,9500)],'v2 C 11110 00000 11110 03000'),'C'*8); eq(drive([(8,120,9500)],'v2XA 11110 00000 11110 03000'),'C'*8)
eq(drive([(60,50,4000)]),'C'*60); eq(calls,1); eq(drive([(60,120,9500)]),'CCC'+'H'*57); eq(calls,5)   # (1 = the extra last step) no process when it cannot matter
print('auto ok')
