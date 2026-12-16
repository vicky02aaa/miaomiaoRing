"""离线合成两段首尾留白的循环铃声，只需 Python 标准库。"""
from math import sin,pi,exp
from pathlib import Path
import wave,struct
raw = Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw'
for name,notes,step in [('dawn',[72,76,79,84,None,83,79,76,74,None,67,72,76,79,None,None],.42),
                        ('bells',[86,81,None,83,86,None,81,78,None,79,83,None,78,74,None,None],.32)]:
    hz=32000
    buf=[0.]*round(hz*step*len(notes))
    for i,n in enumerate(notes):
        if n is None: continue
        w=2*pi*440*2**((n-69)/12)
        for j in range(int(hz*step*i),len(buf)):
            t=j/hz-i*step
            env=(1-exp(-90*t))*exp(-3.7*t)*min(1,(len(buf)-j)/3000)
            buf[j]+=env*(sin(w*t)+.18*sin(2.005*w*t)+.14*sin(w*t/2)+.11*sin(3*w*t)*exp(-10*t))
    with wave.open(str(raw/(name+'.wav')),'wb') as out:
        out.setparams((1,2,hz,0,'NONE',''))
        scale=28500/max(map(abs,buf))
        out.writeframes(struct.pack('<%dh'%len(buf),*(int(x*scale) for x in buf)))
