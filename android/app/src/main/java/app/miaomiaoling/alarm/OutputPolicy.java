package app.miaomiaoling.alarm;

import android.media.AudioDeviceInfo;

// 仅接受耳机类设备和经典蓝牙媒体输出。Android 对经典蓝牙音箱也可能报告 A2DP。
final class OutputPolicy {
    static boolean accept(int type){
        switch(type){
            case AudioDeviceInfo.TYPE_WIRED_HEADPHONES:
            case AudioDeviceInfo.TYPE_WIRED_HEADSET:
            case AudioDeviceInfo.TYPE_USB_HEADSET:
            case AudioDeviceInfo.TYPE_BLUETOOTH_A2DP:
            case AudioDeviceInfo.TYPE_BLE_HEADSET:
            case AudioDeviceInfo.TYPE_HEARING_AID:return true;
            default:return false;
        }
    }
}
