package app.miaomiaoling.alarm;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.hardware.Camera;
import android.os.*;
import android.view.*;
import android.widget.*;
import java.util.concurrent.*;

// 仅前台取景。单击后取一帧做本地匹配，后台和退出路径立即释放相机。
@SuppressWarnings("deprecation")
public final class CaptureActivity extends Activity implements TextureView.SurfaceTextureListener {
    static final int ALT=2;
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private final Handler ui=new Handler(Looper.getMainLooper());
    private Camera camera;
    private TextureView texture;
    private TextView status;
    private Button take;
    private boolean bind,code,resumed,requested,ringing;
    private int generation;
    private WakeSession owner;
    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private TextView text(String value,int size){
        TextView t=new TextView(this);
        t.setGravity(Gravity.CENTER);t.setText(value);t.setTextSize(size);t.setTextColor(Color.WHITE);
        t.setPadding(dp(8),dp(7),dp(8),dp(7));return t;
    }
    private Button action(String name,boolean primary){
        Button btn=new Button(this);btn.setText(name);btn.setTextSize(16);
        GradientDrawable bg=new GradientDrawable();
        bg.setCornerRadius(dp(20));bg.setColor(primary?0xFFFFC2A4:0xFF37333D);
        btn.setTextColor(primary?0xFF4A291D:0xFFFFE4D6);
        btn.setBackground(bg);
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,dp(51));p.topMargin=dp(9);
        btn.setLayoutParams(p);return btn;
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        bind=getIntent().getBooleanExtra("bind",false);
        code="code".equals(getIntent().getStringExtra("kind"));
        ringing=getIntent().getBooleanExtra("ringing",false);
        if(ringing)owner=RingService.live==null?null:RingService.live.session;
        if(Build.VERSION.SDK_INT>=27)setShowWhenLocked(ringing);
        else if(ringing)getWindow().addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON|WindowManager.LayoutParams.FLAG_SECURE);
        getWindow().setStatusBarColor(0xFF211F27);
        getWindow().getDecorView().setSystemUiVisibility(0);
        LinearLayout col=new LinearLayout(this);
        col.setFitsSystemWindows(true);
        col.setBackgroundColor(0xFF211F27);
        col.setOrientation(LinearLayout.VERTICAL);col.setGravity(Gravity.CENTER);
        LinearLayout body=new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL);body.setGravity(Gravity.CENTER);
        body.setPadding(dp(20),dp(22),dp(20),dp(18));
        col.addView(body,new LinearLayout.LayoutParams(-1,-1));
        body.addView(text((bind?"绑定":"验证")+(code?"二维码或条形码":"起床场景"),21));
        body.addView(text(code?"让完整的码出现在取景框中":"将有明暗细节的固定物体放在正中",14));
        FrameLayout frame=new FrameLayout(this);
        body.addView(frame,new LinearLayout.LayoutParams(-1,0,1));
        texture=new TextureView(this);
        frame.addView(texture,new FrameLayout.LayoutParams(-1,-1,Gravity.CENTER));
        frame.addOnLayoutChangeListener((view,l,t,r,b,ol,ot,or,ob)->{
            int side=Math.min(r-l,b-t);
            if(side>0 && texture.getLayoutParams().width!=side){
                texture.setLayoutParams(new FrameLayout.LayoutParams(side,side,Gravity.CENTER));
            }
        });
        texture.setSurfaceTextureListener(this);
        status=text("正在打开相机…",14);
        body.addView(status);
        take=action(code?"扫描":"拍照比对",true);
        if(bind)take.setText(code?"扫描并绑定":"拍照并绑定");
        take.setEnabled(false);take.setOnClickListener(v->capture());body.addView(take);
        Button cancel=action("返回",false);cancel.setOnClickListener(v->finish());body.addView(cancel);
        if(ringing){
            Button emergency=action("紧急停止",false);
            emergency.setOnClickListener(v->new AlertDialog.Builder(this)
                .setTitle("紧急停止响铃？").setMessage("本次响铃和排队提醒会停止，后续预约保留。")
                .setNegativeButton("继续任务",null).setPositiveButton("立即停止",(d,w)->{
                    if(sameRing())RingService.live.emergencyStop();finish();
                }).show());
            body.addView(emergency);
        }
        setContentView(col);
    }
    private boolean sameRing(){
        return owner!=null && RingService.live!=null && owner==RingService.live.session;
    }
    @Override protected void onResume(){
        super.onResume();resumed=true;
        if(ringing && !sameRing()){finish();return;}
        open();
    }
    @Override protected void onPause(){resumed=false;close();super.onPause();}
    @Override protected void onDestroy(){
        close();worker.shutdownNow();ui.removeCallbacksAndMessages(null);super.onDestroy();
    }
    private void close(){
        generation++;
        if(camera!=null){
            try{camera.setPreviewCallback(null);camera.stopPreview();}catch(RuntimeException ignored){}
            camera.release();camera=null;
        }
    }
    private void problem(String message){
        close();
        status.setText(message);
        take.setText(bind?"重新尝试":"改做计算题");
        take.setEnabled(true);
        take.setOnClickListener(v->{
            if(bind){requested=false;open();}else{setResult(ALT);finish();}
        });
    }
    private void open(){
        if(!resumed||!texture.isAvailable()||camera!=null||isFinishing())return;
        if(checkSelfPermission(Manifest.permission.CAMERA)!=PackageManager.PERMISSION_GRANTED){
            if(!requested){requested=true;requestPermissions(new String[]{Manifest.permission.CAMERA},320);}
            else problem("需要相机权限，可在系统设置中开启");
            return;
        }
        try{
            int id=-1;
            Camera.CameraInfo info=new Camera.CameraInfo();
            for(int i=0;i<Camera.getNumberOfCameras();i++){
                Camera.getCameraInfo(i,info);
                if(info.facing==Camera.CameraInfo.CAMERA_FACING_BACK){id=i;break;}
            }
            if(id<0){problem("未检测到后置相机");return;}
            camera=Camera.open(id);
            Camera.Parameters params=camera.getParameters();
            Camera.Size best=null;
            for(Camera.Size size:params.getSupportedPreviewSizes()){
                if(best==null || Math.abs(size.width-1280)<Math.abs(best.width-1280))best=size;
            }
            if(best==null)throw new IllegalStateException();
            params.setPreviewSize(best.width,best.height);params.setPreviewFormat(ImageFormat.NV21);
            if(params.getSupportedFocusModes()!=null && params.getSupportedFocusModes().contains(Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE))
                params.setFocusMode(Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE);
            camera.setParameters(params);
            int rotation=(info.orientation-getWindowManager().getDefaultDisplay().getRotation()*90+360)%360;
            camera.setDisplayOrientation(rotation);
            camera.setPreviewTexture(texture.getSurfaceTexture());
            camera.setErrorCallback((err,c)->{if(camera==c)problem("相机暂不可用");});
            camera.startPreview();
            texture.post(()->fit(rotation));
            take.setEnabled(true);
            take.setText(bind?(code?"扫描并绑定":"拍照并绑定"):(code?"扫描验证":"拍照比对"));
            take.setOnClickListener(v->capture());
            status.setText(code?"支持二维码、商品条码":"请保持相近的角度、距离和光线");
        }catch(Exception error){problem("无法打开相机，请检查权限或相机占用");}
    }
    private void fit(int rotation){
        if(camera==null)return;
        Camera.Size s=camera.getParameters().getPreviewSize();
        float aspect=rotation%180==0?(float)s.width/s.height:(float)s.height/s.width;
        Matrix m=new Matrix();
        m.setScale(Math.max(aspect,1),Math.max(1/aspect,1),texture.getWidth()/2f,texture.getHeight()/2f);
        texture.setTransform(m);
    }
    private void capture(){
        if(camera==null)return;
        take.setEnabled(false);status.setText("正在本机验证…");
        int token=++generation;
        try {
            Camera.Size size=camera.getParameters().getPreviewSize();
            ui.postDelayed(()->{if(generation==token && !take.isEnabled())problem("取景超时，请重试");},7000);
            camera.setOneShotPreviewCallback((frame,c)->{
                if(token!=generation || frame==null || !resumed)return;
                worker.execute(()->{
                    String match=null,failure=null;
                    String ref=getIntent().getStringExtra("proof");
                    try{
                        if(code){
                            String value=Proof.decode(frame,size.width,size.height);
                            if(value==null || value.isEmpty())failure="没有识别到码，请调整距离";
                            else if(bind)match=Proof.bindCode(value);
                            else if(!Proof.verifyCode(ref,value))failure="与绑定的码不同，请重试";
                        }else{
                            String sample=Proof.sample(frame,size.width,size.height);
                            if(sample==null)failure="画面细节不足，请对准明亮的物体";
                            else if(bind)match=sample;
                            else if(!Proof.matches(ref,sample,getIntent().getIntExtra("level",1)))
                                failure="场景不匹配，请重新对准";
                        }
                    }catch(RuntimeException e){failure="识别失败，请重试";}
                    String result=match,reason=failure;
                    ui.post(()->{
                        if(generation!=token||!resumed||isFinishing())return;
                        if(reason!=null){status.setText(reason);take.setEnabled(true);return;}
                        setResult(RESULT_OK,new Intent().putExtra("proof",result));finish();
                    });
                });
            });
        }catch(RuntimeException failure){problem("拍摄失败，请重新打开");}
    }
    @Override public void onRequestPermissionsResult(int request,String[] names,int[] grants){
        super.onRequestPermissionsResult(request,names,grants);
        if(request==320 && grants.length>0 && grants[0]==PackageManager.PERMISSION_GRANTED)open();
        else if(request==320)problem("未获得相机权限");
    }
    @Override public void onSurfaceTextureAvailable(SurfaceTexture t,int w,int h){open();}
    @Override public boolean onSurfaceTextureDestroyed(SurfaceTexture t){close();return true;}
    @Override public void onSurfaceTextureSizeChanged(SurfaceTexture t,int w,int h){}
    @Override public void onSurfaceTextureUpdated(SurfaceTexture t){}
}
