# damaged files and odd requests: every answer is whole JSON or a clean refusal
import sys,random,os,json,re; sys.path.insert(0,'test'); import svc
random.seed(7); D='/data_persist/hud-menu/'; N=1798250000; svc.w('/sys/class/rtc/rtc0/since_epoch','%d\n'%N)
def junk(): return ''.join(random.choice('0123456789 \n1 1 -.;$x\0é') for _ in range(random.randrange(0,120)))
def trip(): return '1 '+' '.join(str(random.choice((0,1,N,N-random.randrange(9**7),random.randrange(10**random.randrange(1,11))))) for _ in range(random.choice((6,8,8,8,7,9))))+'\n'
for i in range(400):
    for f in ('trips','trip.cur','price','battery','hud.cfg'): svc.w(D+f,random.choice((junk,lambda:''.join(trip() for _ in range(random.randrange(6)))))())
    svc.w('/tmp/hud-menu/trip',random.choice((junk,trip))())
    if i%2: r=svc.get('trips.js?id=1'); assert all(len(t)==8 for t in r['trips']) and len(r['trips'])<=30
    elif i%4: r=svc.get('get.js?id=1'); assert r['price'] in [0]+list(range(15000,35001,500)) and r['battery'] in(0,50,60,70) and r['c']['dist'] in(0,200,300,500,1000,2000,3000,5000,10000)
    else:
        q=''.join(random.choice('/gets.jrip?k=v&id0123;$`|"\' %\\') for _ in range(random.randrange(60))); c,b=svc.req('GET /'+q+' HTTP/1.1'); assert c==400 or b.startswith('if(window'),q
print('fuzz ok')
