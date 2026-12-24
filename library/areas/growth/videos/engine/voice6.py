"""voice6.py: the story voice, clean. Reads <name>.txt (who|pause in seconds|line per row) and writes
<name>_voice.wav (48 kHz) and <name>.json with every line's start and end (same shape as voice5.py).

What changed from voice5.py, and why (issue 4160):
- English sounds come from misaki, the phoneme library Kokoro was trained with, not espeak. espeak's sounds are
  what made words come out not quite English.
- The trend sound is made the way the trend makes it: read at a normal pace, then played faster like a tape
  (pitch and pace rise together, nothing is time stretched). One resample, no atempo, no wobble.
- One gain for the whole track, no per line levelling and no compressor, so word tails are not lifted.

The defaults are Derek's pick of 2026-12-23 ("number 2 adam clean"): am_adam, 3 semitones up, pace 1.17.

    python voice6.py <name> [--voice am_adam] [--semis 3] [--pace 1.17] [--engine kokoro|supertonic] [--sid 8]
"""
import sys,json,re,argparse,numpy as np,soundfile as sf,librosa
SR=48000
def trim(a,sr,thr=.02,pre=.004,post=.03):
    a=np.asarray(a,np.float32);i=np.where(abs(a)>abs(a).max()*thr)[0];a=a[max(0,i[0]-int(pre*sr)):i[-1]+int(post*sr)].copy()
    n=int(.02*sr);a[-n:]*=np.linspace(1,0,n)**2;a[:int(.003*sr)]*=np.linspace(0,1,int(.003*sr));return a
def tape(a,sr,semis):
    """Play faster like a tape: pitch and pace both rise by 2**(semis/12)."""
    r=2**(semis/12);return librosa.resample(a,orig_sr=sr*r,target_sr=SR,res_type='soxr_vhq')
class Kok:
    def __init__(s,d):
        from kokoro_onnx import Kokoro;from misaki import en
        s.k=Kokoro(d+'kokoro-v1.0.onnx',d+'voices-v1.0.bin');s.g=en.G2P(trf=False,british=False,fallback=None)
    def say(s,text,voice,speed):
        ph,_=s.g(text)
        if '+' in voice:voice=np.mean([s.k.get_voice_style(v) for v in voice.split('+')],axis=0)   # an even blend of two voices
        return s.k.create(ph,voice=voice,speed=speed,is_phonemes=True)
class Sup:
    def __init__(s,d):
        import sherpa_onnx as so;S=d+'sherpa-onnx-supertonic-3-tts-int8-2026-05-11/';s.so=so
        s.t=so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(supertonic=so.OfflineTtsSupertonicModelConfig(duration_predictor=S+'duration_predictor.int8.onnx',text_encoder=S+'text_encoder.int8.onnx',vector_estimator=S+'vector_estimator.int8.onnx',vocoder=S+'vocoder.int8.onnx',tts_json=S+'tts.json',unicode_indexer=S+'unicode_indexer.bin',voice_style=S+'voice.bin'),num_threads=4,provider='cpu')))
    def say(s,text,sid,speed):
        c=s.so.GenerationConfig();c.sid=int(sid);c.num_steps=16;c.speed=speed;c.extra['lang']='en'
        a=s.t.generate(text,c);return np.array(a.samples,np.float32),a.sample_rate
syl=lambda w:max(1,len(re.findall(r'[aeiouy]+',w.lower())))+.4
def build(rows,eng,voice,semis,pace,lufs=-16.0):
    """rows: [(pause after, text)]. pace is the heard pace against the engine's own normal reading."""
    r=2**(semis/12);t=.12;ch=[np.zeros(int(t*SR),np.float32)];S=[];W=[]
    for gap,txt in rows:
        a,sr=eng.say(txt,voice,pace/r);a=tape(trim(a,sr),sr,semis);d=len(a)/SR;build.speech=getattr(build,'speech',0)+d-.03/r
        ws=txt.split();e=np.concatenate([[0],np.cumsum([syl(w)+(.8 if re.search(r'[,.]$',w) and w is not ws[-1] else 0) for w in ws])]);e=e/e[-1]*d
        S.append([round(t,3),round(t+d,3),txt])
        for j,w in enumerate(ws):W.append([w,round(t+e[j],3),round(t+e[j+1],3),len(S)-1])
        g=int(float(gap)*SR);ch+=[a,np.zeros(g,np.float32)];t+=d+g/SR
    x=np.concatenate(ch)
    import pyloudnorm as pyln
    x=x*10**((lufs-pyln.Meter(SR).integrated_loudness(x))/20);pk=abs(x).max()
    if pk>.89:x*=.89/pk   # one gain for the whole track, never a limiter
    return x,{'S':S,'W':W,'end':t}
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('name');p.add_argument('--voice',default='am_adam');p.add_argument('--semis',type=float,default=3);p.add_argument('--pace',type=float,default=1.17)
    p.add_argument('--engine',default='kokoro');p.add_argument('--sid',default=8);p.add_argument('--models',default='/tmp/v/dl/');p.add_argument('--dir',default='.');a=p.parse_args()
    eng=Kok(a.models) if a.engine=='kokoro' else Sup(a.models)
    rows=[(l.strip().split('|')[1],l.strip().split('|')[2]) for l in open(f'{a.dir}/{a.name}.txt') if l.strip()]
    x,j=build(rows,eng,a.voice if a.engine=='kokoro' else a.sid,a.semis,a.pace)
    sf.write(f'{a.dir}/{a.name}_voice.wav',x,SR);json.dump(j,open(f'{a.dir}/{a.name}.json','w'));print(a.name,round(j['end'],2),[(i,q[0]) for i,q in enumerate(j['S'])])
