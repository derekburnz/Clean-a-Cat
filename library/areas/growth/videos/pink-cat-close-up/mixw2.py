import numpy as np,soundfile as sf,subprocess
A='/home/user/Clean-a-Cat/assets/clean-a-cat/audio/';SR=48000;D=11.4;N=int(D*SR)
def ld(p):
    r=subprocess.run(['ffmpeg','-v','error','-i',A+p+'.ogg','-f','f32le','-ac','2','-ar','48000','-'],capture_output=True,check=True).stdout
    return np.frombuffer(r,'f4').reshape(-1,2).astype('f8')
o=np.zeros((N,2));m=ld('music/CleanACat_Music_SpaB');s=SR;w=int(.4*SR);a=m[s:s+N].copy();k=np.linspace(0,1,w)[:,None];a[-w:]=a[-w:]*np.cos(k*np.pi/2)+m[s-w:s]*np.sin(k*np.pi/2);o+=a*.2
def add(n,t,g,l=None):
    x=ld('sfx/CleanACat_Sfx_'+n)
    if l: x=np.tile(x,(int(np.ceil(l*SR/len(x))),1))[:int(l*SR)].copy();f=int(.06*SR);x[:f]*=np.linspace(0,1,f)[:,None];x[-f:]*=np.linspace(1,0,f)[:,None]
    i=(int(t*SR)+np.arange(len(x)))%N;o[i]+=x*g   # runs past the end back to the start, so the loop has no gap
A1,B,C,Dn,E,F,G=1.0,2.55,4.05,5.85,6.65,8.6,9.7
add('Meow_3',.12,.9);add('Purr_2',.35,.8);add('RevealChime',.0,.25)
add('SpongeLoop',A1+.05,.9,B-A1-.05);add('SpongeLoop',B+.05,.9,C-B-.05)
for i,t in enumerate([1.25,1.6,1.95,2.25,2.8,3.15,3.5,3.8]):add('BrushSwish_%d'%(i%3+1),t,.35);add('MudPlop',t+.08,.3)
add('RinseLoop',C+.12,1.0,1.6);add('BubblePop_1',C+.6,.4);add('BubblePop_2',C+1.1,.4)
add('FurShake',Dn+.02,.9);add('DryerHum',E+.15,.8,1.7)
for i,t in enumerate([7.4,7.75,8.05,8.3]):add('BubblePop_%d'%(i%3+1),t,.45)
add('BowPop',F+.34,.8);add('RevealChime',G-.02,.4);add('Meow_1',G+.25,.6);add('Purr_1',G+.6,1.3)
sf.write('raw.wav',o,SR,subtype='FLOAT')
I=lambda p:float(subprocess.run(f"ffmpeg -hide_banner -i {p} -af ebur128 -f null - 2>&1 | grep -E '^ +I:' | tail -1",shell=True,capture_output=True,text=True).stdout.split()[1])
g=-14-I('raw.wav')
for _ in range(3):
    subprocess.run(['ffmpeg','-v','error','-y','-i','raw.wav','-af',f'volume={g}dB,alimiter=limit=0.82:attack=3:release=60:level=0','-ar','48000','w2.wav'],check=True);g+=-14-I('w2.wav')
