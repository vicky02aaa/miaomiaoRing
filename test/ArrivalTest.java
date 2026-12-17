package app.miaomiaoling.alarm;

public class ArrivalTest {
    private static void check(boolean condition){
        if(!condition)throw new AssertionError();
    }
    public static void main(String[] args){
        long at=1800000000000L;
        check(Arrival.matches(0,at,at,at));
        check(Arrival.matches(3,at,at,at+8000));
        check(!Arrival.matches(3,at,0,at+8000));
        check(!Arrival.matches(3,at,at+86400000,at+8000));
        check(!Arrival.matches(3,at+86400000,at+86400000,at+8000));
        check(!Arrival.matches(-1,at,at,at));
        check(!Arrival.matches(1,0,0,at));
        check(Arrival.recover(at+60000,at));
        check(!Arrival.recover(at,at+1));
        check(!Arrival.recover(at+1800001,at));
        check(Arrival.canRetry(at,at));
        check(Arrival.canRetry(at,at+60000));
        check(!Arrival.canRetry(at,at+60001));
        check(!Arrival.canRetry(0,at));
        check(!Arrival.canRetry(at+1,at));
        check(Arrival.allocate(0,i->i==1||i==2)==3);
        check(Arrival.allocate(-1,i->false)==1);
        check(Arrival.allocate(90,i->false)==91);
        try{Arrival.allocate(Integer.MAX_VALUE,i->false);throw new AssertionError();}
        catch(IllegalStateException expected){}
        System.out.println("19 trigger, recovery and allocation checks passed");
    }
}
