package app.miaomiaoling.alarm;

import android.app.*;
import android.os.*;
import org.json.*;
import java.util.Calendar;

// 只在空模拟器运行。先在前版写入样例，再覆盖升级，核对相同 id、时间与状态后清理样例。
public final class UpgradeCheck extends Instrumentation {
    private static final String NAME="喵喵铃升级测试";
    @Override public void onCreate(Bundle args) {
        super.onCreate(args);
        Bundle r=new Bundle();
        try {
            AlarmBook book=new AlarmBook(getTargetContext());
            if("seed".equals(args.getString("mode"))) {
                if(!book.all().isEmpty())throw new IllegalStateException("需要空白模拟器");
                int hour=(Calendar.getInstance().get(Calendar.HOUR_OF_DAY)+6)%24;
                JSONObject a=new JSONObject().put("hour",hour).put("minute",47).put("days",127)
                    .put("snooze",5).put("enabled",true).put("vibrate",true).put("tone",1).put("label",NAME);
                book.save(a);
                book.store.edit().putString("upgrade_check",a.toString()).commit();
                r.putString("seed","PASS");
            } else {
                JSONObject old=new JSONObject(book.store.getString("upgrade_check","{}"));
                JSONObject next=book.get(old.getInt("id"));
                if(next==null || !NAME.equals(next.getString("label")))throw new AssertionError("记录丢失");
                for(String key:new String[]{"id","hour","minute","days","enabled","tone","snooze","vibrate","at"}){
                    if(!old.get(key).equals(next.get(key)))throw new AssertionError(key);
                }
                if(next.optInt("limit",-1)!=-1 || next.optJSONArray("tasks")!=null)throw new AssertionError("旧版行为改变");
                r.putString("preserved","PASS");
                book.remove(old.getInt("id"));
                book.store.edit().remove("upgrade_check").commit();
            }
            finish(Activity.RESULT_OK,r);
        } catch(Throwable e){r.putString("failure",e.toString());finish(Activity.RESULT_CANCELED,r);}
    }
}
