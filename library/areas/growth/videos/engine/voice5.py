import sys,json,re,subprocess,numpy as np,soundfile as sf
from kokoro_onnx import Kokoro
k=Kokoro('/tmp/k/kokoro-v1.0.onnx','/tmp/k/voices-v1.0.bin');SR=48000
ALT='--adam' in sys.argv;args=[a for a in sys.argv[1:] if a[0]!='-']
# voice, heard speed, semitones up, level. Raised by playback rate alone (Kokoro speaks slower first), so nothing is time stretched: atempo doubles short words and sounds like an echo. No wobble.
V={'me':('am_adam',1.22,4,1) if ALT else ('af_heart',1.25,.5,1),'bea':('bf_emma',1.12,0,.9),'mo':('am_puck',1.15,1,.9),'cat':('af_nicole',1.1,4,.9),'cat2':('af_nicole',1.1,3,.9),'cat3':('af_nicole',1.0,2.5,.9)}
# Sneezes: the breathy voice, spelled as sounds. A speech checker hears these as "Achoo"; other voices came out as "not you".
PH={'cat':'ˈɑːtʃˈuː!','cat2':'ˈɑːtʃˈuː!','cat3':'hˈɑː ɑːtʃˈuː!'}
syl=lambda w:max(1,len(re.findall(r'[aeiouy]+',w.lower())))+.4
def say(v,txt):
    vo,sp,pi,_=V[v];return k.create(PH.get(v) or txt,voice=vo,speed=sp/2**(pi/12),lang='en-us',is_phonemes=v in PH)
def clean(a,sr,r):
    a=np.asarray(a,np.float32);i=np.where(abs(a)>abs(a).max()*.025)[0];a=a[max(0,i[0]-240):i[-1]+360];a[-300:]*=np.linspace(1,0,300);a=a/abs(a).max()*.6
    sf.write('/tmp/w/s/r.wav',a,sr);subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/w/s/r.wav','-af',f'aresample={SR}:filter_size=64,asetrate={SR*r:.1f},aresample={SR}:filter_size=64','-ac','1','/tmp/w/s/r2.wav'],check=True)
    return sf.read('/tmp/w/s/r2.wav',dtype='float32')[0]
for s in args:
    t=.12;ch=[np.zeros(int(t*SR),np.float32)];W=[];S=[]
    for ln in open(f'/tmp/w/s/{s}.txt'):
        v,gap,txt=ln.strip().split('|');vo,sp,pi,vol=V[v];r=2**(pi/12)
        a,sr=say(v,txt)
        a=clean(a,sr,r)
        if txt=='Just, achoo!':a=np.concatenate([clean(*say(v,'Just.'),r),np.zeros(int(.12*SR),'f'),clean(*say('cat',''),2**(V['cat'][2]/12))])
        a=a/max(1e-3,np.sqrt((a**2).mean()))*.1*vol;d=len(a)/SR
        ws=txt.split();e=np.concatenate([[0],np.cumsum([syl(w)+(.8 if re.search(r'[,.]$',w) and w is not ws[-1] else 0) for w in ws])]);e=e/e[-1]*d
        S.append([round(t,3),round(t+d,3),txt])
        for j,w in enumerate(ws):W.append([w,round(t+e[j],3),round(t+e[j+1],3),len(S)-1])
        g=float(gap);ch+=[a,np.zeros(int(g*SR),np.float32)];t+=d+int(g*SR)/SR
    x=np.concatenate(ch);sf.write(f'/tmp/w/s/{s}{'b' if ALT else ''}_voice.wav',x,SR);json.dump({'S':S,'W':W,'end':t},open(f'/tmp/w/web5/{s}{'b' if ALT else ''}.json','w'));print(s,round(t,2),[(i,q[0]) for i,q in enumerate(S)])
