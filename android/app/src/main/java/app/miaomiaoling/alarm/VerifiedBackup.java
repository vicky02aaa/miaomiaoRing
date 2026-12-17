package app.miaomiaoling.alarm;

import java.io.*;
import java.nio.file.*;
import java.security.*;

// 在同一目录暂存，回读解码并核对全部内容后才原子替换，失败保留旧文件。
final class VerifiedBackup {
    static void publish(File source,File dest,String password)throws Exception{
        File staged=File.createTempFile("pending-", ".mlb",dest.getParentFile());
        try{
            MessageDigest before=MessageDigest.getInstance("SHA-256"),after=MessageDigest.getInstance("SHA-256");
            try(InputStream in=new DigestInputStream(new BufferedInputStream(new FileInputStream(source)),before);
                FileOutputStream file=new FileOutputStream(staged);
                OutputStream out=new BufferedOutputStream(file)){
                BackupCodec.transfer(in,out,password,true);
                out.flush();file.getFD().sync();
            }
            OutputStream sink=new OutputStream(){
                public void write(int b){after.update((byte)b);}
                public void write(byte[] bytes,int off,int n){after.update(bytes,off,n);}
            };
            try(InputStream in=new BufferedInputStream(new FileInputStream(staged))){
                BackupCodec.transfer(in,sink,password,false);
            }
            if(!MessageDigest.isEqual(before.digest(),after.digest()))throw new IOException("备份校验失败");
            Files.move(staged.toPath(),dest.toPath(),StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        }finally{staged.delete();}
    }
}
