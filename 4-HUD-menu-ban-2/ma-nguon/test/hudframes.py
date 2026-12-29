# HUD pictures from what the patched library would really send
import sys,json; src=open('test/emu.py').read(); exec(src[:src.index("frames=[")])
g=open('test/emu_glyph.py').read().split('old,new=')[0]; a=sys.argv; sys.argv=['x','..']; exec(g.replace('S=sys.argv[1]','S=".."')); 
def fr(cap,c,icon,dist,unit,spl,name,kmh,**k):
    m=CP(); m.cfg=cfg(c,**k) if c else None; t=run('cp-menu.so',name); m.u.mem_write(N,t.encode()+b'\0'); x,nm,_=m.frame(icon,dist,unit,spl,3)
    return dict(cap=cap,arrow=x[0]>0,dist=('%g'%(x[1]/10))+' '+{1:'m',3:'km'}[x[2]] if x[1] else '',spl=x[3],name=t if nm==N else nm,kmh=kmh)
C=(1,1,1,0,0,0); H_=(1,1,1,0,0,3000)
json.dump([fr('Tắt "Rút gọn tên đường"',(1,1,0,0,0,0),35,3000,1,50,'Đường Nguyễn Văn Linh',42,m='C'),
fr('Bật "Rút gọn tên đường"',C,35,3000,1,50,'Đường Nguyễn Văn Linh',42,m='C'),
fr('Chế độ cao tốc: còn 8 km, chưa hiện chỉ đường',C,35,80,3,120,'Cao tốc Long Thành',98,h=H_,m='H'),
fr('Chế độ cao tốc: còn 2.5 km, hiện chỉ đường',C,35,25,3,120,'Cao tốc Long Thành',98,h=H_,m='H'),
fr('Chế độ "Luôn hiện": còn 8 km vẫn hiện',C,35,80,3,120,'Cao tốc Long Thành',98,h=C,m='H'),
fr('Bật "Tắt toàn bộ mod HUD"',C,35,3000,1,50,'Quốc lộ 1A',42,x='X'),
fr('Tắt "Mũi tên"',(1,1,1,1,0,0),35,3000,1,50,'Đường Nguyễn Văn Linh',42,m='C'),
fr('Tắt "Khoảng cách và thanh vạch"',(1,1,1,0,1,0),35,3000,1,50,'Đường Nguyễn Văn Linh',42,m='C')],open('shots/hud.json','w'),ensure_ascii=False)
