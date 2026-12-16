package app.miaomiaoling.alarm;

import android.content.*;
import android.util.Log;
import org.json.JSONException;

public final class RestoreReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context context,Intent intent) {
        try {
            new AlarmBook(context).restore(Intent.ACTION_TIMEZONE_CHANGED.equals(intent.getAction()));
        } catch (JSONException | RuntimeException error) {
            Log.e("Meow", "恢复系统闹钟失败",error);
        }
    }
}
