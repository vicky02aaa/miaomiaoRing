package app.miaomiaoling.alarm;

import android.content.*;
import android.database.Cursor;
import android.database.sqlite.*;
import org.json.*;

// 设备保护存储中的独立数据库。历史失败不阻断响铃或停止操作。
final class HistoryStore extends SQLiteOpenHelper {
    HistoryStore(Context c){super(c.createDeviceProtectedStorageContext(),"wake_history.db",null,1);}
    @Override public void onCreate(SQLiteDatabase db){
        db.execSQL("CREATE TABLE events (key TEXT PRIMARY KEY, day TEXT NOT NULL, due INTEGER NOT NULL, payload TEXT NOT NULL)");
        db.execSQL("CREATE INDEX event_day ON events(day,due)");
    }
    @Override public void onUpgrade(SQLiteDatabase db,int old,int next){}
    static void mark(AlarmBook book,JSONObject a,String status,long now,String game){
        if(a==null||a.optInt("id")<=0||HistoryData.key(a).isEmpty())return;
        try(HistoryStore h=new HistoryStore(book.app)){
            SQLiteDatabase db=h.getWritableDatabase();
            JSONObject old=null;
            try(Cursor c=db.query("events",new String[]{"payload"},"key=?",new String[]{HistoryData.key(a)},null,null,null)){
                if(c.moveToFirst())old=new JSONObject(c.getString(0));
            }
            JSONObject row=HistoryData.event(old,a,status,now,game);
            ContentValues v=new ContentValues();
            v.put("key",HistoryData.key(a));v.put("day",row.getString("day"));v.put("due",row.getLong("due"));v.put("payload",row.toString());
            db.insertWithOnConflict("events",null,v,SQLiteDatabase.CONFLICT_REPLACE);
        }catch(Exception e){android.util.Log.e("Meow","历史记录写入失败",e);}
    }
    JSONArray month(String month) throws JSONException {
        if(!month.matches("\\d{4}-\\d{2}"))throw new IllegalArgumentException("月份无效");
        java.time.YearMonth m=java.time.YearMonth.parse(month);
        JSONArray result=new JSONArray();
        try(Cursor c=getReadableDatabase().query("events",new String[]{"payload"},"day>=? AND day<?",
                new String[]{m.atDay(1).toString(),m.plusMonths(1).atDay(1).toString()},null,null,"day DESC,due DESC")){
            while(c.moveToNext()){
                try{result.put(new JSONObject(c.getString(0)));}
                catch(JSONException invalid){result.put(JSONObject.NULL);}
            }
        }
        return result;
    }
}
