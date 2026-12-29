# автовозврат против поддельной таблицы экранов, тачскрина и dbus-send: python3 t.py ПРОГРАММА [qemu-arm] ; разом все случаи
import os,sys,struct,time,tempfile,subprocess,threading,shutil
PROG=sys.argv[1].split(); ARM='qemu' in sys.argv[1]; EV='<iiHHi' if ARM else '<qqHHi'; SEC=3
BASE=[(5,'RWHDStatusBar'),(5,'LWHDStatusBar'),(-2,'HMI_2121_BackgroundPanel')]; CP=[(0,'INTERNET_0008')]; CP7=[(7,'INTERNET_6003'),(0,'INTERNET_0006Skin')]
class U:
    def __init__(s,words='climate radio media menu apps',state='2',owner='true',sec=SEC,ok=True,back=CP):
        s.d=tempfile.mkdtemp(); p=s.d+'/proc/77'; os.makedirs(p); k=s.d+'/qipc_sharedmemory_shmitemszonesuifwkovipabc'; open(k,'w').close(); low=os.stat(k).st_ino&65535
        open(p+'/maps','w').write('00001000-00002000 r--p 0 0:0 1 /x\n00002000-00006000 rw-s 00000000 00:04 1 /SYSV5101%04x (deleted)\n'%low); s.mem=p+'/mem'; s.back=back; s.put(CP)
        os.mkfifo(s.d+'/touch'); s.t=os.open(s.d+'/touch',os.O_RDWR); s.calls=s.d+'/calls'
        open(s.d+'/dbus','w').write('#!/bin/sh\necho "$*" >> %s\ncase "$*" in *NameHasOwner*) echo "   boolean %s";; *getCEDeviceList*) printf "   int32 0\\n   array [\\n      string \\"dev-1\\"\\n   ]\\n   uint16 1\\n";; *getConnectionState*dev-1*) printf "   int32 0\\n   int32 1\\n   int32 %s\\n";; *requestShow*) %s;; esac\n'%(s.calls,owner,state,'cp %s/next %s'%(s.d,s.mem) if ok else 'echo Error >&2; exit 1')); os.chmod(s.d+'/dbus',0o755)
        s.table(back,s.d+'/next'); e=dict(os.environ,NACU_TMP=s.d,NACU_PROC=s.d+'/proc',NACU_KEYDIR=s.d,NACU_TOUCH=s.d+'/touch',NACU_DBUS=s.d+'/dbus')
        s.p=subprocess.Popen(PROG+[str(sec),words],env=e,stderr=open(s.d+'/err','w'))
    def table(s,r,f,n=None):
        r=[x for x in r if x[0]!=0]+[x for x in r if x[0]==0]+BASE; b=struct.pack('<II',len(r) if n is None else n,0)
        for z,nm in r: c=bytearray(424); struct.pack_into('<i',c,0x14,z); c[0x9c:0x9c+len(nm)]=nm.encode(); b+=c
        open(f+'.w','wb').write(b'\0'*0x2000+b.ljust(0x4000,b'\0')); shutil.copyfile(f+'.w',f)
    def put(s,r,n=None): s.table(r,s.mem,n)
    def ev(s,*l): os.write(s.t,b''.join(struct.pack(EV,0,0,*x) for x in l+((0,0,0),)))
    def tap(s): s.ev((3,57,5),(3,53,100)); s.ev((3,57,-1))
    def shows(s): 
        try: return sum('requestShowCPMainScreen' in x for x in open(s.calls))
        except OSError: return 0
    def log(s): return open(s.d+'/nacu11-return.log').read()
    def end(s):
        s.p.terminate(); c=s.p.wait(); err=open(s.d+'/err').read(); return c==0 and 'ERROR' not in err and 'runtime error' not in err
def on(u,r): time.sleep(1.8); u.put(r)
def simple(r,want,hold=5,**k):
    def f():
        u=U(**k); on(u,r); time.sleep(hold); n=u.shows(); return u,n==want,n
    return f
def tapped():
    u=U(); on(u,[(0,'CLIMATE_0061')])
    for i in range(5): time.sleep(1.5); u.tap()
    a=u.shows(); time.sleep(1.8); b=u.shows(); time.sleep(3); return u,(a,b,u.shows())==(0,0,1),(a,b,u.shows())
def still():
    u=U(); on(u,[(0,'RADIO_0001')]); u.ev((3,57,5),(3,53,100)); time.sleep(5); a=u.shows(); u.ev((3,57,-1)); time.sleep(4.3); return u,(a,u.shows())==(0,1),(a,u.shows())
