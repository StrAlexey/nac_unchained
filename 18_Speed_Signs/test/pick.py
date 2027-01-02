"""a straight piece of a real road with a camera near its end, for chain.py: LAT,LON LAT,LON LIMIT (twice: the sign, the camera)"""
import math,sys
C=[tuple(map(float,l.split(';')[:2])) for l in open(sys.argv[2])if l.strip().endswith(';1')]; w=sys.argv[3]=='winter'
for l in open(sys.argv[1]):
    f=l.rstrip().split(';')
    if f[6]=='65535' or not int(f[4 if w else 2]) or len(f[7])<60 or int(f[0])>4: continue
    p=[tuple(int(x)/1e7 for x in q.split()) for q in f[7].split(',') if q]; k=math.cos(math.radians(p[0][0])); m=lambda a,b:((b[0]-a[0])*111319,(b[1]-a[1])*111319*k); L=math.hypot(*m(p[0],p[-1]))
    if L<500: continue
    d=m(p[0],p[-1]); off=lambda q:abs(m(p[0],q)[0]*d[1]-m(p[0],q)[1]*d[0])/L
    if max(map(off,p))>7: continue
    for c in C:
        if abs(c[0]-p[0][0])>.02 or abs(c[1]-p[0][1])>.03 or off(c)>12: continue
        al=(m(p[0],c)[0]*d[0]+m(p[0],c)[1]*d[1])/L
        if 250<al<L-60:
            at=lambda s:'%.7f,%.7f'%(p[0][0]+d[0]/L*s/111319,p[0][1]+d[1]/L*s/111319/k)
            print(at(max(0,al-700)),at(al),f[4 if w else 2],at(max(0,al-200)),at(al+50)); sys.exit()
