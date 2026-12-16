package app.miaomiaoling.alarm;

import android.Manifest;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.media.AudioManager;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.*;
import org.json.*;

public final class MainActivity extends FlutterActivity {
    static MainActivity resumed;
    private AlarmBook book;
    private MethodChannel channel;
    Player preview;
    private boolean triedNotifications;
    private MethodChannel.Result captureResult, importResult;
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        book=new AlarmBook(this);
        // 用户从强行停止状态重开应用时，系统已撤销之前的定时任务。
        try { book.restore(false); }
        catch (JSONException | RuntimeException e) { android.util.Log.e("Meow","重新登记闹钟失败",e); }
        RingService.channel(this);
        preview=new Player(this);
        channel=new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"meow/alarms");
        channel.setMethodCallHandler(this::handle);
        setVolumeControlStream(AudioManager.STREAM_ALARM);
    }
    private String state() throws JSONException {
        JSONArray list=new JSONArray();
        long test=0;
        for(JSONObject a:book.all()) {
            if(a.getInt("id")==0) test=a.getLong("at"); else list.put(a);
        }
        NotificationManager nm=getSystemService(NotificationManager.class);
        NotificationChannel ch=nm.getNotificationChannel(RingService.CHANNEL);
        return new JSONObject().put("alarms",list).put("sounds",Sounds.list(book)).put("test",test)
            .put("fade",book.store.getBoolean("fade",false)).put("theme",book.store.getInt("theme",0))
            .put("exact",book.exact()).put("notifications",nm.areNotificationsEnabled() &&
                ch!=null && ch.getImportance()>=NotificationManager.IMPORTANCE_HIGH)
            .put("full",Build.VERSION.SDK_INT<34 || nm.canUseFullScreenIntent())
            .put("audible",getSystemService(AudioManager.class).getStreamVolume(AudioManager.STREAM_ALARM)>0)
            .put("ringing",RingService.live!=null && RingService.live.current!=null).toString();
    }
    private void settings(String action) {
        Uri pkg=Uri.parse("package:"+getPackageName());
        Intent i=new Intent(action,pkg);
        if(action.equals(Settings.ACTION_APP_NOTIFICATION_SETTINGS) ||
            action.equals(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS))
            i.setData(null).putExtra(Settings.EXTRA_APP_PACKAGE,getPackageName())
                 .putExtra(Settings.EXTRA_CHANNEL_ID,RingService.CHANNEL);
        if(action.equals(Settings.ACTION_SOUND_SETTINGS)) i.setData(null);
        try {startActivity(i);} catch(ActivityNotFoundException e){
            startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,pkg));
        }
    }
    private void handle(MethodCall call,MethodChannel.Result result) {
        try {
            switch(call.method) {
                case "state": break;
                case "save": book.save(new JSONObject((String)call.arguments));break;
                case "delete": book.remove((int)call.arguments);break;
                case "test": book.test(call.arguments==null?null:new JSONObject((String)call.arguments));break;
                case "practice":
                    startActivity(new Intent(this,PracticeActivity.class).putExtra("alarm",(String)call.arguments));
                    break;
                case "bind":
                    if(captureResult!=null){result.error("camera","相机正在使用",null);return;}
                    startActivityForResult(new Intent(this,CaptureActivity.class)
                        .putExtra("kind",(String)call.arguments).putExtra("bind",true),621);
                    captureResult=result;
                    return;
                case "cancelTest": book.remove(0);break;
                case "importSound":
                    if(importResult!=null){result.error("busy","正在导入",null);return;}
                    startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("audio/*")
                        .addCategory(Intent.CATEGORY_OPENABLE),624);
                    importResult=result;return;
                case "removeSound":
                    preview.stop();
                    try{Sounds.remove(book,(int)call.arguments);}
                    catch(Exception e){result.error("sound",e.getMessage(),null);return;}
                    break;
                case "preview":
                    JSONObject sample=new JSONObject((String)call.arguments);
                    preview.play(sample.optInt("tone"),false,false,sample.optBoolean("phones"));break;
                case "quiet": preview.stop();break;
                case "theme": book.store.edit().putInt("theme",(int)call.arguments).apply();break;
                case "fade": book.store.edit().putBoolean("fade",(boolean)call.arguments).apply();break;
                case "ring": if(RingService.live!=null) startActivity(new Intent(this,RingActivity.class));break;
                case "exact": if(Build.VERSION.SDK_INT>=31) settings(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM);break;
                case "full": if(Build.VERSION.SDK_INT>=34) settings(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT);break;
                case "volume": settings(Settings.ACTION_SOUND_SETTINGS);break;
                case "notifications":
                    if(Build.VERSION.SDK_INT>=33 && !triedNotifications &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED) {
                        triedNotifications=true;
                        requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},73);
                    } else settings(getSystemService(NotificationManager.class).areNotificationsEnabled() ?
                            Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS : Settings.ACTION_APP_NOTIFICATION_SETTINGS);
                    break;
                default:result.notImplemented();return;
            }
            result.success(state());
        } catch(SecurityException e) {result.error("access","请检查闹钟和通知权限",null);}
        catch(Exception e) {result.error("alarm","操作未完成，请检查系统设置后重试",null);}
    }
    @Override protected void onActivityResult(int code,int status,Intent data){
        super.onActivityResult(code,status,data);
        if(code==624 && importResult!=null){
            MethodChannel.Result reply=importResult;importResult=null;
            if(status!=RESULT_OK||data==null||data.getData()==null){reply.success(null);return;}
            new Thread(()->{
                try{
                    int id=Sounds.add(book,data.getData());
                    runOnUiThread(()->reply.success(id));
                }catch(Exception e){runOnUiThread(()->reply.error("audio","无法导入，请选择手机可播放且不超过 50 MB 的音频",null));}
            }).start();
            return;
        }
        if(code==621 && captureResult!=null){
            MethodChannel.Result pending=captureResult;
            captureResult=null;
            pending.success(status==RESULT_OK && data!=null?data.getStringExtra("proof"):null);
        }
    }
    @Override public void onRequestPermissionsResult(int code,String[] permissions,int[] grants) {
        super.onRequestPermissionsResult(code,permissions,grants);
        if(channel!=null) channel.invokeMethod("refresh",null);
    }
    @Override protected void onResume() {
        super.onResume();
        resumed=this;
        if(channel!=null) channel.invokeMethod("refresh",null);
    }
    @Override protected void onPause() {
        if(resumed==this) resumed=null;
        if(preview!=null) preview.stop();
        super.onPause();
    }
}
