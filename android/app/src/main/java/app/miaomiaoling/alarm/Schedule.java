package app.miaomiaoling.alarm;

import java.time.*;

// 与 Android 无关，确保换时区和跨夏令时按当地钟面时间计算。
public final class Schedule {
    private Schedule() {}
    public static long next(int hour, int minute, int days, long now, ZoneId zone) {
        LocalDate start = Instant.ofEpochMilli(now).atZone(zone).toLocalDate();
        LocalTime time = LocalTime.of(hour, minute);
        for (int i = 0; i <= 7; i++) {
            LocalDate day = start.plusDays(i);
            int bit = 1 << (day.getDayOfWeek().getValue() - 1);
            if (days != 0 && (days & bit) == 0) continue;
            // 春季跳时顺延一小时，秋季重复时刻只响一次。
            long at = day.atTime(time).atZone(zone).toInstant().toEpochMilli();
            if (at > now) return at;
        }
        throw new IllegalArgumentException("星期选择无效");
    }
}
