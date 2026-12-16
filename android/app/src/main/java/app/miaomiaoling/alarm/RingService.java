package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import android.media.*;
import android.os.*;
import android.util.Log;
import android.widget.Toast;
import org.json.*;
import java.util.*;

public final class RingService extends Service {
    static final String CHANNEL="ring_v1",STOP="stop",SNOOZE="snooze";
    private static final int NOTIFICATION=713;
    static RingService live;
    JSONObject current;
    WakeSession session;
    private final ArrayDeque<JSONObject> queue = new ArrayDeque<>();
    private final Handler timer = new Handler(Looper.getMainLooper());
    private PowerManager.WakeLock wake;
    private Player player;
    private AudioManager audio;
    private AudioFocusRequest focus;
    AlarmBook book;
    private String token;
    RingActivity screen;

    static void channel(Context c) {
        NotificationChannel n=new NotificationChannel(CHANNEL,"闹钟响铃",NotificationManager.IMPORTANCE_HIGH);
        n.setDescription("响铃时显示横幅，点按进入当前闹钟或唤醒游戏。声音由闹钟单独播放。");
        n.setSound(null,null);
        n.enableVibration(false);
        n.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
        c.getSystemService(NotificationManager.class).createNotificationChannel(n);
    }
    @Override public void onCreate() {
        super.onCreate();
        live=this;
        book=new AlarmBook(this);
        channel(this);
        player=new Player(this);
        audio=getSystemService(AudioManager.class);
        focus=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(Player.AUDIO).setOnAudioFocusChangeListener(change->{ }).build();
        wake=getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK,"Meow:alarm");
        wake.setReferenceCounted(false);
    }
    @Override public int onStartCommand(Intent intent,int flags,int startId) {
        if(intent!=null && AlarmBook.FIRE.equals(intent.getAction())) {
            try {
                JSONObject row=book.consume(intent.getIntExtra("id",-1),intent.getLongExtra("at",0));
                if(row!=null) {
                    if(current==null) begin(row); else queue.add(row);
                }
            } catch(JSONException | RuntimeException e) { Log.e("Meow","启动响铃失败",e); }
        } else if(intent!=null && current!=null && token.equals(intent.getStringExtra("token"))) {
            if(STOP.equals(intent.getAction()) && session.completed()) finishRing(false);
            else if(SNOOZE.equals(intent.getAction()) && WakeSession.canSnooze(current))finishRing(true);
        }
        if(current==null) stopSelf();
        return START_NOT_STICKY;
    }
    private Notification.Action button(String action,String label) {
        Intent i=new Intent(this,RingService.class).setAction(action).setData(android.net.Uri.parse("meow:alarm/"+token)).putExtra("token",token);
        PendingIntent tap=PendingIntent.getService(this,0,i,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Action.Builder(null,label,tap).build();
    }
    private void begin(JSONObject a) {
        current=a;
        session=new WakeSession(a);
        token=UUID.randomUUID().toString();
        boolean tasks=session.size()>0;
        boolean phones=a.optBoolean("phones");
        Intent show=new Intent(this,RingActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent page=PendingIntent.getActivity(this,1,show,PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT);
        String name=tasks?Presentation.game(session.active.kind):"";
        String prompt=tasks?"点按进入「"+name+"」":"正在响铃 · 点按查看";
        Notification.Builder b=new Notification.Builder(this,CHANNEL)
            .setSmallIcon(R.drawable.notify).setContentTitle(a.optString("label","喵喵铃"))
            .setContentText(prompt+(phones?" · 耳机模式":"")).setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true).setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(page).setFullScreenIntent(page,true);
        if(Build.VERSION.SDK_INT>=31)b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE);
        if(tasks)b.addAction(new Notification.Action.Builder(null,"进入"+name,page).build());
        else b.addAction(button(STOP,"关闭闹钟"));
        if(WakeSession.canSnooze(a)) b.addAction(button(SNOOZE,WakeSession.snoozeLabel(a)));
        if(tasks){
            Intent emergency=new Intent(show).setData(android.net.Uri.parse("meow:alarm/"+token)).setAction("emergency").putExtra("token",token);
            PendingIntent confirm=PendingIntent.getActivity(this,2,emergency,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
            b.addAction(new Notification.Action.Builder(null,"紧急停止",confirm).build());
        }
        startForeground(NOTIFICATION,b.build());
        int duration=WakeSession.duration(a);
        wake.acquire((duration+1)*60*1000L);
        if(!phones)audio.requestAudioFocus(focus);
        if(MainActivity.resumed!=null)MainActivity.resumed.preview.stop();
        player.play(a.optInt("tone"),true,WakeSession.fade(a,book.store.getBoolean("fade",false)),phones);
        if(a.optBoolean("vibrate")) vibrate(this);
        if(screen!=null) screen.update(session);
        timer.postDelayed(()->finishRing(false),duration*60000L);
        // 先保证音频、振动、通知和超时都已建立。厂商拦截跳转时仍可点通知。
        try{
            boolean foreground=MainActivity.resumed!=null;
            if(Presentation.direct(foreground,book.store.getBoolean("autoOpen",false),
                android.provider.Settings.canDrawOverlays(this),getSystemService(PowerManager.class).isInteractive(),
                getSystemService(KeyguardManager.class).isKeyguardLocked())){
                if(foreground)MainActivity.resumed.startActivity(show);
                else startActivity(show);
            }
        }catch(RuntimeException e){Log.w("Meow","系统限制了响铃页面弹出",e);}
    }
    static void vibrate(Context c) {
        Vibrator v=c.getSystemService(Vibrator.class);
        if(v!=null && v.hasVibrator()) v.vibrate(
            VibrationEffect.createWaveform(new long[]{0,450,230,350,1250},0),Player.AUDIO);
    }
    boolean isCurrent(String value){return token!=null && token.equals(value);}
    void emergencyStop(){
        // 只停止当前和正在排队的响铃，不会移除明天及之后的预约。
        queue.clear();
        finishRing(false);
    }
    void finishRing(boolean snooze) {finishRing(snooze,false);}
    void finishRing(boolean snooze,boolean won) {
        if(current==null) return;
        if(snooze) {
            if(!WakeSession.canSnooze(current))return;
            try { book.snooze(current); }
            catch(Exception e) {
                Toast.makeText(this,"无法贪睡，请检查闹钟权限",Toast.LENGTH_LONG).show();
                return;
            }
        }
        quiet();
        if(!queue.isEmpty()) { begin(queue.remove()); return; }
        if(won&&screen!=null){RingActivity winner=screen;screen=null;winner.celebrate();}
        else if(screen!=null) screen.finishAndRemoveTask();
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }
    private void quiet() {
        timer.removeCallbacksAndMessages(null);
        player.stop();
        getSystemService(Vibrator.class).cancel();
        audio.abandonAudioFocusRequest(focus);
        if(wake.isHeld()) wake.release();
        current=null;session=null;
    }
    @Override public void onDestroy() {
        if(screen!=null) screen.finishAndRemoveTask();
        quiet(); live=null;
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i){ return null; }
}
