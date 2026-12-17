"""只生成互动音，不覆盖闹钟铃声。源录音与许可见 docs/PET_AUDIO.md。"""
from pathlib import Path
import sys, subprocess
from scipy.io import wavfile
from scipy import signal
import numpy as np

rate = 32000
raw = Path(__file__).resolve().parents[1]/'android/app/src/main/res/raw'
samples = subprocess.check_output(['ffmpeg','-v','error','-i',sys.argv[1],'-ac','1','-ar',str(rate),'-f','f32le','-'])
source=np.frombuffer(samples,dtype='<f4')
# 每只猫截取不同的自然音节，只微调语速和音色，保留起音与尾音。
for i,(start,end,speed,cut) in enumerate([
    (11.38,12.91,.96,4800),(16.46,17.51,1.08,6900),
    (8.09,10.28,.87,3900),(30.40,31.57,1.02,5900),
    (27.96,28.78,1.04,4300),(13.88,15.41,1.0,5600)]):
    x=source[round(start*rate):round(end*rate)]
    x=signal.sosfiltfilt(signal.butter(4,[285,cut],fs=rate,btype='bandpass',output='sos'),x)
    x=signal.resample_poly(x,100,round(speed*100))
    # 削弱底噪，避免结尾截断和播放爆音。
    rms=np.sqrt(np.maximum(0,signal.fftconvolve(x*x,np.ones(960)/960,mode='same')))
    x*=np.minimum(1,rms/(np.percentile(rms,95)*.24))
    x[:960]*=np.linspace(0,1,960)
    x[-3200:]*=np.linspace(1,0,3200)
    x=np.tanh(.095*x/np.std(x))
    x*=min(1,.74/np.max(np.abs(x)))
    wavfile.write(raw/f'pet{i}.wav',rate,np.round(x*32767).astype('<i2'))
