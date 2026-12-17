package app.miaomiaoling.alarm;

import org.json.*;

// 只保存阶段与时间，不收集闹钟名称、文件路径或设备标识。
final class DeliveryLog {
    static JSONArray read(String raw) {
        try { return new JSONArray(raw); }
        catch (JSONException invalid) { return new JSONArray(); }
    }
    static String append(String raw,String event,long now,long due) throws JSONException {
        JSONArray old=read(raw), rows=new JSONArray();
        rows.put(new JSONObject().put("event",event).put("time",now).put("due",due));
        for(int i=0;i<old.length() && rows.length()<30;i++){
            JSONObject row=old.optJSONObject(i);
            if(row!=null && row.optLong("time")>0 && !row.optString("event").isEmpty())rows.put(row);
        }
        return rows.toString();
    }
}
