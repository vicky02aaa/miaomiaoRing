package app.miaomiaoling.alarm;

import android.content.*;
import android.app.*;
import android.util.Log;
import org.json.*;

// 显式注册的到点入口。进程被回收时由系统冷启动，无需 Flutter 页面或常驻轮询。
public final class AlarmReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c,Intent i){
        AlarmBook b=new AlarmBook(c);
        int id=i.getIntExtra("id",-1);
        long at=i.getLongExtra("at",0);
        try{
            JSONObject row=b.get(id);
            if(row==null||!row.optBoolean("enabled")||!Arrival.matches(id,at,row.optLong("at"),System.currentTimeMillis()))return;
            b.trace("系统广播已送达",at);
            c.startForegroundService(new Intent(c,RingService.class).setAction(AlarmBook.FIRE)
                    .putExtra("id",id).putExtra("at",at).putExtra("primary",true));
        }catch(Exception e){
            b.trace("系统未能启动响铃服务，等待备用调度",at);
            Log.e("Meow","启动失败",e);
            try{
                RingService.channel(c);
                PendingIntent p=PendingIntent.getActivity(c,92,new Intent(c,MainActivity.class),
                        PendingIntent.FLAG_IMMUTABLE);
                c.getSystemService(NotificationManager.class).notify(715,new Notification.Builder(c,RingService.CHANNEL)
                        .setSmallIcon(R.drawable.notify).setCategory(Notification.CATEGORY_ALARM)
                        .setContentTitle("闹钟到点了").setContentText("系统限制了后台响铃，点按恢复")
                        .setAutoCancel(true).setContentIntent(p).build());
            }catch(RuntimeException ignored){}
        }
    }
}
