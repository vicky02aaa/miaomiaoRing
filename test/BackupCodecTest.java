package app.miaomiaoling.alarm;
import java.io.*;
import java.util.*;
public class BackupCodecTest {
    static byte[] run(byte[] src,String password,boolean write)throws Exception{
        ByteArrayOutputStream out=new ByteArrayOutputStream();
        BackupCodec.transfer(new ByteArrayInputStream(src),out,password,write);
        return out.toByteArray();
    }
    static void reject(byte[] data,String password)throws Exception{
        try{run(data,password,false);throw new AssertionError("异常备份被接受");}
        catch(IOException|javax.crypto.BadPaddingException expected){}
    }
    public static void main(String[] args)throws Exception{
        byte[] data=new byte[150123];new Random(5).nextBytes(data);
        for(String pw:new String[]{"","猫咪示例口令123"}){
            byte[] file=run(data,pw,true);
            if(!Arrays.equals(data,run(file,pw,false)))throw new AssertionError();
            reject(Arrays.copyOf(file,file.length-1),pw);
            reject(Arrays.copyOf(file,file.length+1),pw);
            if(!pw.isEmpty())reject(file,"wrong");
            file[99]^=1;reject(file,pw);
            file[3]=2;reject(file,pw);
        }
        System.out.println("Backup streaming, password, corruption, truncation and version checks passed");
    }
}
