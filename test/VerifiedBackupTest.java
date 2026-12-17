package app.miaomiaoling.alarm;
import java.io.*;
import java.nio.file.*;
import java.util.*;
public class VerifiedBackupTest{
 public static void main(String[] args)throws Exception{
  Path dir=Files.createTempDirectory("meow-backup");
  File src=dir.resolve("source").toFile(),dst=dir.resolve("latest.mlb").toFile();
  try{
   for(String key:new String[]{"","sample-test-only"}){
    byte[] content=new byte[140000];new Random(key.length()).nextBytes(content);
    Files.write(src.toPath(),content);
    VerifiedBackup.publish(src,dst,key);
    ByteArrayOutputStream out=new ByteArrayOutputStream();
    try(InputStream input=new FileInputStream(dst)){BackupCodec.transfer(input,out,key,false);}
    if(!Arrays.equals(out.toByteArray(),content))throw new AssertionError();
    byte[] previous=Files.readAllBytes(dst.toPath());
    Files.delete(src.toPath());
    try{VerifiedBackup.publish(src,dst,key);throw new AssertionError();}catch(IOException expected){}
    if(!Arrays.equals(previous,Files.readAllBytes(dst.toPath()))||dir.toFile().list().length!=1)throw new AssertionError();
   }
  }finally{src.delete();dst.delete();dir.toFile().delete();}
  System.out.println("Atomic backup, encryption, overwrite and failure retention passed");
 }
}
