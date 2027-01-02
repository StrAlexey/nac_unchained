"""chain.py PROGRAM BASE: the program between a pretend decoder, a pretend positioning service and a reader, all in a folder of the memory"""
import os,socket,struct,subprocess,sys,threading,time,tempfile,math,signal
import numpy as np
prog,base=sys.argv[1:3]; D=tempfile.mkdtemp(dir='/dev/shm'); J=lambda n:os.path.join(D,n); MAGIC=893600078; bad=0
def ok(n,v,x=''):
    global bad; bad+=not v; print(('ok  ' if v else '!!  ')+n,x)
pos=[54.7,25.0]; mode=['ok']; asked=[0]; conns=[0]
def msg(t,ser,reply,sig,body):
    f=b''; 
    def fld(f,c,s,v): f+=b'\0'*(-len(f)%8); return f+bytes([c,1])+s+b'\0'+v
    f=fld(f,5,b'u',struct.pack('<I',reply))
    if sig: f=fld(f,8,b'g',bytes([len(sig)])+sig+b'\0')
    f2=fld(f,7,b's',struct.pack('<I',4)+b':1.5\0'); h=b'l'+bytes([t,0,1])+struct.pack('<III',len(body),ser,len(f2))+f2; return h+b'\0'*(-len(h)%8)+body
def serve(c):
    conns[0]+=1; b=b''; auth=0; ser=10
    try:
        while 1:
            d=c.recv(4096)
            if not d: return
            b+=d
            if not auth:
                if b'\r\n' in b: assert b[:15]==b'\0AUTH EXTERNAL ',b; c.sendall(b'OK 1234\r\n'); b=b''; auth=1
                continue
            if b.startswith(b'BEGIN\r\n'): b=b[7:]
            while len(b)>=16:
                body,s,fl=struct.unpack('<III',b[4:16]); n=16+(fl+7&~7)+body
                if len(b)<n: break
                m=b[:n]; b=b[n:]; ser+=1
                if b'Hello' in m: r=msg(2,ser,s,b's',struct.pack('<I',4)+b':1.9\0'); c.sendall(r[:20]); time.sleep(.01); c.sendall(r[20:]); continue
                assert m[2]&2 and b'GetData' in m; asked[0]+=1; q=struct.unpack('<I',m[-4-8:-8])[0]; assert q==8
                if mode[0]=='silent': continue
                if mode[0]=='error': c.sendall(msg(3,ser,s,b's',struct.pack('<I',3)+b'no!\0')); continue
                if mode[0]=='junk': c.sendall(os.urandom(300)); continue
                a=b''
                for k,v in ((48,20.0),(32,pos[0]),(33,pos[1]),(50,1.0)): a+=b'\0'*(-len(a)%8); a+=struct.pack('<H',k)+b'\1d\0'; a+=b'\0'*(-len(a)%8)+struct.pack('<d',v)
                c.sendall(msg(2,ser,s,b'a{qv}',struct.pack('<II',len(a),0)+a))
    except (OSError,): pass
L=socket.socket(socket.AF_UNIX); L.bind(J('bus')); L.listen(5)
def acc():
    while 1: threading.Thread(target=serve,args=(L.accept()[0],),daemon=True).start()
