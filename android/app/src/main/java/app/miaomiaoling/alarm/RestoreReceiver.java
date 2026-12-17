package app.miaomiaoling.alarm;

import android.content.*;
import android.util.Log;
import org.json.JSONException;

public final class RestoreReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context context,Intent intent) {
        try {
            AlarmBook book=new AlarmBook(context);
            String action=intent.getAction();
            book.log(Intent.ACTION_LOCKED_BOOT_COMPLETED.equals(action)?"开机未解锁，重新登记":
                Intent.ACTION_BOOT_COMPLETED.equals(action)?"开机完成，重新登记":
                Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)?"应用升级，重新登记":
                Intent.ACTION_TIMEZONE_CHANGED.equals(action)?"时区变化，重新登记":
                Intent.ACTION_TIME_CHANGED.equals(action)?"系统时间变化，重新登记":"精确闹钟权限变化，重新登记",0);
            book.restore(Intent.ACTION_TIMEZONE_CHANGED.equals(intent.getAction()));
        } catch (JSONException | RuntimeException error) {
            Log.e("Meow", "恢复系统闹钟失败",error);
        }
    }
}
