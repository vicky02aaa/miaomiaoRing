package app.miaomiaoling.alarm;

import android.content.*;
import android.widget.Toast;
import android.media.*;
import android.net.Uri;
import android.os.*;
import android.util.Log;

// 普通模式走闹钟通道，耳机模式走媒体通道。仅读取系统音量，绝不修改用户的系统设置。
final class Player {
    static final AudioAttributes AUDIO=new AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();
    // 新内置铃声使用负编号，避免占用已导入文件的编号。
    private static final int[] EXTRA={R.raw.cloud,R.raw.bamboo,R.raw.orbit,R.raw.tea,
        R.raw.crystal,R.raw.pixel,R.raw.sunny,R.raw.signal,R.raw.pet0,R.raw.pet1,R.raw.pet2,R.raw.pet3,R.raw.pet4,R.raw.pet5,R.raw.chatcat,R.raw.muttercat,R.raw.meetingcat,R.raw.morning,R.raw.laowu_neige};
    private MediaPlayer player;
    private int rampSeconds=30, previewMs=5000;
    void ramp(int seconds){rampSeconds=RiseRules.ramp(seconds);}
    private final Handler timer = new Handler(Looper.getMainLooper());
    private final Context app;
    Player(Context c){ app=c; }
    private BroadcastReceiver noisy;
    private static final AudioAttributes MEDIA=new AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();
    private float gain(){return app.createDeviceProtectedStorageContext().getSharedPreferences("alarms_v1",Context.MODE_PRIVATE).getInt("gain",100)/100f;}
    private int route(MediaPlayer mp){
        try{
            AudioDeviceInfo d;
            if(Build.VERSION.SDK_INT>=36){
                java.util.List<AudioDeviceInfo> devices=mp.getRoutedDevices();
                if(devices.size()!=1)return -1;
                d=devices.get(0);
            }else if(Build.VERSION.SDK_INT>=28)d=mp.getRoutedDevice();else return -1;
            return d!=null&&OutputPolicy.accept(d.getType())?d.getId():-1;
        }catch(RuntimeException ignored){return -1;}
    }
    private void silent(boolean loop){
        stop();
        if(loop)RingService.vibrate(app);
        else Toast.makeText(app,"未确认耳机输出，请检查连接和媒体音量",Toast.LENGTH_LONG).show();
    }
    // 先静音启动，再读取实际路由。断开后本轮不恢复音频。
    private void begin(MediaPlayer mp,boolean phones,boolean loop,boolean fade){
        if(mp!=player)return;
        int id=phones?route(mp):0;
        if(phones){
            if(id<0||app.getSystemService(AudioManager.class).getStreamVolume(AudioManager.STREAM_MUSIC)==0){
                silent(loop);return;
            }
            if(Build.VERSION.SDK_INT>=28)mp.addOnRoutingChangedListener((AudioRouting.OnRoutingChangedListener)r->{
                if(player==mp&&route(mp)!=id)silent(loop);
            },timer);
        }
        final float scale=gain();
        float start=(fade?.12f:1f)*scale;
        mp.setVolume(start,start);
        if(fade){
            final long startAt=SystemClock.elapsedRealtime();
            timer.postDelayed(new Runnable(){
                public void run(){
                    if(player!=mp)return;
                    long elapsed=SystemClock.elapsedRealtime()-startAt;
                    float gain=RiseRules.gain(elapsed,rampSeconds)*scale;
                    mp.setVolume(gain,gain);
                    if(elapsed<rampSeconds*1000L)timer.postDelayed(this,200);
                }
            },200);
        }
        if(!loop)timer.postDelayed(this::stop,previewMs);
    }
    void play(int tone,boolean loop,boolean fade,boolean phones) {
        if(phones&&Build.VERSION.SDK_INT<28){silent(loop);return;}
        previewMs=tone==-19?31000:tone<=-15&&tone>=-17?24000:5000;
        stop();
        try {
            Uri uri = tone==2 ? RingtoneManager.getActualDefaultRingtoneUri(app,RingtoneManager.TYPE_ALARM) : null;
            if (uri==null) uri=Uri.parse("android.resource://"+app.getPackageName()+"/"+
                (tone<0&&tone>=-EXTRA.length ? EXTRA[-tone-1] : tone==1 ? R.raw.bells : R.raw.dawn));
            MediaPlayer p=player=new MediaPlayer();
            p.setAudioAttributes(phones?MEDIA:AUDIO);
            if(phones){
                noisy=new BroadcastReceiver(){
                    @Override public void onReceive(Context c,Intent i){if(player==p)silent(loop);}
                };
                IntentFilter filter=new IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY);
                if(Build.VERSION.SDK_INT>=33)app.registerReceiver(noisy,filter,Context.RECEIVER_NOT_EXPORTED);
                else app.registerReceiver(noisy,filter);
            }
            if(tone>=3)p.setDataSource(Sounds.file(app,tone).getAbsolutePath());
            else p.setDataSource(app,uri);
            p.setLooping(loop);
            p.setOnErrorListener((mp,what,extra)->{ if(player==mp) fallback(tone,loop,fade,phones); return true; });
            // 异步准备卡住时也必须进入备用音频流程；切换铃声后旧回调失效。
            Runnable deadline=()->{if(player==p)fallback(tone,loop,fade,phones);};
            timer.postDelayed(deadline,8000);
            p.setOnPreparedListener(mp->{
                if(player!=mp) return;
                timer.removeCallbacks(deadline);
                try {
                    if(phones)mp.setVolume(0,0);
                    else {float initial=(fade?.12f:1f)*gain();mp.setVolume(initial,initial);}
                    mp.start();
                    if(phones)timer.postDelayed(()->{
                        try{begin(mp,true,loop,fade);}
                        catch(RuntimeException e){if(player==mp)silent(loop);}
                    },300);
                    else begin(mp,false,loop,fade);
                }catch(RuntimeException e){if(player==mp)fallback(tone,loop,fade,phones);}
            });
            p.prepareAsync();
        } catch(Exception e) {
            Log.w("Meow","铃声不可用",e);
            fallback(tone,loop,fade,phones);
        }
    }
    private void fallback(int tone,boolean loop,boolean fade,boolean phones) {
        if(loop)new AlarmBook(app).log("铃声播放失败，尝试备用提醒",0);
        stop();
        if(!loop&&tone!=0)Toast.makeText(app,"铃声不可用，改用晨光琴音",Toast.LENGTH_SHORT).show();
        if(tone!=0) play(0,loop,fade,phones);
        else if(loop) RingService.vibrate(app);
    }
    void stop() {
        timer.removeCallbacksAndMessages(null);
        if(noisy!=null){
            try{app.unregisterReceiver(noisy);}catch(IllegalArgumentException ignored){}
            noisy=null;
        }
        if(player!=null) { player.release(); player=null; }
    }
}
