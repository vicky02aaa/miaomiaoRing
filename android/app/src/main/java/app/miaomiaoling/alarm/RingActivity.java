package app.miaomiaoling.alarm;

import android.app.Activity;
import android.content.res.Configuration;
import android.graphics.*;
import android.graphics.drawable.*;
import android.os.*;
import android.view.*;
import android.widget.*;
import org.json.JSONObject;

// 锁屏不依赖 Flutter 引擎，设备刚重启、首次解锁前也可操作。
public final class RingActivity extends Activity {
    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private TextView text(String label,int size,int color,boolean bold) {
        TextView t=new TextView(this);
        t.setText(label);
        t.setTextSize(size);
        t.setTextColor(color);
        t.setGravity(Gravity.CENTER);
        if(bold) t.setTypeface(Typeface.DEFAULT_BOLD);
        return t;
    }
    private void button(LinearLayout col,String label,boolean snooze,RingService ring) {
        TextView t=text(label,18,snooze ? 0xFF3F3330 : Color.WHITE,true);
        GradientDrawable back=new GradientDrawable();
        back.setColor(snooze ? 0xFFFFE5C8 : 0xFFC54B32);
        back.setCornerRadius(dp(26));
        t.setBackground(back);
        t.setPadding(dp(8),dp(16),dp(8),dp(16));
        t.setOnClickListener(v->ring.finishRing(snooze));
        t.setAccessibilityDelegate(new View.AccessibilityDelegate(){
            @Override public void onInitializeAccessibilityNodeInfo(View host,android.view.accessibility.AccessibilityNodeInfo info){
                super.onInitializeAccessibilityNodeInfo(host,info);info.setClassName(Button.class.getName());
            }
        });
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,-2);p.topMargin=dp(14);
        col.addView(t,p);
    }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        if(Build.VERSION.SDK_INT>=27) {setShowWhenLocked(true);setTurnScreenOn(true);}
        else getWindow().addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED|WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
    @Override protected void onResume(){
        super.onResume();
        RingService r=RingService.live;
        if(r==null || r.current==null){finishAndRemoveTask();return;}
        r.screen=this;
        render(r);
    }
    void render(RingService ring) {
        JSONObject a=ring.current;
        int mode=ring.book.store.getInt("theme",0);
        boolean dark=mode==2 || (mode==0 && (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES);
        int color=dark ? 0xFFFFF3E6 : 0xFF362F34;
        ScrollView root=new ScrollView(this);
        root.setFillViewport(true);
        root.setFitsSystemWindows(true);
        root.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
            dark ? new int[]{0xFF292634,0xFF181A23}:new int[]{0xFFFFE2BE,0xFFFFFAF4}));
        if(dark) getWindow().getDecorView().setSystemUiVisibility(0);
        LinearLayout col=new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setGravity(Gravity.CENTER);
        col.setPadding(dp(32),dp(42),dp(32),dp(42));
        col.addView(text("喵 喵 铃",16,color,true));
        TextClock clock=new TextClock(this);
        clock.setTextColor(color);clock.setTextSize(68);
        clock.setFormat12Hour("HH:mm");clock.setFormat24Hour("HH:mm");
        clock.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
        col.addView(clock);
        ImageView cat=new ImageView(this);cat.setImageResource(R.drawable.cat);
        LinearLayout.LayoutParams pic=new LinearLayout.LayoutParams(dp(124),dp(124));
        pic.setMargins(0,dp(26),0,dp(18));
        col.addView(cat,pic);
        TextView name=text(a.optString("label","起床啦"),24,color,true);
        name.setPadding(0,0,0,dp(38));col.addView(name);
        int minutes=a.optInt("snooze");
        if(minutes>0) button(col,"再睡 "+minutes+" 分钟",true,ring);
        button(col,"关闭闹钟",false,ring);
        root.addView(col,new ScrollView.LayoutParams(-1,-2));
        setContentView(root);
    }
    @Override protected void onDestroy(){
        if(RingService.live!=null && RingService.live.screen==this) RingService.live.screen=null;
        super.onDestroy();
    }
}
