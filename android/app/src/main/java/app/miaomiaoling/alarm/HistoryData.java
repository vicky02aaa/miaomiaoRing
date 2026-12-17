package app.miaomiaoling.alarm;

import org.json.*;
import java.time.*;

// 一次原始预约及其后续贪睡只有一条历史；记录当时的本地日期、时刻与猫咪。
final class HistoryData {
    static String key(JSONObject a){return a.optString("historyKey");}
    static void attach(JSONObject a, int cat, long now, ZoneId zone) throws JSONException {
        if(a.optInt("id")<=0 || !key(a).isEmpty())return;
        long due=a.optLong("historyDue",a.optLong("at"));
        if(due<=0)due=now;
        ZonedDateTime local=Instant.ofEpochMilli(due).atZone(zone);
        a.put("historyKey",a.optInt("id")+":"+a.optString("revision")+":"+due).put("historyDue",due)
            .put("historyDay",local.toLocalDate().toString())
            .put("historyTime",String.format(java.util.Locale.ROOT,"%02d:%02d",local.getHour(),local.getMinute()))
            .put("historyCat",Math.max(0,Math.min(5,cat)));
    }
    static JSONObject event(JSONObject old,JSONObject a,String status,long now,String game) throws JSONException {
        JSONObject row=old==null?new JSONObject():new JSONObject(old.toString());
        if(old==null){
            row.put("key",key(a)).put("alarmId",a.optInt("id")).put("due",a.optLong("historyDue"))
                .put("day",a.optString("historyDay")).put("time",a.optString("historyTime"))
                .put("label",a.optString("label","起床啦")).put("cat",a.optInt("historyCat"))
                .put("firstReceived",now).put("snoozes",a.optInt("used")).put("hold",a.optInt("hold"));
        }
        row.put("status",status).put("updated",now);
        if("ringing".equals(status)&&row.optLong("firstRing")==0)row.put("firstRing",now);
        if("snoozed".equals(status))row.put("snoozes",Math.max(row.optInt("snoozes"),a.optInt("used")+1));
        else row.put("snoozes",Math.max(row.optInt("snoozes"),a.optInt("used")));
        if(game!=null&&!game.isEmpty())row.put("game",game);
        if("completed".equals(status)||"timeout".equals(status)||"emergency".equals(status)||"interrupted".equals(status)||"cancelled".equals(status)){
            row.put("ended",now).put("elapsed",Math.max(0,now-row.optLong("due")));
        }
        else {row.remove("ended");row.remove("elapsed");}
        return row;
    }
    static void reset(JSONObject a){
        a.remove("retryDue");
        for(String k:new String[]{"historyKey","historyDue","historyDay","historyTime","historyCat"})a.remove(k);
    }
    static void copy(JSONObject from,JSONObject to) throws JSONException {
        for(String k:new String[]{"historyKey","historyDue","historyDay","historyTime","historyCat"})
            if(from.has(k))to.put(k,from.get(k));
    }
}
