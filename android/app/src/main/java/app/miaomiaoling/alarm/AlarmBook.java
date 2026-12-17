package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import android.os.Build;
import org.json.*;
import java.time.*;
import java.util.*;

// 所有读写在主线程完成。每条闹钟以 id 标识，at 用来识别编辑前已投递的旧事件。
final class AlarmBook {
    static final String FIRE = "app.miaomiaoling.alarm.FIRE";
    final Context app;
    final SharedPreferences store;
    final AlarmManager manager;

    AlarmBook(Context context) {
        app = context.createDeviceProtectedStorageContext();
        store = app.getSharedPreferences("alarms_v1", Context.MODE_PRIVATE);
        manager = app.getSystemService(AlarmManager.class);
    }

    boolean exact() {
        return Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms();
    }
    JSONObject get(int id) throws JSONException {
        String text = store.getString("a" + id, null);
        return text == null ? null : new JSONObject(text);
    }
    List<JSONObject> all() throws JSONException {
        List<JSONObject> rows = new ArrayList<>();
        for (Map.Entry<String, ?> e : store.getAll().entrySet()) {
            if (e.getKey().matches("a[0-9]+")) {
                try {
                    JSONObject row=new JSONObject((String)e.getValue());
                    if(!e.getKey().equals("a"+row.getInt("id")) || !row.has("at"))throw new JSONException("预约不完整");
                    rows.add(row);
                } catch(JSONException|ClassCastException bad){
                    log("一条预约数据损坏，已跳过并保留原数据",0);
                }
            }
        }
        return rows;
    }
    void write(JSONObject a) throws JSONException {
        if (!store.edit().putString("a" + a.getInt("id"), a.toString()).commit())
            throw new IllegalStateException("无法写入闹钟，请检查手机存储空间");
    }
    private PendingIntent operation(int id, long at, boolean create) {
        Intent fire = new Intent(app, RingService.class).setAction(FIRE)
            .putExtra("id", id).putExtra("at", at);
        return PendingIntent.getForegroundService(app, id, fire, PendingIntent.FLAG_IMMUTABLE |
            (create ? PendingIntent.FLAG_UPDATE_CURRENT : PendingIntent.FLAG_NO_CREATE));
    }
    void log(String event,long due){
        try {
            String rows=DeliveryLog.append(store.getString("events","[]"),event,System.currentTimeMillis(),due);
            store.edit().putString("events",rows).apply();
        } catch(Exception bad){android.util.Log.w("Meow","诊断写入失败",bad);}
    }
    void trace(String stage,long at){
        log(stage,at);
        store.edit().putString("stage",stage).putLong("due",at).putLong("arrived",System.currentTimeMillis()).apply();
    }
    private PendingIntent broadcast(int id,long at,boolean create){
        Intent i=new Intent(app,AlarmReceiver.class).setAction(FIRE).addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
                .putExtra("id",id).putExtra("at",at);
        return PendingIntent.getBroadcast(app,id,i,PendingIntent.FLAG_IMMUTABLE |
                (create?PendingIntent.FLAG_UPDATE_CURRENT:PendingIntent.FLAG_NO_CREATE));
    }
    private PendingIntent reminder(int id,long at,boolean create){
        return PendingIntent.getBroadcast(app,id,new Intent(app,ReminderReceiver.class)
            .putExtra("id",id).putExtra("at",at),PendingIntent.FLAG_IMMUTABLE |
            (create?PendingIntent.FLAG_UPDATE_CURRENT:PendingIntent.FLAG_NO_CREATE));
    }
    private void cancelReminder(int id){
        PendingIntent p=reminder(id,0,false);
        if(p!=null){manager.cancel(p);p.cancel();}
        app.getSystemService(NotificationManager.class).cancel("reminder",id);
    }
    private void armReminder(JSONObject a,long at){
        int id=a.optInt("id");
        try{cancelReminder(id);}catch(RuntimeException ignored){log("清理提前提醒失败",at);}
        long when=at-a.optInt("reminder")*60000L;
        if(id==0 || a.optInt("reminder")<=0 || a.optBoolean("snoozing") || when<=System.currentTimeMillis())return;
        // 提前提醒可延迟，优先保障真实的 setAlarmClock 不受空闲模式配额竞争。
        try{manager.setExact(AlarmManager.RTC_WAKEUP,when,reminder(id,at,true));}
        catch(RuntimeException e){android.util.Log.w("Meow","提前提醒排期失败",e);}
    }
    private void cancel(int id) {
        try{cancelReminder(id);}catch(RuntimeException ignored){log("清理提前提醒失败",0);}
        PendingIntent primary=broadcast(id,0,false);
        if(primary!=null){manager.cancel(primary);primary.cancel();}
        PendingIntent op = operation(id, 0, false);
        if (op != null) { manager.cancel(op); op.cancel(); }
    }
    private void arm(int id, long at) {
        if (!exact()) throw new SecurityException("请先允许“闹钟和提醒”");
        PendingIntent show = PendingIntent.getActivity(app, 0,
            new Intent(app, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        manager.setAlarmClock(new AlarmManager.AlarmClockInfo(at, show), broadcast(id,at,true));
        // 复用旧版服务 PendingIntent，新排期同时替换旧预约。正常送达后会撤销备用。
        try{manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,at+8000,operation(id,at,true));}
        catch(RuntimeException e){log("备用调度失败，主闹钟已登记",at);android.util.Log.w("Meow","备用调度不可用",e);}
    }
    private long next(JSONObject a, long now) throws JSONException {
        return Schedule.next(a.getInt("hour"), a.getInt("minute"), a.getInt("days"),
            a.optString("mode","weekly"),a.optString("date"),a.optString("skip"),now, ZoneId.systemDefault());
    }
    private boolean repeats(JSONObject a){return Schedule.repeats(a.optInt("days"),a.optString("mode","weekly"));}
    private void apply(JSONObject a, long at) throws JSONException {
        int id = a.getInt("id");
        JSONObject previous=get(id);
        a.put("at",at).put("enabled",at>0);
        // 先同步持久化，避免系统投递时仍读取到旧预约。登记失败时尽力恢复旧记录。
        write(a);
        try {
            if(at>0){arm(id,at);armReminder(a,at);}else cancel(id);
        }catch(RuntimeException error){
            if(previous==null){remove(id);}
            else {
                write(previous);
                try{
                    if(previous.optBoolean("enabled") && previous.optLong("at")>0){
                        arm(id,previous.getLong("at"));armReminder(previous,previous.getLong("at"));
                    }else cancel(id);
                }catch(RuntimeException ignored){}
            }
            throw error;
        }
    }
    void save(JSONObject a) throws JSONException {
        if (a.optInt("id")<=0) {
            int id=Arrival.allocate(store.getInt("sequence",0),candidate->store.contains("a"+candidate));
            store.edit().putInt("sequence",id).apply();
            a.put("id",id);
        }
        JSONObject old=get(a.getInt("id"));
        HistoryData.reset(a);
        a.put("snoozing",false).put("used",0).put("revision",UUID.randomUUID().toString());
        long at=a.getBoolean("enabled")?next(a,System.currentTimeMillis()):0;
        if(a.getBoolean("enabled") && at==0)throw new IllegalArgumentException("指定日期和时间已经过去");
        apply(a,at);
        if(old!=null&&old.optBoolean("snoozing"))HistoryStore.mark(this,old,"cancelled",System.currentTimeMillis(),null);
    }
    private boolean skipPending(JSONObject a,long now){
        String date=a.optString("skip");
        return !date.isEmpty() && LocalDate.parse(date).atTime(a.optInt("hour"),a.optInt("minute"))
            .atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()>now;
    }
    void skip(int id,boolean undo) throws JSONException {
        JSONObject a=get(id);
        long now=System.currentTimeMillis();
        if(a==null || !a.optBoolean("enabled") || a.optBoolean("snoozing") || !repeats(a))
            throw new IllegalArgumentException("仅支持已开启的重复闹钟");
        if(undo)a.remove("skip");
        else{
            if(skipPending(a,now))throw new IllegalArgumentException("已跳过一次");
            if(a.optLong("at")<=now)throw new IllegalArgumentException("闹钟已到点");
            a.put("skip",Instant.ofEpochMilli(a.getLong("at")).atZone(ZoneId.systemDefault()).toLocalDate().toString());
        }
        a.put("revision",UUID.randomUUID().toString());
        apply(a,next(a,now));
    }
    void remove(int id) {
        try {
            JSONObject old=get(id);
            if(old!=null&&old.optBoolean("snoozing"))HistoryStore.mark(this,old,"cancelled",System.currentTimeMillis(),null);
        }catch(JSONException ignored){}
        cancel(id);
        if(!store.edit().remove("a"+id).commit())log("删除闹钟未能写入存储",0);
    }
    void test() throws JSONException {test(null);}
    void test(JSONObject sample) throws JSONException {
        JSONObject a=sample==null?new JSONObject().put("label","试响成功").put("tone",0)
            .put("vibrate",true):new JSONObject(sample.toString());
        a.put("id",0).put("mode","weekly").put("reminder",0).put("days",0).put("snooze",0).put("duration",1).put("used",0);
        apply(a,System.currentTimeMillis()+15000);
    }

    // 先保存下一次触发时间，关闭或超时不影响明天的任务。
    JSONObject consume(int id,long at) throws JSONException {
        JSONObject a=get(id);
        if(a==null||!a.optBoolean("enabled")||at<=0||at!=a.optLong("at"))return null;
        JSONObject ringing=new JSONObject(a.toString());
        HistoryData.attach(ringing,store.getInt("cat",0),System.currentTimeMillis(),ZoneId.systemDefault());
        HistoryStore.mark(this,ringing,"queued",System.currentTimeMillis(),null);
        try{
        if(id==0) remove(id);
        else {
            HistoryData.reset(a);
            a.put("snoozing",false).put("used",0).remove("skip");
            long after=Math.max(System.currentTimeMillis(),at);
            apply(a,!repeats(a) ? 0 : next(a,after));
        }
        }catch(JSONException|RuntimeException e){
            android.util.Log.e("Meow","后续排期失败，本次继续响铃",e);
            // 防止本轮备用入口重复响铃。保留重复任务的下次时间，供恢复时重新登记。
            long future=0;
            try{if(repeats(a))future=next(a,Math.max(at,System.currentTimeMillis()));}
            catch(Exception ignored){}
            a.put("at",future).put("enabled",future>0);
            store.edit().putString("a"+id,a.toString()).apply();
        }
        return ringing;
    }
    void snooze(JSONObject original) throws JSONException {
        JSONObject a=get(original.getInt("id"));
        if(a==null || !a.optString("revision").equals(original.optString("revision")) ||
            !WakeSession.canSnooze(original)) throw new IllegalStateException("贪睡不可用");
        long at=System.currentTimeMillis()+60000L*WakeSession.interval(original);
        HistoryData.copy(original,a);
        a.remove("retryDue");
        a.put("snoozing",true).put("used",original.optInt("used")+1);
        apply(a,at);
    }

    // 系统重启会清空硬件调度，重新登记全部开启的记录。试响、贪睡保留绝对时间。
    void restore(boolean zoneChanged) throws JSONException {
        if(!exact()){log("缺少精确闹钟权限，未重新登记",0);return;}
        long now=System.currentTimeMillis();
        for(JSONObject a:all()) {
            if(!a.optBoolean("enabled")) continue;
            try {
            int id=a.getInt("id");
            long at=a.getLong("at");
            long due=a.optLong("retryDue",at);
            if(id==0) {
                if(at>now)arm(id,at);
                else if(Arrival.canRetry(due,now))apply(a.put("retryDue",due),now+1000);
                else remove(0);
                continue;
            }
            boolean recovering=a.has("retryDue") || (a.has("historyDue") && at>now && at-now<=5000);
            if(!recovering && !a.optBoolean("snoozing") && (zoneChanged || repeats(a) || "date".equals(a.optString("mode"))) &&
                    (at>now || now-at>60000)){
                long future=next(a,now);
                if(future!=at)a.remove("historyDue");
                at=future;
            }
            if(at<=now) {
                if(Arrival.canRetry(due,now)){
                    log("预约刚过期，尝试补响",due);
                    a.put("retryDue",due);
                    if(!a.optBoolean("snoozing")&&!a.has("historyDue"))a.put("historyDue",at);
                    at=now+1500;
                }
                else {
                    if(a.optBoolean("snoozing"))HistoryStore.mark(this,a,"interrupted",now,null);
                    HistoryData.reset(a);
                    a.put("snoozing",false).put("used",0);
                    at=!repeats(a) ? 0 : next(a,now);
                }
            }
            if(!skipPending(a,now))a.remove("skip");
            apply(a,at);
            }catch(JSONException|RuntimeException error){
                android.util.Log.e("Meow","单条闹钟恢复失败 "+a.optInt("id"),error);
                log("闹钟登记失败，请检查权限并重新登记",a.optLong("at"));
            }
        }
    }
}
