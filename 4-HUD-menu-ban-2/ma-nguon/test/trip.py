# auto.sh's trip log: time, clock and speed are scripted; one step = 5 s
import os,shutil,subprocess,re
from concurrent.futures import ThreadPoolExecutor
B=os.getcwd(); RTC=1798250000
class Car:
    def __init__(s,name):
        s.T=T=B+'/test/troot_'+name; shutil.rmtree(T,ignore_errors=True); s.rtc=RTC
        for d in('/data_persist/hud-menu','/bin','/jci/smdb','/jci/tools','/rtc'): os.makedirs(T+d)
        for p,t in(('/bin/timeout','shift 2; exec "$@"\n'),('/jci/smdb/smdb-read',f'read v d n s < {T}/v; case "$2 $4" in "vdm_vdt_current_data VehicleSpeed") echo $v;; "vdm PID_Drv1Dstnc_curr") echo $d;; "vdm Drv1AvlFuelE") echo $n;; "vdm_vdt_current_data Battery_StateOfCharge") echo $s;; *) echo bad >&2; esac\n'),('/jci/tools/jci-dialog',f'printf "%s\\\\n" "$*" >> {T}/shown\n'),('/bin/fsync',f'echo "$1" >> {T}/fsync\n')): s.x(p,t)
        s.x('/bin/sleep',f'''read i u c < {T}/i; i=$((i+1)); u=$((u+5)); [ "$c" = 0 ] || c=$((c+5)); echo $i $u $c > {T}/i
l=$(sed -n "${{i}}p" {T}/plan); [ -n "$l" ] || {{ rm {T}/data_persist/hud-menu/auto.sh; exit; }}
echo "$l" > {T}/v; echo $u.00 1 > {T}/up; echo $c > {T}/rtc/e\n''')
    def x(s,p,t): open(s.T+p,'w').write('#!/bin/sh\n'+t); os.chmod(s.T+p,0o755)
    def boot(s,speeds,off=0,clock=True,fuel=None,soc=None):
        """one power-on: speeds in km/h (None = unreadable); off = seconds since the last power-off"""
        T=s.T; s.rtc+=off; shutil.rmtree(T+'/tmp',ignore_errors=True); os.makedirs(T+'/tmp/hud-menu')
        a=open('pkg/hud-menu/auto.sh').read()
        for q,w in(('/sys/class/rtc/rtc0/since_epoch','@T/rtc/e'),('/proc/uptime','@T/up'),('/data_persist/','@T/data_persist/'),('/jci/tools/jci-dialog','@T/jci/tools/jci-dialog'),('/tmp/hud-menu','@T/tmp/hud-menu'),('/jci/smdb/smdb-read','@T/jci/smdb/smdb-read')): assert q in a; a=a.replace(q,w)
        open(T+'/data_persist/hud-menu/auto.sh','w').write(a.replace('@T',T)); open(T+'/tmp/hud-menu/hud.cfg','w').write('v2 C 11100 00000 11100 03000\n')
        rows=[]; d=getattr(s,'d',0) if fuel=='keep' else 0; ml=getattr(s,'ml',0) if fuel=='keep' else 0; pv=0; s.used=0
        for q,v in enumerate(speeds):
            w=v or 0; km=(w+pv)/2*5/3600; pv=w; d+=km*(fuel if type(fuel) is float else 1); x=km*80+5/3600*900; ml+=x; s.used+=x   # 8 l/100 km and 0.9 l/h
            n=int(d*10000/ml+.5) if d>.05 else 65535
            rows.append('%s %s %s %s\n'%('x' if v is None else int(v*100),int(d*50) if fuel else 'x',n if fuel else 'x','x' if soc is None else soc(q) if callable(soc) else soc))
        s.d,s.ml=d,ml; open(T+'/plan','w').write(''.join(rows)); open(T+'/i','w').write('0 20 %d\n'%(s.rtc if clock else 0))
        r=subprocess.run(['dash',T+'/data_persist/hud-menu/auto.sh'],env=dict(os.environ,PATH=T+'/bin:'+os.environ['PATH']),capture_output=True,text=True,timeout=100)
        # the script is removed under it at the end: nothing else may be reported
        assert not r.stderr,r.stderr; s.rtc+=5*len(speeds)
    def rd(s,n):
        p=s.T+('/tmp/hud-menu/trip' if n=='live' else '/data_persist/hud-menu/'+n); return [tuple(map(int,l.split()))[1:] for l in open(p)] if os.path.exists(p) else []
    def writes(s): return len(open(s.T+'/fsync').read().split()) if os.path.exists(s.T+'/fsync') else 0
