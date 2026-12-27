package in.selvedge.tailor_book;

import android.Manifest;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.graphics.*;
import android.media.*;
import android.os.*;
import android.provider.ContactsContract;
import android.provider.ContactsContract.CommonDataKinds.Phone;
import android.speech.*;
import android.speech.tts.*;
import java.io.*;
import java.util.*;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.Result;

public class MainActivity extends FlutterActivity {
    private Result pending,permission;
    private PhoneAudio audio;
    private PhoneSpeech speech;
    private Documents documents;
    private final java.util.concurrent.ExecutorService io=java.util.concurrent.Executors.newSingleThreadExecutor();
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        audio=new PhoneAudio(this);
        speech=new PhoneSpeech(this);
        documents=new Documents(this,io);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"book").setMethodCallHandler((call,r)->{
            try {
                switch(call.method){
                    case "dir": r.success(getNoBackupFilesDir().getAbsolutePath());break;
                    case "contact":
                        if(pending!=null)throw new IllegalStateException();
                        startActivityForResult(new Intent(Intent.ACTION_PICK).setType(Phone.CONTENT_TYPE),801);
                        pending=r; break;
                    case "insert":
                        Intent edit=new Intent(Intent.ACTION_INSERT).setType(ContactsContract.RawContacts.CONTENT_TYPE);
                        edit.putExtra(ContactsContract.Intents.Insert.NAME,(String)call.argument("name"));
                        edit.putExtra(ContactsContract.Intents.Insert.PHONE,(String)call.argument("phone"));
                        edit.putExtra("finishActivityOnSaveCompleted",true);
                        startActivity(edit);r.success(null);break;
                    case "permission":
                        if(checkSelfPermission(Manifest.permission.RECORD_AUDIO)==PackageManager.PERMISSION_GRANTED)r.success(true);
                        else {
                            if(permission!=null)throw new IllegalStateException();
                            permission=r;
                            requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},802);
                        }break;
                    case "endListening": speech.finish(Boolean.TRUE.equals(call.arguments));r.success(null);break;
                    case "listen": speech.listen(r,(String)call.arguments);break;
                    case "scan":
                        io.execute(()->{
                          try{new BagScanner(this).scan((String)call.arguments,r);}
                          catch(Exception error){runOnUiThread(()->r.error("scan","Image unavailable",null));}
                        });break;
                    case "export":case "import":documents.choose(call.method,r);break;
                    case "settings":
                        startActivity(new Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,android.net.Uri.parse("package:"+getPackageName())));
                        r.success(null);break;
                    default:audio.handle(call,r);
                }
            }catch(Exception ex){
                r.error("device","Device feature unavailable",null);
            }
        });
    }
    @Override protected void onStop(){
        if(audio!=null)audio.stop();
        if(speech!=null)speech.cancel();
        super.onStop();
    }
    @Override protected void onDestroy(){
        if(audio!=null)audio.destroy();
        io.shutdown();super.onDestroy();
    }
    @Override public void onRequestPermissionsResult(int code,String[] permissions,int[] grants){
        super.onRequestPermissionsResult(code,permissions,grants);
        if(code==802&&permission!=null){
            permission.success(grants.length>0&&grants[0]==PackageManager.PERMISSION_GRANTED);
            permission=null;
        }
    }
    @Override protected void onActivityResult(int code,int result,Intent intent){
        super.onActivityResult(code,result,intent);
        if(documents!=null&&documents.result(code,result,intent))return;
        if(code!=801||pending==null)return;
        Result r=pending;pending=null;
        if(result!=RESULT_OK||intent==null||intent.getData()==null){r.success(null);return;}
        try(Cursor c=getContentResolver().query(intent.getData(),new String[]{Phone.DISPLAY_NAME,Phone.NUMBER},null,null,null)){
            if(c!=null&&c.moveToFirst()){
                r.success(Arrays.asList(c.getString(0),c.getString(1)));
            }else r.success(null);
        }catch(Exception e){r.error("contact","నంబర్ టైప్ చేయండి",null);}
    }

}
