# the reply "no HUD" at start-up must not silence the library for the rest of the session
import sys; src=open('test/emu.py').read(); exec(src[:src.index("N=0x10b000; n=0")])
def absent(img,status):
    m=CP(img); u=m.u; u.reg_write(R[0],1); u.reg_write(R[1],status); u.reg_write(UC_ARM_REG_SP,0x108000); u.reg_write(UC_ARM_REG_LR,0x200800)
    u.emu_start(0x3fd4,0x4030,count=100); assert u.reg_read(UC_ARM_REG_PC)==0x4030; return u.mem_read(0xfa99,1)[0]
print('original: absent flag after 0 ->',absent(OLD,0),', after 1 ->',absent(OLD,1))
assert absent(OLD,0)==1
got=[absent(NEW,s) for s in(0,1,2,255)]; print('menu build:',got); assert got==[0]*4; print('latch ok')
