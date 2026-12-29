import sys,struct,itertools; S='.'; sys.path.insert(0,'../pylib')
from unicorn import *; from unicorn.arm_const import *
NEW,OLD=open('cp-menu.so','rb').read(),open('../work/cp.so','rb').read()
R=[UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3]
KEEP=[UC_ARM_REG_R4,UC_ARM_REG_R5,UC_ARM_REG_R6,UC_ARM_REG_R7,UC_ARM_REG_R8,UC_ARM_REG_R9,UC_ARM_REG_R10,UC_ARM_REG_R11]
class CP:
    def __init__(s,img=NEW):
        u=s.u=Uc(UC_ARCH_ARM,UC_MODE_ARM); u.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_A9); s.cfg=s.auto=None; s.calls=[]; s.opened=0
        ph,=struct.unpack_from('<I',img,28); n,=struct.unpack_from('<H',img,44); s.segs=[]
        for i in range(n):
            t,off,va,_,fs,ms,fl,al=struct.unpack_from('<8I',img,ph+32*i)
            if t!=1: continue
            assert off%0x1000==va%0x1000 and off+fs<=len(img)
            a=va&~0xfff; e=(va+ms+0xfff)&~0xfff
            for (x,y) in s.segs: assert e<=x or a>=y,'overlap'
            s.segs.append((a,e)); u.mem_map(a,e-a,(UC_PROT_READ|(UC_PROT_WRITE if fl&2 else 0)|(UC_PROT_EXEC if fl&1 else 0)))
            u.mem_write(va,img[off:off+fs])
        u.mem_map(0x100000,0x10000); u.mem_map(0x200000,0x1000)  # stack/data, OEM + return
        u.hook_add(UC_HOOK_INTR,s.svc)
    def svc(s,u,no,_):
        nr=u.reg_read(UC_ARM_REG_R7); a,b,c=[u.reg_read(x) for x in R[:3]]
        if nr==5:
            assert b==0o2000000; p=bytes(u.mem_read(a,40)).split(b'\0')[0]; s.cur={b'/tmp/hud-menu/hud.cfg':s.cfg,b'/tmp/hud-menu/auto':s.auto}[p]
            r=7 if s.cur is not None else -2; s.opened+=s.cur is not None
        elif nr==3: assert a==7; d=s.cur[:c]; u.mem_write(b,d); r=len(d)
        elif nr==6: assert a==7; s.opened-=1; r=0
        else: raise Exception(nr)
        u.reg_write(UC_ARM_REG_R0,r&0xffffffff)
    def call(s,site,data):
        u=s.u; sp=0x108000; p=0x10a000; u.mem_write(p,data); u.mem_write(sp,struct.pack('<I',0x55aa))
        vals=[0x11,p,0x33,0x44]
        for r,v in zip(R,vals): u.reg_write(r,v)
        for i,r in enumerate(KEEP): u.reg_write(r,0x900+i)
        u.reg_write(UC_ARM_REG_SP,sp); u.reg_write(UC_ARM_REG_LR,0x200800); u.reg_write(UC_ARM_REG_R12,0x200100)
        u.emu_start(site,0x200100,count=60000)
        assert u.reg_read(UC_ARM_REG_PC)==0x200100 and [u.reg_read(r) for r in R]==vals and u.reg_read(UC_ARM_REG_SP)==sp
        assert u.reg_read(UC_ARM_REG_LR)==0x200800 and [u.reg_read(r) for r in KEEP]==[0x900+i for i in range(8)]
        assert u.mem_read(sp,4)==struct.pack('<I',0x55aa) and s.opened==0
        return bytes(u.mem_read(p,len(data)))
    def frame(s,icon,dist,unit,spl,sync,name=0x10b000):
        a=struct.unpack('<IHBxHBB',s.call(0x18f0,struct.pack('<IHBxHBB',icon,dist,unit,spl,3 if spl else 0,sync)))
        n,y=struct.unpack('<IB',s.call(0x19ac,struct.pack('<IB',name,sync)))
        if n!=name: n=bytes(s.u.mem_read(n,300)).split(b'\0')[0].decode()
        return a,n,y
    def text(s,t):
        s.u.mem_write(0x10b000,t.encode()+b'\0'); r=s.frame(4,100,1,0,3)[1]; return t if r==0x10b000 else r
N=0x10b000; n=0
def cfg(c,h=(1,1,1,1,0,3000),m='A',x=' '): return ('v2%s%s %d%d%d%d%d %05d %d%d%d%d%d %05d\n'%((x,m)+tuple(c)+tuple(h))).encode()
frames=[(12,1234,1,60,3),(35,5,3,0,7),(0,0,1,80,1),(0,0,0,0,0),(9,65535,3,120,5),(1,10,2,0,2),(1,3000,4,0,2),(1,3000,5,50,4)]
good=cfg((0,0,0,0,0,0)); assert len(good)==29
for c in [None,b'',good[:-1],good+b'\n',good.replace(b'v2',b'v3'),good.replace(b'00000',b'00020',1),good.replace(b' 00000\n',b' 0000x\n').replace(b'A 00000 00000',b'A 00000 0000x'),b'\xff'*200,b'n=0 r=0 d=0 s=0\n']:
    m=CP(); m.cfg=c
    for f in frames:
        a,nm,y=m.frame(*f); assert a==(f[0],f[1],f[2],0,0,f[4]) and nm==N and y==f[4],(c,f,a); n+=1
