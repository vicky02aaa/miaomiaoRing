package app.miaomiaoling.alarm;
import java.time.*;
import java.util.*;
public class StressTest{
    public static void main(String[] args){
        Random r=new Random(17);long[] times=new long[7];
        String[] zones={"Asia/Shanghai","America/New_York","Europe/Berlin","Asia/Kathmandu","Australia/Lord_Howe"};
        for(int round=0;round<7;round++){
            long start=System.nanoTime();
            for(int i=0;i<20000;i++){
                long now=1704067200000L+r.nextInt(1461*24*60)*60000L;
                long due=Schedule.next(r.nextInt(24),r.nextInt(60),r.nextInt(128),now,ZoneId.of(zones[i%5]));
                if(due<=now||due-now>8*86400000L||Arrival.matches(i,due-1,due,due)||!Arrival.matches(i,due,due,due))throw new AssertionError();
            }
            times[round]=(System.nanoTime()-start)/1000000;
        }
        Arrays.sort(times);
        System.out.println("140000 schedules, 280000 deliveries passed; median ms/20k="+times[3]);
    }
}
