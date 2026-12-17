package app.miaomiaoling.alarm;
import org.json.*;
import java.time.*;

public final class HistoryDataTest {
    static void yes(boolean check,String fail){if(!check)throw new AssertionError(fail);}
    public static void main(String[] args)throws Exception{
        long due=Instant.parse("2026-12-17T23:30:00Z").toEpochMilli(), now=due+8000;
        JSONObject a=new JSONObject().put("id",8).put("at",due).put("label","晨课").put("used",0);
        ZoneId zone=ZoneId.of("Asia/Shanghai");
        HistoryData.attach(a,2,now,zone);
        String key=HistoryData.key(a);
        JSONObject queued=HistoryData.event(null,a,"queued",now,null);
        yes(queued.getString("day").equals("2026-12-18")&&queued.getString("time").equals("07:30"),"local day/time");
        JSONObject ringing=HistoryData.event(queued,a,"ringing",now+1000,"fish");
        yes(ringing.getLong("firstRing")==now+1000&&ringing.getInt("cat")==2,"actual ring");
        JSONObject snoozed=HistoryData.event(ringing,a,"snoozed",now+12000,"fish");
        yes(snoozed.getInt("snoozes")==1 && !snoozed.has("ended"),"snoozed pending");
        JSONObject next=new JSONObject().put("id",8).put("at",now+312000).put("used",1);
        HistoryData.copy(a,next);
        HistoryData.attach(next,0,now+312000,ZoneId.of("America/New_York"));
        yes(key.equals(HistoryData.key(next))&&next.optLong("historyDue")==due,"same original occurrence");
        JSONObject second=HistoryData.event(snoozed,next,"ringing",now+312000,"dial");
        JSONObject done=HistoryData.event(second,next,"completed",now+330000,"dial");
        yes(done.getLong("elapsed")==338000&&done.getInt("snoozes")==1&&done.getLong("firstRing")==now+1000,"whole chain elapsed");
        yes(done.getString("game").equals("dial")&&done.getInt("cat")==2,"game and cat snapshot");
        for(String status:new String[]{"timeout","emergency","interrupted","cancelled"}){
            JSONObject end=HistoryData.event(ringing,a,status,now+20,null);
            yes(end.getString("status").equals(status)&&end.getLong("ended")==now+20,"terminal "+status);
        }
        JSONObject newer=new JSONObject().put("id",9).put("at",due);
        HistoryData.attach(newer,5,now,zone);
        yes(HistoryData.event(null,newer,"ringing",now,null).getInt("cat")==5,"new cat snapshot");
        next.put("retryDue",due);
        HistoryData.reset(next);yes(HistoryData.key(next).isEmpty(),"new recurrence cleared");
        yes(!next.has("retryDue"),"retry deadline cleared on recurrence");
        JSONObject test=new JSONObject().put("id",0).put("at",due);
        HistoryData.attach(test,0,now,zone);yes(HistoryData.key(test).isEmpty(),"test excluded");
        System.out.println("History chain, snooze, timing, statuses, timezone and trial exclusion passed");
    }
}
