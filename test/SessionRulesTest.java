package app.miaomiaoling.alarm;

import org.json.*;

public class SessionRulesTest {
    public static void main(String[] args) throws Exception {
        int count=0;
        for(int limit:new int[]{-1,0,1,2,3,4,5,10}){
            for(int used=0;used<=6;used++){
                JSONObject old=new JSONObject().put("snooze",15).put("used",used).put("limit",limit);
                if(WakeSession.canSnooze(old)!=(used<(limit<0?5:Math.min(5,limit))))throw new AssertionError();
            }
        }
        for(String kind:new String[]{"","math","memory","fish","shake","dial","random"}){
            for(int seconds:new int[]{0,2,3,5}){
                JSONObject a=new JSONObject().put("hold",seconds).put("snooze",5).put("shrink",true).put("used",2);
                if(!kind.isEmpty())a.put("tasks",new JSONArray().put(new JSONObject().put("kind",kind)));
                WakeSession s=new WakeSession(a);
                if(!kind.isEmpty()){
                    if(s.active==null||s.completed()||s.holding())throw new AssertionError();
                    s.advance();
                }
                if(seconds>0){
                    if(!s.holding()||s.completed()||s.active!=null)throw new AssertionError();
                    s.advance();
                }
                if(!s.completed()||WakeSession.interval(a)!=5||WakeSession.fade(a,false))throw new AssertionError();
                if(!WakeSession.fade(a,true)||WakeSession.fade(a.put("snoozing",true),true))throw new AssertionError();
                count++;
            }
        }
        for(int level=0;level<3;level++){
            WakeSession fallback=new WakeSession(new JSONObject().put("tasks",new JSONArray().put(new JSONObject().put("kind","shake").put("level",level))));
            fallback.switchToMath();
            if(!"math".equals(fallback.active.kind)||fallback.active.level!=level||!fallback.alternative||fallback.completed())throw new AssertionError();
        }
        System.out.println("3 sensor fallback levels passed");
        System.out.println(count+" wake sequences passed");
    }
}
