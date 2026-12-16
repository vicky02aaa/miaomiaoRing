package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import org.json.*;
import java.time.*;
import java.time.format.DateTimeFormatter;

// 提前通知使用独立的 PendingIntent 与通知标签，不占用系统闹钟的响铃入口。
public final class ReminderReceiver extends BroadcastReceiver {
    static final String CHANNEL="alarm_reminder";
    static void channel(Context c){
        NotificationChannel ch=new NotificationChannel(CHANNEL,"响铃前提醒",NotificationManager.IMPORTANCE_DEFAULT);
        ch.setDescription("提前提示下一次闹钟，不会停止或替代响铃");
        c.getSystemService(NotificationManager.class).createNotificationChannel(ch);
    }
    @Override public void onReceive(Context c,Intent i){
        int id=i.getIntExtra("id",-1); long at=i.getLongExtra("at",0);
        try {
            AlarmBook b=new AlarmBook(c); JSONObject row=b.get(id);
            if(row==null || !row.optBoolean("enabled") || row.optBoolean("snoozing") ||
                at!=row.optLong("at") || System.currentTimeMillis()>=at || row.optInt("reminder")==0)return;
            channel(c);
            PendingIntent open=PendingIntent.getActivity(c,0,new Intent(c,MainActivity.class),PendingIntent.FLAG_IMMUTABLE);
            String when=Instant.ofEpochMilli(at).atZone(ZoneId.systemDefault()).format(DateTimeFormatter.ofPattern("MM月dd日 HH:mm"));
            c.getSystemService(NotificationManager.class).notify("reminder",id,new Notification.Builder(c,CHANNEL)
                .setSmallIcon(R.drawable.notify).setContentTitle("即将响铃 · "+row.optString("label","起床啦"))
                .setContentText(when+" 响铃，点按查看闹钟").setContentIntent(open)
                .setAutoCancel(true).setShowWhen(false).setTimeoutAfter(Math.max(1,at-System.currentTimeMillis())).build());
        } catch(Exception e){android.util.Log.w("Meow","提前提醒未显示",e);}
    }
}
