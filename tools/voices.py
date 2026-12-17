"""六只猫的合成叫声。滑音、谐波与共振峰模拟喵声，首尾留出循环间隔。"""
from pathlib import Path
import wave
import numpy as np

rate = 32000
raw = Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw'
for i, calls in enumerate([[(.12,.98,415), (1.7,.72,370)],
                           [(.1,.32,570),(.55,.46,660),(1.48,.65,590)],
                           [(.12,1.35,306),(1.94,.58,348)],
                           [(.12,.48,480),(.75,.65,530)],
                           [(.1,.85,690), (1.4,.5,610)],
                           [(.12,.62,350),(.94,.38,415), (1.5,.45,365)]]):
    y=np.zeros(rate*3)
    for start,duration,pitch in calls:
        t=np.arange(int(rate*duration))/rate
        u=t/duration
        f=pitch*np.interp(u,[0,.1,.32,.57,.88,1],[.68,.92,1.31,1.25,.78,.61])
        f*=1+.022*np.sin(2*np.pi*(6+i)*t)+.006*np.sin(2*np.pi*31*t)
        a=np.cumsum(f)*2*np.pi/rate
        x=np.zeros_like(t)
        for k in range(1,14):
            h=k*f
            gain=.46/k+.36*np.exp(-((h-1050+430*u)/370)**2)+.25*np.exp(-((h-2600+1450*u)/520)**2)
            x+=gain*np.sin(a*k+.29*k*k)
        x*=np.sin(np.pi*u)**.68*(.83+.12*np.sin(2*np.pi*(21+3*i)*t))
        j=int(start*rate)
        y[j:j+len(x)]+=x
    y=np.tanh(1.3*y)
    with wave.open(str(raw/f'mew{i}.wav'),'wb') as w:
        w.setparams((1,2,rate,0,'NONE','NONE'))
        w.writeframes((y*27000).astype('<i2').tobytes())
