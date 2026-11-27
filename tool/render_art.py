import math, sys, zlib, struct
from array import array

def add(a,b): return (a[0]+b[0],a[1]+b[1],a[2]+b[2])
def sub(a,b): return (a[0]-b[0],a[1]-b[1],a[2]-b[2])
def mul(a,s): return (a[0]*s,a[1]*s,a[2]*s)
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a):
    l=math.sqrt(dot(a,a)) or 1.0
    return (a[0]/l,a[1]/l,a[2]/l)

def sweep(path, section, nu, nv):
    """Tube le long de path(t) ; section(t, a) donne (x, y) dans le repère local."""
    pts=[]; prev_n=None
    for i in range(nu):
        t=i/(nu-1)
        p=path(t); d=norm(sub(path(min(1,t+1e-4)),path(max(0,t-1e-4))))
        if prev_n is None:
            ref=(0,0,1) if abs(d[2])<0.9 else (1,0,0)
            n=norm(cross(d,ref))
        else:
            n=norm(sub(prev_n,mul(d,dot(prev_n,d))))
        prev_n=n; b=cross(d,n); ring=[]
        for j in range(nv):
            a=2*math.pi*j/nv; x,y=section(t,a)
            ring.append(add(p,add(mul(n,x),mul(b,y))))
        pts.append(ring)
    nrm=[]
    for i in range(nu):
        row=[]
        for j in range(nv):
            du=sub(pts[min(nu-1,i+1)][j],pts[max(0,i-1)][j])
            dv=sub(pts[i][(j+1)%nv],pts[i][(j-1)%nv])
            nn=norm(cross(dv,du))
            if dot(nn,sub(pts[i][j],path(i/(nu-1))))<0: nn=mul(nn,-1)
            row.append(nn)
        nrm.append(row)
    return pts,nrm

def render(meshes, W, H, shade, ss=2):
    w,h=W*ss,H*ss
    zb=array('f',[-1e9])*(w*h); col=bytearray(w*h*4)
    scale=ss*min(W,H)/2.0
    for pts,nrm in meshes:
        nu=len(pts); nv=len(pts[0])
        for i in range(nu-1):
            for j in range(nv):
                k=(j+1)%nv
                for tri in (((i,j),(i+1,j),(i+1,k)),((i,j),(i+1,k),(i,k))):
                    P=[pts[a][b] for a,b in tri]; N=[nrm[a][b] for a,b in tri]
                    X=[w/2+p[0]*scale for p in P]; Y=[h/2-p[1]*scale for p in P]
                    x0=max(0,int(min(X))); x1=min(w-1,int(max(X))+1)
                    y0=max(0,int(min(Y))); y1=min(h-1,int(max(Y))+1)
                    if x0>x1 or y0>y1: continue
                    den=(Y[1]-Y[2])*(X[0]-X[2])+(X[2]-X[1])*(Y[0]-Y[2])
                    if abs(den)<1e-9: continue
                    for y in range(y0,y1+1):
                        py=y+0.5
                        for x in range(x0,x1+1):
                            px=x+0.5
                            l0=((Y[1]-Y[2])*(px-X[2])+(X[2]-X[1])*(py-Y[2]))/den
                            if l0<-0.002: continue
                            l1=((Y[2]-Y[0])*(px-X[2])+(X[0]-X[2])*(py-Y[2]))/den
                            if l1<-0.002: continue
                            l2=1-l0-l1
                            if l2<-0.002: continue
                            z=l0*P[0][2]+l1*P[1][2]+l2*P[2][2]
                            q=y*w+x
                            if z<=zb[q]: continue
                            zb[q]=z
                            n=norm((l0*N[0][0]+l1*N[1][0]+l2*N[2][0],
                                    l0*N[0][1]+l1*N[1][1]+l2*N[2][1],
                                    l0*N[0][2]+l1*N[1][2]+l2*N[2][2]))
                            if n[2]<0: n=(-n[0],-n[1],-n[2])
                            r,g,b=shade(n,(l0*P[0][0]+l1*P[1][0]+l2*P[2][0],l0*P[0][1]+l1*P[1][1]+l2*P[2][1],z))
                            col[q*4:q*4+4]=bytes((r,g,b,255))
    # réduction avec lissage des bords
    out=bytearray(W*H*4)
    for y in range(H):
        for x in range(W):
            R=G=B=A=0
            for dy in range(ss):
                for dx in range(ss):
                    q=((y*ss+dy)*w+x*ss+dx)*4
                    if col[q+3]:
                        R+=col[q]; G+=col[q+1]; B+=col[q+2]; A+=1
            if A:
                o=(y*W+x)*4
                out[o:o+4]=bytes((R//A,G//A,B//A,255*A//(ss*ss)))
    return out

def png(path,W,H,data):
    raw=b''.join(b'\0'+bytes(data[y*W*4:(y+1)*W*4]) for y in range(H))
    ch=lambda t,c: struct.pack('>I',len(c))+t+c+struct.pack('>I',zlib.crc32(t+c))
    open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,H,8,6,0,0,0))+ch(b'IDAT',zlib.compress(raw,9))+ch(b'IEND',b''))

