"""原创八小节猫咪小曲。主唱轻滑入音，电琴、低音与高声部交替。"""
from pathlib import Path
import wave
import numpy as np

rate = 32000
raw = Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw'
# 每小节四拍，以半拍为单位记录旋律；负数休止，0 延长。
songs = {
 'chatcat': (114, 60, [0,5,0,7,9,5,7,0], [
 [4,0,7,9,7,0,-1,-1],[9,0,7,5,4,2,0,-1],
 [4,0,7,9,12,0,9,-1],[7,0,2,0,7,0,-1,-1],
 [9,0,12,14,12,0,9,-1],[5,0,9,12,9,0,5,-1],
 [7,9,11,14,12,11,9,7],[4,0,2,0,1,0,0,-1]]),
 'muttercat': (86, 62, [0,4,9,5,2,7,5,0], [
 [7,0,4,0,2,4,0,-1],[7,0,0,11,7,0,-1,-1],
 [9,0,7,4,4,0,2,-1],[5,0,0,4,2,0,-1,-1],
 [2,0,5,0,9,0,7,-1],[7,0,11,0,14,0,11,-1],
 [12,0,9,0,5,0,4,2],[4,0,2,0,1,0,0,-1]]),
 'meetingcat': (122, 58, [0,7,9,5,0,2,7,0], [
 [1,0,4,7,12,0,7,-1],[11,0,7,2,7,0,-1,-1],
 [9,0,9,11,12,0,16,-1],[12,0,9,0,5,0,4,-1],
 [4,7,12,0,16,0,12,0],[14,0,9,5,9,0,5,-1],
 [7,0,11,14,17,0,14,11],[12,0,7,4,1,0,0,-1]])
}

def render(name,tempo,key,roots,melody):
    beat=60/tempo
    mix=np.zeros(round(rate*32*beat))
    def note(at,length,midi,gain,voice):
        t=np.arange(round(length*beat*rate))/rate
        duration=length*beat
        hz=440*2**((midi-69)/12)
        env=np.minimum(1,t/.023)*np.minimum(1,(duration-t)/.080)
        if voice in ('mi','ao'):
            # 以稳定音高为主，鼻音起声，再渐变到开口元音。
            u=t/duration
            cents=-34*np.exp(-t/.034)+7*np.sin(32*t)*np.minimum(1,t/.28)-18*u**7
            phase=np.cumsum(hz*2**(cents/1200))*(2*np.pi/rate)
            vowel=np.interp(u,[0,.18,.50,1],[360,490,810,485])
            x=np.sin(phase)
            for k in range(2,9):
                h=k*hz
                weight=.29*np.exp(-((h-vowel)/390)**2)+(.10 if voice=='mi' else .056)*np.exp(-((h-1950)/590)**2)
                x+=np.sin(k*phase)*weight*np.minimum(1,t/.064)
            env*=np.sin(np.pi*u)**.46
        else:
            p=2*np.pi*hz*t
            x=np.sin(p)+.32*np.sin(2*p)*np.exp(-6*t)+.13*np.sin(3*p)*np.exp(-9*t)
            env*=np.exp(-t*(1.8 if voice=='bass' else 3.6))
        i=round(at*beat*rate)
        mix[i:i+len(t)]+=gain*(env*x)[:len(mix)-i]
    for bar,(root,line) in enumerate(zip(roots,melody)):
        start=bar*4
        triad=[root,root+(3 if root in (2,4,9) else 4),root+7]
        for n in (0,2):
            note(start+n,1.8,key+root-24,.18,'bass')
        for i,k in enumerate([0,1,2,1,0,2,1,2]):
            note(start+i*.5,1.05,key+triad[k]-12,.20,'keys')
        for i,value in enumerate(line):
            if value<=0:continue
            j=i+1
            while j<8 and line[j]==0:j+=1
            pitch=0 if value==1 else value
            a=start+i*.5
            length=(j-i)*.46
            note(a,length,key+pitch,.39,'mi' if bar%2==0 else 'ao')
            if name=='meetingcat' and bar>=2 and i%2==0:
                note(a+.025,length,key+max(n for n in triad+[-5] if n<=pitch-3),.15,'ao')
            if name=='chatcat' and bar%2:
                note(a,length,key+pitch-12,.22,'mi')
            if i==0:
                note(a,1.4,key+pitch+12,.065,'bell')
    for delay,level in [(.047,.10),(.099,.065),(.152,.04)]:
        n=int(delay*rate)
        mix[n:]+=level*mix[:-n].copy()
    mix*=np.minimum(1,np.arange(len(mix))[::-1]/(.12*rate))
    mix=np.tanh(mix*1.35)
    pcm=np.round(mix*27500/max(abs(mix))).astype('<i2')
    assert np.isfinite(mix).all() and abs(pcm[0])+abs(pcm[-1])==0
    with wave.open(str(raw/(name+'.wav')),'wb') as f:
        f.setparams((1,2,rate,len(pcm),'NONE','NONE'))
        f.writeframes(pcm.tobytes())
    print(name,len(pcm)/rate,20*np.log10(np.std(pcm)/32768))
if __name__=='__main__':
    for name,args in songs.items():render(name,*args)
