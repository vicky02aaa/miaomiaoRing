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

# 新铃声各自采用独立的节拍、旋律、伴奏和音色，尾部淡出以便循环。
songs=[
 ('cloud',.51,[76,79,83,86,83,79,74,78,81,85,81,78,72,76,79,83], [48,55,50,57,48,55],0),
 ('bamboo',.28,[72,79,81,0,84,81,79,76,74,76,79,0,81,79,76,72],[48,55,53,55],1),
 ('orbit',.225,[69,76,81,84,83,76,79,83,81,72,76,81,79,71,74,79,76,69,72,76,74,67,71,74],[45,43,41,40,45,43],2),
 ('tea',.39,[67,71,74,78,0,76,74,71,69,72,76,79,78,74,71,67],[43,50,45,50],3),
 ('crystal',.44,[81,88,0,85,83,88,0,86,85,81,83,80,81,0,0,0],[45,47,52,45],4),
 ('pixel',.18,[72,72,0,79,76,0,79,81,84,0,81,79,76,74,72,0,67,71,74,77,79,77,74,71,72,76,79,84,0,0,0,0],[48,52,53,48,43,47,48,55],5),
 ('sunny',.31,[65,69,72,77,76,72,74,69,70,74,77,81,79,76,72,67,69,72,77,0],[41,45,46,48,41],6),
 ('signal',.24,[79,83,86,0,79,83,86,0,81,85,88,0,81,85,88,0,86,83,79,0,86,83,79,0],[55,55,57,57,55,55],7)]
for name,beat,melody,bass,style in songs:
    hz=32000
    buf=[0.]*round(hz*(beat*len(melody)+.45))
    def note(start,midi,timbre,amp):
        if not midi:return
        w=2*pi*440*2**((midi-69)/12)
        decay=[2.1,9,5,4,2.9,6,4,5,3][timbre]
        for j in range(int(start*hz),min(len(buf),int((start+6/decay)*hz))):
            t=(j-int(start*hz))/hz
            env=(1-exp(-[17,180,70,75,125,160,28,90,42][timbre]*t))*exp(-decay*t)
            x=w*t
            if timbre==0:v=sin(x)+.37*sin(x*1.004)+.1*sin(2*x)
            elif timbre==1:v=sin(x)+.48*sin(x*3.01)*exp(-15*t)+.16*sin(x*4.7)*exp(-22*t)
            elif timbre==2:v=sin(x+.88*sin(2*x)*exp(-7*t))
            elif timbre==3:v=sin(x)+.26*sin(x*2.01)+.22*sin(3*x)*exp(-6*t)
            elif timbre==4:v=sin(x)+.32*sin(2.76*x)*exp(-4*t)+.17*sin(4.05*x)*exp(-9*t)
            elif timbre==5:v=sin(x)+.33*sin(3*x)+.2*sin(5*x)+.14*sin(7*x)
            elif timbre==6:v=sin(x+.17*sin(31*t))+.24*sin(2*x)+.13*sin(4*x)
            elif timbre==7:v=sin(x)+.33*sin(2*x)+.2*sin(1.012*x)
            else:v=sin(x)+.38*sin(2*x)
            buf[j]+=amp*env*v
    for i,n in enumerate(melody):
        note(i*beat,n,style,1)
        if n and style in (0,3,6):note(i*beat+.056,n-12,style,.31)
    for i,n in enumerate(bass):
        at=i*beat*len(melody)/len(bass)
        note(at,n,8,.54)
        if style in (1,2,5,6):note(at+beat*1.5,n+7,8,.34)
    scale=26200/max(map(abs,buf))
    with wave.open(str(raw/(name+'.wav')),'wb') as out:
        out.setparams((1,2,hz,0,'NONE',''))
        out.writeframes(struct.pack('<%dh'%len(buf),*(int(x*scale*min(1,(len(buf)-j)/4200)) for j,x in enumerate(buf))))
