package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import android.content.res.Configuration;
import android.graphics.*;
import android.graphics.drawable.*;
import android.hardware.*;
import android.os.*;
import android.view.*;
import android.view.accessibility.AccessibilityNodeInfo;
import android.widget.*;
import org.json.*;
import java.util.Locale;

// 锁屏无需 Flutter 引擎。只在前台订阅传感器，紧急停止按钮始终在滚动区外。
public class RingActivity extends Activity implements SensorEventListener {
    private final Handler ui=new Handler(Looper.getMainLooper());
    private SensorManager sensors;
    private WakeSession session;
    private Dial dial;
    private TextView hint,counter;
    private AlertDialog dialog;
    private boolean practice,resumed,dark,showing;
    private int ink,muted,accent,card;
    private int PEACH,RED,portrait;
    private boolean animateCat;
    private ImageView companion(){
        ImageView cat=new ImageView(this);
        cat.setImageResource(portrait);
        if(animateCat){
            android.view.animation.TranslateAnimation bob=new android.view.animation.TranslateAnimation(0,0,0,-dp(5));
            bob.setDuration(1300);
            bob.setRepeatMode(android.view.animation.Animation.REVERSE);
            bob.setRepeatCount(android.view.animation.Animation.INFINITE);
            cat.startAnimation(bob);
        }
        return cat;
    }
    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private LinearLayout col(){
        LinearLayout l=new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);l.setGravity(Gravity.CENTER);return l;
    }
    private TextView text(String s,int size,int color,boolean bold){
        TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);
        t.setGravity(Gravity.CENTER);t.setIncludeFontPadding(false);
        if(bold)t.setTypeface(Typeface.DEFAULT_BOLD);
        return t;
    }
    private void bg(View v,int color,int radius){
        GradientDrawable b=new GradientDrawable();b.setColor(color);b.setCornerRadius(dp(radius));v.setBackground(b);
    }
    private TextView action(String s,int color,int fg,View.OnClickListener click){
        TextView v=text(s,16,fg,true);v.setMinHeight(dp(50));v.setPadding(dp(6),dp(9),dp(6),dp(9));
        v.setOnClickListener(click);v.setFocusable(true);bg(v,color,19);
        v.setAccessibilityDelegate(new View.AccessibilityDelegate(){
            @Override public void onInitializeAccessibilityNodeInfo(View view,AccessibilityNodeInfo info){
                super.onInitializeAccessibilityNodeInfo(view,info);info.setClassName(Button.class.getName());
            }
        });
        return v;
    }
    private void add(LinearLayout l,View v,int margin){
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,-2);p.topMargin=dp(margin);l.addView(v,p);
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        practice=this instanceof PracticeActivity;
        sensors=getSystemService(SensorManager.class);
        if(practice){
            try {session=new WakeSession(new JSONObject(getIntent().getStringExtra("alarm")));}
            catch(Exception e){finish();return;}
        }else{
            if(Build.VERSION.SDK_INT>=27){setShowWhenLocked(true);setTurnScreenOn(true);}
            else getWindow().addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED|WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON);
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
    private boolean current(){
        return !isFinishing() && session!=null && (practice ||
            (RingService.live!=null && RingService.live.session==session));
    }
    @Override protected void onNewIntent(Intent i){
        super.onNewIntent(i);setIntent(i);
        if(resumed)handleEmergency();
    }
    private void handleEmergency(){
        if(practice || !current() || !"emergency".equals(getIntent().getAction()))return;
        getIntent().setAction(null);
        if(RingService.live.isCurrent(getIntent().getStringExtra("token")))emergency();
    }
    @Override protected void onResume(){
        super.onResume();resumed=true;
        if(isFinishing())return;
        if(!practice){
            RingService r=RingService.live;
            if(r==null || r.session==null){finishAndRemoveTask();return;}
            r.screen=this;update(r.session);handleEmergency();
        }else draw();
    }
    @Override protected void onPause(){
        resumed=false;reset();super.onPause();
    }
    @Override protected void onDestroy(){
        reset();
        if(RingService.live!=null && RingService.live.screen==this)RingService.live.screen=null;
        super.onDestroy();
    }
    private void reset(){
        ui.removeCallbacksAndMessages(null);dial=null;
        sensors.unregisterListener(this);
        if(dialog!=null){dialog.dismiss();dialog=null;}
    }
    void update(WakeSession fresh){
        session=fresh;
        if(resumed)draw();
    }
    private void emergency(){
        if(!current() || practice || (dialog!=null && dialog.isShowing()))return;
        WakeSession owner=session;
        dialog=new AlertDialog.Builder(this).setTitle("紧急停止响铃？")
            .setMessage("结束本次响铃及排队提醒，后续预约保留。")
            .setNegativeButton("继续任务",null)
            .setPositiveButton("立即停止",(d,w)->{if(current()&&owner==session)RingService.live.emergencyStop();}).show();
    }
    private void draw(){
        if(!current()||!resumed)return;
        reset();
        JSONObject a=session.alarm;
        android.content.SharedPreferences pref=new AlarmBook(this).store;
        int mode=pref.getInt("theme",0);
        int garden=Math.min(2,Math.max(0,pref.getInt("garden",0)));
        portrait=new int[]{R.drawable.friend0,R.drawable.friend1,R.drawable.friend2}[Math.min(2,Math.max(0,pref.getInt("cat",0)))];
        animateCat=pref.getBoolean("motion",true)&&android.animation.ValueAnimator.areAnimatorsEnabled();
        PEACH=new int[]{0xFFFFDFC4,0xFFBFEFDD,0xFFE6DAFF}[garden];
        RED=new int[]{0xFFBC4528,0xFF11705E,0xFF6951A7}[garden];
        dark=mode==2 || (mode==0&&(getResources().getConfiguration().uiMode&Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES);
        ink=dark?0xFFFFF5E9:0xFF3B2B2A;muted=dark?0xFFD5C9D2:0xFF755E57;
        accent=dark?new int[]{0xFFFFAA87,0xFF80E2C6,0xFFC8B6FF}[garden]:RED;card=dark?0xFF393440:0xFFFFFEFA;
        getWindow().getDecorView().setSystemUiVisibility(dark?0:View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);
        LinearLayout root=col();root.setFitsSystemWindows(true);
        root.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                dark?new int[]{new int[]{0xFF312C41,0xFF153932,0xFF392D56}[garden],0xFF191922}:new int[]{PEACH,0xFFFFFEFA}));
        LinearLayout inner=col();inner.setPadding(dp(18),dp(12),dp(18),dp(10));
        root.addView(inner,new LinearLayout.LayoutParams(Math.min(getResources().getDisplayMetrics().widthPixels,dp(520)),-1));
        ScrollView scroller=new ScrollView(this);scroller.setFillViewport(true);
        LinearLayout content=col();scroller.addView(content,new ScrollView.LayoutParams(-1,-2));
        inner.addView(scroller,new LinearLayout.LayoutParams(-1,0,1f));
        String title=a.optString("label","起床啦");
        boolean task=session.active!=null;
        if(task){
            add(content,text(practice?"静音练习  ·  不会设置闹钟":title,17,ink,true),6);
            if(session.alternative||session.randomized)
                add(content,text(session.alternative?"备用计算":"随机小游戏",13,muted,false),8);
            buildChallenge(content,session.active);
        }else{
            if(!practice){
                TextClock clock=new TextClock(this);
                clock.setGravity(Gravity.CENTER);clock.setTextColor(ink);clock.setTextSize(62);
                clock.setFormat12Hour("HH:mm");clock.setFormat24Hour("HH:mm");
                clock.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
                add(content,clock,8);
            }
            ImageView cat=companion();
            LinearLayout.LayoutParams pic=new LinearLayout.LayoutParams(dp(198),dp(118));
            pic.setMargins(0,dp(16),0,dp(12));content.addView(cat,pic);
            add(content,text(practice?"全部完成！":title,25,ink,true),10);
            if(practice)add(content,text("练习结束，闹钟设置没有变化",14,muted,false),10);
        }
        if(practice){
            add(inner,action(task?"退出练习":"返回设置",card,accent,v->finish()),10);
        }else{
            if(WakeSession.canSnooze(a)){
                add(inner,action(WakeSession.snoozeLabel(a),PEACH,0xFF4A291D,v->{
                    if(current())RingService.live.finishRing(true);
                }),8);
            }else if(a.optInt("snooze")>0){
                add(content,text("本轮贪睡次数已用完",13,muted,false),12);
            }
            if(!task)add(inner,action("关闭闹钟",RED,Color.WHITE,v->{
                if(current())RingService.live.finishRing(false);
            }),10);
            else add(inner,action("紧急停止",Color.TRANSPARENT,accent,v->emergency()),3);
        }
        setContentView(root);
    }
    private void advance(){
        if(!current())return;
        session.advance();
        if(session.completed()&&!practice)RingService.live.finishRing(false);
        else draw();
    }
    private String status(Challenge ch){return "已完成 "+ch.count+" / "+ch.total;}
    private void buildChallenge(LinearLayout holder,Challenge ch){
        String title,desc;
        switch(ch.kind){
            case "math":title="算一算";desc="选出正确的答案";break;
            case "memory":title="记住猫爪";desc="记住亮起的顺序";break;
            case "fish":title="抓住小鱼";desc="每次点中小鱼，它会换一个位置";break;
            case "shake":title="轻摇手机";desc="握稳手机，轻轻来回摇动";break;
            default:title="猫爪校准";desc="指针进入色带时点圆盘 · 金色 +2，绿色 +1";
        }
        add(holder,text(title,25,ink,true),14);
        hint=text(desc,14,muted,false);
        hint.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        add(holder,hint,7);
        counter=text(status(ch),14,accent,true);
        if(ch.kind.equals("math")){
            add(holder,text(ch.question+" = ?",33,ink,true),18);
            grid(holder,2,ch);
        }else if(ch.kind.equals("memory")||ch.kind.equals("fish")){
            grid(holder,ch.kind.equals("fish")?3:2,ch);
        }else if(ch.kind.equals("dial")){
            dial=new Dial(this,ch.level,dark,points->{
                if(!current()||!resumed||ch!=session.active||dial==null)return;
                ch.count=Math.min(ch.total,ch.count+points);
                hint.setText(points==2?"完美校准  +2":points==1?"普通校准  +1":"校准失败 · 本轮重试");
                counter.setText("积分 "+ch.count+" / "+ch.total);
                ui.postDelayed(()->{
                    if(!current()||dial==null||ch!=session.active)return;
                    if(ch.done())advance();
                    else{hint.setText("指针进入色带时点圆盘 · 金色 +2，绿色 +1");dial.next();}
                },790);
            });
            holder.addView(dial,new LinearLayout.LayoutParams(-1,dp(222)));
            counter.setText("积分 "+ch.count+" / "+ch.total);
            if(ch.done())ui.post(()->{if(current()&&ch==session.active)advance();});
            else dial.next();
        }else{
            ImageView cat=companion();
            LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(dp(151),dp(90));p.topMargin=dp(18);holder.addView(cat,p);
            Sensor sensor=sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
            if(sensor==null || !sensors.registerListener(this,sensor,SensorManager.SENSOR_DELAY_GAME))
                hint.setText("未检测到加速度传感器");
            add(holder,action("不方便操作？改做计算题",card,accent,v->{
                if(current() && ch==session.active){session.switchToMath();draw();}
            }),9);
        }
        add(holder,counter,13);
    }
    private void grid(LinearLayout holder,int n,Challenge ch){
        boolean fish=ch.kind.equals("fish"),memory=ch.kind.equals("memory");
        showing=memory;
        TextView[] cells=new TextView[n*n];
        for(int r=0;r<n;r++){
            LinearLayout row=new LinearLayout(this);
            for(int col=0;col<n;col++){
                int i=r*n+col;
                final int value=ch.kind.equals("math")?ch.options[i]:i;
                String name=fish?(i==ch.fish?"🐟":"🐾"):memory?String.valueOf(i+1):String.valueOf(value);
                TextView cell=cells[i]=action(name,card,ink,v->{
                    if(!current() || showing || ch!=session.active || !resumed)return;
                    boolean right=ch.press(value);
                    if(ch.done()){advance();return;}
                    if(memory && right){bg(v,PEACH,18);((TextView)v).setTextColor(RED);
                        ui.postDelayed(()->{bg(v,card,18);((TextView)v).setTextColor(ink);},150);
                        counter.setText(status(ch));return;}
                    draw();
                    if(!right) hint.setText(memory?"顺序不对，再看一次":fish?"看准小鱼再点":"再试一题，别着急");
                });
                cell.setTextSize(fish?27:23);
                if(fish)cell.setContentDescription(i==ch.fish?"小鱼":"猫爪");
                LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(0,dp(fish?61:67),1);
                p.setMargins(dp(4),0,dp(4),0);row.addView(cell,p);
            }
            add(holder,row,r==0?15:8);
        }
        if(memory){
            int delay=470,pace=840-95*ch.level;
            for(int i=ch.count;i<ch.total;i++){
                TextView cell=cells[ch.pattern[i]];
                final int pos=i+1;
                ui.postDelayed(()->{
                    bg(cell,RED,18);cell.setTextColor(Color.WHITE);
                    counter.setText("第 "+pos+" 步  ·  "+cell.getText()+" 号");
                },delay);
                ui.postDelayed(()->{bg(cell,card,18);cell.setTextColor(ink);},delay+pace-170);
                delay+=pace;
            }
            ui.postDelayed(()->{showing=false;hint.setText("轮到你了，按刚才的顺序点按");counter.setText(status(ch));},delay);
            add(holder,action("再看一次",Color.TRANSPARENT,accent,v->{ch.count=0;draw();}),4);
        }
    }
    @Override public void onSensorChanged(SensorEvent e){
        if(!current()||!resumed||session.active==null)return;
        float[] v=e.values;
        Challenge ch=session.active;
        if(ch.shake(Math.sqrt(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]),e.timestamp/1000000L)){
            if(ch.done())advance();
            else counter.setText(status(ch));
        }
    }
    @Override public void onAccuracyChanged(Sensor s,int accuracy){}
}
