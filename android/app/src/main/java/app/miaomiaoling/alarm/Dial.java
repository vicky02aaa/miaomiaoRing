package app.miaomiaoling.alarm;

import android.content.Context;
import android.graphics.*;
import android.os.SystemClock;
import android.view.*;
import java.util.Random;

// 原创猫爪刻度盘，使用系统单调时钟，滚动或掉帧不会改变指针速度。
final class Dial extends View {
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    private final int ink,track;
    private final Random random=new Random();
    private final int level;
    private Calibration round;
    private long start;
    private float angle;
    private int result=-1;
    interface Listener { void scored(int points); }
    private final Listener listener;
    Dial(Context context,int level,int ink,int track,Listener listener){
        super(context);
        this.listener=listener;this.level=level;
        this.ink=ink;
        this.track=track;
        setContentDescription("猫爪校准，指针进入色带时点按");
        setClickable(true);
        setFocusable(true);
    }
    void next(){
        round=new Calibration(level,random);
        start=SystemClock.uptimeMillis()+350;
        angle=0;result=-1;invalidate();
    }
    void hit(long time){
        if(round==null||result>=0||time<start)return;
        angle=round.angle(time-start);
        result=round.grade(time-start);
        invalidate();
        listener.scored(result);
    }
    private long eventTime;
    @Override public boolean onTouchEvent(MotionEvent e){
        if(e.getActionMasked()==MotionEvent.ACTION_DOWN){eventTime=e.getEventTime();performClick();}
        return true;
    }
    @Override public boolean performClick(){
        long when=eventTime;eventTime=0;
        super.performClick();hit(when==0?SystemClock.uptimeMillis():when);return true;
    }
    private void arc(Canvas c,float from,float sweep,int color,float width){
        p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(width);p.setColor(color);
        c.drawArc(-95,-95,95,95,from-90,sweep,false,p);
    }
    @Override protected void onDraw(Canvas c){
        super.onDraw(c);
        if(round==null)return;
        if(result<0){
            long ms=SystemClock.uptimeMillis()-start;
            angle=round.angle(ms);
            if(ms>=round.duration)hit(SystemClock.uptimeMillis());
            else postInvalidateOnAnimation();
        }
        c.save();c.translate(getWidth()/2f,getHeight()/2f);
        float scale=Math.min(getWidth(),getHeight())/238f;c.scale(scale,scale);
        arc(c,0,360,track,15);
        arc(c,round.center-round.wide,round.wide*2,0xff32a99b,16);
        arc(c,round.center-round.gold,round.gold*2,0xffffb82f,23);
        p.setColor(ink);p.setStrokeWidth(1.6f);
        for(int i=0;i<60;i++){
            p.setAlpha(i%5==0?160:65);
            c.drawLine(0,-82,0,i%5==0?-74:-79,p);c.rotate(6);
        }
        p.setStyle(Paint.Style.FILL);p.setColor(ink);
        c.save();c.rotate(angle);
        p.setStrokeWidth(4);c.drawLine(0,-48,0,-111,p);
        c.drawCircle(0,-110,5,p);c.restore();
        int hue=result==2?0xffffb82f:result==1?0xff32a99b:0xffcf5335;
        p.setColor(hue);c.drawCircle(0,0,44,p);
        p.setColor(Color.WHITE);
        c.drawOval(-10,-13,10,1,p);
        for(int i=0;i<4;i++)c.drawCircle(-13.5f+i*9,i==0||i==3?-15:-22,3.7f,p);
        p.setTextAlign(Paint.Align.CENTER);p.setFakeBoldText(true);
        p.setTextSize(result<0?17:14);
        if(result==2)p.setColor(0xff49321d);
        c.drawText(result<0?"点按":result==2?"完美校准":result==1?"普通校准":"校准失败",0,23,p);
        c.restore();
    }
}
