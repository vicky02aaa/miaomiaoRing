package app.miaomiaoling.alarm;
import java.util.*;
import java.io.*;
public class BackupSwapTest implements BackupSwap.Folder<String>{
    final Map<String,String> files=new HashMap<>();
    int fault;
    public String find(String name){return files.containsKey(name)?name:null;}
    public void delete(String name){files.remove(name);}
    public String stage()throws Exception{
        if(fault==1)throw new IOException();
        files.put("tmp","new");return "tmp";
    }
    public String rename(String name,String next)throws Exception{
        if((fault==2&&next.equals(BackupSwap.OLD))||(fault==3&&name.equals("tmp"))||(fault==4&&next.equals(BackupSwap.NAME)))throw new IOException();
        files.put(next,files.remove(name));return next;
    }
    public static void main(String[] args)throws Exception{
        for(int i=0;i<5;i++){
            BackupSwapTest t=new BackupSwapTest();
            t.files.put(BackupSwap.NAME,"old");t.fault=i;
            try{BackupSwap.commit(t);if(i!=0)throw new AssertionError();}
            catch(IOException ex){if(i==0)throw ex;}
            t.fault=0;
            if(!(i==0?"new":"old").equals(t.files.get(BackupSwap.recover(t)))||t.files.size()!=1)throw new AssertionError();
        }
        System.out.println("5 backup swap/rollback cases passed");
    }
}
