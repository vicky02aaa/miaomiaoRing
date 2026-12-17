"""生成原创木琴短句，固定节拍和包络，结尾留出自然衰减。"""
import math
import struct
import wave
from pathlib import Path

rate = 24000
notes = [72,76,79,83,81,79,76,0,74,77,81,84,83,79,0,0,
         76,79,84,88,86,84,81,79,77,76,74,79,72,0,0,0]
samples = [0.] * (len(notes)*7500)
for i,n in enumerate(notes):
    if not n:
        continue
    w = 2*math.pi*440*2**((n-69)/12)
    for k in range(min(rate,len(samples)-i*7500)):
        t=k/rate
        value=math.sin(w*t)+.23*math.sin(2*w*t)*math.exp(-6*t)+.12*math.sin(4.01*w*t)*math.exp(-15*t)
        if i%4==0:
            value+=.35*math.sin(w*t/2)
        samples[i*7500+k]+=min(1,t*250)*math.exp(-6*t)*value
path=Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw/morning.wav'
with wave.open(str(path),'wb') as out:
    out.setparams((1,2,rate,0,'NONE',''))
    out.writeframes(b''.join(struct.pack('<h',round(16000*x)) for x in samples))