def near(a,b,p=.01): assert abs(a-b)<=max(b*p,1),(a,b)
def basic():
    c=Car('a'); c.boot([0]*4+[60]*120+[0]*12+[30]*60+[0]*14)
    (a,b,m,mv,st,mx,*_),=c.rd('trip.cur'); near(m,60/3.6*600+30/3.6*300); assert (mv,st,mx)==(900,60,60) and a==RTC+25 and b-a==955,(a-RTC,b-a,mv,st,mx)
    assert c.rd('live')==c.rd('trip.cur') and not c.rd('trips') and c.writes()<=6,c.writes()
    # off for 5 minutes: the same trip; its break is standing time
    c.boot([40]*30+[0]*14,off=300); (a2,b2,m2,mv2,st2,mx2,*_),=c.rd('trip.cur'); assert a2==a and mv2==1045 and mx2==60 and not c.rd('trips'); assert b2-a2==mv2+st2+0 or abs(b2-a2-mv2-st2)<=5; near(m2-m,40/3.6*150,.02)
    # off for an hour: a new one, the old one is filed once
    c.boot([50]*30+[0]*14,off=3600); assert c.rd('trips')==[(a2,b2,m2,mv2,st2,mx2,0,0)]; assert c.rd('trip.cur')[0][0]>b2+3600
def long_stop():
    c=Car('b'); c.boot([50]*30+[0]*130); assert not c.rd('live'); one=c.rd('trip.cur'); assert one[0][4]==0
    c.boot([50]*30+[0]*130+[50]*30+[0]*14,off=9000); assert len(c.rd('trips'))==2 and c.rd('trips')[0]==one[0]
def odd():
    c=Car('c'); c.boot([50]*30+[0]*14,clock=False); assert c.rd('trip.cur')[0][:2]==(0,0); c.boot([50]*30+[0]*14); assert len(c.rd('trips'))==1   # no clock: never joined
    c.boot([3]*10+[0]*14,off=9000); n=len(c.rd('trips')); c.boot([50]*30+[0]*14,off=9000); assert len(c.rd('trips'))==n      # under 300 m is dropped
    p=c.T+'/data_persist/hud-menu/trip.cur'
    for bad in('','junk\n','1 2 3\n','1 1 1 999 1 1 1 1\n','1 $(reboot) 1 999 1 1 1\n','9 1 1 999 1 1 1\n'):
        open(p,'w').write(bad); c.boot([50]*16+[0]*14,off=9000); assert len(c.rd('trips'))==n and c.rd('trip.cur')[0][2]>900,bad
    open(c.T+'/data_persist/hud-menu/trips','w').write(''.join('1 %d %d 1000 60 0 60\n'%(i,i+60) for i in range(1,251))); c.boot([50]*16+[0]*14,off=9000)
    t=c.rd('trips'); assert len(t)==200 and t[0][0]==52 and t[-2][0]==250
def lost():
    c=Car('d'); c.boot([60]*20+[None]*4+[60]*20+[400.01,0.5]+[0]*14); (a,b,m,mv,st,mx,*_),=c.rd('trip.cur'); near(m,60/3.6*190,.06); assert mx==60 and open(c.T+'/tmp/hud-menu/speed').read()=='1\n'
    e=Car('e'); e.boot([None]*20); assert not e.rd('trip.cur') and open(e.T+'/tmp/hud-menu/speed').read()=='0\n' and e.writes()==0
def jam():
    # an hour of stop and go: few writes, right distance
    c=Car('f'); c.boot(([20]*4+[0]*4)*90+[0]*14); (a,b,m,mv,st,mx,*_),=c.rd('trip.cur'); near(m,20/3.6*20*90,.01); assert c.writes()<=62,c.writes(); print('flash writes in an hour of stop and go:',c.writes())
    g=Car('g'); g.boot([100]*720); assert g.writes()<=13 and g.rd('live')[0][2]>99000; near(g.rd('trip.cur')[0][2],100000,.09); print('in an hour of motorway:',g.writes())
