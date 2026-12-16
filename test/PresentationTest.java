package app.miaomiaoling.alarm;

public class PresentationTest {
    public static void main(String[] args){
        for(int mask=0;mask<32;mask++){
            boolean direct=Presentation.direct((mask&16)!=0,(mask&8)!=0,(mask&4)!=0,(mask&2)!=0,(mask&1)!=0);
            if(direct!=(mask>=16||mask==14))throw new AssertionError(mask);
        }
        String[] keys={"math","memory","shake","dial","fish"};
        String[] names={"算一算","记住猫爪","轻摇手机","猫爪校准","抓住小鱼"};
        for(int i=0;i<keys.length;i++)if(!names[i].equals(Presentation.game(keys[i])))throw new AssertionError(keys[i]);
        System.out.println("32 launch combinations and 5 notification names passed");
    }
}
