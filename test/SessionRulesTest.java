package app.miaomiaoling.alarm;

import org.json.*;

public class SessionRulesTest {
    public static void main(String[] args) throws Exception {
        int count=0;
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
                if(!s.completed()||WakeSession.interval(a)!=3||WakeSession.fade(a,false))throw new AssertionError();
                if(!WakeSession.fade(a,true)||WakeSession.fade(a.put("snoozing",true),true))throw new AssertionError();
                count++;
            }
        }
        System.out.println(count+" wake sequences passed");
    }
}