def band(v,c,s): return math.exp(-((v-c)/s)**2)
def clamp(v): return 0 if v<0 else 255 if v>255 else int(v)

def reflect(n): return (2*n[2]*n[0], 2*n[2]*n[1], 2*n[2]*n[2]-1)

def chrome(n,p):
    r=reflect(n)
    # un studio sombre avec des boîtes à lumière, déformé pour l'effet liquide
    u=r[0]+0.16*math.sin(3.1*p[1]+2.2*p[0]); v=r[1]+0.18*math.sin(2.7*p[0]-1.7*p[1])
    i=14+26*max(0,v)
    i+=235*band(v,0.62,0.13)+150*band(v,0.18,0.035)+90*band(v,-0.12,0.025)
    i+=210*band(u,-0.74,0.09)*(0.4+0.6*max(0,v+0.5))+170*band(u,0.55,0.05)
    i+=120*band(v,-0.72,0.16)
    i+=190*max(0,1-n[2])**3
    return clamp(i*0.98),clamp(i),clamp(i*1.04)

def red(n,p):
    r=reflect(n)
    u=r[0]+0.1*math.sin(4*p[1]); v=r[1]
    d=max(0,dot(n,norm((-0.5,0.6,0.62))))
    base=(120+135*d, 6+48*d*d, 16+46*d*d)
    gloss=250*band(u,-0.62,0.12)+190*band(u,0.5,0.06)+150*band(v,0.7,0.1)
    rim=150*max(0,1-n[2])**3
    s=min(255,gloss+rim)/255
    return tuple(clamp(c+(255-c)*s) for c in base)

def hero():
    def path(t):
        a=t*2*math.pi*0.92-0.4
        return (-1.9+3.8*t, 0.30*math.sin(a*1.35)-0.12, 0.35*math.cos(a))
    def section(t,a):
        tw=t*2.3*math.pi
        rx=0.62+0.22*math.sin(t*math.pi*3.0); ry=0.30+0.10*math.cos(t*math.pi*4.0)
        c,s=math.cos(a),math.sin(a)
        x=rx*math.copysign(abs(c)**0.8,c); y=ry*math.copysign(abs(s)**0.8,s)
        y+=0.07*math.sin(3*a+t*9)
        return (x*math.cos(tw)-y*math.sin(tw), x*math.sin(tw)+y*math.cos(tw))
    return sweep(path,section,420,150)

def twist():
    def path(t):
        return (0.07*math.sin(t*7.0), 1.86-3.72*t, 0.0)
    def section(t,a):
        tw=t*4.1*math.pi+0.5
        env=math.sin(math.pi*(0.06+0.9*t))**0.45
        rx=0.58*env; ry=0.21*env
        c,s=math.cos(a),math.sin(a)
        x=rx*math.copysign(abs(c)**0.72,c); y=ry*math.copysign(abs(s)**0.72,s)
        return (x*math.cos(tw)-y*math.sin(tw), x*math.sin(tw)+y*math.cos(tw))
    return sweep(path,section,430,110)

if __name__=='__main__':
    kind,out=sys.argv[1],sys.argv[2]
    if kind=='chrome':
        W,H=900,640
        png(out,W,H,render([hero()],W,H,chrome))
    else:
        W,H=300,600
        shade = red if kind=='red' else chrome
        # échelle calée sur la largeur : la forme va jusqu'à ±1,86 en hauteur
        pts,nrm=twist()
        pts=[[mul(p,0.98) for p in r] for r in pts]
        png(out,W,H,render([(pts,nrm)],W,H,shade))
