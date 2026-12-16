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
            if(STOP.equals(intent.getAction())||SNOOZE.equals(intent.getAction()))
                finishRing(SNOOZE.equals(intent.getAction()));
        }
        if(current==null) stopSelf();
        return START_NOT_STICKY;
    }
    private Notification.Action button(String action,String label) {
        Intent i=new Intent(this,RingService.class).setAction(action).putExtra("token",token);
        PendingIntent tap=PendingIntent.getService(this,0,i,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Action.Builder(null,label,tap).build();
    }
    private void begin(JSONObject a) {
        current=a;
        token=UUID.randomUUID().toString();
        int minutes=a.optInt("snooze");
        Intent show=new Intent(this,RingActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent page=PendingIntent.getActivity(this,1,show,PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT);
        Notification.Builder b=new Notification.Builder(this,CHANNEL)
            .setSmallIcon(R.drawable.notify).setContentTitle(a.optString("label","喵喵铃"))
            .setContentText("闹钟正在响铃 · 点按打开").setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true).setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(page).setFullScreenIntent(page,true);
        if(minutes>0) b.addAction(button(SNOOZE,"再睡 "+minutes+" 分钟"));
        b.addAction(button(STOP,"关闭闹钟"));
        startForeground(NOTIFICATION,b.build());
        wake.acquire(11*60*1000L);
        audio.requestAudioFocus(focus);
        if(MainActivity.resumed!=null) {
            MainActivity.resumed.preview.stop();
            MainActivity.resumed.startActivity(show);
        }
        player.play(a.optInt("tone"),true,book.store.getBoolean("fade",false) && !a.optBoolean("snoozing"));
        if(a.optBoolean("vibrate")) vibrate(this);
        if(screen!=null) screen.render(this);
        timer.postDelayed(()->finishRing(false),a.optInt("id")==0 ? 60000L : 600000L);
    }
    static void vibrate(Context c) {
        Vibrator v=c.getSystemService(Vibrator.class);
        if(v!=null && v.hasVibrator()) v.vibrate(
            VibrationEffect.createWaveform(new long[]{0,450,230,350,1250},0),Player.AUDIO);
    }
    void finishRing(boolean snooze) {
        if(current==null) return;
        if(snooze) {
            try { book.snooze(current); }
            catch(Exception e) {
                Toast.makeText(this,"无法贪睡，请检查闹钟权限",Toast.LENGTH_LONG).show();
                return;
            }
        }
        quiet();
        if(!queue.isEmpty()) { begin(queue.remove()); return; }
        if(screen!=null) screen.finishAndRemoveTask();
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }
    private void quiet() {
        timer.removeCallbacksAndMessages(null);
        player.stop();
        getSystemService(Vibrator.class).cancel();
        audio.abandonAudioFocusRequest(focus);
        if(wake.isHeld()) wake.release();
        current=null;
    }
    @Override public void onDestroy() {
        if(screen!=null) screen.finishAndRemoveTask();
        quiet(); live=null;
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i){ return null; }
}
