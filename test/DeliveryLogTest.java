package app.miaomiaoling.alarm;
import org.json.*;
public class DeliveryLogTest {
    public static void main(String[] args)throws Exception{
        String raw="broken";
        for(int n=1;n<=60;n++)raw=DeliveryLog.append(raw,"事件"+n,n,1000+n);
        JSONArray rows=DeliveryLog.read(raw);
        if(rows.length()!=30)throw new AssertionError();
        for(int n=0;n<30;n++){
            JSONObject e=rows.getJSONObject(n);
            if(!e.getString("event").equals("事件"+(60-n)) || e.getLong("time")!=60-n || e.getLong("due")!=1060-n)throw new AssertionError();
        }
        if(DeliveryLog.read(DeliveryLog.append("[null,1,{}]","恢复",5,0)).length()!=1)throw new AssertionError();
        System.out.println("Delivery log retention, ordering and malformed data passed");
    }
}
