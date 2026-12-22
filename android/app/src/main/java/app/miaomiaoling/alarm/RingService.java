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
    private RingBanner banner;
    private boolean seen, dismissed, listening;
    private Intent ringIntent;
    private String promptText;
    private boolean hasTasks;
    private boolean visible(){return screen!=null&&screen.visible();}
    private final BroadcastReceiver unlocked=new BroadcastReceiver(){
        @Override public void onReceive(Context context,Intent intent){
            if(!Intent.ACTION_USER_PRESENT.equals(intent.getAction())||current==null)return;
            final String expected=token;
            timer.postDelayed(()->{
                if(!Objects.equals(expected,token)||current==null||visible()||
                   System.currentTimeMillis()>=until||getSystemService(KeyguardManager.class).isKeyguardLocked())return;
                ensureBanner();
                if(!book.store.getBoolean("autoOpen",false)||!android.provider.Settings.canDrawOverlays(RingService.this))return;
                try{startActivity(ringIntent);}
                catch(RuntimeException e){book.log("解锁跳转受限，请点按响铃通知",current.optLong("at"));}
                timer.postDelayed(RingService.this::ensureBanner,800);
            },250);
        }
    };
    void screenPaused(){
        if(current!=null)timer.postDelayed(this::ensureBanner,450);
    }
    void ensureBanner(){
        if(current==null||visible()||dismissed||ringIntent==null||System.currentTimeMillis()>=until||
            !book.store.getBoolean("pin",true)||getSystemService(KeyguardManager.class).isKeyguardLocked())return;
        banner.show(current.optString("label","喵喵铃"),promptText,ringIntent,hasTasks);
    }
    private long until;
    private static final int MISSED=714;
    void dismissBanner(){
        if(current==null)return;
        dismissed=true;seen=true;banner.hide();
        book.store.edit().putBoolean("seen",true).apply();
    }
    static void entered(Context c){
        if(live!=null && c instanceof RingActivity && live.current!=null){
            live.seen=true;live.banner.hide();live.book.store.edit().putBoolean("seen",true).apply();
        }
        c.getSystemService(NotificationManager.class).cancel(MISSED);
    }
    // 保存正在响铃的快照与截止点。低内存回收后只恢复剩余时间。
    private void remember(){
        if(!book.store.edit().putString("active",current.toString()).putLong("until",until)
            .putBoolean("seen",seen).putString("waiting",new JSONArray(queue).toString()).commit())Log.w("Meow","无法持久化响铃状态");
    }
    private void recover(){
        long end=book.store.getLong("until",0);
        if(current!=null)return;
        if(!Arrival.recover(end,System.currentTimeMillis())){
            if(end>0) {
                try {
                    long now=System.currentTimeMillis();
                    HistoryStore.mark(book,new JSONObject(book.store.getString("active","{}")),"interrupted",now,null);
                    JSONArray pending=new JSONArray(book.store.getString("waiting","[]"));
                    for(int i=0;i<pending.length();i++)HistoryStore.mark(book,pending.getJSONObject(i),"interrupted",now,null);
                }catch(JSONException ignored){}
                if(!book.store.edit().remove("active").remove("waiting").remove("until").remove("seen").commit())Log.w("Meow","无法持久化响铃状态");
            }
            return;
        }
        try{
            JSONObject a=new JSONObject(book.store.getString("active","{}"));
            if(!a.has("id") || a.optLong("at")<=0)throw new JSONException("无效响铃快照");
            book.log("恢复中断的响铃，仅使用剩余时间",a.optLong("at"));
            JSONArray waiting=DeliveryLog.read(book.store.getString("waiting","[]"));
            for(int i=0;i<waiting.length();i++){
                JSONObject item=waiting.optJSONObject(i);
                if(item!=null && item.has("id") && item.optLong("at")>0)queue.add(item);
            }
            begin(a,end,book.store.getBoolean("seen",false));
        }catch(Exception e){
            book.log("响铃快照恢复失败",0);
            if(current==null){queue.clear();book.store.edit().remove("active").remove("until").remove("waiting").remove("seen").apply();}
            Log.e("Meow","恢复响铃失败",e);
        }
    }
    private void timeout(){
        if(!seen&&current!=null){
            PendingIntent open=PendingIntent.getActivity(this,93,new Intent(this,MainActivity.class),
                    PendingIntent.FLAG_IMMUTABLE);
            try{getSystemService(NotificationManager.class).notify(MISSED,new Notification.Builder(this,CHANNEL)
                .setSmallIcon(R.drawable.notify).setContentTitle("错过的闹钟")
                .setContentText(current.optString("label","喵喵铃")+" · 已达到响铃时长")
                .setAutoCancel(true).setContentIntent(open).build());}catch(RuntimeException ignored){}
        }
        finishRing(false,false,"timeout");
    }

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
        book=new AlarmBook(this);banner=new RingBanner(this);
        channel(this);
        try{
            IntentFilter filter=new IntentFilter(Intent.ACTION_USER_PRESENT);
            if(Build.VERSION.SDK_INT>=33)registerReceiver(unlocked,filter,Context.RECEIVER_NOT_EXPORTED);
            else registerReceiver(unlocked,filter);
            listening=true;
        }catch(RuntimeException e){Log.w("Meow","解锁监听不可用",e);}
        player=new Player(this);
        audio=getSystemService(AudioManager.class);
        focus=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(Player.AUDIO).setOnAudioFocusChangeListener(change->{ }).build();
        wake=getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK,"Meow:alarm");
        wake.setReferenceCounted(false);
    }
    @Override public int onStartCommand(Intent intent,int flags,int startId) {
        if(current==null)recover();
        if(intent!=null && AlarmBook.FIRE.equals(intent.getAction())) {
            try {
                int id=intent.getIntExtra("id",-1);
                long at=intent.getLongExtra("at",0);
                JSONObject saved=book.get(id);
                JSONObject row=saved!=null&&Arrival.matches(id,at,saved.optLong("at"),System.currentTimeMillis())?book.consume(id,at):null;
                if(row!=null) {
                    book.trace(intent.getBooleanExtra("primary",false)?"到点广播已启动响铃":"备用调度已启动响铃",at);
                    if(current==null) begin(row); else {queue.add(row);remember();}
                }
            } catch(JSONException | RuntimeException e) { Log.e("Meow","启动响铃失败",e); }
        } else if(intent!=null && current!=null && token.equals(intent.getStringExtra("token"))) {
            if(STOP.equals(intent.getAction()) && session.completed()) finishRing(false);
            else if(SNOOZE.equals(intent.getAction()) && WakeSession.canSnooze(current))finishRing(true);
        }
        if(current==null){stopSelf(startId);return START_NOT_STICKY;}
        return START_STICKY;
    }
    private Notification.Action button(String action,String label) {
        Intent i=new Intent(this,RingService.class).setAction(action).setData(android.net.Uri.parse("meow:alarm/"+token)).putExtra("token",token);
        PendingIntent tap=PendingIntent.getService(this,0,i,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Action.Builder(null,label,tap).build();
    }
    private void begin(JSONObject a){begin(a,System.currentTimeMillis()+WakeSession.duration(a)*60000L,false);}
    private void begin(JSONObject a,long end,boolean viewed) {
        current=a;until=end;seen=viewed||MainActivity.resumed!=null||screen!=null&&screen.visible();
        remember();
        session=new WakeSession(a);
        if(session.randomized&&session.active!=null){
            java.util.Random rng=new java.util.Random();
            session.played=Challenge.different(book.store.getString("lastGame",""),rng);
            session.active=new Challenge(session.played,session.active.level,rng);
            book.store.edit().putString("lastGame",session.played).apply();
        }
        HistoryStore.mark(book,a,"ringing",System.currentTimeMillis(),session.played);
        token=UUID.randomUUID().toString();
        boolean tasks=session.size()>0;
        boolean phones=a.optBoolean("phones");
        Intent show=new Intent(this,RingActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent page=PendingIntent.getActivity(this,1,show,PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT);
        String name=session.holding()?"长按确认":tasks?Presentation.game(session.active.kind)+(session.hold()>0?" · 长按确认":""):"";
        String prompt=tasks?"点按进入「"+name+"」":"正在响铃 · 点按查看";
        Notification.Builder b=new Notification.Builder(this,CHANNEL)
            .setSmallIcon(R.drawable.notify).setContentTitle(a.optString("label","").trim().isEmpty()?"喵喵铃 · 正在响铃":a.optString("label"))
            .setContentText(prompt+(phones?" · 耳机模式":"")).setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true).setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(page);
        if(Build.VERSION.SDK_INT<34 || getSystemService(NotificationManager.class).canUseFullScreenIntent())
            b.setFullScreenIntent(page,true);
        else book.log("全屏权限未开，请点按响铃通知",a.optLong("at"));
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
        getSystemService(NotificationManager.class).cancel(715);
        dismissed=false;ringIntent=show;promptText=prompt;hasTasks=tasks;
        timer.postDelayed(this::ensureBanner,650);
        int duration=WakeSession.duration(a);
        wake.acquire((duration+1)*60*1000L);
        if(!phones)try {
            if(audio.requestAudioFocus(focus)!=AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
                book.log("未获得音频焦点，请检查其他音频应用",a.optLong("at"));
        }catch(RuntimeException e){book.log("音频焦点请求失败，继续尝试播放",a.optLong("at"));}
        if(MainActivity.resumed!=null)MainActivity.resumed.stopPreview();
        player.ramp(a.optInt("ramp",30));
        player.play(a.optInt("tone"),true,WakeSession.fade(a,book.store.getBoolean("fade",false)),phones);
        if(a.optBoolean("vibrate"))try{vibrate(this);}
        catch(RuntimeException e){book.log("振动不可用，继续响铃",a.optLong("at"));}
        if(screen!=null) screen.update(session);
        timer.postDelayed(this::timeout,Math.max(1,until-System.currentTimeMillis()));
        // 先保证音频、振动、通知和超时都已建立。厂商拦截跳转时仍可点通知。
        try{
            boolean foreground=MainActivity.resumed!=null;
            if(Presentation.direct(foreground,book.store.getBoolean("autoOpen",false),
                android.provider.Settings.canDrawOverlays(this),getSystemService(PowerManager.class).isInteractive(),
                getSystemService(KeyguardManager.class).isKeyguardLocked())){
                if(foreground)MainActivity.resumed.startActivity(show);
                else startActivity(show);
            }
        }catch(RuntimeException e){book.log("自动弹出受限，请点按通知",a.optLong("at"));Log.w("Meow","系统限制了响铃页面弹出",e);}
    }
    static void vibrate(Context c) {
        Vibrator v=c.getSystemService(Vibrator.class);
        if(v!=null && v.hasVibrator()) v.vibrate(
            VibrationEffect.createWaveform(new long[]{0,450,230,350,1250},0),Player.AUDIO);
    }
    boolean isCurrent(String value){return token!=null && token.equals(value);}
    void emergencyStop(){
        // 只停止当前和正在排队的响铃，不会移除明天及之后的预约。
        for(JSONObject a:queue)HistoryStore.mark(book,a,"emergency",System.currentTimeMillis(),null);
        queue.clear();
        finishRing(false,false,"emergency");
    }
    void finishRing(boolean snooze) {finishRing(snooze,false);}
    void finishRing(boolean snooze,boolean won) {finishRing(snooze,won,snooze?"snoozed":"completed");}
    private void finishRing(boolean snooze,boolean won,String result) {
        if(current==null) return;
        if(snooze) {
            if(!WakeSession.canSnooze(current))return;
            try { book.snooze(current); }
            catch(Exception e) {
                Toast.makeText(this,"无法贪睡，请检查闹钟权限",Toast.LENGTH_LONG).show();
                return;
            }
        }
        if("timeout".equals(result))book.log("响铃超时结束",current.optLong("at"));
        HistoryStore.mark(book,current,result,System.currentTimeMillis(),session==null?null:session.played);
        if(!book.store.edit().remove("active").remove("until").remove("waiting").remove("seen").commit())Log.w("Meow","无法持久化响铃状态");
        quiet();
        if(!queue.isEmpty()) { begin(queue.remove()); return; }
        if(won&&screen!=null){RingActivity winner=screen;screen=null;winner.celebrate();}
        else if(screen!=null) screen.finishAndRemoveTask();
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }
    private void quiet() {
        timer.removeCallbacksAndMessages(null);banner.hide();
        player.stop();
        getSystemService(Vibrator.class).cancel();
        audio.abandonAudioFocusRequest(focus);
        if(wake.isHeld()) wake.release();
        current=null;session=null;ringIntent=null;
    }
    @Override public void onDestroy() {
        if(screen!=null) screen.finishAndRemoveTask();
        if(listening)unregisterReceiver(unlocked);
        quiet(); live=null;
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i){ return null; }
}