def once():
    u=U(ok=True,back=[(0,'RADIO_0001')]); on(u,[(0,'RADIO_0001')]); time.sleep(12); return u,u.shows()==1 and 'did not come' in u.log(),u.shows()
def again():
    u=U(); on(u,[(0,'RADIO_0001')]); time.sleep(5); a=u.shows(); u.put([(0,'MEDIA_0001')]); time.sleep(5); return u,(a,u.shows())==(1,2) and u.log().count('is back')==2,(a,u.shows())
def popup():
    u=U(); on(u,[(0,'MEDIA_0001'),(3,'VOLUME_1')]); time.sleep(4.5); a=u.shows(); u.put([(0,'MEDIA_0001')]); time.sleep(1.8); b=u.shows(); time.sleep(2.6); return u,(a,b,u.shows())==(0,0,1),(a,b,u.shows())
def walk():
    u=U(); on(u,[(0,'RADIO_0001')])
    for x in ('CLIMATE_0061','MEDIA_0001','SETTINGS_0004','CLIMATE_0055'): time.sleep(2); u.put([(0,x)])
    a=u.shows(); time.sleep(4.5); return u,(a,u.shows())==(0,1),(a,u.shows())
def never():
    u=U(); u.put([(0,'RADIO_0001')]); time.sleep(6); return u,u.shows()==0,u.shows()
def gone():
    u=U(); on(u,[(0,'RADIO_0001')]); open(u.mem,'w').close(); shutil.rmtree(u.d+'/proc/77'); time.sleep(5); return u,u.shows()==0 and u.p.poll() is None,u.shows()
def bad():
    u=U(); time.sleep(1.8); u.put([(0,'RADIO_0001')],n=9999); time.sleep(5); return u,u.shows()==0 and 'not as known' in u.log(),u.shows()
def notouch():
    u=U(); os.remove(u.d+'/touch'); u.end(); u.p=subprocess.Popen(PROG+['3','radio'],env=dict(os.environ,NACU_TMP=u.d,NACU_PROC=u.d+'/proc',NACU_KEYDIR=u.d,NACU_TOUCH=u.d+'/none',NACU_DBUS=u.d+'/dbus'),stderr=open(u.d+'/err','w')); on(u,[(0,'RADIO_0001')]); time.sleep(5); return u,u.shows()==0,u.shows()
T={'радио -> CarPlay':simple([(0,'RADIO_0001')],1),'климат':simple([(0,'CLIMATE_0061')],1),'медиа':simple([(0,'MEDIA_0001')],1),'приложения':simple([(0,'INTERNET_0006Skin')],1),'меню над CarPlay':simple(CP7+[(1,'HMI_2115_Menu')],1),
 'настройки':simple([(0,'SETTINGS_0004')],0),'точка доступа над CarPlay':simple(CP7+[(1,'INTERNET_0204Skin')],0),'звонок':simple([(0,'PHONE_0004SkinLogic.qml')],0),'навигация НАКа':simple([(0,'NAVI_0001')],0),'камера над радио':simple([(0,'RADIO_0001'),(3,'DRIVE_0158SkinLogic.qml')],0),
 'голос':simple([(0,'RADIO_0001'),(7,'SPEECHRECO_0001')],0),'список радио':simple([(0,'RADIO_0013')],0),'CarPlay в зоне 7':simple(CP7,0),'радио не в списке':simple([(0,'RADIO_0001')],0,words='climate'),'айфон отключён':simple([(0,'RADIO_0001')],0,state='4'),'айфон подключается':simple([(0,'RADIO_0001')],0,state='1'),
 'службы CarPlay нет':simple([(0,'RADIO_0001')],0,owner='false'),'вызов с ошибкой: один раз':simple([(0,'RADIO_0001')],1,hold=9,ok=False),'касания сдвигают срок':tapped,'палец лежит':still,'не вышло: одна попытка':once,'второй уход':again,'окно громкости':popup,'переходы по экранам':walk,'CarPlay не было':never,'таблица пропала':gone,'чужая таблица':bad,'нет тачскрина':notouch}
R={}
def run(k): 
    try: u,ok,v=T[k](); c=u.end(); R[k]=(ok and c,v,'' if ok and c else u.log()[-900:]+open(u.d+'/err').read()[:600]); shutil.rmtree(u.d,ignore_errors=True)
    except Exception as e: R[k]=(False,repr(e),'')
th=[threading.Thread(target=run,args=(k,)) for k in T]; [x.start() for x in th]; [x.join() for x in th]
for k in T: print('PASS' if R[k][0] else 'FAIL',k,R[k][1]); print(R[k][2]) if not R[k][0] else None
print('ВСЕ ПРОШЛИ' if all(x[0] for x in R.values()) else 'НЕ ПРОШЛИ',len(T))
