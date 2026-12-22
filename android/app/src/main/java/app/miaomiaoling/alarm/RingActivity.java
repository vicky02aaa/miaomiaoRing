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
    private int PEACH,RED,actor;
    private boolean animateCat;
    private ImageView buddy;
    private TextView speech;
    private static final int[][] POSES={
        {R.drawable.pose0_0,R.drawable.pose0_1,R.drawable.pose0_2,R.drawable.pose0_3,R.drawable.pose0_4,R.drawable.pose0_5,R.drawable.pose0_6,R.drawable.pose0_7,R.drawable.pose0_8},
        {R.drawable.pose1_0,R.drawable.pose1_1,R.drawable.pose1_2,R.drawable.pose1_3,R.drawable.pose1_4,R.drawable.pose1_5,R.drawable.pose1_6,R.drawable.pose1_7,R.drawable.pose1_8},
        {R.drawable.pose2_0,R.drawable.pose2_1,R.drawable.pose2_2,R.drawable.pose2_3,R.drawable.pose2_4,R.drawable.pose2_5,R.drawable.pose2_6,R.drawable.pose2_7,R.drawable.pose2_8},
        {R.drawable.pose3_0,R.drawable.pose3_1,R.drawable.pose3_2,R.drawable.pose3_3,R.drawable.pose3_4,R.drawable.pose3_5,R.drawable.pose3_6,R.drawable.pose3_7,R.drawable.pose3_8},
        {R.drawable.pose4_0,R.drawable.pose4_1,R.drawable.pose4_2,R.drawable.pose4_3,R.drawable.pose4_4,R.drawable.pose4_5,R.drawable.pose4_6,R.drawable.pose4_7,R.drawable.pose4_8},
        {R.drawable.pose5_0,R.drawable.pose5_1,R.drawable.pose5_2,R.drawable.pose5_3,R.drawable.pose5_4,R.drawable.pose5_5,R.drawable.pose5_6,R.drawable.pose5_7,R.drawable.pose5_8}
    };
    // 首帧熟睡，接着睁眼、抬头、摆尾。禁用动态效果时直接显示清醒表情。
    private ImageView companion(){
        ImageView cat=new ImageView(this);
        int[] frames=POSES[actor];
        if(!animateCat)cat.setImageResource(frames[4]);
        else{
            AnimationDrawable wake=new AnimationDrawable();
            int tick=new int[]{99,67,123,73,115,90}[actor];
            for(int frame:new int[]{0,3,4,5,6,7,8,7,6,5,4,3}){
                wake.addFrame(getDrawable(frames[frame]),frame==0?230:frame==3?260:tick);
            }
            cat.setImageDrawable(wake);
            wake.start();
        }
        return cat;
    }
    private String words(int state){
        return new String[][]{
            {"团子  ·  伸个懒腰吧","团子  ·  早安，给你一朵小红花","团子  ·  不着急，再来一次"},
            {"薄荷  ·  快跟上我的爪子","薄荷  ·  耶，击个掌！","薄荷  ·  哎呀，再挑战一次！"},
            {"星豆  ·  慢慢来，我陪你","星豆  ·  今天的第一颗星送你","星豆  ·  稳住，看看提示"},
            {"橘宝  ·  起床啦！","橘宝  ·  元气满满！","橘宝  ·  再试一次吧"},
            {"雪团  ·  轻轻醒来","雪团  ·  给你一个抱抱","雪团  ·  我等你哦"},
            {"乌米  ·  找到我啦！","乌米  ·  好厉害！","乌米  ·  再想想"}
        }[actor][state];
    }
    private void react(boolean good){
        int mood=good?1:2;
        buddy.setImageResource(POSES[actor][mood]);
        speech.setText(words(mood));
        if(animateCat){
            android.view.animation.TranslateAnimation hop=new android.view.animation.TranslateAnimation(
                good?0:-dp(4),good?0:dp(4),0,good?-dp(6):0);
            hop.setDuration(good?140:65);
            hop.setRepeatMode(android.view.animation.Animation.REVERSE);
            hop.setRepeatCount(good?1:3);
            buddy.startAnimation(hop);
        }
    }
    // 服务已关闭音频与振动，这里只保留短暂的成功画面。
    void celebrate(){
        reset();
        LinearLayout end=col();
        end.setBackgroundColor(card);
        buddy=new ImageView(this);
        end.addView(buddy,new LinearLayout.LayoutParams(dp(212),dp(130)));
        speech=text("",18,accent,true);add(end,speech,14);
        add(end,text("挑战完成 · 闹钟已关闭",15,ink,false),10);
        setContentView(end);react(true);
        end.postDelayed(()->{if(!current()&&!isFinishing())finishAndRemoveTask();},900);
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
        if(resumed){
            if(!practice&&RingService.live!=null&&RingService.live.session!=null&&session!=RingService.live.session){
                RingService.live.screen=this;update(RingService.live.session);
            }
            handleEmergency();
        }
    }
    private void handleEmergency(){
        if(practice || !current() || !"emergency".equals(getIntent().getAction()))return;
        getIntent().setAction(null);
        if(RingService.live.isCurrent(getIntent().getStringExtra("token")))emergency();
    }
    boolean visible(){return resumed&&!isFinishing();}
    @Override protected void onResume(){
        super.onResume();resumed=true;
        if(isFinishing())return;
        if(!practice){
            RingService r=RingService.live;
            if(r==null || r.session==null){finishAndRemoveTask();return;}
            r.book.log("响铃页面已打开",r.current.optLong("at"));RingService.entered(this);r.screen=this;update(r.session);handleEmergency();
        }else draw();
    }
    @Override protected void onPause(){
        resumed=false;reset();super.onPause();
        if(!practice&&RingService.live!=null&&RingService.live.screen==this)RingService.live.screenPaused();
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
        int garden=Math.min(5,Math.max(0,pref.getInt("garden",0)));
        actor=Math.min(POSES.length-1,Math.max(0,pref.getInt("cat",0)));
        animateCat=pref.getBoolean("motion",true)&&android.animation.ValueAnimator.areAnimatorsEnabled();
        PEACH=new int[]{0xFFFFDFC4,0xFFBFEFDD,0xFFE6DAFF,0xFFFFD2AA,0xFFDCEcff,0xFFD8D0E7}[garden];
        RED=new int[]{0xFFBC4528,0xFF11705E,0xFF6951A7,0xFFBD4E1D,0xFF547B9C,0xFF554668}[garden];
        dark=mode==2 || (mode==0&&(getResources().getConfiguration().uiMode&Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES);
        ink=dark?0xFFFFF5E9:0xFF3B2B2A;muted=dark?0xFFD5C9D2:0xFF755E57;
        accent=dark?new int[]{0xFFFFAA87,0xFF80E2C6,0xFFC8B6FF,0xFFFFB47F,0xFFB7D9F3,0xFFD1B9ED}[garden]:RED;card=dark?0xFF393440:0xFFFFFEFA;
        getWindow().getDecorView().setSystemUiVisibility(dark?0:View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);
        LinearLayout root=col();root.setFitsSystemWindows(true);
        root.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                dark?new int[]{new int[]{0xFF312C41,0xFF153932,0xFF392D56,0xFF493128,0xFF2C3D51,0xFF25202F}[garden],0xFF191922}:new int[]{PEACH,0xFFFFFEFA}));
        LinearLayout inner=col();inner.setPadding(dp(18),dp(12),dp(18),dp(10));
        root.addView(inner,new LinearLayout.LayoutParams(Math.min(getResources().getDisplayMetrics().widthPixels,dp(520)),-1));
        ScrollView scroller=new ScrollView(this);scroller.setFillViewport(true);
        LinearLayout content=col();scroller.addView(content,new ScrollView.LayoutParams(-1,-2));
        inner.addView(scroller,new LinearLayout.LayoutParams(-1,0,1f));
        String title=a.optString("label","起床啦");
        boolean task=!session.completed();
        if(task){
            LinearLayout banner=new LinearLayout(this);
            banner.setGravity(Gravity.CENTER);bg(banner,card,22);
            buddy=companion();
            banner.addView(buddy,new LinearLayout.LayoutParams(dp(88),dp(55)));
            speech=text(words(0),14,accent,true);
            speech.setPadding(0,dp(5),dp(8),dp(5));
            banner.addView(speech,new LinearLayout.LayoutParams(0,-2,1));
            add(content,banner,2);
            add(content,text(practice?"静音练习  ·  不会设置闹钟":title,17,ink,true),6);
            if(session.alternative||session.randomized)
                add(content,text(session.alternative?"备用计算":"随机小游戏",13,muted,false),8);
            if(session.holding())buildHold(content);
            else{
                if(session.hold()>0)add(content,text("1 / 2  ·  通关后长按 "+session.hold()+" 秒确认",14,accent,true),8);
                buildChallenge(content,session.active);
            }
        }else{
            if(!practice){
                TextClock clock=new TextClock(this);
                clock.setGravity(Gravity.CENTER);clock.setTextColor(ink);clock.setTextSize(62);
                clock.setFormat12Hour("HH:mm");clock.setFormat24Hour("HH:mm");
                clock.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
                add(content,clock,8);
            }
            ImageView cat=companion();
            if(practice)cat.setImageResource(POSES[actor][1]);
            add(content,text(words(practice?1:0),16,accent,true),6);
            LinearLayout.LayoutParams pic=new LinearLayout.LayoutParams(dp(198),dp(118));
            pic.setMargins(0,dp(16),0,dp(12));content.addView(cat,pic);
            add(content,text(practice?"全部完成！":title,25,ink,true),10);
            if(practice)add(content,text("练习结束，闹钟设置没有变化",14,muted,false),10);
        }
        if(practice){
            add(inner,action(task?"退出练习":"返回设置",card,accent,v->finish()),10);
        }else if(task){
            // 底栏固定在挑战滚动区外。无贪睡额度时，紧急停止独占一行。
            LinearLayout bar=new LinearLayout(this);
            bar.setOrientation(LinearLayout.HORIZONTAL);
            bar.setGravity(Gravity.CENTER_VERTICAL);
            bar.setPadding(dp(10),dp(10),dp(10),dp(10));
            bg(bar,card,26);
            if(WakeSession.canSnooze(a)){
                TextView nap=action("再睡 5 分钟",PEACH,0xFF4A291D,v->{
                    if(current())RingService.live.finishRing(true);
                });
                nap.setContentDescription(WakeSession.snoozeLabel(a));
                LinearLayout.LayoutParams left=new LinearLayout.LayoutParams(0,-2,3f);
                left.setMarginEnd(dp(8));
                bar.addView(nap,left);
            }else if(a.optInt("snooze")>0){
                add(content,text("本轮贪睡次数已用完",13,muted,false),12);
            }
            bar.addView(action("紧急停止",Color.TRANSPARENT,accent,v->emergency()),
                new LinearLayout.LayoutParams(0,-2,2f));
            add(inner,bar,10);
        }else{
            if(WakeSession.canSnooze(a)){
                add(inner,action(WakeSession.snoozeLabel(a),PEACH,0xFF4A291D,v->{
                    if(current())RingService.live.finishRing(true);
                }),8);
            }else if(a.optInt("snooze")>0){
                add(content,text("本轮贪睡次数已用完",13,muted,false),12);
            }
            add(inner,action("关闭闹钟",RED,Color.WHITE,v->{
                if(current())RingService.live.finishRing(false);
            }),10);

        }
        setContentView(root);
    }
    private void advance(){
        if(!current())return;
        session.advance();
        if(session.completed()&&!practice)RingService.live.finishRing(false,true);
        else draw();
    }
    // 松开、滑出、系统取消触摸或页面失焦都会中止计时，重新进入时保留已完成的游戏。
    private void buildHold(LinearLayout holder){
        WakeSession owner=session;
        int seconds=owner.hold();
        add(holder,text(owner.games()>0?"2 / 2  ·  游戏通过":"起床确认",23,ink,true),24);
        add(holder,text("持续按住下方按钮，松开会重新计时",14,muted,false),10);
        ProgressBar bar=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);
        bar.setMax(seconds*1000);
        bar.setProgressTintList(android.content.res.ColorStateList.valueOf(accent));
        add(holder,bar,26);
        String label="按住 "+seconds+" 秒确认清醒";
        TextView button=action(label,RED,Color.WHITE,null);
        button.setMinHeight(dp(82));
        class Hold implements Runnable,View.OnTouchListener {
            long start;
            boolean down;
            void clear(){down=false;ui.removeCallbacks(this);bar.setProgress(0);button.setText(label);}
            public void run(){
                if(!down||!resumed||!current()||session!=owner||!owner.holding()||!button.isShown()||!button.hasWindowFocus()){clear();return;}
                int ms=(int)(SystemClock.uptimeMillis()-start);
                bar.setProgress(ms);
                if(ms>=bar.getMax()){down=false;advance();return;}
                button.setText(getString(R.string.hold_remaining,(bar.getMax()-ms+999)/1000));
                ui.postDelayed(this,40);
            }
            public boolean onTouch(View v,MotionEvent e){
                int a=e.getActionMasked();
                if(a==MotionEvent.ACTION_DOWN){
                    v.getParent().requestDisallowInterceptTouchEvent(true);
                    down=true;start=SystemClock.uptimeMillis();run();
                }else if(a!=MotionEvent.ACTION_MOVE||e.getX()<0||e.getY()<0||e.getX()>=v.getWidth()||e.getY()>=v.getHeight()){
                    clear();v.getParent().requestDisallowInterceptTouchEvent(false);
                }
                return true;
            }
        }
        Hold hold=new Hold();
        button.setOnTouchListener(hold);
        button.setOnKeyListener((v,key,e)->{
            if(key!=KeyEvent.KEYCODE_ENTER&&key!=KeyEvent.KEYCODE_DPAD_CENTER)return false;
            if(e.getAction()==KeyEvent.ACTION_UP)hold.clear();
            else if(e.getRepeatCount()==0){hold.start=SystemClock.uptimeMillis();hold.down=true;hold.run();}
            return true;
        });
        add(holder,button,16);
    }
    private String status(Challenge ch){return "已完成 "+ch.count+" / "+ch.total;}
    private void buildChallenge(LinearLayout holder,Challenge ch){
        String title,desc;
        switch(ch.kind){
            case "extreme":title="大小切换";desc="注意每轮目标变化";break;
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
        if((ch.kind.equals("math")||ch.kind.equals("extreme"))){
            add(holder,text(ch.question+(ch.kind.equals("math")?" = ?":""),33,ink,true),18);
            grid(holder,2,ch);
        }else if(ch.kind.equals("memory")||ch.kind.equals("fish")){
            grid(holder,ch.kind.equals("fish")?3:2,ch);
        }else if(ch.kind.equals("dial")){
            dial=new Dial(this,ch.level,ink,dark?card:PEACH,points->{
                if(!current()||!resumed||ch!=session.active||dial==null)return;
                react(points>0);
                ch.count=Math.min(ch.total,ch.count+points);
                hint.setText(points==2?"完美校准  +2":points==1?"普通校准  +1":"校准失败 · 本轮重试");
                counter.setText(getString(R.string.dial_points,ch.count,ch.total));
                ui.postDelayed(()->{
                    if(!current()||dial==null||ch!=session.active)return;
                    if(ch.done())advance();
                    else{hint.setText("指针进入色带时点圆盘 · 金色 +2，绿色 +1");dial.next();}
                },790);
            });
            holder.addView(dial,new LinearLayout.LayoutParams(-1,dp(222)));
            counter.setText(getString(R.string.dial_points,ch.count,ch.total));
            if(ch.done())ui.post(()->{if(current()&&ch==session.active)advance();});
            else dial.next();
        }else{
            Sensor sensor=sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
            boolean available=false;
            try{available=sensor!=null&&sensors.registerListener(this,sensor,SensorManager.SENSOR_DELAY_GAME);}
            catch(RuntimeException ignored){}
            if(!available){
                ui.post(()->{if(current()&&session.active==ch){session.switchToMath();draw();hint.setText("传感器不可用，已切换计算题");}});
            }
            add(holder,action("不方便操作？改做计算题",card,accent,v->{
                if(current() && ch==session.active){session.switchToMath();draw();}
            }),9);
        }
        add(holder,counter,13);
    }
    private long lastChoice=-1000;
    private void grid(LinearLayout holder,int n,Challenge ch){
        boolean fish=ch.kind.equals("fish"),memory=ch.kind.equals("memory");
        showing=memory;
        TextView[] cells=new TextView[n*n];
        for(int r=0;r<n;r++){
            LinearLayout row=new LinearLayout(this);
            for(int col=0;col<n;col++){
                int i=r*n+col;
                final int value=(ch.kind.equals("math")||ch.kind.equals("extreme"))?ch.options[i]:i;
                String name=fish?(i==ch.fish?"🐟":"🐾"):memory?String.valueOf(i+1):String.valueOf(value);
                TextView cell=cells[i]=action(name,card,ink,v->{
                    if(!current() || showing || ch!=session.active || !resumed)return;
                    long now=android.os.SystemClock.elapsedRealtime();
                    if(now-lastChoice<160)return;
                    lastChoice=now;
                    boolean right=ch.press(value);
                    if(ch.done()){advance();return;}
                    if(memory && right){react(true);bg(v,PEACH,18);((TextView)v).setTextColor(RED);
                        ui.postDelayed(()->{bg(v,card,18);((TextView)v).setTextColor(ink);},150);
                        counter.setText(status(ch));return;}
                    draw();
                    react(right);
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
                    counter.setText(getString(R.string.memory_step,pos,cell.getText()));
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
            else {react(true);counter.setText(status(ch));}
        }
    }
    @Override public void onAccuracyChanged(Sensor s,int accuracy){}
}
