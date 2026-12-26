"""Minimal virtual pointer for the isolated Sway test. Never use a session socket."""
import os, socket, struct, time
path = os.environ['XDG_RUNTIME_DIR']
if not path.startswith('/tmp/cove-dock.') or path != os.environ['HOME'] + '/run':
    raise SystemExit('Not a Dock test runtime')
s=socket.socket(socket.AF_UNIX)
s.connect(path+'/wayland-1')
def msg(obj,op,*args):
    data=b''.join(arg if isinstance(arg,bytes) else struct.pack("I",arg) for arg in args)
    s.sendall(struct.pack("IHH",obj,op,len(data)+8)+data)
# Get the display registry, bind zwlr_virtual_pointer_manager_v1,
# and create a virtual pointer on the only seat.
msg(1,1,2)
msg(1,0,3)
buf=b''
def read():
    chunk = s.recv(8192)
    if not chunk: raise SystemExit('Test compositor closed')
    return chunk

while True:
    while len(buf)<8:buf+=read()
    obj,op,n=struct.unpack_from("IHH",buf)
    while len(buf)<n:buf+=read()
    data,buf=buf[8:n],buf[n:]
    if obj==2 and op==0 and b'zwlr_virtual_pointer_manager_v1' in data:
        msg(2,0,data[:-4],1,4)
        msg(4,0,0,5)
    if obj==3:break
for line in open(path+'/actions'):
    op,*args=line.strip().split()
    tick=int(time.monotonic()*1000)&0xffffffff
    if op=='set':
        msg(5,1,tick,*map(int,args),1024,768)
    else:
        msg(5,2,tick,{'button1':272,'button2':274,'button3':273}[args[0]],int(op=='press'))
    msg(5,4)
