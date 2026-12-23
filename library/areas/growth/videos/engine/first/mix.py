import json,subprocess,sys
A='/home/user/Clean-a-Cat/assets/clean-a-cat/audio/'
for v in sys.argv[1:]:
    m=json.load(open(f'/tmp/w/{v}.json'));D=m['d'];inp=[];f=[];lab=[]
    for i,c in enumerate(m['c']):
        n,t,g=c[:3];ln=c[3] if len(c)>3 else None;p,b=n.split('/')
        fn=A+p+'/'+(b if b.startswith('Ui_') else {'music':'Music_','sfx':'Sfx_'}[p]+b);fn=fn.replace(p+'/',p+'/CleanACat_')+'.ogg'
        inp+=['-i',fn];x=f'[{i}:a]aresample=48000,aformat=channel_layouts=stereo,'
        if p=='music':x+=f'atrim=0:{D},afade=t=in:d=0.15,afade=t=out:st={D-1}:d=1,volume={g*.9:.3f}'
        else:
            if ln:x+=f'atrim=0:{ln},afade=t=in:d=0.08,afade=t=out:st={ln-.15}:d=0.15,'
            x+=f'volume={g*.6:.3f},adelay={int(t*1000)}:all=1'
        f.append(x+f'[a{i}]');lab.append(f'[a{i}]')
    f.append(''.join(lab)+f'amix=inputs={len(lab)}:normalize=0,apad,atrim=0:{D},loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000[o]')
    subprocess.run(['ffmpeg','-v','error','-y',*inp,'-filter_complex',';'.join(f),'-map','[o]',f'/tmp/w/{v}.wav'],check=True)
