package app.miaomiaoling.alarm;

import android.content.*;
import android.database.Cursor;
import android.media.*;
import android.net.Uri;
import android.provider.OpenableColumns;
import java.io.*;
import java.nio.ByteBuffer;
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
    static void remove(AlarmBook b,int id)throws Exception{
        if(id<3)throw new IOException("无法删除内置铃声");
        if(!b.store.contains("sound"+id))throw new IOException("铃声不存在或还未导入完成");
        for(JSONObject a:b.all())if(a.optInt("tone")==id)throw new IOException("请先更换使用此铃声的闹钟或取消试响");
        if(RingService.live!=null)throw new IOException("请在响铃结束后再删除");
        File f=file(b.app,id);
        if(f.exists()&&!f.delete())throw new IOException("删除失败");
        if(!b.store.edit().remove("sound"+id).commit())throw new IOException("无法更新音频列表");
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
                for(MediaPlayer.TrackInfo t:p.getTrackInfo())if(t.getTrackType()==MediaPlayer.TrackInfo.MEDIA_TRACK_TYPE_AUDIO)audio=true;
                if(!audio||p.getDuration()<=0)throw new IOException();
            }finally{p.release();}
            ok=b.store.edit().putInt("lastSound",id).putString("sound"+id,name).commit();
            if(!ok)throw new IOException();
            return id;
        }finally{if(!ok)f.delete();}
    }
    // 只保留用户选定视频的 AAC 音轨。原视频临时文件在成功或失败时均删除。
    static synchronized int addVideo(AlarmBook b, Uri uri)throws Exception{
        Context local=b.app.createDeviceProtectedStorageContext();
        ContentResolver cr=b.app.getContentResolver();
        String name="本地视频";
        try(Cursor cursor=cr.query(uri,new String[]{OpenableColumns.DISPLAY_NAME},null,null,null)){
            if(cursor!=null&&cursor.moveToFirst()&&!cursor.isNull(0))name=cursor.getString(0);
        }catch(RuntimeException ignored){}
        File source=File.createTempFile("video-import-",".tmp",local.getCacheDir());
        int id=b.store.getInt("lastSound",2)+1;
        File target=file(b.app,id);
        boolean committed=false;
        try{
            try(InputStream in=cr.openInputStream(uri);OutputStream out=new FileOutputStream(source)){
                if(in==null)throw new IOException("无法读取视频");
                byte[] buf=new byte[65536];int n,total=0;
                while((n=in.read(buf))!=-1){
                    total+=n;if(total>50*1024*1024)throw new IOException("视频超过 50 MB");
                    out.write(buf,0,n);
                }
            }
            extractAac(source,target);
            MediaPlayer player=new MediaPlayer();
            try{
                player.setDataSource(target.getAbsolutePath());player.prepare();
                if(player.getDuration()<=0)throw new IOException("音轨为空");
            }finally{player.release();}
            committed=b.store.edit().putInt("lastSound",id).putString("sound"+id,name+" · 视频音轨").commit();
            if(!committed)throw new IOException("保存失败");
            return id;
        }finally{
            source.delete();
            if(!committed)target.delete();
        }
    }
    private static void extractAac(File source,File target)throws Exception{
        MediaExtractor extractor=new MediaExtractor();
        MediaMuxer muxer=null;
        boolean started=false;
        try{
            extractor.setDataSource(source.getAbsolutePath());
            int track=-1;MediaFormat format=null;
            for(int i=0;i<extractor.getTrackCount();i++){
                MediaFormat f=extractor.getTrackFormat(i);
                if("audio/mp4a-latm".equals(f.getString(MediaFormat.KEY_MIME))){
                    track=i;format=f;break;
                }
            }
            if(track<0)throw new IOException("视频没有可提取的 AAC 音轨");
            extractor.selectTrack(track);
            muxer=new MediaMuxer(target.getAbsolutePath(),MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            int out=muxer.addTrack(format);muxer.start();started=true;
            ByteBuffer buffer=ByteBuffer.allocateDirect(2*1024*1024);
            MediaCodec.BufferInfo info=new MediaCodec.BufferInfo();
            long first=-1,last=-1;int samples=0;
            while(true){
                buffer.clear();
                int size=extractor.readSampleData(buffer,0);
                if(size<0)break;
                long time=extractor.getSampleTime();
                if(time<0||size>buffer.capacity())throw new IOException("音轨数据无效");
                if(first<0)first=time;
                long pts=time-first;
                if(pts<last)throw new IOException("音轨时间戳无效");
                buffer.position(0);buffer.limit(size);
                info.set(0,size,pts,(extractor.getSampleFlags()&MediaExtractor.SAMPLE_FLAG_SYNC)!=0?MediaCodec.BUFFER_FLAG_KEY_FRAME:0);
                muxer.writeSampleData(out,buffer,info);
                last=pts;samples++;
                if(!extractor.advance())break;
            }
            if(samples==0)throw new IOException("音轨为空");
            muxer.stop();started=false;
        }finally{
            extractor.release();
            if(muxer!=null){
                if(started)try{muxer.stop();}catch(RuntimeException ignored){}
                muxer.release();
            }
        }
    }
}
