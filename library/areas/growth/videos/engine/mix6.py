"""mix6.py: the mix for voice6.py voices (python mix6.py <scene>). The voice gets one plain gain and no compressor,
the effects have their own limiter so they never push the voice down, and the music still dips under speech.
Target -16 LUFS: on both first stories the last limiter then took 1.4 dB at most off the voice."""
import json,subprocess,sys
A='/home/user/Clean-a-Cat/assets/clean-a-cat/audio/'
for v in sys.argv[1:]:
    m=json.load(open(f'/tmp/w/{v}.json'));D=m['d'];inp=['-i',f'/tmp/w/s6/{v}_voice.wav'];f=[];lab=[]
    f.append('[0:a]aresample=48000,volume=2.0,aformat=channel_layouts=stereo,apad,asplit=2[vo][sc]')
    for i,c in enumerate(m['c'],1):
        n,t,g=c[:3];ln=c[3] if len(c)>3 else None;p,b=n.split('/')
        inp+=['-i',A+p+'/CleanACat_'+{'music':'Music_','sfx':'Sfx_'}[p]+b+'.ogg'];x=f'[{i}:a]aresample=48000,aformat=channel_layouts=stereo,'
        if p=='music': f.append(x+f'atrim=0:{D},afade=t=in:d=0.1,afade=t=out:st={D-.9}:d=0.9,volume={g*.75:.3f}[mu]')
        else:
            if ln:x+=f'atrim=0:{ln:.3f},afade=t=in:d=0.06,afade=t=out:st={max(0,ln-.15):.3f}:d=0.15,'
            f.append(x+f'volume={g*.5:.3f},adelay={int(t*1000)}:all=1[a{i}]');lab.append(f'[a{i}]')
    f.append('[mu][sc]sidechaincompress=threshold=0.03:ratio=5:attack=15:release=260[md]')
    f.append(''.join(lab)+f'amix=inputs={len(lab)}:normalize=0,alimiter=limit=0.6:attack=3:release=60:level=0[fx]');f.append(f'[vo][md][fx]amix=inputs=3:normalize=0,atrim=0:{D},anull[o]')
    subprocess.run(['ffmpeg','-v','error','-y',*inp,'-filter_complex',';'.join(f),'-map','[o]','-c:a','pcm_f32le','/tmp/w/raw.wav'],check=True)
    I=lambda p:float(subprocess.run(f"ffmpeg -hide_banner -i {p} -af ebur128 -f null - 2>&1 | grep -E '^ +I:' | tail -1",shell=True,capture_output=True,text=True).stdout.split()[1])
    gain=-16-I('/tmp/w/raw.wav')
    for _ in range(3):  # one fixed gain and a soft limiter: automatic leveling lifts the tail of every word, which sounds like a room
        subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/w/raw.wav','-af',f'volume={gain:.2f}dB,alimiter=limit=0.82:attack=3:release=60:level=0','-ar','48000','-c:a','pcm_s16le',f'/tmp/w/{v}.wav'],check=True);gain+=-16-I(f'/tmp/w/{v}.wav')
    print(v,D,subprocess.run(f"ffmpeg -hide_banner -i /tmp/w/{v}.wav -af ebur128=peak=true -f null - 2>&1 | grep -E '^ +(I|Peak):'",shell=True,capture_output=True,text=True).stdout.split())
