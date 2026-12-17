package app.miaomiaoling.alarm;

// 锁屏及熄屏交由系统全屏通知，解锁状态只在用户明确选择并授权后主动跳转。
final class Presentation {
    static boolean direct(boolean foreground,boolean enabled,boolean allowed,boolean interactive,boolean locked){
        return foreground || (enabled && allowed && interactive && !locked);
    }
    static String game(String kind){
        switch(kind){
            case "math":return "算一算";
            case "memory":return "记住猫爪";
            case "fish":return "抓住小鱼";
            case "shake":return "轻摇手机";
            case "extreme":return "大小切换";
            case "dial":return "猫爪校准";
            default:return "唤醒任务";
        }
    }
}
