package app.miaomiaoling.alarm;

import android.content.*;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.net.Uri;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.time.*;
import java.util.*;
import org.json.*;

// 用户选择的文档只在导出或预览时打开。实际恢复使用已验证的私有暂存副本。
final class LocalBackup {
    static final String[] OPTIONS={"theme","cat","garden","motion","petSound","fade","hidePower","pin","autoOpen","gain","soonest"};
    final AlarmBook b;
    JSONObject staged;
    final Map<Integer,Integer> duplicates=new HashMap<>();
    static byte[] digest(File file)throws Exception{
        java.security.MessageDigest hash=java.security.MessageDigest.getInstance("SHA-256");
        byte[] buf=new byte[65536];
        try(InputStream in=new FileInputStream(file)){
            for(int n;(n=in.read(buf))>0;)hash.update(buf,0,n);
        }
        return hash.digest();
    }
    final Map<Integer,File> files=new LinkedHashMap<>();
    LocalBackup(AlarmBook book){b=book;}
    void discard(){for(File f:files.values())f.delete();files.clear();duplicates.clear();staged=null;}
    File local(){return new File(b.app.getFilesDir(),"latest.mlb");}
    JSONObject info()throws Exception{
        long bytes=0;
        JSONObject sounds=Sounds.list(b);
        for(Iterator<String> it=sounds.keys();it.hasNext();)bytes+=Sounds.file(b.app,Integer.parseInt(it.next())).length();
        try(HistoryStore h=new HistoryStore(b.app);Cursor c=h.getReadableDatabase().rawQuery("SELECT COUNT(*) FROM events",null)){
            c.moveToFirst();
            return new JSONObject().put("external",BackupFolder.enabled(b)).put("localTime",local().lastModified()).put("alarms",b.all().stream().filter(a->a.optInt("id")>0).count())
                .put("sounds",sounds.length()).put("history",c.getInt(0)).put("bytes",bytes);
        }
    }
    static void copy(InputStream in,OutputStream out,long size)throws IOException{
        byte[] data=new byte[65536];
        while(size>0){
            int n=in.read(data,0,(int)Math.min(size,data.length));
            if(n<=0)throw new EOFException();
            out.write(data,0,n);size-=n;
        }
    }
    static void idle(AlarmBook b)throws Exception{
        if(b.store.contains("active")||b.store.contains("a0"))throw new IOException();
        for(JSONObject a:b.all())if(a.optBoolean("snoozing")||
            (a.optBoolean("enabled")&&a.optLong("at")<=System.currentTimeMillis()+60000))throw new IOException();
    }
    static boolean expired(JSONObject a){
        return "date".equals(a.optString("mode"))&&LocalDate.parse(a.optString("date")).atTime(a.optInt("hour"),a.optInt("minute"))
            .atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()<=System.currentTimeMillis();
    }
    static void validate(JSONObject root)throws Exception{
        JSONArray alarms=root.getJSONArray("alarms"),history=root.getJSONArray("history");
        if(alarms.length()>500||history.length()>100000||root.getLong("time")<=0)throw new IOException();
        HashSet<Integer> ids=new HashSet<>();
        for(int i=0;i<alarms.length();i++){
            JSONObject a=alarms.getJSONObject(i);
            if(a.getInt("id")<=0||!ids.add(a.getInt("id"))||a.getInt("days")<0||a.getInt("days")>127||
                !a.getString("mode").matches("date|weekly|workday|restday")||a.getInt("snooze")<0||a.getInt("snooze")>1440)throw new IOException();
            LocalTime.of(a.getInt("hour"),a.getInt("minute"));
            a.getBoolean("enabled");a.getBoolean("vibrate");a.getInt("tone");a.getString("label");expired(a);
            if(!a.optString("skip").isEmpty())LocalDate.parse(a.getString("skip"));
            for(String field:new String[]{"id","hour","minute","days","tone","snooze","duration","limit","fadeMode","ramp","hold","reminder"})
                if(a.has(field)&&!(a.get(field) instanceof Integer))throw new IOException();
            if(!(a.get("label") instanceof String)||!(a.get("enabled") instanceof Boolean)||!(a.get("vibrate") instanceof Boolean))throw new IOException();
            if(a.has("tasks")){
                JSONArray tasks=a.getJSONArray("tasks");
                if(tasks.length()>1)throw new IOException();
                if(tasks.length()>0){JSONObject t=tasks.getJSONObject(0);
                    if(!t.getString("kind").matches("fish|memory|math|extreme|dial|shake|random|code|photo")||
                        (t.has("level")&&!(t.get("level") instanceof Integer)))throw new IOException();}
            }
        }
        for(int i=0;i<history.length();i++){
            JSONObject h=history.getJSONObject(i);
            LocalDate.parse(h.getString("day"));h.getLong("due");
            if(h.getString("key").isEmpty())throw new IOException();
        }
        JSONObject opts=root.getJSONObject("options");
        for(String k:OPTIONS)if(opts.has(k)){
            if("gain".equals(k)){
                if(!(opts.get(k) instanceof Integer)||!java.util.Arrays.asList(25,50,75,100).contains(opts.getInt(k)))throw new IOException();
            }else if(k.matches("cat|garden|theme")){
                if(!(opts.get(k) instanceof Integer)||opts.getInt(k)<0||opts.getInt(k)>(k.equals("theme")?2:5))throw new IOException();
            }else if(!(opts.get(k) instanceof Boolean))throw new IOException();
        }
    }
    String process(Uri uri,boolean write,boolean audio,String password)throws Exception{
        discard();
        File temp=File.createTempFile("archive-",".bin",b.app.getCacheDir());
        try{
            ContentResolver resolver=b.app.getContentResolver();
            if(write){
                idle(b);
                JSONArray alarms=new JSONArray(),history=new JSONArray();
                for(JSONObject a:b.all())if(a.optInt("id")>0){if(!a.has("mode"))a.put("mode","weekly");alarms.put(a);}
                long stored=b.store.getAll().keySet().stream().filter(k->k.matches("a[0-9]+")).count();
                if(stored!=alarms.length())throw new IOException();
                try(HistoryStore h=new HistoryStore(b.app);Cursor c=h.getReadableDatabase().rawQuery("SELECT payload FROM events",null)){
                    long chars=0;
                    while(c.moveToNext()){String item=c.getString(0);if((chars+=item.length())>12000000)throw new IOException();history.put(new JSONObject(item));}
                }
                JSONObject opts=new JSONObject(),sounds=audio?Sounds.list(b):new JSONObject();
                Map<String,?> values=b.store.getAll();
                for(String k:OPTIONS)if(values.containsKey(k))opts.put(k,values.get(k));
                JSONObject root=new JSONObject().put("time",System.currentTimeMillis()).put("alarms",alarms)
                    .put("history",history).put("options",opts).put("sounds",sounds);
                validate(root);
                byte[] meta=root.toString().getBytes(StandardCharsets.UTF_8);
                if(meta.length>16<<20)throw new IOException();
                try(DataOutputStream out=new DataOutputStream(new BufferedOutputStream(new FileOutputStream(temp)))){
                    out.writeInt(meta.length);out.write(meta);
                    for(Iterator<String> it=sounds.keys();it.hasNext();){
                        int id=Integer.parseInt(it.next());File f=Sounds.file(b.app,id);
                        if(f.length()<=0||f.length()>50L<<20||temp.length()+f.length()>BackupCodec.LIMIT)throw new IOException();
                        out.writeInt(id);out.writeLong(f.length());
                        try(InputStream in=new FileInputStream(f)){copy(in,out,f.length());}
                    }
                }
                if(uri==null){
                    if(BackupFolder.enabled(b))new BackupFolder(b).publish(temp,password);
                    else VerifiedBackup.publish(temp,local(),password);
                    return "{}";
                }
                try(InputStream in=new FileInputStream(temp);OutputStream out=resolver.openOutputStream(uri,"wt")){
                    BackupCodec.transfer(in,out,password,true);
                }
                return "{}";
            }
            if(uri==null&&BackupFolder.enabled(b))uri=new BackupFolder(b).read();
            try(InputStream in=uri==null?new FileInputStream(local()):resolver.openInputStream(uri);OutputStream out=new FileOutputStream(temp)){
                BackupCodec.transfer(in,out,password,false);
            }
            try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(temp)))){
                int len=in.readInt();if(len<2||len>16<<20)throw new IOException();
                byte[] meta=new byte[len];in.readFully(meta);
                JSONObject root=new JSONObject(new String(meta,StandardCharsets.UTF_8));validate(root);
                JSONObject sounds=root.getJSONObject("sounds");
                for(int n=0;n<sounds.length();n++){
                    int id=in.readInt();long size=in.readLong();
                    if(id<3||files.containsKey(id)||!sounds.has(""+id)||size<1||size>50L<<20)throw new IOException();
                    File f=File.createTempFile("tone-",".tmp",b.app.getCacheDir());files.put(id,f);
                    try(OutputStream out=new FileOutputStream(f)){copy(in,out,size);}
                }
                if(in.read()!=-1)throw new IOException();
                // 仅在后台检查内容；合并时重复导入同一份备份也不重复复制音频。
                JSONObject local=Sounds.list(b);
                for(Map.Entry<Integer,File> entry:files.entrySet()){
                    byte[] hash=digest(entry.getValue());
                    for(Iterator<String> it=local.keys();it.hasNext();){
                        int id=Integer.parseInt(it.next());File previous=Sounds.file(b.app,id);
                        if(previous.length()==entry.getValue().length() && Arrays.equals(hash,digest(previous))){
                            duplicates.put(entry.getKey(),id);break;
                        }
                    }
                }
                staged=root;
                return new JSONObject().put("time",root.getLong("time")).put("alarms",root.getJSONArray("alarms").length())
                    .put("history",root.getJSONArray("history").length()).put("sounds",sounds.length()).toString();
            }
        }catch(Exception e){discard();throw e;}finally{temp.delete();}
    }
    // SQLite 事务与偏好快照配合，已存在的音频直到成功后才删除。
    void restore(boolean replace)throws Exception{
        idle(b);
        if(staged==null||!b.exact())throw new IOException();
        Map<String,?> before=b.store.getAll();
        List<JSONObject> old=b.all();
        List<File> added=new ArrayList<>();
        Map<Integer,Integer> tones=new HashMap<>();
        Set<String> revisions=new HashSet<>();
        try(HistoryStore helper=new HistoryStore(b.app)){
            SQLiteDatabase db=helper.getWritableDatabase();
            db.beginTransaction();
            try{
                JSONObject options=staged.getJSONObject("options");
                SharedPreferences.Editor edit=b.store.edit();
                if(replace){
                    for(JSONObject a:old)b.remove(a.getInt("id"));
                    db.delete("events",null,null);
                    for(String k:before.keySet())if(k.matches("sound[0-9]+"))edit.remove(k);
                }else for(JSONObject a:old)revisions.add(a.optString("revision"));
                for(String k:OPTIONS){
                    if(replace)edit.remove(k);
                    if(!options.has(k)||(!replace&&before.containsKey(k)))continue;
                    if(options.get(k) instanceof Boolean)edit.putBoolean(k,options.getBoolean(k));
                    else edit.putInt(k,options.getInt(k));
                }
                int last=b.store.getInt("lastSound",2);
                for(Map.Entry<Integer,File> item:files.entrySet()){
                    int id=item.getKey();String name=staged.getJSONObject("sounds").getString(""+id);
                    Integer same=duplicates.get(id);
                    if(!replace&&same!=null&&b.store.contains("sound"+same)&&Sounds.file(b.app,same).isFile()){
                        tones.put(id,same);continue;
                    }
                    do{last++;}while(Sounds.file(b.app,last).exists()||before.containsKey("sound"+last));
                    File dest=Sounds.file(b.app,last);
                    if(!item.getValue().renameTo(dest))throw new IOException();
                    added.add(dest);tones.put(id,last);edit.putString("sound"+last,name);
                }
                if(!edit.putInt("lastSound",last).commit())throw new IOException();
                JSONArray alarms=staged.getJSONArray("alarms");
                for(int i=0;i<alarms.length();i++){
                    JSONObject a=alarms.getJSONObject(i);String revision=a.optString("revision");
                    if(!replace&&!revision.isEmpty()&&revisions.contains(revision))continue;
                    int tone=a.getInt("tone");if(tone>=3)a.put("tone",tones.getOrDefault(tone,0));
                    if(expired(a))a.put("enabled",false);
                    a.put("id",0);b.save(a);
                    if(!revision.isEmpty()){a.put("revision",revision);b.write(a);}
                }
                JSONArray history=staged.getJSONArray("history");
                for(int i=0;i<history.length();i++){
                    JSONObject h=history.getJSONObject(i);ContentValues v=new ContentValues();
                    v.put("key",h.getString("key"));v.put("due",h.getLong("due"));v.put("day",h.getString("day"));v.put("payload",h.toString());
                    db.insertWithOnConflict("events",null,v,SQLiteDatabase.CONFLICT_IGNORE);
                }
                db.setTransactionSuccessful();
            }finally{db.endTransaction();}
        }catch(Exception e){
            for(JSONObject a:b.all())if(!before.containsKey("a"+a.optInt("id")))try{b.remove(a.getInt("id"));}catch(Exception ignored){}
            SharedPreferences.Editor edit=b.store.edit().clear();
            for(Map.Entry<String,?> entry:before.entrySet()){
                String k=entry.getKey();Object v=entry.getValue();
                if(v instanceof String)edit.putString(k,(String)v);
                else if(v instanceof Integer)edit.putInt(k,(Integer)v);
                else if(v instanceof Long)edit.putLong(k,(Long)v);
                else if(v instanceof Boolean)edit.putBoolean(k,(Boolean)v);
            }
            if(!edit.commit())e.addSuppressed(new IOException("回滚偏好写入失败"));
            for(File f:added)f.delete();b.restore(false);discard();throw e;
        }
        if(replace)for(String k:before.keySet())if(k.matches("sound[0-9]+"))Sounds.file(b.app,Integer.parseInt(k.substring(5))).delete();
        discard();
    }
}
