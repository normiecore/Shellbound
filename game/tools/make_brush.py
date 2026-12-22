# Tileable paint texture. R: broad brush dabs, G: fine streaks, B: soft clouds, A unused.
import numpy as np
from PIL import Image
N=512; rng=np.random.default_rng(4)
yy,xx=np.mgrid[0:N,0:N].astype(float)
def dabs(n,L,W,ang,spread):
    a=np.full((N,N),.5)
    for _ in range(n):
        cx,cy=rng.random(2)*N; t=ang+rng.normal(0,spread); l=L*rng.uniform(.6,1.4); w=W*rng.uniform(.6,1.4); v=rng.random()
        dx=(xx-cx+N/2)%N-N/2; dy=(yy-cy+N/2)%N-N/2
        u=dx*np.cos(t)+dy*np.sin(t); s=-dx*np.sin(t)+dy*np.cos(t)
        edge=np.clip(1.6-((u/l)**4+(s/w)**2)*1.6,0,1)
        bristle=.75+.25*np.sin(s*1.9+rng.random()*6)*np.sin(s*.7+3)
        m=np.clip(edge*1.5,0,1)*bristle*.85
        a=a*(1-m)+v*m
    return a
def fbm(beta):
    f=np.fft.fftfreq(N)[:,None]**2+np.fft.fftfreq(N)[None]**2; f[0,0]=1
    F=np.fft.fft2(rng.normal(size=(N,N)))*f**(-beta/2); F[0,0]=0
    a=np.fft.ifft2(F).real; r=a.argsort(axis=None).argsort().reshape(N,N)/N/N
    return r
R=dabs(900,46,13,.35,.5); G=dabs(1500,60,3.5,0,.07); B=fbm(1.75)
im=np.stack([R,G,B],-1); im=(im-im.min((0,1)))/(im.max((0,1))-im.min((0,1)))
Image.fromarray((im*255).astype('uint8')).save('brush.png')
