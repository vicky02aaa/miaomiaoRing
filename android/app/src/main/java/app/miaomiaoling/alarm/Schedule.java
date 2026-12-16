package app.miaomiaoling.alarm;

import java.time.*;

// 与 Android 无关，确保换时区和跨夏令时按当地钟面时间计算。
public final class Schedule {
    private Schedule() {}
    public static long next(int hour, int minute, int days, long now, ZoneId zone) {
        return next(hour,minute,days,"weekly","","",now,zone);
    }
    public static long next(int hour,int minute,int days,String mode,String date,String skip,long now,ZoneId zone) {
        LocalDate start=Instant.ofEpochMilli(now).atZone(zone).toLocalDate();
        LocalTime time=LocalTime.of(hour,minute);
        if("date".equals(mode)){
            LocalDate day=LocalDate.parse(date);
            long at=day.atTime(time).atZone(zone).toInstant().toEpochMilli();
            return at>now?at:0;
        }
        for(int i=0;i<=370;i++){
            LocalDate day=start.plusDays(i);
            if(day.toString().equals(skip))continue;
            int bit=1<<(day.getDayOfWeek().getValue()-1);
            boolean selected=switch(mode){
                case "workday" -> ChinaCalendar.workday(day);
                case "restday" -> !ChinaCalendar.workday(day);
                default -> days==0 || (days&bit)!=0;
            };
            if(!selected)continue;
            long at=day.atTime(time).atZone(zone).toInstant().toEpochMilli();
            if(at>now)return at;
        }
        throw new IllegalArgumentException("没有有效的下一次响铃");
    }
    public static boolean repeats(int days,String mode){
        return "workday".equals(mode)||"restday".equals(mode)||(!"date".equals(mode)&&days!=0);
    }
}
