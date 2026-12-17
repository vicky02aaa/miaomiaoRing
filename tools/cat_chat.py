"""原创猫咪对话闹铃：完全合成，不使用任何公开视频、人声或采样。"""
import numpy as np
import wave
from pathlib import Path

rate=32000
raw=Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw'
# 不同音色和节奏模拟猫咪互相应答；不是现有网络音频的复刻。
tracks={
 'chatcat':[(.12,.58,310,0),(.81,.48,355,1),(1.45,.54,520,2),(2.08,.68,465,2),(3.02,.78,335,0)],
 'muttercat':[(.1,.31,448,1),(.49,.28,482,0),(.85,.42,407,1),(1.57,.30,464,2),(1.96,.54,381,0),(2.66,.73,410,1)],
 'meetingcat':[(.15,.48,585,2),(.73,.64,320,0),(1.53,.45,490,1),(2.1,.4,630,2),(2.63,.74,360,0),(3.46,.48,520,1)],
}
for name, calls in tracks.items():
    y=np.zeros(int(rate*4.5))
    for start,duration,pitch,kind in calls:
        t=np.arange(int(rate*duration))/rate
        u=t/duration
        curve=[(.70,1.02,1.20,.87,.57),(.85,1.22,.94,1.1,.7),(.69,1.35,1.28,.85,.65)][kind]
        f=pitch*np.interp(u,[0,.18,.42,.76,1],curve)
        f*=1+.035*np.sin(2*np.pi*(7+kind)*t)+.009*np.sin(2*np.pi*29*t)
        phase=np.cumsum(f)*2*np.pi/rate
        x=np.zeros_like(t)
        for k in range(1,15):
            h=k*f
            formant=(.7*np.exp(-((h-(780+kind*150-330*u))/300)**2)
                     +.36*np.exp(-((h-(2150-780*u))/470)**2)+.30/k)
            x+=formant*np.sin(phase*k+.31*k*k)
        x*=np.sin(np.pi*u)**.55
        x*=.85+.12*np.sin(2*np.pi*(19+kind*4)*t)
        idx=int(start*rate)
        y[idx:idx+len(x)]+=x
    y=np.tanh(y*1.3)
    y=y/max(np.max(np.abs(y)),1e-6)*.77
    with wave.open(str(raw/f'{name}.wav'),'wb') as w:
        w.setparams((1,2,rate,0,'NONE','NONE'));w.writeframes((y*32767).astype('<i2').tobytes())
