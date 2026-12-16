package app.miaomiaoling.alarm;

import static android.media.AudioDeviceInfo.*;
public final class OutputTest {
    public static void main(String[] args){
        for(int i:new int[]{TYPE_WIRED_HEADPHONES,TYPE_WIRED_HEADSET,TYPE_BLUETOOTH_A2DP,
                          TYPE_BLE_HEADSET,TYPE_USB_HEADSET,TYPE_HEARING_AID})
            if(!OutputPolicy.accept(i))throw new AssertionError(i);
        for(int i:new int[]{TYPE_UNKNOWN,TYPE_BUILTIN_SPEAKER,TYPE_BUILTIN_EARPIECE,TYPE_BLE_SPEAKER,
                           TYPE_HDMI,TYPE_USB_DEVICE,TYPE_REMOTE_SUBMIX,999})
            if(OutputPolicy.accept(i))throw new AssertionError(i);
        System.out.println("14 output cases passed");
    }
}
