package app.miaomiaoling.alarm;

import android.content.*;
import android.database.Cursor;
import android.net.Uri;
import android.provider.DocumentsContract;
import android.provider.DocumentsContract.Document;
import java.io.*;
import java.security.*;
import java.util.UUID;

final class BackupFolder implements BackupSwap.Folder<Uri> {
    private static final String KEY="backupTree";
    private static final int FLAGS=Intent.FLAG_GRANT_READ_URI_PERMISSION|Intent.FLAG_GRANT_WRITE_URI_PERMISSION;
    final Uri tree,root;
    final ContentResolver resolver;
    private File source;
    private String password;
    static boolean enabled(AlarmBook b){return b.store.contains(KEY);}
    static void forget(AlarmBook b){
        String value=b.store.getString(KEY,null);
        if(value==null)return;
        try{b.app.getContentResolver().releasePersistableUriPermission(Uri.parse(value),FLAGS);}
        catch(SecurityException ignored){}
        b.store.edit().remove(KEY).apply();
    }
    static void select(AlarmBook b,Uri uri)throws Exception{
        if(!"com.android.externalstorage.documents".equals(uri.getAuthority())||!DocumentsContract.isTreeUri(uri))
            throw new IllegalArgumentException("请选择本机存储的文件夹");
        ContentResolver r=b.app.getContentResolver();
        r.takePersistableUriPermission(uri,FLAGS);
        if(!uri.toString().equals(b.store.getString(KEY,null)))forget(b);
        b.store.edit().putString(KEY,uri.toString()).apply();
    }
    BackupFolder(AlarmBook b){
        tree=Uri.parse(b.store.getString(KEY,""));
        root=DocumentsContract.buildDocumentUriUsingTree(tree,DocumentsContract.getTreeDocumentId(tree));
        resolver=b.app.getContentResolver();
    }
    public Uri find(String name)throws IOException{
        Uri children=DocumentsContract.buildChildDocumentsUriUsingTree(tree,DocumentsContract.getTreeDocumentId(tree));
        try(Cursor c=resolver.query(children,new String[]{Document.COLUMN_DOCUMENT_ID,Document.COLUMN_DISPLAY_NAME},null,null,null)){
            if(c==null)throw new IOException();
            while(c.moveToNext())if(name.equals(c.getString(1)))return DocumentsContract.buildDocumentUriUsingTree(tree,c.getString(0));
        }
        return null;
    }
    public Uri rename(Uri u,String name)throws Exception{
        Uri result=DocumentsContract.renameDocument(resolver,u,name);
        if(result==null||!result.equals(find(name)))throw new IOException("无法确认文件名");
        return result;
    }
    public void delete(Uri u)throws Exception{if(!DocumentsContract.deleteDocument(resolver,u))throw new IOException();}
    public Uri stage()throws Exception{
        Uri tmp=DocumentsContract.createDocument(resolver,root,"application/octet-stream","pending-"+UUID.randomUUID()+".mlb");
        if(tmp==null)throw new IOException();
        try{
            try(InputStream in=new FileInputStream(source);OutputStream out=resolver.openOutputStream(tmp,"wt")){
                BackupCodec.transfer(in,out,password,true);
            }
            // 从公共目录回读解密后的字节，不再生成明文副本。
            MessageDigest hash=MessageDigest.getInstance("SHA-256");
            try(InputStream in=resolver.openInputStream(tmp)){
                BackupCodec.transfer(in,new OutputStream(){
                    public void write(int v){hash.update((byte)v);}
                    public void write(byte[] data,int off,int len){hash.update(data,off,len);}
                },password,false);
            }
            if(!MessageDigest.isEqual(hash.digest(),LocalBackup.digest(source)))throw new IOException();
            return tmp;
        }catch(Exception failure){try{delete(tmp);}catch(Exception ignored){}throw failure;}
    }
    void publish(File file,String secret)throws Exception{
        source=file;password=secret;
        try{BackupSwap.commit(this);}finally{password=null;source=null;}
    }
    Uri read()throws Exception{
        Uri uri=BackupSwap.recover(this);
        if(uri==null)throw new FileNotFoundException();
        return uri;
    }
}
