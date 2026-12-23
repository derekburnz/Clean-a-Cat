import sherpa_onnx as so,soundfile as sf,sys,glob,json
D='/tmp/k/sherpa-onnx-whisper-base.en/base.en-'
r=so.OfflineRecognizer.from_whisper(encoder=D+'encoder.int8.onnx',decoder=D+'decoder.int8.onnx',tokens=D+'tokens.txt',num_threads=4)
for v in sys.argv[1:]:
    x,sr=sf.read(f'/tmp/w/s/{v}_voice.wav',dtype='float32');S=json.load(open(f'/tmp/w/web/{v}.json'))['S']
    for a,b,t in S:
        s=r.create_stream();import numpy as np;s.accept_waveform(sr,np.concatenate([np.zeros(sr//3,'f'),x[int(a*sr):int(b*sr)],np.zeros(sr//2,'f')]));r.decode_stream(s);print(v,round(b-a,2),t,'=>',s.result.text)
