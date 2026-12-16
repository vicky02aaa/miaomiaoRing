package app.miaomiaoling.alarm;

import android.app.*;
import android.content.*;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.provider.Settings;
import android.view.*;
import android.widget.*;

// 独立于系统短横幅，不抢键盘焦点，不覆盖整个屏幕。只为当前这一次响铃创建。
final class RingBanner {
    private final RingService service;
    private final WindowManager windows;
    private View card;
    RingBanner(RingService s){service=s;windows=s.getSystemService(WindowManager.class);}
    private int dp(int n){return Math.round(service.getResources().getDisplayMetrics().density*n);}
    private TextView text(String label,int size,int color){
        TextView v=new TextView(service);
        v.setText(label);v.setTextColor(color);v.setTextSize(size);v.setMaxLines(2);
        v.setEllipsize(android.text.TextUtils.TruncateAt.END);
        return v;
    }
    void show(String title,String prompt,Intent open,boolean game){
        if(card!=null||!Settings.canDrawOverlays(service))return;
        LinearLayout panel=new LinearLayout(service);
        panel.setGravity(Gravity.CENTER_VERTICAL);
        panel.setPadding(dp(12),dp(10),dp(6),dp(10));
        GradientDrawable bg=new GradientDrawable();
        bg.setColor(0xfffff5e8);bg.setCornerRadius(dp(24));bg.setStroke(dp(1),0xffffbe93);
        panel.setBackground(bg);panel.setElevation(dp(6));
        ImageView icon=new ImageView(service);
        icon.setImageResource(R.drawable.cat);
        panel.addView(icon,dp(42),dp(42));
        LinearLayout copy=new LinearLayout(service);
        copy.setOrientation(LinearLayout.VERTICAL);
        copy.setPadding(dp(9),0,dp(6),0);
        TextView name=text(title,16,0xff402823);name.setTypeface(Typeface.DEFAULT_BOLD);
        copy.addView(name);copy.addView(text(prompt,13,0xff974128));
        panel.addView(copy,new LinearLayout.LayoutParams(0,-2,1f));
        if(!game){
            TextView stop=text("关闭",15,0xffa23317);stop.setGravity(Gravity.CENTER);
            stop.setOnClickListener(v->service.finishRing(false));
            panel.addView(stop,dp(48),dp(48));
        }
        TextView close=text("×",24,0xff684e47);close.setGravity(Gravity.CENTER);
        close.setContentDescription("收起横幅，继续响铃");
        close.setOnClickListener(v->service.dismissBanner());
        panel.addView(close,dp(44),dp(48));
        panel.setOnClickListener(v->{
            try{service.startActivity(open);}catch(RuntimeException e){Toast.makeText(service,"请从通知栏打开闹钟",Toast.LENGTH_SHORT).show();}
        });
        panel.setOnTouchListener(new View.OnTouchListener(){
            float x,y;
            public boolean onTouch(View v,MotionEvent e){
                float dx=e.getRawX()-x,dy=e.getRawY()-y;
                switch(e.getActionMasked()){
                    case MotionEvent.ACTION_DOWN:x=e.getRawX();y=e.getRawY();return true;
                    case MotionEvent.ACTION_MOVE:v.setTranslationX(dx);v.setTranslationY(Math.min(0,dy));return true;
                    case MotionEvent.ACTION_UP:
                        if(Math.abs(dx)>dp(54)||dy<-dp(36)){service.dismissBanner();return true;}
                        if(Math.abs(dx)<dp(10)&&Math.abs(dy)<dp(10))v.performClick();
                        break;
                    default:break;
                }
                v.setTranslationX(0);v.setTranslationY(0);return true;
            }
        });
        WindowManager.LayoutParams lp=new WindowManager.LayoutParams(
            Math.min(dp(420),service.getResources().getDisplayMetrics().widthPixels-dp(24)),-2,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE|WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT);
        lp.gravity=Gravity.TOP|Gravity.CENTER_HORIZONTAL;lp.y=dp(12);
        try{windows.addView(panel,lp);card=panel;}
        catch(RuntimeException e){android.util.Log.w("Meow","无法显示常驻横幅",e);}
    }
    void hide(){
        if(card!=null){
            try{windows.removeViewImmediate(card);}catch(RuntimeException ignored){}
            card=null;
        }
    }
}
