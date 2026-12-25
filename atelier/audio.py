from pathlib import Path
import numpy as np, wave
from scipy.signal import butter,sosfilt
root=Path(__file__).resolve().parents[1]/'jeu/sons'
root.mkdir(exist_ok=True)
sr=22050
rng=np.random.default_rng(821)
def time(d): return np.arange(int(sr*d))/sr
def air(t,hz): return sosfilt(butter(2,hz,fs=sr,output='sos'),rng.normal(size=len(t)))
def drum(t,f): return np.exp(-11*t)*(np.sin(6.283*f*t-4*np.exp(-53*t))+.35*np.sin(9.47*f*t)+.38*air(t,3200)*np.exp(-60*t))
def save(name,v):
    v[:100]*=np.linspace(0,1,100);v[-100:]*=np.linspace(1,0,100)
    with wave.open(str(root/(name+'.wav')),'wb') as f:
        f.setparams((1,2,sr,0,'NONE','NONE')); f.writeframes((v/max(abs(v))*27000).astype('<i2').tobytes())
t=time(.42)
save('pas',air(t,600)*np.exp(-25*t)+.095*air(t,6000)*np.exp(-17*t)+.27*drum(t,74))
save('impact',drum(t,88)+air(t,4000)*np.exp(-40*t))
save('elan',air(t,780)*np.exp(-210*(t-.122)**2))
save('appel',drum(t,492)+.5*drum(t,738))
for name,beat in [('place',.28),('urgence',.18),('accueil',.33)]:
    v=np.zeros(len(time(beat*48)))
    for i in range(48):
        p=int(i*beat*sr);t=time(min(beat*1.9,(len(v)-p)/sr))
        note=[147,220,294,330,392,440,588][[0,2,4,3,1,0,5,4,6,5,3,2][i//4]]
        w=.12*air(t,5900)*np.exp(-40*t)
        if i%12 in [0,3,5,8,10] or name=='urgence' and i%3==1: w+=.52*drum(t,[90,161,122][i%3])
        if i%4==0 or i%12==7: w+=.48*drum(t,note)+.19*np.sin(6.283*note*t)*np.exp(-5*t)
        v[p:p+len(t)]+=w
    save(name,v)
t=time(12);v=air(t,450)*(.4+.18*np.sin(2.094*t))+.019*air(t,4800)
for p in (1,1.19,4,7.5,7.81,8.12):
    b=time(.18);v[int(sr*p):int(sr*p)+len(b)]+=.07*np.sin(3.14159*b/.18)**2*np.sin(6.283*(2400+300*np.sin(19*b))*b)
save('vent',v)