threading.Thread(target=acc,daemon=True).start()
class Dec:
    def __init__(s,name,w,h,ver=2,st=None):
        s.w,s.h,s.st=w,h,st or (w+15&~15); s.b=(s.st*h*3//2+4095)&~4095; s.size=4096+4*s.b; s.m=np.zeros(s.size,np.uint8); s.p=J(name); s.tmp=s.p+'.x'; open(s.tmp,'wb').write(bytes(s.size)); s.f=np.memmap(s.tmp,np.uint8,'r+'); s.u=s.f[:4096].view('<u4'); s.u[1]=ver; s.u[3:7]=[w,h,s.st,s.st//2]; s.u[11]=4; s.u[13]=os.getpid(); s.u[112]=7; s.n=0
        for i in range(4): y=4096+i*s.b; s.u[16+i]=y; s.u[48+i]=y+s.st*h
        s.rng=np.random.default_rng(1); s.pics=[s.rng.integers(20,230,(h*3//2,w),np.uint8) for _ in range(3)]; s.show(); os.rename(s.tmp,s.p)
    def show(s):
        i=(s.n)%4; p=s.pics[s.n%3]; s.u[2]+=1; y=int(s.u[16+i]); a=s.f[y:y+s.st*(s.h*3//2)].reshape(-1,s.st); a[:,:s.w]=p; s.u[7]=y; s.u[8]=s.u[48+i]; s.u[10]=i; s.u[12]=s.n; s.u[0]=MAGIC; s.u[2]+=1; s.n+=1
def read():
    f=np.fromfile(J('out'),np.uint8); u=f[:4096].view('<u4'); w,h,st=map(int,u[3:6]); y,c=int(u[7]),int(u[8]); return u,np.vstack([f[y:y+st*h].reshape(h,st)[:,:w],f[c:c+st*(h//2)].reshape(h//2,st)[:,:w]])
def diffbox(o,p):
    d=np.argwhere((o!=p)[:p.shape[0]*2//3]); return None if not len(d) else (int(d[:,1].min()),int(d[:,0].min()),int(d[:,1].max()),int(d[:,0].max()))
def same(dec):       # the picture without the sign: one of the three, to the point
    u,o=read(); return any((o==p).all() for p in dec.pics)
def box(dec,tries=30):
    for _ in range(tries):
        dec.show(); time.sleep(.05); u,o=read(); k=min(range(3),key=lambda i:(o!=dec.pics[i]).sum()); b=diffbox(o,dec.pics[k])
        if b: return b
    return None
def cfg(**k): open(J('cfg.n'),'w').write(''.join('%s=%s\n'%x for x in {**dict(SHOW=1,CAMERAS=1,SIZE=100,LEFT=100,BOTTOM=100,METRES='ru'),**k}.items())); os.rename(J('cfg.n'),J('cfg'))
def log(s): open(J('map.log'),'a').write('18:00:00.000 '+s+'\n')
def start(b=base): return subprocess.Popen([prog,b,J('cfg'),J('a'),J('b'),J('out'),J('map.log'),J('log')],env={**os.environ,'NACU_BUS':J('bus')})
def drive(t,route,speed=25.):       # a position every half a second, along the way
    a=route[0]; e=time.time()+t; run=[0.]
    def f():
        t0=time.time()
        while time.time()<e:
            s=(time.time()-t0)*speed; la,lo=route[0]; lb,lob=route[1]; L=math.hypot((lb-la)*111319,(lob-lo)*111319*math.cos(math.radians(la))); u=s/L; pos[:]=[la+(lb-la)*u,lo+(lob-lo)*u]; time.sleep(.05)
    th=threading.Thread(target=f,daemon=True); th.start(); return th
cfg(); log('the map: full: CARPLAY_CROP_FULL=0,94,800,314 (as set) -> SIZE_FULL=800,314 (as set): drawn 800x314 at 0,0'); log('the map: window: CARPLAY_CROP_WINDOW=136,24,520,370 (as set) -> drawn 360x256 at 0,2'); log('the map: full: CROP_FULL=0,160,800,314 (as set) -> SIZE_FULL=800,314 (as set): drawn 800x314 at 0,0'); log('cluster view now: full (800x314); CarPlay, the cut 0,94,800,314 -> 800x314 at 0,0')
route=[tuple(map(float,x.split(','))) for x in sys.argv[3:5]]; expect=int(sys.argv[5]); cam=[tuple(map(float,x.split(','))) for x in sys.argv[6:8]]
p=start(); time.sleep(.5); ok('no phone map: nothing is given on, nobody is asked',not os.path.exists(J('out')) and conns[0]==0)
a=Dec('a',800,480); time.sleep(.3); a.show(); time.sleep(.1); ok('a picture without a position goes through to the point',same(a))
drive(12,route); b=None; t=time.time()
while time.time()-t<8 and not b: b=box(a,2)
ok('the sign comes, %d'%expect,b is not None,str(b)+' after %.1f s; '%(time.time()-t)+open(J('log')).read().strip().split('\n')[-1]); ok('it lies inside the full cut, lower left',b and b[0]>=10 and b[2]<120 and b[1]>=94 and b[3]<408)
time.sleep(1.2); txt=open(J('log')).read(); ok('the limit is the one of the road',': %d'%expect in txt); ok('no position in the log','54.' not in txt and '25.0' not in txt)
log('cluster view now: window (366x260); CarPlay, the cut 136,24,520,370 -> 360x256 at 0,2'); time.sleep(.5); b=box(a); ok('small map: inside its cut',b and b[0]>=136 and b[2]<656 and b[1]>=24 and b[3]<394,b)
cfg(SHOW=0); time.sleep(2.6); a.show(); time.sleep(.1); ok('SHOW=0: the picture as it was',same(a)); cfg(); time.sleep(2.6); ok('SHOW=1 again',box(a) is not None)
open(J('DISABLED'),'w').close(); time.sleep(2.6); a.show(); time.sleep(.1); ok('DISABLED while it runs: the map goes on, no sign',same(a)); os.remove(J('DISABLED')); time.sleep(2.6); ok('on again',box(a) is not None)
os.rename(J('cfg'),J('cfg.away')); time.sleep(2.6); a.show(); time.sleep(.1); ok('the folder removed while it runs: the map goes on, no sign',same(a)); cfg(); time.sleep(2.6); ok('there again',box(a) is not None)
log('cluster view now: full (800x314); CarPlay, the cut 0,94,800,314 -> 800x314 at 0,0')
mode[0]='silent'; time.sleep(8.5); a.show(); time.sleep(.1); ok('no answers for 8 s: no sign',same(a)); mode[0]='error'; time.sleep(1); ok('the service refuses: alive',p.poll() is None); mode[0]='junk'; time.sleep(11); ok('rubbish on the bus: alive, asks again',p.poll() is None and conns[0]>1,conns[0]); mode[0]='ok'
pos[:]=cam[0]; time.sleep(5.5); drive(9,cam); hs=[]; t=time.time()
while time.time()-t<9:
    b=box(a,1)
    if b: hs.append(b[3]-b[1])
ok('the camera stands above the sign for a while',hs and max(hs)>110 and min(hs)<95,(min(hs or [0]),max(hs or [0]))); txt=open(J('log')).read(); ok('the log tells of it','a camera ahead' in txt)
os.unlink(J('a')); time.sleep(.5); ok('the phone is gone: our picture too',not os.path.exists(J('out')))
v=Dec('a',800,480,ver=1); time.sleep(.5); ok('Android Auto: the very same file',os.stat(J('out')).st_ino==os.stat(J('a')).st_ino); os.unlink(J('a')); time.sleep(.4)
w=Dec('a',1280,592,st=1344); time.sleep(.3); w.show(); time.sleep(.2); u,o=read(); ok('a bigger picture with another stride',tuple(u[3:5])==(1280,592) and o.shape==(888,1280) and sum((o==q).mean()>.97 for q in w.pics)==1)
os.truncate(J('a'),8192); time.sleep(1); ok('a file cut short: alive',p.poll() is None); os.unlink(J('a')); time.sleep(.3); a=Dec('a',800,480)
stop=[0]; torn=[0,0]
def rd():
    while not stop[0]:
        try: u,o=read()
        except Exception: continue
        q=int(u[2]); u2=np.fromfile(J('out'),'<u4',113); 
        if q&1 or u2[2]!=q: continue
        torn[0]+=1; torn[1]+=not any((o==p_).mean()>.95 for p_ in a.pics)
th=threading.Thread(target=rd); th.start()
for _ in range(250): a.show(); time.sleep(.012)
stop[0]=1; th.join(); ok('80 pictures a second: none is torn',torn[0]>50 and not torn[1],torn)
r=open('/proc/%d/stat'%p.pid).read().split(); p.send_signal(signal.SIGTERM); ok('ends when told',p.wait(3)==0); ok('leaves no big file behind',not os.path.exists(J('out.own')))
for n,d in (('empty',b''),('rubbish',os.urandom(5000)),('half',open(base,'rb').read()[:500000])):
    open(J('bb'),'wb').write(d); p=start(J('bb')); time.sleep(.3); a.show(); time.sleep(.2); ok('a base that is %s: the map goes on'%n,p.poll() is None and same(a)); p.terminate(); p.wait(); ok('  --check says no',subprocess.run([prog,'--check',J('bb')],capture_output=True).returncode==1)
import shutil; shutil.rmtree(D); print('ALL RIGHT' if not bad else '!! %d WRONG'%bad); sys.exit(bad>0)
