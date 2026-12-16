package app.miaomiaoling.alarm;
import java.util.Random;

// 每轮只转一圈，目标中心远离起点，留出反应时间。判定使用触摸时间而非帧数。
final class Calibration {
    final int duration,center,wide,gold;
    Calibration(int level,Random rng){
        duration=3200-level*600;
        center=145+rng.nextInt(147);
        wide=52-level*12;
        gold=17-level*4;
    }
    float angle(long ms){return Math.min(360,360f*Math.max(0,ms)/duration);}
    int grade(long ms){return ms<0||ms>=duration?0:gradeAngle(angle(ms));}
    int gradeAngle(float angle){
        float distance=Math.abs(angle-center);
        return distance<=gold?2:distance<=wide?1:0;
    }
}
