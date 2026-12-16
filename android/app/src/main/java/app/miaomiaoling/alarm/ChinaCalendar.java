package app.miaomiaoling.alarm;

import java.time.*;

// 国务院办公厅 2026、2027 年放假调休通知；未发布的年份回退到周一至五。
final class ChinaCalendar {
    static boolean covered(LocalDate d) { return d.getYear()==2026 || d.getYear()==2027; }
    private static boolean in(LocalDate d, String... ranges) {
        String key=d.toString();
        for(String range:ranges){
            String[] p=range.split("/");
            if(key.compareTo(p[0])>=0 && key.compareTo(p[p.length-1])<=0)return true;
        }
        return false;
    }
    static boolean weekday(LocalDate d){return d.getDayOfWeek().getValue()<=5;}
    static boolean workday(LocalDate d){
        if(in(d,"2026-01-04","2026-02-14","2026-02-28","2026-05-09","2026-09-20","2026-10-10",
            "2027-01-31","2027-02-14","2027-05-08","2027-09-26","2027-10-09"))return true;
        if(in(d,"2026-01-01/2026-01-03","2026-02-15/2026-02-23","2026-04-04/2026-04-06",
            "2026-05-01/2026-05-05","2026-06-19/2026-06-21","2026-09-25/2026-09-27","2026-10-01/2026-10-07",
            "2027-01-01/2027-01-03","2027-02-05/2027-02-13","2027-04-03/2027-04-05",
            "2027-05-01/2027-05-05","2027-06-09","2027-09-15","2027-10-01/2027-10-07"))return false;
        return weekday(d);
    }
}
