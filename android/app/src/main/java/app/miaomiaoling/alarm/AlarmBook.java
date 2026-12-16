package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import android.os.Build;
import org.json.*;
import java.time.ZoneId;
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
            if (e.getKey().matches("a[0-9]+")) rows.add(new JSONObject((String)e.getValue()));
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
    void trace(String stage,long at){
        store.edit().putString("stage",stage).putLong("due",at).putLong("arrived",System.currentTimeMillis()).apply();
    }
    private PendingIntent broadcast(int id,long at,boolean create){
        Intent i=new Intent(app,AlarmReceiver.class).setAction(FIRE).addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
                .putExtra("id",id).putExtra("at",at);
        return PendingIntent.getBroadcast(app,id,i,PendingIntent.FLAG_IMMUTABLE |
                (create?PendingIntent.FLAG_UPDATE_CURRENT:PendingIntent.FLAG_NO_CREATE));
    }
    private void cancel(int id) {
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
        catch(RuntimeException e){android.util.Log.w("Meow","备用调度不可用",e);}
    }
    private long next(JSONObject a, long now) throws JSONException {
        return Schedule.next(a.getInt("hour"), a.getInt("minute"), a.getInt("days"),
            now, ZoneId.systemDefault());
    }
    private void apply(JSONObject a, long at) throws JSONException {
        int id = a.getInt("id");
        if (at>0) arm(id,at); else cancel(id);
        a.put("at",at).put("enabled",at>0);
        write(a);
    }
    void save(JSONObject a) throws JSONException {
        if (a.optInt("id")<=0) {
            int id=store.getInt("sequence",0)+1;
            store.edit().putInt("sequence",id).apply();
            a.put("id",id);
        }
        a.put("snoozing",false).put("used",0).put("revision",UUID.randomUUID().toString());
        apply(a,a.getBoolean("enabled") ? next(a,System.currentTimeMillis()) : 0);
    }
    void remove(int id) {
        cancel(id);
        store.edit().remove("a"+id).commit();
    }
    void test() throws JSONException {test(null);}
    void test(JSONObject sample) throws JSONException {
        JSONObject a=sample==null?new JSONObject().put("label","试响成功").put("tone",0)
            .put("vibrate",true):new JSONObject(sample.toString());
        a.put("id",0).put("days",0).put("snooze",0).put("duration",1).put("used",0);
        apply(a,System.currentTimeMillis()+15000);
    }

    // 先保存下一次触发时间，关闭或超时不影响明天的任务。
    JSONObject consume(int id,long at) throws JSONException {
        JSONObject a=get(id);
        if(a==null||at<=0||at!=a.optLong("at"))return null;
        JSONObject ringing=new JSONObject(a.toString());
        try{
        if(id==0) remove(id);
        else {
            a.put("snoozing",false).put("used",0);
            long after=Math.max(System.currentTimeMillis(),at);
            apply(a,a.getInt("days")==0 ? 0 : next(a,after));
        }
        }catch(JSONException|RuntimeException e){
            android.util.Log.e("Meow","后续排期失败，本次继续响铃",e);
            // 防止本轮备用入口重复响铃。保留重复任务的下次时间，供恢复时重新登记。
            long future=0;
            try{if(a.optInt("days")!=0)future=next(a,Math.max(at,System.currentTimeMillis()));}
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
        a.put("snoozing",true).put("used",original.optInt("used")+1);
        apply(a,at);
    }

    // 系统重启会清空硬件调度，重新登记全部开启的记录。试响、贪睡保留绝对时间。
    void restore(boolean zoneChanged) throws JSONException {
        if(!exact()) return;
        long now=System.currentTimeMillis();
        for(JSONObject a:all()) {
            if(!a.optBoolean("enabled")) continue;
            int id=a.getInt("id");
            long at=a.getLong("at");
            if(id==0) {
                if(at<now-60000) remove(0); else if(at<=now)apply(a,now+1000);else arm(id,at);
                continue;
            }
            if(!a.optBoolean("snoozing") && (zoneChanged || a.getInt("days")!=0) &&
                    (at>now || now-at>60000)) at=next(a,now);
            if(at<=now) {
                if(now-at<=60000) at=now+1500;
                else {
                    a.put("snoozing",false).put("used",0);
                    at=a.getInt("days")==0 ? 0 : next(a,now);
                }
            }
            apply(a,at);
        }
    }
}
