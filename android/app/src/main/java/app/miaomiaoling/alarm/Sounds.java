package app.miaomiaoling.alarm;

import android.content.*;
import android.database.Cursor;
import android.media.*;
import android.net.Uri;
import android.provider.OpenableColumns;
import java.io.*;
import org.json.*;

// 将用户选择的文件复制到设备保护存储，无需访问整个媒体库。
final class Sounds {
    static File file(Context c,int id){
        return new File(c.createDeviceProtectedStorageContext().getFilesDir(),"tone-"+id);
    }
    static JSONObject list(AlarmBook b)throws JSONException{
        JSONObject out=new JSONObject();
        for(String key:b.store.getAll().keySet())if(key.matches("sound[0-9]+"))
            out.put(key.substring(5),b.store.getString(key,""));
        return out;
    }
    static synchronized void remove(AlarmBook b,int id)throws Exception{
        if(id<3)throw new IOException("无法删除内置铃声");
        for(JSONObject a:b.all())if(a.optInt("tone")==id)throw new IOException("请先更换使用此铃声的闹钟或取消试响");
        if(RingService.live!=null)throw new IOException("请在响铃结束后再删除");
        File f=file(b.app,id);
        if(f.exists()&&!f.delete())throw new IOException("删除失败");
        b.store.edit().remove("sound"+id).commit();
    }
    static synchronized int add(AlarmBook b,Uri uri)throws Exception{
        ContentResolver cr=b.app.getContentResolver();
        String name="本地音频";
        try(Cursor cursor=cr.query(uri,new String[]{OpenableColumns.DISPLAY_NAME},null,null,null)){
            if(cursor!=null&&cursor.moveToFirst()&&!cursor.isNull(0))name=cursor.getString(0);
        }catch(RuntimeException ignored){}
        int id=b.store.getInt("lastSound",2)+1;
        File f=file(b.app,id);
        boolean ok=false;
        try{
            try(InputStream in=cr.openInputStream(uri);OutputStream out=new FileOutputStream(f)){
                byte[] buf=new byte[65536];int n,total=0;
                while((n=in.read(buf))!=-1){
                    total+=n;if(total>50*1024*1024)throw new IOException("文件超过 50 MB");
                    out.write(buf,0,n);
                }
            }
            MediaPlayer p=new MediaPlayer();
            try{
                p.setDataSource(f.getAbsolutePath());p.prepare();
                boolean audio=false;
                for(MediaPlayer.TrackInfo t:p.getTrackInfo())if(t.getTrackType()==2)audio=true;
                if(!audio||p.getDuration()<=0)throw new IOException();
            }finally{p.release();}
            ok=b.store.edit().putInt("lastSound",id).putString("sound"+id,name).commit();
            if(!ok)throw new IOException();
            return id;
        }finally{if(!ok)f.delete();}
    }
}
