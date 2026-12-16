package app.miaomiaoling.alarm;

import com.google.zxing.*;
import com.google.zxing.common.HybridBinarizer;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;

// 相机只处理当前预览帧。扫码仅保留加盐摘要，场景仅保留低分辨率明暗特征。
final class Proof {
    private static final int SIDE=12;
    static String decode(byte[] frame,int w,int h) {
        if(frame==null || w<=0 || h<=0 || frame.length<w*h)return null;
        String value=scan(frame,w,h);
        if(value!=null)return value;
        // 竖屏取景与传感器方向不同，第二遍旋转亮度平面来识别垂直的一维码。
        byte[] r=new byte[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)r[x*h+h-1-y]=frame[y*w+x];
        return scan(r,h,w);
    }
    private static String scan(byte[] frame,int w,int h){
        PlanarYUVLuminanceSource source=new PlanarYUVLuminanceSource(frame,w,h,0,0,w,h,false);
        Map<DecodeHintType,Object> hints=new EnumMap<>(DecodeHintType.class);
        hints.put(DecodeHintType.TRY_HARDER,true);
        hints.put(DecodeHintType.POSSIBLE_FORMATS,Arrays.asList(BarcodeFormat.QR_CODE,BarcodeFormat.EAN_13,
                BarcodeFormat.EAN_8,BarcodeFormat.UPC_A,BarcodeFormat.UPC_E,BarcodeFormat.CODE_128,BarcodeFormat.CODE_39));
        MultiFormatReader reader=new MultiFormatReader();
        try{
            return reader.decode(new BinaryBitmap(new HybridBinarizer(source)),hints).getText();
        }catch(NotFoundException miss){return null;}
        finally{reader.reset();}
    }
    static String bindCode(String value) {
        byte[] salt=new byte[16];
        new SecureRandom().nextBytes(salt);
        String prefix=Base64.getEncoder().encodeToString(salt);
        return prefix+"."+hash(prefix,value);
    }
    private static String hash(String salt,String value) {
        try {
            byte[] digest=MessageDigest.getInstance("SHA-256")
                .digest((salt+value).getBytes(StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(digest);
        }catch(NoSuchAlgorithmException e){throw new IllegalStateException(e);}
    }
    static boolean verifyCode(String proof,String value){
        int end=proof.indexOf('.');
        return end>0 && value!=null && proof.substring(end+1).equals(hash(proof.substring(0,end),value));
    }
    static String sample(byte[] pixels, int w,int h) {
        int block=Math.min(w,h)/SIDE;
        if(block<1 || pixels.length<w*h)return null;
        int x0=(w-block*SIDE)/2,y0=(h-block*SIDE)/2;
        byte[] cells=new byte[SIDE*SIDE];
        double mean=0,second=0;
        for(int row=0;row<SIDE;row++)for(int col=0;col<SIDE;col++){
            long sum=0;
            for(int j=0;j<block;j++){
                int offset=(y0+row*block+j)*w+x0+col*block;
                for(int k=0;k<block;k++)sum+=pixels[offset+k]&255;
            }
            int m=(int)(sum/(block*block));
            cells[row*SIDE+col]=(byte)m;
            mean+=m;second+=m*m;
        }
        mean/=cells.length;
        if(mean<35 || mean>227 || second/cells.length-mean*mean<180)return null;
        // 每格只保留相对平均值的四档明暗，不记录像素原值和颜色。
        double deviation=Math.sqrt(second/cells.length-mean*mean);
        for(int i=0;i<cells.length;i++){
            double v=((cells[i]&255)-mean)/deviation;
            cells[i]=(byte)(v<-.75?0:v<0?1:v<.75?2:3);
        }
        return Base64.getEncoder().encodeToString(cells);
    }
    // 使用归一化相关度来容忍轻微光照变化和约一个格子的偏移。
    static boolean matches(String original, String current, int level){
        if(original==null || current==null)return false;
        try {
            byte[] a=Base64.getDecoder().decode(original),b=Base64.getDecoder().decode(current);
            if(a.length!=SIDE*SIDE||b.length!=a.length)return false;
            double threshold=level<=0?.66:level==1?.78:.88;
            for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                double xx=0,yy=0,xy=0,x=0,y=0,n=0;
                for(int j=1;j<SIDE-1;j++)for(int i=1;i<SIDE-1;i++){
                    int v=a[j*SIDE+i]&255,u=b[(j+dy)*SIDE+i+dx]&255;
                    x+=v;y+=u;xx+=v*v;yy+=u*u;xy+=v*u;n++;
                }
                double denom=Math.sqrt((xx-x*x/n)*(yy-y*y/n));
                if(denom>0 && (xy-x*y/n)/denom>=threshold)return true;
            }
        }catch(IllegalArgumentException invalid){return false;}
        return false;
    }
}