F={1:.1,2:160.9344,3:100,4:.0914,5:.0305}
for nav,road,sh,na,nd,d in itertools.product((0,1),(0,1),(0,1),(0,1),(0,1),(0,200,300,500,1000,2000,3000,5000,10000)):
    for (md,au,use) in (('C',b'H\n','c'),('H',b'C\n','h'),('A',b'H\n','h'),('A',b'C\n','c'),('A',None,'c')):
        o=(1-nav,1-road,0,1-na,1-nd,0); me=(nav,road,sh,na,nd,d); m=CP(); m.auto=au; m.cfg=cfg(me,o,md) if use=='c' else cfg(o,me,md)
        for f in frames[::1 if md!='A' else 3]:
            m2=m; m.u.mem_write(0xfb00,bytes(0x120)); m.u.mem_write(N,b'Phu\0'); (i,di,u,s,su,y),nm,y2=m.frame(*f)
            v=nav and not(d and f[1]*F.get(f[2],0)>d)
            assert (i,di)==((0 if na else f[0],0 if nd else f[1]) if v else (0,0)) and u==(0 if nd else f[2] if v or not(f[0] or f[1]) else 1) and (nm in(N,'Phu') if v and road else nm==' ') and (s,su)==(0,0) and y==y2==f[4],(me,md,f,nm,s); n+=1
m=CP(); m.cfg=cfg((1,1,1,1,0,0),x='X')
for f in frames: a,nm,y=m.frame(*f); assert a[0]==a[1]==a[3]==a[4]==0 and nm==' '
m=CP(); m.cfg=cfg((1,1,1,1,0,0))
T={'Đương Nguyên Văn Linh':'Đ. Nguyên Văn Linh','Rē phåi vào Đương Trân Phú':'Rē phåi vào Đ. Trân Phú','vào đương Lê Lơi':'vào đ. Lê Lơi','Quôc lô 1A':'QL1A','Quôc Lô 13':'QL13','Đương Quôc lô 1A':'QL1A','Đương Cao tôc Long Thành':'CT Long Thành','Đąi lô Thăng Long':'ĐL Thăng Long','Xa lô Hà Nôi':'XL Hà Nôi','Tinh Lô 10':'TL10','Đương 3 Tháng 2':'Đ. 3 Tháng 2','Đương':'Đương','Quôc lô ':'Quôc lô ','Phô Huê':'Phô Huê','Con XĐương A':'Con XĐương A','':'','(Đương A)':'(Đ. A)','Đương Đương A':'Đ. Đ. A','x'*250:'x'*250,'Đương '+'y'*240:'Đ. '+'y'*240,'Đương '+'y'*300:'Đương '+'y'*300}
for k,v in T.items(): r=m.text(k); assert r==v,(k,r,v); n+=1
m.cfg=cfg((1,1,0,1,0,0)); assert m.text('Đương A')=='Đương A'
m=CP(); prev=None; import random; random.seed(1)
for k in range(3000):
    m.cfg=cfg((random.random()<.8,random.random()<.8,random.random()<.5,random.random()<.2,random.random()<.2,random.choice((0,500,1000))),m=random.choice('AH')); m.auto=random.choice((b'C\n',b'H\n')); m.u.mem_write(N,'Đương A\0'.encode())
    a,nm,y=m.frame(4,random.choice((3000,8000,20000,40000)),1,0,3); assert 1<=y<=7 and a[5]==y
    if nm==N: nm='Đương A'
    seen=(nm,a[0],a[1]>0) if nm!=" " or a[0] or a[1] else " "
    if prev and prev[0]!=seen: assert prev[1]!=y,(k,prev,seen,y)
    prev=(seen,y); n+=1
m=CP(); m.cfg=cfg((1,1,1,0,0,500)); got=[]
for x in (6000,5010,5000,5100,4900,5600,5630,5100,5000): a=m.frame(4,x,1,60,3)[0]; got.append(a[0]>0)
assert got==[False]*2+[True]*4+[False]*2+[True],got; n+=9
m=CP(); m.cfg=cfg((1,1,1,1,1,500)); got=[m.frame(4,x,1,0,3) for x in(6000,5000,5600,5700)]; assert [g[1]==N for g in got]==[False,True,True,False] and all(g[0][:3]==(0,0,0) for g in got),got   # the limit still counts with both hidden
cnt=[0]; m.u.hook_add(UC_HOOK_CODE,lambda *_:cnt.__setitem__(0,cnt[0]+1)); m.cfg=cfg((1,1,1,1,0,0)); m.auto=b'H\n'; m.text('Rē phåi vào Đương Nguyên Thi Minh Khai'); print('instructions for one frame:',cnt[0])
diff=[i for i in range(len(OLD)) if OLD[i]!=NEW[i]]
ph,=struct.unpack_from('<I',OLD,28); pn,=struct.unpack_from('<H',OLD,44)
assert all(0x18f0<=i<0x18f4 or 0x19ac<=i<0x19b0 or 0x3ff4<=i<0x3ff8 or ph<=i<ph+32*pn for i in diff)
print('filter ok,',n,'frames; bytes changed in original part:',len(diff))
