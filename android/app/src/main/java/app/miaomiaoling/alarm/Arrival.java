package app.miaomiaoling.alarm;

// 按闹钟和预约时间去重。两个系统入口可能在同一轮主线程消息中先后抵达。
final class Arrival {
    // 旧版本计数器可能落后于现存记录，不能复用已有编号。
    static int allocate(int sequence,java.util.function.IntPredicate occupied){
        int id=Math.max(0,sequence);
        do{
            if(id==Integer.MAX_VALUE)throw new IllegalStateException("闹钟编号已用完");
            id++;
        }while(occupied.test(id));
        return id;
    }
    static boolean matches(int id,long at,long saved,long now){
        return id>=0 && at>0 && at==saved && now>=at-1000;
    }
    // 补响从第一次错过的预约起算。贪睡另有自己的预约，不能用整条历史的起点。
    static boolean canRetry(long due,long now){
        return due>0 && now>=due && now-due<=60000L;
    }
    static boolean recover(long until,long now){
        return until>now&&until-now<=1800000L;
    }
}
