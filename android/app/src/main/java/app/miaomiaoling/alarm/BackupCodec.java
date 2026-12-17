package app.miaomiaoling.alarm;

import java.io.*;
import java.security.*;
import java.nio.ByteBuffer;
import java.util.*;
import javax.crypto.*;
import javax.crypto.spec.*;

// 文件头标识格式版本。分块认证，序号和长度均参与校验，末尾空块用于检测截断。
final class BackupCodec {
    static final int MAGIC=0x4D4C4201, BLOCK=65536;
    static final long LIMIT=512L<<20;
    private static byte[] block(byte[] data,byte[] salt,int n,SecretKey key,boolean write)throws Exception{
        byte[] seq=ByteBuffer.allocate(12).putInt(MAGIC).putInt(n).putInt(data.length-(write?0:key==null?32:16)).array();
        if(key!=null){
            Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(write?Cipher.ENCRYPT_MODE:Cipher.DECRYPT_MODE,key,new GCMParameterSpec(128,seq));
            cipher.updateAAD(salt);
            return cipher.doFinal(data);
        }
        MessageDigest hash=MessageDigest.getInstance("SHA-256");
        hash.update(salt);hash.update(seq);
        int size=data.length-(write?0:32);
        hash.update(data,0,size);
        if(!write){
            if(!MessageDigest.isEqual(hash.digest(),Arrays.copyOfRange(data,size,size+32)))throw new IOException();
            return Arrays.copyOf(data,size);
        }
        return ByteBuffer.allocate(size+32).put(data).put(hash.digest()).array();
    }
    static void transfer(InputStream input,OutputStream output,String password,boolean write)throws Exception{
        DataInputStream in=new DataInputStream(input);
        DataOutputStream out=new DataOutputStream(output);
        byte[] salt=new byte[16];
        boolean encrypted=!password.isEmpty();
        if(write){
            new SecureRandom().nextBytes(salt);
            out.writeInt(MAGIC);out.writeBoolean(encrypted);out.write(salt);
        }else{
            if(in.readInt()!=MAGIC||in.readUnsignedByte()!=(encrypted?1:0))throw new IOException();
            in.readFully(salt);
        }
        SecretKey key=null;
        if(encrypted){
            PBEKeySpec spec=new PBEKeySpec(password.toCharArray(),salt,600000,256);
            try{key=new SecretKeySpec(SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded(),"AES");}
            finally{spec.clearPassword();}
        }
        byte[] buf=new byte[BLOCK];
        long total=0;
        for(int n=0;n<=LIMIT/BLOCK+1;n++){
            int len;
            if(write){
                len=0;
                while(len<BLOCK){
                    int read=in.read(buf,len,BLOCK-len);
                    if(read<0)break;
                    if(read==0)throw new IOException();
                    len+=read;
                }
            }else len=in.readInt();
            if(len<0||len>BLOCK||(total+=len)>LIMIT)throw new IOException();
            if(write){
                out.writeInt(len);out.write(block(Arrays.copyOf(buf,len),salt,n,key,true));
            }else{
                byte[] b=new byte[len+(encrypted?16:32)];in.readFully(b);
                out.write(block(b,salt,n,key,false));
            }
            if(len==0){
                if(!write&&in.read()!=-1)throw new IOException();
                out.flush();return;
            }
        }
        throw new IOException();
    }
}
