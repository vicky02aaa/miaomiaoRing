package app.miaomiaoling.alarm;
import java.io.IOException;

// 文档提供器不保证覆盖原子性。在成功提交前不删除旧文件。
final class BackupSwap {
    static final String NAME="MiaomiaoRing.mlb", OLD="MiaomiaoRing.previous.mlb";
    interface Folder<T> {
        T find(String name)throws Exception;
        T rename(T item,String name)throws Exception;
        void delete(T item)throws Exception;
        T stage()throws Exception;
    }
    static <T> T recover(Folder<T> f)throws Exception{
        T main=f.find(NAME);
        if(main!=null)return main;
        T prev=f.find(OLD);
        return prev==null?null:f.rename(prev,NAME);
    }
    static <T> void commit(Folder<T> f)throws Exception{
        T current=recover(f);
        T tmp=f.stage();
        T previous=null;
        try {
            T stale=f.find(OLD);
            if(stale!=null)f.delete(stale);
            if(current!=null)previous=f.rename(current,OLD);
            if(f.rename(tmp,NAME)==null)throw new IOException();
        }catch(Exception failure){
            try{if(previous!=null&&f.find(NAME)==null)f.rename(previous,NAME);}
            catch(Exception rollback){failure.addSuppressed(rollback);}
            try{f.delete(tmp);}catch(Exception ignored){}
            throw failure;
        }
        if(previous!=null)try{f.delete(previous);}catch(Exception ignored){}
    }
}
