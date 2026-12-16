import app.miaomiaoling.alarm.Schedule;
import java.time.*;

public final class ScheduleTest {
    static int checks;
    static void check(String location,String start,int h,int m,int days,String expected) {
        ZoneId z=ZoneId.of(location);
        long now=ZonedDateTime.parse(start).toInstant().toEpochMilli();
        long actual=Schedule.next(h,m,days,now,z);
        if(actual!=ZonedDateTime.parse(expected).toInstant().toEpochMilli())
            throw new AssertionError(expected+" != "+Instant.ofEpochMilli(actual).atZone(z));
        checks++;
    }
    static void advanced(String start,int days,String mode,String date,String skip,String expected){
        ZoneId z=ZoneId.of("Asia/Shanghai");
        long now=ZonedDateTime.parse(start).toInstant().toEpochMilli();
        long at=Schedule.next(7,0,days,mode,date,skip,now,z);
        long want=expected.isEmpty()?0:ZonedDateTime.parse(expected).toInstant().toEpochMilli();
        if(at!=want)throw new AssertionError(mode+" "+start+" got "+Instant.ofEpochMilli(at).atZone(z));
        checks++;
    }
    public static void main(String[] args) {
        String sh="Asia/Shanghai",ny="America/New_York";
        check(sh,"2026-12-16T06:59:59+08:00",7,0,0,"2026-12-16T07:00+08:00");
        check(sh,"2026-12-16T07:00+08:00",7,0,0,"2026-12-17T07:00+08:00");
        check(sh,"2026-12-16T07:00+08:00",7,0,4,"2026-12-23T07:00+08:00");
        check(sh,"2026-12-18T20:00+08:00",7,0,31,"2026-12-21T07:00+08:00");
        check(sh,"2026-12-18T20:00+08:00",7,0,96,"2026-12-19T07:00+08:00");
        check(sh,"2026-12-31T23:59+08:00",0,0,127,"2027-01-01T00:00+08:00");
        check(sh,"2028-02-28T23:59+08:00",0,0,0,"2028-02-29T00:00+08:00");
        check(ny,"2026-03-08T01:50-05:00",2,30,127,"2026-03-08T03:30-04:00");
        check(ny,"2026-11-01T01:30-04:00",1,30,127,"2026-11-02T01:30-05:00");
        advanced("2026-12-31T08:00+08:00",31,"workday","","","2027-01-04T07:00+08:00");
        advanced("2027-01-30T08:00+08:00",31,"workday","","","2027-01-31T07:00+08:00");
        advanced("2027-02-04T08:00+08:00",31,"workday","","","2027-02-14T07:00+08:00");
        advanced("2027-02-13T08:00+08:00",96,"restday","","","2027-02-20T07:00+08:00");
        advanced("2027-02-04T08:00+08:00",96,"restday","","","2027-02-05T07:00+08:00");
        advanced("2027-01-01T08:00+08:00",127,"weekly","","2027-01-02","2027-01-03T07:00+08:00");
        advanced("2027-01-01T08:00+08:00",31,"workday","","2027-01-04","2027-01-05T07:00+08:00");
        advanced("2027-01-01T08:00+08:00",0,"date","2028-02-29","","2028-02-29T07:00+08:00");
        advanced("2027-01-01T08:00+08:00",0,"date","2027-01-01","","");
        advanced("2028-01-01T08:00+08:00",0,"workday","","","2028-01-03T07:00+08:00");
        advanced("2026-02-13T08:00+08:00",31,"workday","","","2026-02-14T07:00+08:00");
        advanced("2026-02-14T08:00+08:00",31,"workday","","","2026-02-24T07:00+08:00");
        if(!Schedule.repeats(0,"workday")||Schedule.repeats(127,"date"))throw new AssertionError("repeat types");
        System.out.println(checks+" schedule cases passed");
    }
}
