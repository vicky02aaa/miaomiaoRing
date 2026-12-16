package app.miaomiaoling.alarm;

import java.util.*;
import com.google.zxing.*;
import com.google.zxing.common.BitMatrix;

public final class ChallengeTest {
    private static void check(boolean ok,String name) {
        if(!ok)throw new AssertionError(name);
    }
    private static byte[] image(String content,BarcodeFormat format,int w,int h)throws Exception{
        BitMatrix matrix=new MultiFormatWriter().encode(content,format,w,h);
        byte[] y=new byte[w*h];
        for(int i=0;i<w;i++)for(int j=0;j<h;j++)y[j*w+i]=(byte)(matrix.get(i,j)?0:255);
        return y;
    }
    public static void main(String[] args)throws Exception{
        Random random=new Random(17);
        for(int level=0;level<3;level++) {
            for(int i=0;i<120;i++) {
                Challenge math=new Challenge("math",level,random);
                check(!math.press(-100)&&math.count==0,"答错不通过");
                for(int q=0;q<=level;q++){
                    check(Arrays.stream(math.options).distinct().count()==4,"选项不重复");
                    check(Arrays.stream(math.options).anyMatch(x->x==math.answer),"正确答案存在");
                    check(math.press(math.answer),"正确答案");
                }
                check(math.done()&&!math.press(0),"不会重复通过");
                Challenge memory=new Challenge("memory",level,random);
                check(!memory.press(-1)&&memory.count==0,"错误重置");
                for(int x:memory.pattern)check(memory.press(x),"记忆顺序");
                check(memory.done() && memory.count==3+level*2,"记忆长度");
                Challenge fish=new Challenge("fish",level,random);
                check(!fish.press(-1),"没有点中小鱼");
                for(int j=0;j<4+3*level;j++){
                    int old=fish.fish;
                    check(fish.press(old) && old!=fish.fish,"小鱼移动");
                }
                check(fish.done(),"抓鱼完成");
            }
            Challenge shake=new Challenge("shake",level,random);
            for(int i=0;i<5+5*level;i++){
                check(!shake.shake(9.8,i*500),"静止不计数");
                check(shake.shake(16,i*500+10),"轻摇");
                check(!shake.shake(16,i*500+20),"重复采样");
            }
            check(shake.done(),"计数达标");
        }
        String code="Miao-Shelf";
        String bound=Proof.bindCode(code);
        check(!bound.contains(code) && !bound.equals(Proof.bindCode(code)),"随机盐");
        check(!Proof.verifyCode(bound,"bad") && Proof.verifyCode(bound,code),"正确和错误码");
        check(code.equals(Proof.decode(image(code,BarcodeFormat.QR_CODE,384,384),384,384)),"QR 识别");
        byte[] barcode=image("6901234567892",BarcodeFormat.EAN_13,480,240);
        check("6901234567892".equals(Proof.decode(barcode,480,240)),"EAN13");
        byte[] rotated=new byte[barcode.length];
        for(int y=0;y<240;y++)for(int x=0;x<480;x++)rotated[x*240+239-y]=barcode[y*480+x];
        check("6901234567892".equals(Proof.decode(rotated,240,480)),"竖向条码");
        byte[] a=new byte[240*240],b=a.clone(),c=a.clone();
        check(Proof.sample(a,240,240)==null,"不能绑定全黑帧");
        for(int j=0;j<240;j++)for(int i=0;i<240;i++){
            int value=((i/32+j/70)%2==0?53:159)+(i+j)/12;
            a[j*240+i]=(byte)value;
            b[j*240+i]=(byte)(value+17);
            c[j*240+i]=(byte)(j<120?53:187);
        }
        String ref=Proof.sample(a,240,240);
        check(Proof.matches(ref,Proof.sample(b,240,240),2),"光线变化");
        check(!Proof.matches(ref,Proof.sample(c,240,240),0),"不同场景");
        check(!Proof.matches("bad",ref,0),"异常特征");
        System.out.println("Challenge tests passed: math, memory, fish, movement, QR, EAN, photo");
    }
}
