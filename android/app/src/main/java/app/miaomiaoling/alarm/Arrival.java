package app.miaomiaoling.alarm;

// 按闹钟和预约时间去重。两个系统入口可能在同一轮主线程消息中先后抵达。
final class Arrival {
    static boolean matches(int id,long at,long saved,long now){
        return id>=0 && at>0 && at==saved && now>=at-1000;
    }
    static boolean recover(long until,long now){
        return until>now&&until-now<=1800000L;
    }
}
