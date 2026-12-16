package app.miaomiaoling.alarm;

// 每轮独立计算，不写入用户的系统音量。防止异常配置导致永远无法停铃。
final class RiseRules {
    static int minutes(int base,int used,boolean shrink){
        if(base<=0)return 0;
        return shrink?Math.max(1,base-Math.max(0,used)):base;
    }
    static int ramp(int seconds){
        return seconds==10||seconds==60||seconds==90?seconds:30;
    }
    static int hold(int seconds){
        return seconds==2||seconds==3||seconds==5?seconds:0;
    }
    static float gain(long elapsed,int seconds){
        double t=Math.min(1,Math.max(0,elapsed/(1000.0*ramp(seconds))));
        return (float)(.12+.88*t*t*(3-2*t));
    }
}
