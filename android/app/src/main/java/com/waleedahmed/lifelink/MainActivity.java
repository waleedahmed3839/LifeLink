package com.waleedahmed.lifelink;

import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.os.Build;
import android.util.Base64;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import com.google.firebase.messaging.FirebaseMessaging;

public class MainActivity extends FlutterActivity {
    private MethodChannel.Result authResult, permissionResult;
    private static final int LOCK = 7001, PERMISSION = 7002;

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"lifelink/device")
          .setMethodCallHandler((call, r) -> {
            try {
                String uid = call.argument("uid");
                String kind = call.argument("kind");
                switch(call.method) {
                  case "authenticate":
                    KeyguardManager km = getSystemService(KeyguardManager.class);
                    if (!km.isDeviceSecure() || authResult != null) {r.success(false);return;}
                    Intent prompt = km.createConfirmDeviceCredentialIntent("LifeLink","Unlock Medical ID and QR");
                    if (prompt == null) {r.success(false);return;}
                    authResult=r;
                    startActivityForResult(prompt,LOCK); return;
                  case "permission":
                    if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission("android.permission.POST_NOTIFICATIONS") != PackageManager.PERMISSION_GRANTED) {
                        if(permissionResult!=null){r.success(false);return;}
                        permissionResult=r;
                        requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"},PERMISSION);
                    } else {r.success(getSystemService(NotificationManager.class).areNotificationsEnabled());}
                    return;
                  case "notify":
                    r.success(Reminder.post(this,kind));return;
                  case "schedule":
                    Number time=call.argument("time");
                    Reminder.set(this,uid,time.longValue());r.success(true);return;
                  case "cancel":
                    Reminder.set(this,uid,0);r.success(true);return;
                  case "token":
                    FirebaseMessaging.getInstance().getToken().addOnCompleteListener(task -> {
                      if(task.isSuccessful()) r.success(task.getResult());
                      else r.error("unavailable","Token unavailable",null);
                    });return;
                  case "enablePush":
                    getSharedPreferences("delivery",0).edit().putString("uid",uid).apply();
                    r.success(true);return;
                  case "disablePush":
                    getSharedPreferences("delivery",0).edit().remove("uid").apply();
                    r.success(true);return;
                  case "readCard":case "writeCard":case "removeCard":
                    r.success(card(call.method,uid,call.argument("value")));return;
                  default:r.notImplemented();
                }
            } catch(Exception ex){
                if("authenticate".equals(call.method))authResult=null;
                if("permission".equals(call.method))permissionResult=null;
                r.error("device_error","Could not complete this device action",null);
            }
          });
    }
    @Override protected void onActivityResult(int code, int result, Intent data) {
        if(code==LOCK && authResult!=null){MethodChannel.Result r=authResult;authResult=null;r.success(result==RESULT_OK);return;}
        super.onActivityResult(code,result,data);
    }
    @Override public void onRequestPermissionsResult(int code,String[] permissions,int[] results) {
        if(code==PERMISSION && permissionResult!=null){
            MethodChannel.Result r=permissionResult;permissionResult=null;
            r.success(results.length>0 && results[0]==PackageManager.PERMISSION_GRANTED);
            return;
        }
        super.onRequestPermissionsResult(code,permissions,results);
    }
    private Object card(String method,String uid,String value) throws Exception {
        if(uid==null || uid.isEmpty()) throw new IllegalArgumentException();
        SharedPreferences store=getSharedPreferences("cards",MODE_PRIVATE);
        String alias="ll.medical."+uid;
        KeyStore keys=KeyStore.getInstance("AndroidKeyStore");keys.load(null);
        if(method.equals("removeCard")){
            if(!store.edit().remove(uid).commit())return false;
            if(keys.containsAlias(alias))keys.deleteEntry(alias);
            return true;
        }
        boolean writing=method.equals("writeCard");
        String stored=store.getString(uid,null);
        if(!writing && stored==null)return null;
        if(!keys.containsAlias(alias) && writing){
            KeyGenerator gen=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore");
            gen.init(new KeyGenParameterSpec.Builder(alias,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
               .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
            gen.generateKey();
        }
        SecretKey key=(SecretKey)keys.getKey(alias,null);
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        if(writing){
            cipher.init(Cipher.ENCRYPT_MODE,key);
            cipher.updateAAD(uid.getBytes(StandardCharsets.UTF_8));
            byte[] iv=cipher.getIV(), encrypted=cipher.doFinal(value.getBytes(StandardCharsets.UTF_8));
            String record=Base64.encodeToString(iv,Base64.NO_WRAP)+"."+Base64.encodeToString(encrypted,Base64.NO_WRAP);
            return store.edit().putString(uid,record).commit();
        }
        String[] parts=stored.split("\\.");
        cipher.init(Cipher.DECRYPT_MODE,key,new GCMParameterSpec(128,Base64.decode(parts[0],Base64.NO_WRAP)));
        cipher.updateAAD(uid.getBytes(StandardCharsets.UTF_8));
        return new String(cipher.doFinal(Base64.decode(parts[1],Base64.NO_WRAP)),StandardCharsets.UTF_8);
    }
}
