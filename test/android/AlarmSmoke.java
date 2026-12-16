package app.miaomiaoling.alarm;

import android.app.*;
import android.content.Intent;
import android.view.*;
import android.widget.TextView;
import org.json.JSONArray;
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
    private boolean emergency;
    @Override public void onCreate(Bundle options){
        super.onCreate(options);
        emergency="emergency".equals(options.getString("mode"));
        start();
    }
    private TextView locate(View v,String target){
        if(v instanceof TextView && target.contentEquals(((TextView)v).getText()) && v.isClickable())return (TextView)v;
        if(v instanceof ViewGroup){
            ViewGroup g=(ViewGroup)v;
            for(int i=0;i<g.getChildCount();i++){
                TextView found=locate(g.getChildAt(i),target);
                if(found!=null)return found;
            }
        }
        return null;
    }
    private void click(RingActivity a,String label){
        TextView view=locate(a.getWindow().getDecorView(),label);
        expect(view!=null && view.performClick(),"未找到按钮 "+label);
    }
    private void exercise(Bundle result)throws Exception{
        main(()->{
            RingService r=RingService.live;
            expect(r.session.size()==3,"任务长度");
            expect(!WakeSession.canSnooze(r.current),"试响不能贪睡");
            expect(!WakeSession.fade(r.current,false),"默认直接响铃");
            if(r.screen==null)getTargetContext().startActivity(new Intent(getTargetContext(),RingActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            return null;
        });
        for(int n=0;n<32;n++){
            SystemClock.sleep(500);
            if(main(()->RingService.live!=null && RingService.live.screen!=null))break;
        }
        RingActivity a=main(()->RingService.live.screen);
        expect(a!=null,"响铃页");
        SystemClock.sleep(2800);
        if(emergency){
            main(()->{
                click(a,"紧急停止");
                Field field=RingActivity.class.getDeclaredField("dialog");
                field.setAccessible(true);
                AlertDialog d=(AlertDialog)field.get(a);
                expect(d!=null && d.isShowing(),"紧急确认");
                d.getButton(AlertDialog.BUTTON_POSITIVE).performClick();
                return null;
            });
            SystemClock.sleep(1500);
            result.putString("emergency","PASS");
            return;
        }
        main(()->{
            WakeSession w=RingService.live.session;
            Challenge q=w.active;
            expect(q.kind.equals("math"),"第一关");
            for(int x:q.options) if(x!=q.answer){click(a,String.valueOf(x));break;}
            expect(w.step==0 && w.active.count==0,"错题未通过");
            click(a,String.valueOf(q.answer));
            expect(w.step==1 && w.active.kind.equals("fish"),"第二关");
            for(int i=0;i<4;i++)click(a,"🐟");
            expect(w.step==2 && w.active.kind.equals("memory"),"第三关");
            return null;
        });
        SystemClock.sleep(4500);
        main(()->{
            WakeSession w=RingService.live.session;
            for(int i:w.active.pattern)click(a,String.valueOf(i+1));
            expect(w.completed(),"全部完成");
            return null;
        });
        result.putString("multiTask","PASS");
    }
    @Override public void onStart() {
        Bundle results = new Bundle();
        try {
            AlarmBook b=new AlarmBook(getTargetContext());
            expect(b.all().isEmpty(),"只允许在空白测试设备上执行");
            main(()->{
                JSONObject a=new JSONObject().put("hour",7).put("minute",30).put("days",127)
                    .put("snooze",5).put("limit",1).put("enabled",true);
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
                JSONObject last=b.consume(id,b.get(id).getLong("at"));
                expect(last.getInt("used")==1 && !WakeSession.canSnooze(last),"次数上限");
                try{b.snooze(last);throw new AssertionError("不应允许再次贪睡");}
                catch(IllegalStateException expected){}
                expect(b.get(id).getInt("used")==0,"下轮计数重置");
                expect(WakeSession.fade(new JSONObject().put("fadeMode",2),false),"设置覆盖");
                expect(!WakeSession.fade(last,true),"贪睡后直接响铃");
                b.remove(id);
                expect(b.get(id)==null,"删除");
                JSONArray tasks=new JSONArray();
                for(String task:new String[]{"math","fish","memory"})
                    tasks.put(new JSONObject().put("kind",task).put("level",0));
                b.test(new JSONObject().put("label","早安，喵").put("tasks",tasks));
                results.putString("snoozeLimit","PASS");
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
            exercise(results);
            expect(b.get(0)==null,"试响清理");
            expect(main(()->RingService.live==null || RingService.live.current==null),"未停止");
            results.putString("stop","PASS");
            finish(Activity.RESULT_OK,results);
        } catch(Throwable error) {
            Log.e("MeowSmoke","测试失败",error);
            runOnMainSync(()->{if(RingService.live!=null)RingService.live.emergencyStop();});
            results.putString("failure",Log.getStackTraceString(error));
            finish(Activity.RESULT_CANCELED,results);
        }
    }
}