def petrol():
    c=Car('h'); c.boot([0]*6+[60]*120+[0]*24+[30]*60+[0]*14,fuel=True); t,=c.rd('trip.cur'); near(t[6],c.used,.04); near(t[7],t[2],.02); one=t; u=c.used
    c.boot([50]*60+[0]*14,off=200,fuel=True); t,=c.rd('trip.cur'); near(t[6],u+c.used,.05); near(t[7],t[2],.03)          # engine off for a moment: the car starts at 0 again
    k=Car('k'); k.boot([60]*60+[0]*14,fuel=True); u=k.used; k.boot([60]*60+[0]*14,off=200,fuel='keep'); t,=k.rd('trip.cur'); near(t[6],u+k.used,.06)   # or goes on counting
    k.boot([60]*60+[0]*130+[60]*60+[0]*14,off=9000,fuel=True); a,b=k.rd('trips')[-1],k.rd('trip.cur')[0]; near(a[6]+b[6],k.used,.05); near(b[7],b[2],.05)   # two trips in one drive
    w=Car('w'); w.boot([60]*60+[0]*14,fuel=1.6); t,=w.rd('trip.cur'); assert t[7]>t[2]*1.4     # another unit: the menu will not believe it
    q=Car('q'); q.boot([60]*60+[0]*130+[0]*400+[60]*60+[0]*14,fuel=True); t,=q.rd('trip.cur'); near(t[6],495,.05)   # 33 min of idling between two trips
    print('fuel, car',round(c.used+0),'ok')
def old():
    c=Car('o'); p=c.T+'/data_persist/hud-menu/'; open(p+'trip.cur','w').write('1 %d %d 5000 500 60 70\n'%(RTC-900,RTC-100)); c.boot([50]*30+[0]*14,fuel=True); t,=c.rd('trip.cur'); assert t[0]==RTC-900 and t[2]>6900 and t[7]<2300
    open(p+'trip.cur','w').write('1 5 9 5000 500 60 70\n'); c.boot([50]*30+[0]*14); assert c.rd('trips')==[(5,9,5000,500,60,70,0,0)]
def batt():
    c=Car('p'); T=c.T; shown=lambda:open(T+'/shown').read().splitlines() if os.path.exists(T+'/shown') else []
    flag=lambda:os.path.exists(T+'/tmp/hud-menu/battery'); q=T+'/data_persist/hud-menu/battery'
    c.boot([0]*40,soc=160); assert not shown() and not flag()
    c.boot([0]*10,off=60,soc=80); assert not shown() and not flag()                          # two readings are not enough
    c.boot([0]*40,off=60,soc=81); assert len(shown())==1 and '40%' in shown()[0] and '--no-cancel' in shown()[0] and flag()
    c.boot([0]*40,off=3600,soc=80); assert len(shown())==1 and flag()                       # same day: quiet, the menu still says it
    c.boot([0]*40,off=90000,soc=80); assert len(shown())==2
    c.boot([50]*40,off=90000,soc=80); assert len(shown())==2 and flag()                     # never while driving
    c.boot([20]*40+([0]*4+[3]*2)*20,off=90000,soc=80); assert len(shown())==2                # short stops, as when parking
    c.boot([50]*40+[0]*14,off=90000,soc=80); assert len(shown())==3
    c.boot([0]*60,off=90000,soc=lambda i:80 if i<30 else 120); assert not flag() and len(shown())==4
    for bad in(0,254,255,-1,'x','8 0'): c.boot([0]*30,off=90000,soc=bad); assert len(shown())==4 and not flag(),bad
    open(q,'w').write('0\n'); c.boot([0]*40,off=90000,soc=20); assert len(shown())==4 and not flag()
    open(q,'w').write('70\n'); c.boot([0]*40,off=90000,soc=130); assert len(shown())==5
    open(q,'w').write('$(reboot)\n'); c.boot([0]*40,off=90000,soc=110); assert len(shown())==5  # nonsense = 50 %
    c.boot([0]*40,off=90000,soc=80,clock=False); assert len(shown())==6; print('battery ok')
with ThreadPoolExecutor(3) as x: [f.result() for f in [x.submit(t) for t in(basic,long_stop,odd,lost,jam,petrol,old,batt)]]
for d in os.listdir('test'):
    if d.startswith('troot_'): shutil.rmtree('test/'+d)
print('trip ok')
