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
    String played="";

    WakeSession(JSONObject a) {
        alarm=a;
        tasks=a.optJSONArray("tasks");
        load();
    }
    int games(){return tasks==null?0:Math.min(1,tasks.length());}
    int hold(){return RiseRules.hold(alarm.optInt("hold"));}
    int size(){return games()+(hold()>0?1:0);}
    boolean holding(){return !completed()&&step==games();}
    static int interval(JSONObject a){
        return 5;
    }
    boolean completed(){return step>=size();}
    private JSONObject config(){return tasks==null?null:tasks.optJSONObject(step);}
    private void load(){
        alternative=false;
        if(completed()||holding()) {active=null;return;}
        JSONObject t=config();
        String kind=t==null?"math":t.optString("kind","math");
        if(kind.equals("code")||kind.equals("photo"))kind="dial";
        if(!kind.matches("math|memory|shake|fish|extreme|dial|random"))kind="math";
        randomized="random".equals(kind);
        active=new Challenge(kind,t==null?0:t.optInt("level"),random);
        played=active.kind;
    }
    void switchToMath(){
        active=new Challenge("math",active==null?1:active.level,random);
        alternative=true;played=active.kind;
    }
    void advance(){
        if(!completed()){step++;load();}
    }
    static int remaining(JSONObject a){
        if(a.optInt("snooze")<=0)return 0;
        int n=a.optInt("limit",-1);
        return Math.max(0,(n<0?5:Math.min(5,n))-Math.max(0,a.optInt("used")));
    }
    static boolean canSnooze(JSONObject a){return remaining(a)>0;}
    static String snoozeLabel(JSONObject a){
        return "再睡 5 分钟 · 余 "+remaining(a)+" 次";
    }
    static int duration(JSONObject a) {return Math.max(1,Math.min(30,a.optInt("duration",10)));}
    static boolean fade(JSONObject a,boolean global){
        return !a.optBoolean("snoozing") && (a.optInt("fadeMode",0)==0?global:a.optInt("fadeMode")==2);
    }
}
