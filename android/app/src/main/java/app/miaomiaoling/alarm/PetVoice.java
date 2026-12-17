package app.miaomiaoling.alarm;

import android.app.NotificationManager;
import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.os.SystemClock;

// 互动声音与闹钟播放器完全独立，仅在前台主动点击时播放。
final class PetVoice {
    private static final int[] SOUNDS={R.raw.pet0,R.raw.pet1,R.raw.pet2,R.raw.pet3,R.raw.pet4,R.raw.pet5};
    private final Context context;
    private MediaPlayer active;
    private long last;
    PetVoice(Context context){this.context=context;}
    void play(int cat){
        if(cat<0 || cat>=SOUNDS.length || SystemClock.elapsedRealtime()-last<450)return;
        AudioManager audio=context.getSystemService(AudioManager.class);
        NotificationManager notifications=context.getSystemService(NotificationManager.class);
        if(audio.getRingerMode()!=AudioManager.RINGER_MODE_NORMAL ||
            audio.getStreamVolume(AudioManager.STREAM_MUSIC)==0 ||
            notifications.getCurrentInterruptionFilter()!=NotificationManager.INTERRUPTION_FILTER_ALL)return;
        last=SystemClock.elapsedRealtime();
        stop();
        try{
            active=MediaPlayer.create(context,SOUNDS[cat],new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build(),0);
            if(active==null)return;
            active.setVolume(.65f,.65f);
            active.setOnCompletionListener(mp->{if(active==mp)stop();});
            active.setOnErrorListener((mp,what,extra)->{if(active==mp)stop();return true;});
            active.start();
        }catch(RuntimeException e){stop();}
    }
    void stop(){
        MediaPlayer mp=active;active=null;
        if(mp!=null)mp.release();
    }
}
