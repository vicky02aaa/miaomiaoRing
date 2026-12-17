package app.miaomiaoling.alarm;

import java.util.*;

// 每一关的进度独立于屏幕生命周期，便于锁屏和前后台切换。
final class Challenge {
    private static final String[] GAMES={"math","fish","memory","shake","dial","extreme"};
    // 只在创建挑战时抽取，重绘不改变游戏。
    static String choose(String kind,Random random){
        return "random".equals(kind)?GAMES[random.nextInt(GAMES.length)]:kind;
    }
    static String different(String previous,Random r){
        int n=r.nextInt(GAMES.length);
        if(GAMES[n].equals(previous))n=(n+1+r.nextInt(GAMES.length-1))%GAMES.length;
        return GAMES[n];
    }
    final String kind;
    final int level, total;
    final int[] pattern;
    private final Random random;
    int count, fish, answer;
    String question;
    final int[] options = new int[4];
    private long lastShakeMs = -1000;
    private boolean armed = true;

    Challenge(String kind, int difficulty, Random random) {
        this.kind=choose(kind,random);
        level=Math.max(0, Math.min(2,difficulty));
        this.random=random;
        switch (this.kind) {
            case "dial": total=2+level; break;
            case "extreme": total=2+level; makeProblem(); break;
            case "math": total=1+level; makeProblem(); break;
            case "memory": total=3+level*2; break;
            case "shake": total=5+level*5; break;
            case "fish": total=4+level*3; fish=random.nextInt(9); break;
            default: total=1;
        }
        pattern=new int[total];
        for(int i=0;i<total;i++) {
            int n=random.nextInt(4);
            pattern[i]=(i>0 && n==pattern[i-1]) ? (n+1)%4 : n;
        }
    }
    private void makeProblem() {
        if(kind.equals("extreme")){
            // 题目交替切换目标，去重确保只有一个正确答案。
            Set<Integer> choices=new LinkedHashSet<>();
            while(choices.size()<4)choices.add(random.nextInt(new int[]{10,100,1000}[level]));
            boolean high=count%2==0;
            question=high?"选最大数":"选最小数";
            answer=high?Collections.max(choices):Collections.min(choices);
            int i=0; for(int value:choices)options[i++]=value;
            return;
        }
        int x=2+random.nextInt(8),y=2+random.nextInt(8);
        if(level==0) {question=x+" + "+y; answer=x+y;}
        else if(level==1) {
            x=21+random.nextInt(59); y=11+random.nextInt(10);
            boolean add=random.nextBoolean();
            question=x+(add?" + ":" − ")+y; answer=add?x+y:x-y;
        } else {
            int z=2+random.nextInt(12);
            question=x+" × "+y+" + "+z;answer=x*y+z;
        }
        List<Integer> choices=new ArrayList<>();
        choices.add(answer);
        while(choices.size()<4) {
            int value=answer+random.nextInt(15)-7;
            if(value>0 && !choices.contains(value))choices.add(value);
        }
        Collections.shuffle(choices,random);
        for(int i=0;i<4;i++)options[i]=choices.get(i);
    }
    boolean done() {return count>=total;}
    boolean press(int value) {
        if(done())return false;
        switch(kind) {
            case "extreme":
            case "math":
                boolean right=value==answer;
                if(right) count++;
                if(!done()) makeProblem();
                return right;
            case "memory":
                if(value!=pattern[count]) {count=0;return false;}
                count++;return true;
            case "fish":
                if(value!=fish)return false;
                count++;fish=(fish+1+random.nextInt(8))%9;
                return true;
            default:return false;
        }
    }
    // 加速度回落后再计数，过滤连续采样中的同一次晃动。
    boolean shake(double magnitude,long nowMs) {
        if(!kind.equals("shake") || done())return false;
        if(magnitude<11.3) armed=true;
        if(!armed || magnitude<14 || nowMs-lastShakeMs<280)return false;
        lastShakeMs=nowMs;
        armed=false;
        count++;
        return true;
    }
}
