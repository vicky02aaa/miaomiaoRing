package app.miaomiaoling.alarm;

import java.util.*;

public final class ChallengeTest {
    private static void check(boolean ok,String name) {
        if(!ok)throw new AssertionError(name);
    }
    public static void main(String[] args)throws Exception{
        Random random=new Random(17);
        Random draws=new Random(50);String prev="";
        for(int i=0;i<10000;i++){String value=Challenge.different(prev,draws);check(!prev.equals(value),"连续重复");prev=value;}
        System.out.println("10000 nonrepeating draws passed");
        Set<String> pool=new HashSet<>();
        for(int i=0;i<1000;i++){
            Challenge game=new Challenge("random",i%3,random);
            pool.add(game.kind);
            check(game.level==i%3,"随机难度");
            check(game.total==new Challenge(game.kind,i%3,random).total,"随机任务规则");
        }
        check(pool.equals(new HashSet<>(Arrays.asList("extreme","dial","fish","math","shake","memory"))),"随机池");
        System.out.println("1000 random selections passed");
        for(int l=0;l<3;l++){
            Challenge c=new Challenge("extreme",l,random);
            check(!c.press(-1) && c.count==0,"错误不计数");
            for(int i=0;i<l+2;i++){int[] a=c.options.clone();Arrays.sort(a);check(a[0]<a[1]&&a[1]<a[2]&&a[2]<a[3]&&c.press(a[i%2==0?3:0]),"交替比较");}
            check(c.done(),"比较完成");
        }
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
        for(int level=0;level<3;level++)for(int n=0;n<200;n++){
            Calibration q=new Calibration(level,random);
            check(q.grade(-1)==0&&q.grade(q.duration)==0,"过早或超时");
            check(q.gradeAngle(q.center)==2,"中心");
            for(int side:new int[]{-1,1}){
                check(q.gradeAngle(q.center+side*q.gold)==2,"金色边界");
                check(q.gradeAngle(q.center+side*(q.gold+1))==1,"普通区域");
                check(q.gradeAngle(q.center+side*q.wide)==1,"外边界");
                check(q.gradeAngle(q.center+side*(q.wide+1))==0,"偏离");
            }
            check(q.grade(Math.round(q.center*q.duration/360f))==2,"按时间判断");
        }
        System.out.println("Challenge tests and 600 calibration rounds passed");
    }
}
