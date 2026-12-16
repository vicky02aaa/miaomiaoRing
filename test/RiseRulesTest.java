package app.miaomiaoling.alarm;
class RiseRulesTest{
    public static void main(String[] args){
        for(int seconds:new int[]{10,30,60,90}){
            float last=0;
            for(int t=0;t<=seconds*1000;t+=200){
                float gain=RiseRules.gain(t,seconds);
                if(gain<last||gain>1||gain<.12f)throw new AssertionError();
                last=gain;
            }
            if(last!=1||RiseRules.gain(0,seconds)!=.12f)throw new AssertionError();
        }
        if(RiseRules.ramp(-1)!=30||RiseRules.hold(4)!=0||RiseRules.hold(5)!=5)throw new AssertionError();
        for(int n=0;n<100;n++){
            if(RiseRules.minutes(5,n,true)!=Math.max(1,5-n)||RiseRules.minutes(5,n,false)!=5||RiseRules.minutes(0,n,true)!=0)throw new AssertionError();
        }
        System.out.println("4 ramps and 100 snooze rounds passed");
    }
}
