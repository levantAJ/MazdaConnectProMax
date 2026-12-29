"""Add the menu filter to libpatch-blmjcicarplay.so. usage: build.py IN OUT"""
import struct,subprocess,sys,hashlib
src,out=sys.argv[1:3]; N='native/'
BASE,STATE,OFF=0x11000,0xfb00,0x9000
d=bytearray(open(src,'rb').read())
assert hashlib.md5(d).hexdigest()==hashlib.md5(open('../work/cp.so','rb').read()).hexdigest()
# Street words as the library hands them over: it has already folded the letters the
# HUD font lacks (Đường -> Đương, Quốc lộ -> Quôc lô, Đại lộ -> Đąi lô).
W=[('Đương','Đ.'),('đương','đ.')]
for a,b,x in(('Quôc','lô','QL'),('Tinh','lô','TL'),('Hương','lô','HL'),('Đąi','lô','ĐL'),('Xa','lô','XL'),('Cao','tôc','CT')):
    W+=[(p+' '+q,x) for p in(a,a[0].lower()+a[1:]) for q in(b,b.capitalize())]
open(N+'names.s','w').write(''.join('    .byte '+','.join(map(str,(l+' ').encode()+b'\0'+x.encode()+b'\0'))+'\n' for l,x in W))
cc=['clang','-target','armv7-linux-gnueabi','-marm','-mfloat-abi=soft']
subprocess.run(cc+['-Os','-ffreestanding','-fno-stack-protector','-fno-unwind-tables','-fno-asynchronous-unwind-tables','-fno-builtin','-fomit-frame-pointer','-Wall','-Werror','-S',N+'filter.c','-o',N+'filter.raw.s'],check=True)
# keep code only: everything lands in .text, in one piece
s=[l for l in open(N+'filter.raw.s') if not l.strip().startswith(('.section','.file','.ident','.addrsig','.eabi_attribute','.fpu','.cpu','.syntax','.globl'))]
open(N+'filter.s','w').writelines(s)
subprocess.run(cc+['-c',N+'hook.S','-o',N+'hook.o',f'-DSTATE={STATE}',f'-DBASE={BASE}'],check=True)
o=open(N+'hook.o','rb').read()
shoff,=struct.unpack_from('<I',o,32); n,sx=struct.unpack_from('<HH',o,48)
S=[struct.unpack_from('<10I',o,shoff+40*i) for i in range(n)]
nm=lambda t,x:o[S[t][4]+x:o.index(b'\0',S[t][4]+x)].decode()
sec={nm(sx,s[0]):(i,s) for i,s in enumerate(S)}
ti,t=sec['.text']; code=bytearray(o[t[4]:t[4]+t[5]])
for k in('.data','.bss','.rodata','.rodata.str1.1'): assert k not in sec or sec[k][1][5]==0,k
sy=sec['.symtab'][1]; syms=[struct.unpack_from('<IIIBBH',o,sy[4]+16*i) for i in range(sy[5]//16)]
if '.rel.text' in sec:
    r=sec['.rel.text'][1]
    for i in range(r[5]//8):
        at,info=struct.unpack_from('<II',o,r[4]+8*i); s=syms[info>>8]
        assert info&255==28 and s[5]==ti,(hex(at),info&255)     # R_ARM_CALL inside .text only
        w,=struct.unpack_from('<I',code,at); a=(w&0xffffff); a-=(a>>23)<<24
        struct.pack_into('<I',code,at,(w&0xff000000)|(((s[1]-at)>>2)+a&0xffffff))
sym={nm(sy[6],s[0]):s[1] for s in syms if s[0]}
# patch the two tail calls
for site,h in((0x18f0,'hook1'),(0x19ac,'hook2')):
    assert d[site:site+4]==bytes.fromhex('1cff2fe1')            # bx r12
    struct.pack_into('<I',d,site,0xea000000|((BASE+sym[h]-site-8)>>2&0xffffff))
# The car is asked once whether it has a HUD. Asked too early (the CMU restarted while the
# HUD stayed on) it says no, and the library then sent nothing until its next start.
assert d[0x3ff4:0x3ff8]==bytes.fromhex('a222a0e1')              # lsr r2, r2, #5: "absent" = (status == 0)
struct.pack_into('<I',d,0x3ff4,0xe3a02000)                      # mov r2, #0: never absent
phoff,=struct.unpack_from('<I',d,28); pn,=struct.unpack_from('<H',d,44)
P=[list(struct.unpack_from('<8I',d,phoff+32*i)) for i in range(pn)]
assert P[-1][0]==0x6474e552                                     # GNU_RELRO, optional
data=[p for p in P if p[0]==1][-1]; assert data[2]+data[5]==STATE
data[5]+=0x120                                                  # state behind .bss, same page
P[-1]=[1,OFF,BASE,BASE,len(code),len(code),5,0x1000]
for i,p in enumerate(P): struct.pack_into('<8I',d,phoff+32*i,*p)
assert len(d)<=OFF; d+=bytes(OFF-len(d))+code
open(out,'wb').write(d); print('code',len(code),'bytes, file',len(d),{k:hex(BASE+v) for k,v in sym.items() if k.startswith(('hook','hud'))})
