import sys; S=sys.argv[1]; sys.path.insert(0,S+"/pylib")
from unicorn import *; from unicorn.arm_const import *
def run(path,text):
    b=open(path,'rb').read(); u=Uc(UC_ARCH_ARM,UC_MODE_ARM); u.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_A9)
    u.mem_map(0,0x10000); u.mem_write(0,b[:0x9000]); u.mem_map(0x100000,0x10000)
    sp=0x104000; src=0x108000; u.mem_write(src,text.encode()+b'\0')
    u.reg_write(UC_ARM_REG_SP,sp); u.reg_write(UC_ARM_REG_R6,src); u.reg_write(UC_ARM_REG_R1,0); u.reg_write(UC_ARM_REG_R12,0)
    u.reg_write(UC_ARM_REG_R7,text.encode()[0] if text else 0)
    u.emu_start(0x5364,0x56d4,count=200000)
    assert u.reg_read(UC_ARM_REG_PC)==0x56d4 and u.reg_read(UC_ARM_REG_SP)==sp
    return bytes(u.mem_read(sp+40,256)).split(b'\0')[0].decode('utf-8','replace')
old,new=S+"/mcp/hud/x/cp-hud-mod/libpatch-blmjcicarplay.so",S+"/menu/cp-menu.so"
M=dict(zip("ẠạẢảẸẹẺẻẼẽỊịỤụỦủỸỹ","ĄąÅåĘęĖėĒēĮįŲųŮůŶŷ"))
for t in("Rẽ phải","Rẽ trái","Nguyễn Huệ","Lê Lợi","Chợ Lạc","Điện Biên Phủ","Đường Mỹ Phước"): print(t,"|",run(old,t),"|",run(new,t))
bad=0
for cp in list(range(0x20,0x7f))+list(range(0xa0,0x250))+list(range(0x1e00,0x1f00))+[0x4e2d,0x1f600]:
    c=chr(cp); e=M.get(c) or run(old,"a"+c+"b")[1:-1]; r=run(new,"a"+c+"b")
    if r!="a"+e+"b": bad+=1; print("BAD",hex(cp),r,e)
L="Rẽ phải "*40; r=run(new,L); print("long ok",len(r.encode())<=255,"bad",bad)
