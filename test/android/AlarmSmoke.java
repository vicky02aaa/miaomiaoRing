package app.miaomiaoling.alarm;

import android.app.*;
import android.os.*;
import android.media.MediaPlayer;
import android.util.Log;
import org.json.JSONObject;
import java.lang.reflect.Field;
import java.util.concurrent.FutureTask;
import java.util.concurrent.Callable;

// 独立的测试 APK，只在没有用户闹钟的测试设备上运行。发布包不包含测试入口。
public final class AlarmSmoke extends Instrumentation {
    private <T> T main(Callable<T> work) throws Exception {
        FutureTask<T> task=new FutureTask<>(work);
        runOnMainSync(task);
        return task.get();
    }
    private static void expect(boolean value,String what) {
        if(!value) throw new AssertionError(what);
    }
    @Override public void onCreate(Bundle options){super.onCreate(options);start();}
    @Override public void onStart() {
        Bundle results = new Bundle();
        try {
            AlarmBook b=new AlarmBook(getTargetContext());
            expect(b.all().isEmpty(),"只允许在空白测试设备上执行");
            main(()->{
                JSONObject a=new JSONObject().put("hour",7).put("minute",30).put("days",127)
                    .put("snooze",5).put("enabled",true);
                b.save(a);
                int id=a.getInt("id");
                long at=a.getLong("at");
                expect(at>System.currentTimeMillis(),"预约");
                expect(b.consume(id,at-1)==null,"过滤过期回调");
                JSONObject event=b.consume(id,at);
                expect(b.get(id).getLong("at")>at,"登记下一次");
                b.snooze(event);
                expect(b.get(id).getBoolean("snoozing"),"贪睡");
                b.restore(false);
                expect(b.get(id).getLong("at")>System.currentTimeMillis(),"重新登记");
                b.remove(id);
                expect(b.get(id)==null,"删除");
                b.test();
                return null;
            });
            results.putString("schedule","PASS");
            long scheduled=b.get(0).getLong("at");
            sendStatus(1,results);
            Log.i("MeowSmoke","等待系统触发试响");
            long end=SystemClock.elapsedRealtime()+110000;
            boolean ringing=false,playing=false;
            while(SystemClock.elapsedRealtime()<end) {
                SystemClock.sleep(700);
                if(main(()->RingService.live!=null && RingService.live.current!=null)) {
                    if(!ringing)results.putLong("arrivalDeltaMs",System.currentTimeMillis()-scheduled);
                    ringing=true;
                    playing=main(()->{
                        RingService service=RingService.live;
                        if(service==null) return false;
                        Field field=RingService.class.getDeclaredField("player");field.setAccessible(true);
                        Field inner=Player.class.getDeclaredField("player");inner.setAccessible(true);
                        MediaPlayer p=(MediaPlayer)inner.get(field.get(service));
                        return p!=null && p.isPlaying();
                    });
                    if(playing)break;
                }
            }
            expect(ringing,"系统未触发");expect(playing,"音频未启动");
            results.putString("ringServiceAndMedia","PASS");
            sendStatus(2,results);
            SystemClock.sleep(3000);
            main(()->{RingService.live.finishRing(false);return null;});
            expect(b.get(0)==null,"试响清理");
            expect(main(()->RingService.live==null || RingService.live.current==null),"未停止");
            results.putString("stop","PASS");
            finish(Activity.RESULT_OK,results);
        } catch(Throwable error) {
            Log.e("MeowSmoke","测试失败",error);
            results.putString("failure",Log.getStackTraceString(error));
            finish(Activity.RESULT_CANCELED,results);
        }
    }
}
