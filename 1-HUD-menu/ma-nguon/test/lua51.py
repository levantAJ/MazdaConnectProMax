#!/usr/bin/env python3
# minimal "lua" command: lua FILE|- args, real Lua 5.1 engine
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../pylib51'))
import lupa.lua51 as l
L=l.LuaRuntime(encoding=None); a=sys.argv[1:]; src=sys.stdin.buffer.read() if a[0]=='-' else open(a[0],'rb').read()
t=L.table(); [t.__setitem__(i,v.encode()) for i,v in enumerate(a)]; L.globals()[b'arg']=t
r=L.eval(b"function(s) local f,e=loadstring(s); if not f then io.stderr:write(e,'\\n') return 1 end; local ok,e=xpcall(f,debug.traceback); if not ok then io.stderr:write(tostring(e),'\\n') return 1 end return 0 end")(src)
sys.stdout.flush(); sys.exit(r)
