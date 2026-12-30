package com.waleedahmed.lifelink;

import android.app.*;
import android.content.*;
import android.net.Uri;
import android.os.Build;

public class Reminder extends BroadcastReceiver {
    private static final String CHANNEL="lifelink_updates";
    static boolean post(Context context,String kind) {
        NotificationManager manager=context.getSystemService(NotificationManager.class);
        if(!manager.areNotificationsEnabled())return false;
        Notification.Builder builder;
        if(Build.VERSION.SDK_INT>=26) {
            manager.createNotificationChannel(new NotificationChannel(CHANNEL,"LifeLink updates",NotificationManager.IMPORTANCE_HIGH));
            if(manager.getNotificationChannel(CHANNEL).getImportance()==NotificationManager.IMPORTANCE_NONE)return false;
            builder=new Notification.Builder(context,CHANNEL);
        } else builder=new Notification.Builder(context).setDefaults(Notification.DEFAULT_ALL).setPriority(Notification.PRIORITY_HIGH);
        String text="Open LifeLink to check your latest update.";
        if("timer".equals(kind))text="Time to check in. Open Personal safety.";
        if("offer".equals(kind))text="New demo request. Check the responder dashboard.";
        if("status".equals(kind))text="Your demo request has an update. Open SOS.";
        if("test".equals(kind))text="Test notification received on this phone.";
        PendingIntent tap=PendingIntent.getActivity(context,0,new Intent(context,MainActivity.class)
           .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP),PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        try{
            manager.notify("timer".equals(kind)?10:11,builder.setContentTitle("LifeLink").setContentText(text)
                .setSmallIcon(android.R.drawable.ic_dialog_info).setContentIntent(tap).setAutoCancel(true)
                .setVisibility(Notification.VISIBILITY_PRIVATE).build());
            return true;
        }catch(SecurityException e){return false;}
    }
    static void set(Context c,String uid,long time){
        Intent i=new Intent(c,Reminder.class).setData(Uri.fromParts("lifelink",uid,null));
        PendingIntent p=PendingIntent.getBroadcast(c,1,i,PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT);
        AlarmManager scheduler=c.getSystemService(AlarmManager.class);
        scheduler.cancel(p);
        c.getSystemService(NotificationManager.class).cancel(10);
        if(time>System.currentTimeMillis())scheduler.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,time,p);
    }
    @Override public void onReceive(Context context, Intent intent) {post(context,"timer");}
}
