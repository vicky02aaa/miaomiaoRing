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
    private LocalBackup backup;
    private MethodChannel.Result document;
    private String password="";
    private boolean includeAudio;
    private MethodChannel channel;
    Player preview;
    private PetVoice pet;
    private boolean triedNotifications;
    private MethodChannel.Result importResult;
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        book=new AlarmBook(this);backup=new LocalBackup(book);
        // 用户从强行停止状态重开应用时，系统已撤销之前的定时任务。
        try { book.restore(false); }
        catch (JSONException | RuntimeException e) { android.util.Log.e("Meow","重新登记闹钟失败",e); }
        RingService.channel(this);
        ReminderReceiver.channel(this);
        preview=new Player(this);
        pet=new PetVoice(this);
        channel=new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"meow/alarms");
        channel.setMethodCallHandler(this::handle);
        setVolumeControlStream(AudioManager.STREAM_ALARM);
    }
    // 只处理当前主任务，不改变响铃服务、通知或桌面图标。
    private boolean hideCard(boolean hide){
        try{
            for(ActivityManager.AppTask task:getSystemService(ActivityManager.class).getAppTasks()){
                ActivityManager.RecentTaskInfo info=task.getTaskInfo();
                if(info!=null && (Build.VERSION.SDK_INT>=29?info.taskId:info.id)==getTaskId()){
                    task.setExcludeFromRecents(hide);
                    return true;
                }
            }
        }catch(RuntimeException ignored){}
        return false;
    }
    private String displayedVersion;
    private String installedVersion(){
        if(displayedVersion==null){
            try{ displayedVersion=getPackageManager().getPackageInfo(getPackageName(),0).versionName; }
            catch(android.content.pm.PackageManager.NameNotFoundException e){return "";}
        }
        return displayedVersion;
    }
    private String state() throws JSONException {
        JSONArray list=new JSONArray();
        long test=0; int armed=0;
        for(JSONObject a:book.all()) {
            if(a.optBoolean("enabled") && a.optLong("at")>System.currentTimeMillis())armed++;
            if(a.getInt("id")==0) test=a.getLong("at"); else list.put(a);
        }
        NotificationManager nm=getSystemService(NotificationManager.class);
        NotificationChannel ch=nm.getNotificationChannel(RingService.CHANNEL);
        // 系统只提供全局最近一条，其他应用排在前面时不能据此判断登记失败。
        AlarmManager.AlarmClockInfo next=book.manager.getNextAlarmClock();
        boolean ours=next!=null && next.getShowIntent()!=null &&
            getPackageName().equals(next.getShowIntent().getCreatorPackage());
        return new JSONObject()
            .put("soonest",book.store.getBoolean("soonest",false)).put("gain",book.store.getInt("gain",100))
            .put("intro",book.store.getBoolean("intro",false))
            .put("guided",book.store.getBoolean("guided",false))
            .put("lockDisplay",book.store.getString("lockDisplay",""))
            .put("popup",book.store.getString("popup",""))
            .put("startup",book.store.getString("startup",""))
            .put("cardChoice",book.store.contains("hideCard"))
            .put("hideCard",book.store.getBoolean("hideCard",false))
            .put("brand",Build.BRAND).put("events",DeliveryLog.read(book.store.getString("events","[]")))
            .put("systemAt",ours?next.getTriggerTime():0L)
            .put("armed",armed)
            .put("reminderAllowed",nm.areNotificationsEnabled() && nm.getNotificationChannel(ReminderReceiver.CHANNEL).getImportance()!=NotificationManager.IMPORTANCE_NONE)
            .put("battery",getSystemService(PowerManager.class).isIgnoringBatteryOptimizations(getPackageName()))
            .put("restricted",Build.VERSION.SDK_INT>=28 && getSystemService(ActivityManager.class).isBackgroundRestricted())
            .put("pin",book.store.getBoolean("pin",true))
            .put("stage",book.store.getString("stage",""))
            .put("arrived",book.store.getLong("arrived",0)).put("due",book.store.getLong("due",0))
            .put("overlay",Settings.canDrawOverlays(this))
            .put("autoOpen",book.store.getBoolean("autoOpen",false))
            .put("hidePower",book.store.getBoolean("hidePower",false))
            .put("alarms",list).put("sounds",Sounds.list(book)).put("test",test)
            .put("cat",book.store.getInt("cat",0)).put("garden",book.store.getInt("garden",0))
            .put("petSound",book.store.getBoolean("petSound",true))
            .put("versionName",installedVersion()).put("stars",book.store.getString("stars","")).put("motion",book.store.getBoolean("motion",true)).put("fade",book.store.getBoolean("fade",false)).put("theme",book.store.getInt("theme",0))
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
        if(action.equals(Settings.ACTION_SOUND_SETTINGS)||action.equals(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) i.setData(null);
        try {startActivity(i);} catch(ActivityNotFoundException | SecurityException e){
            startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,pkg));
        }
    }
    private void idleForChange(){
        if(document!=null||importResult!=null||RingService.live!=null)
            throw new IllegalArgumentException("正在响铃或处理文件，请稍后重试");
    }
    private void handle(MethodCall call,MethodChannel.Result result) {
        try {
            switch(call.method) {
                case "chooseTree":
                    idleForChange();
                    startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        .putExtra(Intent.EXTRA_LOCAL_ONLY,true)
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION|Intent.FLAG_GRANT_WRITE_URI_PERMISSION|Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION),703);
                    document=result;return;
                case "forgetTree":idleForChange();BackupFolder.forget(book);result.success("{}");return;
                case "backupInfo": result.success(backup.info().toString());return;
                case "discardBackup": if(document==null)backup.discard();result.success(null);return;
                case "restoreBackup":
                    try{if(document!=null)throw new IllegalStateException();backup.restore(Boolean.TRUE.equals(call.arguments));}
                    catch(Exception error){result.error("restore","未能完成恢复，请检查精确闹钟权限、存储空间和预约状态。",null);return;}
                    result.success(true);return;
                case "saveDefault":
                case "loadDefault": {
                    if(document!=null||importResult!=null){result.error("busy","文件处理中",null);return;}
                    boolean writing=call.method.equals("saveDefault");
                    if(!writing&&!BackupFolder.enabled(book)&&!backup.local().isFile()){result.error("empty","暂无默认备份，可从文件导入。",null);return;}
                    boolean external=BackupFolder.enabled(book);
                    String secret=call.argument("password");
                    boolean music=Boolean.TRUE.equals(call.argument("audio"));
                    document=result;
                    new Thread(()->{
                        try{
                            String value=backup.process(null,writing,music,secret);
                            runOnUiThread(()->{document=null;if(isDestroyed())backup.discard();else result.success(value);});
                        }catch(Exception error){
                            runOnUiThread(()->{document=null;if(!isDestroyed())result.error("backup",external?"请检查目录授权、备份文件、密码和剩余空间。可关闭后重新授权。":writing?"导出未完成，原备份仍保留。请检查可用空间和响铃状态。":"读取失败，请检查备份密码和文件。",null);});
                        }
                    }).start();
                    return;
                }
                case "exportBackup":
                case "openBackup":
                    if(document!=null||importResult!=null){result.error("busy","文件处理中",null);return;}
                    boolean export=call.method.equals("exportBackup");
                    String pw=call.argument("password");
                    Intent picker=new Intent(export?Intent.ACTION_CREATE_DOCUMENT:Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE).setType(export?"application/octet-stream":"*/*");
                    if(export)picker.putExtra(Intent.EXTRA_TITLE,"miaomiao-"+System.currentTimeMillis()+".mlb");
                    startActivityForResult(picker,export?701:702);
                    password=pw;includeAudio=Boolean.TRUE.equals(call.argument("audio"));document=result;return;
                case "history":
                    try(HistoryStore h=new HistoryStore(this)){result.success(h.month((String)call.arguments).toString());}
                    return;
                case "state": break;
                case "sort":book.store.edit().putBoolean("soonest",(boolean)call.arguments).apply();break;
                case "gain":
                    int gain=(int)call.arguments;
                    if(gain<25||gain>100||gain%25!=0)throw new IllegalArgumentException("音量不正确");
                    preview.stop();book.store.edit().putInt("gain",gain).apply();break;
                case "manage": {
                    idleForChange();
                    String action=call.argument("action");
                    java.util.List<Integer> ids=call.argument("ids");
                    JSONArray failed=new JSONArray();
                    // 每条独立登记，部分失败时只保留未完成的选择。
                    for(int id:ids)try{
                        JSONObject a=book.get(id);
                        if(id<=0||a==null||a.optBoolean("snoozing"))throw new IllegalStateException();
                        if("delete".equals(action))book.remove(id);
                        else if("on".equals(action)||"off".equals(action)){
                            boolean enable="on".equals(action);
                            if(enable!=a.getBoolean("enabled"))book.save(a.put("enabled",enable));
                        }else throw new IllegalArgumentException();
                    }catch(Exception error){failed.put(id);}
                    result.success(new JSONObject(state()).put("failedIds",failed).toString());return;
                }
                case "clearHistory":
                    idleForChange();
                    try(HistoryStore history=new HistoryStore(this)){history.getWritableDatabase().delete("events",null,null);}break;
                case "resetPrefs": {
                    idleForChange();
                    if(book.store.getBoolean("hideCard",false)&&!hideCard(false))throw new IllegalStateException();
                    BackupFolder.forget(book);
                    SharedPreferences.Editor edit=book.store.edit();
                    for(String key:new String[]{"soonest","gain","cat","garden","theme","motion","fade","petSound","stars","hidePower","hideCard","pin","autoOpen"})edit.remove(key);
                    edit.apply();break;
                }
                case "wipe":
                    idleForChange();
                    if(!getSystemService(ActivityManager.class).clearApplicationUserData())throw new IllegalStateException();
                    result.success(state());return;
                case "save": book.save(new JSONObject((String)call.arguments));break;
                case "skip": book.skip((int)call.arguments,false);break;
                case "undoSkip": book.skip((int)call.arguments,true);break;
                case "clearEvents": book.store.edit().remove("events").remove("stage").remove("due").remove("arrived").apply();break;
                case "repair": book.log("手动重新登记",0);book.restore(false);break;
                case "delete": book.remove((int)call.arguments);break;
                case "test": book.test(call.arguments==null?null:new JSONObject((String)call.arguments));break;
                case "practice":
                    startActivity(new Intent(this,PracticeActivity.class).putExtra("alarm",(String)call.arguments));
                    break;
                case "cancelTest": book.remove(0);break;
                case "importVideo":
                case "importSound":
                    if(importResult!=null){result.error("busy","正在导入",null);return;}
                    startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).setType(call.method.equals("importVideo")?"video/*":"audio/*")
                        .addCategory(Intent.CATEGORY_OPENABLE),call.method.equals("importVideo")?625:624);
                    importResult=result;return;
                case "removeSound":
                    preview.stop();
                    try{Sounds.remove(book,(int)call.arguments);}
                    catch(Exception e){result.error("sound",e.getMessage(),null);return;}
                    break;
                case "pet":
                    if(resumed==this && RingService.live==null && book.store.getBoolean("petSound",true))
                        pet.play((int)call.arguments);
                    result.success(null);return;
                case "petSound":
                    book.store.edit().putBoolean("petSound",(boolean)call.arguments).apply();
                    if(!(boolean)call.arguments)pet.stop();break;
                case "preview":
                    if(RingService.live!=null)throw new IllegalArgumentException("响铃期间无法试听");
                    pet.stop();
                    JSONObject sample=new JSONObject((String)call.arguments);
                    preview.play(sample.optInt("tone"),false,false,sample.optBoolean("phones"));break;
                case "quiet": preview.stop();break;
                case "style":
                    book.store.edit().putInt("cat",call.<Integer>argument("cat"))
                        .putInt("garden",call.<Integer>argument("garden"))
                        .putInt("theme",call.<Integer>argument("theme"))
                        .putBoolean("motion",call.<Boolean>argument("motion")).apply();break;
                case "stars": book.store.edit().putString("stars",(String)call.arguments).apply();break;
                case "theme": book.store.edit().putInt("theme",(int)call.arguments).apply();break;
                case "fade": book.store.edit().putBoolean("fade",(boolean)call.arguments).apply();break;
                case "ring": if(RingService.live!=null) startActivity(new Intent(this,RingActivity.class));break;
                case "intro": case "guided":
                    book.store.edit().putBoolean(call.method,true).apply();break;
                case "lockDisplay": case "popup": case "startup":
                    String status=(String)call.arguments;
                    if(!("yes".equals(status)||"na".equals(status)||"".equals(status)))throw new IllegalArgumentException("请重新确认自启动");
                    book.store.edit().putString(call.method,status).apply();break;
                case "hideCard":
                    boolean hide=Boolean.TRUE.equals(call.arguments);
                    if((hide||book.store.getBoolean("hideCard",false))&&!hideCard(hide))
                        throw new IllegalArgumentException("当前系统无法更改最近任务，请保留卡片或稍后重试");
                    book.store.edit().putBoolean("hideCard",hide).apply();break;
                case "exact": if(Build.VERSION.SDK_INT>=31) settings(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM);break;
                case "full": if(Build.VERSION.SDK_INT>=34) settings(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT);break;
                case "battery": settings(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);break;
                case "openRepository":
                    startActivity(new Intent(Intent.ACTION_VIEW,
                        Uri.parse("https://github.com/vicky02aaa/miaomiaoRing")));
                    result.success(null);return;
                case "details": settings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS);break;
                case "hidePower": book.store.edit().putBoolean("hidePower",(boolean)call.arguments).apply();break;
                case "pin": book.store.edit().putBoolean("pin",(boolean)call.arguments).apply();break;
                case "overlay": settings(Settings.ACTION_MANAGE_OVERLAY_PERMISSION);break;
                case "ringDisplay":
                    book.store.edit().putBoolean("pin",true).putBoolean("autoOpen",true).apply();
                    if(!Settings.canDrawOverlays(this))settings(Settings.ACTION_MANAGE_OVERLAY_PERMISSION);
                    break;
                case "autoOpen":
                    book.store.edit().putBoolean("autoOpen",(boolean)call.arguments).apply();
                    if((boolean)call.arguments&&!Settings.canDrawOverlays(this))settings(Settings.ACTION_MANAGE_OVERLAY_PERMISSION);
                    break;
                case "volume": settings(Settings.ACTION_SOUND_SETTINGS);break;
                case "reminderSettings":
                    startActivity(new Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,getPackageName()).putExtra(Settings.EXTRA_CHANNEL_ID,ReminderReceiver.CHANNEL));break;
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
        catch(Exception e) {result.error("alarm",e instanceof IllegalArgumentException ? e.getMessage() : "操作未完成，请检查系统设置后重试",null);}
    }
    @Override protected void onActivityResult(int code,int status,Intent data){
        super.onActivityResult(code,status,data);
        if(code==703&&document!=null){
            MethodChannel.Result reply=document;document=null;
            if(status!=RESULT_OK||data==null||data.getData()==null){reply.success(null);return;}
            try{BackupFolder.select(book,data.getData());reply.success("{}");}
            catch(Exception e){reply.error("tree","请选择本机可读写的公共文件夹",null);}
            return;
        }
        if((code==701||code==702)&&document!=null){
            MethodChannel.Result reply=document;
            String pass=password;password="";
            if(status!=RESULT_OK||data==null||data.getData()==null){document=null;reply.success(null);return;}
            new Thread(()->{
                try{
                    String value=backup.process(data.getData(),code==701,includeAudio,pass);
                    runOnUiThread(()->{document=null;if(isDestroyed())backup.discard();else reply.success(value);});
                }catch(Exception error){
                    runOnUiThread(()->{document=null;if(!isDestroyed())reply.error("backup",code==701?"导出失败，请检查存储空间及闹钟状态。":"备份无效、密码不正确或版本不支持。",null);});
                }
            }).start();return;
        }
        if((code==624||code==625) && importResult!=null){
            MethodChannel.Result reply=importResult;importResult=null;
            if(status!=RESULT_OK||data==null||data.getData()==null){reply.success(null);return;}
            new Thread(()->{
                try{
                    int id=code==625?Sounds.addVideo(book,data.getData()):Sounds.add(book,data.getData());
                    runOnUiThread(()->reply.success(id));
                }catch(Exception e){runOnUiThread(()->reply.error("audio",code==625?"无法提取，请选择含 AAC 音轨且不超过 50 MB 的视频":"无法导入，请选择手机可播放且不超过 50 MB 的音频",null));}
            }).start();
            return;
        }
    }
    @Override public void onRequestPermissionsResult(int code,String[] permissions,int[] grants) {
        super.onRequestPermissionsResult(code,permissions,grants);
        if(channel!=null) channel.invokeMethod("refresh",null);
    }
    @Override protected void onResume() {
        super.onResume();
        resumed=this;RingService.entered(this);
        if(book!=null && book.store.getBoolean("hideCard",false) && !hideCard(true))
            book.store.edit().putBoolean("hideCard",false).apply();
        // 强行停止后仅在用户重新进入应用且原响铃仍有效时尝试恢复。
        if(book!=null && RingService.live==null && book.store.contains("active") &&
            Arrival.recover(book.store.getLong("until",0),System.currentTimeMillis())){
            try { startService(new Intent(this,RingService.class)); }
            catch(RuntimeException e){book.log("重新打开应用时恢复响铃失败",0);}
        }
        if(channel!=null) channel.invokeMethod("refresh",null);
    }
    void stopPreview(){
        if(preview!=null) preview.stop();
        if(pet!=null)pet.stop();
    }
    @Override protected void onDestroy(){
        if(backup!=null&&document==null)backup.discard();
        super.onDestroy();
    }
    @Override protected void onPause() {
        if(resumed==this) resumed=null;
        stopPreview();
        super.onPause();
    }
}
