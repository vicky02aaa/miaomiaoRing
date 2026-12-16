package app.miaomiaoling.alarm;

import android.content.Context;
import android.media.*;
import android.net.Uri;
import android.os.*;
import android.util.Log;

// 始终使用闹钟音频通道。仅读取系统音量，绝不修改用户的系统设置。
final class Player {
    static final AudioAttributes AUDIO=new AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();
    private MediaPlayer player;
    private final Handler timer = new Handler(Looper.getMainLooper());
    private final Context app;
    Player(Context c){ app=c; }
    void play(int tone,boolean loop,boolean fade) {
        stop();
        try {
            Uri uri = tone==2 ? RingtoneManager.getActualDefaultRingtoneUri(app,RingtoneManager.TYPE_ALARM) : null;
            if (uri==null) uri=Uri.parse("android.resource://"+app.getPackageName()+"/"+
                (tone==1 ? R.raw.bells : R.raw.dawn));
            MediaPlayer p=player=new MediaPlayer();
            p.setAudioAttributes(AUDIO);
            p.setDataSource(app,uri);
            p.setLooping(loop);
            p.setOnErrorListener((mp,what,extra)->{ if(player==mp) fallback(tone,loop,fade); return true; });
            p.setOnPreparedListener(mp->{
                if(player!=mp) return;
                float start=fade ? .12f : 1f;
                mp.setVolume(start,start);
                mp.start();
                if(fade) for(int i=1;i<=30;i++) {
                    final float v=start+(1-start)*i/30;
                    timer.postDelayed(()->{if(player==mp) mp.setVolume(v,v);},1000L*i);
                }
                if(!loop) timer.postDelayed(this::stop,5000);
            });
            p.prepareAsync();
        } catch(Exception e) {
            Log.w("Meow","铃声不可用",e);
            fallback(tone,loop,fade);
        }
    }
    private void fallback(int tone,boolean loop,boolean fade) {
        stop();
        if(tone!=0) play(0,loop,fade);
        else if(loop) RingService.vibrate(app);
    }
    void stop() {
        timer.removeCallbacksAndMessages(null);
        if(player!=null) { player.release(); player=null; }
    }
}
