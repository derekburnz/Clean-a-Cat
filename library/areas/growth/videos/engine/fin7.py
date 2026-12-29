import sys;sys.argv=['x'];src=open('/tmp/w/stt.py').read().split('for v in')[0];exec(src)
import subprocess,json,numpy as np
for v in('z1','f1','j1'):
    subprocess.run(['ffmpeg','-v','error','-y','-i',f'/tmp/w/out/{v}.mp4','-ac','1','-ar','16000','/tmp/w/s/f.wav'],check=True);x,_=sf.read('/tmp/w/s/f.wav',dtype='float32')
    for a,b,t in json.load(open(f'/tmp/w/web5/{v}.json'))['S']:
        s=r.create_stream();s.accept_waveform(16000,np.concatenate([np.zeros(5000,'f'),x[int(max(0,a-.05)*16000):int((b+.1)*16000)],np.zeros(8000,'f')]));r.decode_stream(s);print(v,t,'=>',s.result.text)
