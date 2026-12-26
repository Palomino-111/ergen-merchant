package com.yilin.xbr.xbr_gaode_navi_amap.location;

import android.content.Context;

import com.amap.api.location.AMapLocation;
import com.amap.api.location.AMapLocationClient;
import com.amap.api.location.AMapLocationClientOption;
import com.amap.api.location.AMapLocationListener;
import com.yilin.xbr.xbr_gaode_navi_amap.location.keep_alive_service.utils.LocationUtil;

import java.util.Map;
import io.flutter.plugin.common.EventChannel;

public class AMapLocationService implements AMapLocationListener {

    private Context mContext;
    private AMapLocationClientOption locationOption = new AMapLocationClientOption();
    private AMapLocationClient locationClient = null;
    private EventChannel.EventSink mEventSink;
    private String mPluginKey;
    // 本次会话是否为单次定位：单次定位只回调一次，不能按精度过滤（见 onLocationChanged）
    private boolean onceLocation = false;

    public AMapLocationService(Context context, String pluginKey, EventChannel.EventSink eventSink) {
        mContext = context;
        mPluginKey = pluginKey;
        mEventSink = eventSink;
        // 优先使用GPS定位，提高定位精度
        locationOption.setGpsFirst(true);
        try {
            if (null == locationClient) {
                locationClient = new AMapLocationClient(context);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    /**
     * 开始定位
     */
    public void startLocation() {
        try {
            if (null == locationClient) {
                locationClient = new AMapLocationClient(mContext);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        if (null != locationOption) {
            locationClient.setLocationOption(locationOption);
            locationClient.setLocationListener(this);
            locationClient.startLocation();
        }
    }

    /**
     * 停止定位
     */
    public void stopLocation() {
        if (null != locationClient) {
            locationClient.stopLocation();
            locationClient.onDestroy();
            locationClient = null;
        }
    }

    /**
     * 销毁定位
     */
    public void destroy() {
        if(null != locationClient) {
            locationClient.onDestroy();
            locationClient = null;
        }
    }

    /**
     * 定位回调
     */
    @Override
    public void onLocationChanged(AMapLocation location) {
        if (null == mEventSink) return;
        // 连续定位时丢弃精度 >50m 的中间结果，等更精确的回调；
        // 单次定位只回调一次，室内/WiFi 定位精度常 >50m，丢掉就等于「定位失败」。
        if (!onceLocation
                && null != location
                && location.getErrorCode() == AMapLocation.LOCATION_SUCCESS
                && location.getAccuracy() > 50) {
            return;
        }
        Map<String, Object> result = LocationUtil.buildLocationResultMap(location);
        result.put("pluginKey", mPluginKey);
        mEventSink.success(result);
    }

    /**
     * 设置定位参数
     */
    public void setLocationOption(Integer locationInterval,Boolean sensorEnable,Boolean needAddress,Integer geoLanguage,Boolean onceLocation,Integer locationMode) {
        if (null == locationOption) locationOption = new AMapLocationClientOption();
        if (null != locationInterval) locationOption.setInterval(locationInterval.longValue());
        if (null != sensorEnable) locationOption.setSensorEnable(sensorEnable);
        if (null != needAddress) locationOption.setNeedAddress(needAddress);
        if (null != geoLanguage) locationOption.setGeoLanguage(AMapLocationClientOption.GeoLanguage.values()[geoLanguage]);
        if (null != onceLocation) {
            this.onceLocation = onceLocation;
            locationOption.setOnceLocation(onceLocation);
        }
        if (null != locationMode) locationOption.setLocationMode(AMapLocationClientOption.AMapLocationMode.values()[locationMode]);
        if (null != locationClient) locationClient.setLocationOption(locationOption);
    }

}
