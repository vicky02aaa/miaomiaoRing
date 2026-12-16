package app.miaomiaoling.alarm;

import java.util.Random;
import org.json.*;

// 任务状态由服务持有，重进响铃页不会直接跳过未完成的关卡。
final class WakeSession {
    private final JSONArray tasks;
    final JSONObject alarm;
    private final Random random=new Random();
    int step;
    Challenge active;
    boolean alternative,randomized;

    WakeSession(JSONObject a) {
        alarm=a;
        tasks=a.optJSONArray("tasks");
        load();
    }
    int size(){return tasks==null ? 0 : Math.min(1,tasks.length());}
    boolean completed(){return step>=size();}
    private JSONObject config(){return tasks==null?null:tasks.optJSONObject(step);}
    private void load(){
        alternative=false;
        if(completed()) {active=null;return;}
        JSONObject t=config();
        String kind=t==null?"math":t.optString("kind","math");
        if(kind.equals("code")||kind.equals("photo"))kind="dial";
        if(!kind.matches("math|memory|shake|fish|dial|random"))kind="math";
        randomized="random".equals(kind);
        active=new Challenge(kind,t==null?0:t.optInt("level"),random);
    }
    void switchToMath(){
        active=new Challenge("math",1,random);
        alternative=true;
    }
    void advance(){
        if(!completed()){step++;load();}
    }
    static boolean canSnooze(JSONObject a){
        int limit=a.optInt("limit",-1);
        return a.optInt("snooze")>0 && (limit<0 || a.optInt("used")<limit);
    }
    static String snoozeLabel(JSONObject a) {
        int limit=a.optInt("limit",-1);
        return "再睡 "+a.optInt("snooze")+" 分钟"+(limit<0?"":" · 余 "+Math.max(0,limit-a.optInt("used"))+" 次");
    }
    static int duration(JSONObject a) {return Math.max(1,Math.min(30,a.optInt("duration",10)));}
    static boolean fade(JSONObject a,boolean global){
        return !a.optBoolean("snoozing") && (a.optInt("fadeMode",0)==0?global:a.optInt("fadeMode")==2);
    }
}
