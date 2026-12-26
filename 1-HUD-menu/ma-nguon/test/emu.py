import sys,struct,itertools; S='.'; sys.path.insert(0,'pylib')
from unicorn import *; from unicorn.arm_const import *
NEW,OLD=open('menu/cp-menu.so','rb').read(),open('work/cp.so','rb').read()
R=[UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3]
KEEP=[UC_ARM_REG_R4,UC_ARM_REG_R5,UC_ARM_REG_R6,UC_ARM_REG_R7,UC_ARM_REG_R8,UC_ARM_REG_R9,UC_ARM_REG_R10,UC_ARM_REG_R11]
class CP:
    def __init__(s,img=NEW):
        u=s.u=Uc(UC_ARCH_ARM,UC_MODE_ARM); u.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_A9); s.cfg=None; s.calls=[]; s.opened=0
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
            assert bytes(u.mem_read(a,31))==b'/data_persist/hud-menu/hud.cfg\0' and b==0o2000000
            r=7 if s.cfg is not None else -2; s.opened+=s.cfg is not None
        elif nr==3: assert a==7; d=s.cfg[:c]; u.mem_write(b,d); r=len(d)
        elif nr==6: assert a==7; s.opened-=1; r=0
        else: raise Exception(nr)
        u.reg_write(UC_ARM_REG_R0,r&0xffffffff)
    def call(s,site,data):
        u=s.u; sp=0x108000; p=0x10a000; u.mem_write(p,data); u.mem_write(sp,struct.pack('<I',0x55aa))
        vals=[0x11,p,0x33,0x44]
        for r,v in zip(R,vals): u.reg_write(r,v)
        for i,r in enumerate(KEEP): u.reg_write(r,0x900+i)
        u.reg_write(UC_ARM_REG_SP,sp); u.reg_write(UC_ARM_REG_LR,0x200800); u.reg_write(UC_ARM_REG_R12,0x200100)
        u.emu_start(site,0x200100,count=5000)
        assert u.reg_read(UC_ARM_REG_PC)==0x200100 and [u.reg_read(r) for r in R]==vals and u.reg_read(UC_ARM_REG_SP)==sp
        assert u.reg_read(UC_ARM_REG_LR)==0x200800 and [u.reg_read(r) for r in KEEP]==[0x900+i for i in range(8)]
        assert u.mem_read(sp,4)==struct.pack('<I',0x55aa) and s.opened==0
        return bytes(u.mem_read(p,len(data)))
    def frame(s,icon,dist,unit,spl,sync,name=0x10b000):
        a=struct.unpack('<IHBxHBB',s.call(0x18f0,struct.pack('<IHBxHBB',icon,dist,unit,spl,3 if spl else 0,sync)))
        n,y=struct.unpack('<IB',s.call(0x19ac,struct.pack('<IB',name,sync)))
        if n!=name: assert bytes(s.u.mem_read(n,2))==b' \0'; n=' '
        return a,n,y
N=0x10b000; n=0
def cfg(a,b,d,c): return b'n=%d r=%d d=%d s=%d\n'%(a,b,d,c)
frames=[(12,1234,1,60,3),(35,5,3,0,7),(0,0,1,80,1),(0,0,0,0,0),(9,65535,3,120,5),(1,10,2,0,2),(1,3000,4,0,2),(1,3000,5,50,4)]
# 1. defaults, no file, and damaged files: the frame is untouched
for c in [None,cfg(1,1,0,1),b'',b'n=0',b'n=0 r=0 d=0 s=0',b'n=0 r=0 d= s=0\n',b'n=0 r=0 d=5x s=0\n',b'\n'*16,b'n=0 r=0 d=0 s=0\n\n',b'\xff'*200,b'n=0 r=0 d=999999999999999 s=0\n']:
    m=CP(); m.cfg=c
    for f in frames:
        a,nm,y=m.frame(*f); assert a==(f[0],f[1],f[2],f[3],3 if f[3] else 0,f[4]) and nm==N and y==f[4],(c,f,a); n+=1
# 2. every option on every frame against a plain model
F={1:.1,2:160.9344,3:100,4:.0914,5:.0305}
for nav,road,d,spl in itertools.product((0,1),(0,1),(0,500,1000,2000,3000,5000),(0,1)):
    for f in frames:
        m=CP(); m.cfg=cfg(nav,road,d,spl); (i,di,u,s,su,y),nm,y2=m.frame(*f)
        v=nav and not(d and f[1]*F.get(f[2],0)>d)
        assert (i,di)==((f[0],f[1]) if v else (0,0)) and nm==(N if v and road else ' ') and (s,su)==((f[3],3 if f[3] else 0) if spl else (0,0)) and y==y2==f[4],(nav,road,d,spl,f); n+=1
# 3. exact limits
for u,at in((1,5000),(3,5)):
    m=CP(); m.cfg=cfg(1,1,500,1); assert m.frame(4,at,u,0,1)[0][0]==4 and m.frame(4,at+1,u,0,2)[0][0]==0; n+=2
# 4. live changes: the sync number always moves when the picture changes, stays 1..7, 0 stays 0
m=CP(); prev=None; import random; random.seed(1)
for k in range(3000):
    c=(random.random()<.8,random.random()<.8,random.choice((0,500,1000)),1); m.cfg=cfg(*c)
    f=(4,random.choice((3000,8000,20000)),1,0,3); a,nm,y=m.frame(*f); assert 1<=y<=7 and a[5]==y
    seen=(a[0],nm)
    if prev and prev[0]!=seen: assert prev[1]!=y,(k,prev,seen,y)
    if prev and prev[0]==seen: assert prev[1]==y
    prev=(seen,y); n+=1
assert m.frame(0,0,0,0,0)[2]==0
# 5. rest of the library unchanged
diff=[i for i in range(len(OLD)) if OLD[i]!=NEW[i]]
ph,=struct.unpack_from('<I',OLD,28); pn,=struct.unpack_from('<H',OLD,44)
assert all(0x18f0<=i<0x18f4 or 0x19ac<=i<0x19b0 or ph<=i<ph+32*pn for i in diff)
print('filter ok,',n,'frames; bytes changed in original part:',len(diff),'; segments',[tuple(map(hex,s)) for s in m.segs])
