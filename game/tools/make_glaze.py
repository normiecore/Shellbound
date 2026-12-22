"""Makes the two textures of the glaze. Run from the top of the repository."""
import numpy as np; from PIL import Image
n=512; r=np.random.default_rng(3)
f=np.fft.fftfreq(n)*n; k=np.hypot(*np.meshgrid(f,f)); k[0,0]=1
def fb(b,lo,seed):
    q=np.fft.fft2(np.random.default_rng(seed).normal(size=(n,n)))*k**-b*(k>=lo)*(k<160); q=np.real(np.fft.ifft2(q)); return (q-q.mean())/q.std()
h=fb(1.75,4,1); gx=np.roll(h,-1,1)-np.roll(h,1,1); gy=np.roll(h,-1,0)-np.roll(h,1,0); s=1/(4*gx.std())
l=fb(1.6,3,2); e=lambda a:np.clip(a*127+128,0,255)
Image.fromarray(np.stack([e(gx*s),e(gy*s),e(h/3),e(l/3)],-1).astype('u1')).save('game/look/tex/glaze.png')
# specks: each cell holds one, R its height, G its own shade
m=46; c=n/m; P=(np.stack(np.meshgrid(np.arange(m),np.arange(m),indexing='ij'),-1)+r.random((m,m,2)))*c; H=r.uniform(.45,1,(m,m)); S=r.random((m,m)); y,x=np.mgrid[0:n,0:n]; R=np.zeros((n,n)); G=np.zeros((n,n)); cy,cx=(y/c).astype(int),(x/c).astype(int)
for dy in(-1,0,1):
    for dx in(-1,0,1):
        a,b=(cy+dy)%m,(cx+dx)%m; py=P[a,b,0]; px=P[a,b,1]; d=np.hypot((y-py+n/2)%n-n/2,(x-px+n/2)%n-n/2); v=H[a,b]*np.clip(1.25-d/(c*.62),0,1); q=v>R; R[q]=v[q]; G[q]=S[a,b][q]
Image.fromarray((np.stack([R/R.max(),G,R*0],-1)*255).astype('u1')).save('game/look/tex/speck.png')
