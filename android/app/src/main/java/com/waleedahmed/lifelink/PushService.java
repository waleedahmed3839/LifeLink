package com.waleedahmed.lifelink;

import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseUser;

public class PushService extends FirebaseMessagingService {
    @Override public void onMessageReceived(RemoteMessage msg) {
        FirebaseUser user=FirebaseAuth.getInstance().getCurrentUser();
        if(user==null || !user.getUid().equals(getSharedPreferences("delivery",0).getString("uid",null)))return;
        if(!user.getUid().equals(msg.getData().get("recipient")))return;
        Reminder.post(this,msg.getData().get("kind"));
    }
}
