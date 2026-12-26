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
import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.text.TextRecognition;
import com.google.mlkit.vision.text.latin.TextRecognizerOptions;

public class MainActivity extends FlutterActivity {
    private TextToSpeech tts;
    private SpeechRecognizer recognizer;
    private MediaRecorder recorder;
    private MediaPlayer player;
    private File clip;
    private boolean ready;
    private Result pending, permission, listening;

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        tts=new TextToSpeech(this,status->{
            if(status!=TextToSpeech.SUCCESS || tts.getVoices()==null)return;
            for(Voice voice:tts.getVoices()){
                if("te".equals(voice.getLocale().getLanguage())&&!voice.isNetworkConnectionRequired()){
                    ready=tts.setVoice(voice)==TextToSpeech.SUCCESS;
                    break;
                }
            }
        });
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
                            permission=r;
                            requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},802);
                        }break;
                    case "listen": silence();listen(r);break;
                    case "stop": silence();r.success(null);break;
                    case "speaking":
                        r.success((tts!=null&&tts.isSpeaking())||(player!=null&&player.isPlaying()));break;
                    case "speak":
                        silence();
                        r.success(ready&&tts.speak((String)call.arguments,TextToSpeech.QUEUE_FLUSH,null,"order")==TextToSpeech.SUCCESS);break;
                    case "play":
                        silence();
                        File audio=new File(getCacheDir(),"reply.wav");
                        try(FileOutputStream stream=new FileOutputStream(audio)){stream.write((byte[])call.arguments);}
                        player=new MediaPlayer();player.setDataSource(audio.getPath());player.prepare();player.start();audio.delete();
                        r.success(null);break;
                    case "start":
                        silence();
                        clip=new File(getCacheDir(),"voice.m4a");
                        recorder=new MediaRecorder();
                        recorder.setAudioSource(MediaRecorder.AudioSource.MIC);
                        recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4);
                        recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);
                        recorder.setAudioSamplingRate(16000);
                        recorder.setAudioEncodingBitRate(64000);
                        recorder.setMaxDuration(30000);
                        recorder.setOutputFile(clip.getPath());
                        recorder.prepare();recorder.start();r.success(null);break;
                    case "finish":
                        try{recorder.stop();r.success(clip.getPath());}
                        finally{releaseMic();}break;
                    case "scan": scan((String)call.arguments,r);break;
                    default:r.notImplemented();
                }
            }catch(Exception ex){
                releaseMic();
                r.error("device","ఈ సదుపాయం అందుబాటులో లేదు",null);
            }
        });
    }
    private void releaseMic(){
        if(recorder!=null){recorder.release();recorder=null;}
    }
    private void silence(){
        if(player!=null){player.release();player=null;}
        if(tts!=null)tts.stop();
    }
    @Override protected void onStop(){
        silence();releaseMic();super.onStop();
    }
    @Override protected void onDestroy(){
        if(recognizer!=null)recognizer.destroy();
        if(tts!=null)tts.shutdown();
        super.onDestroy();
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
        if(code!=801||pending==null)return;
        Result r=pending;pending=null;
        if(result!=RESULT_OK||intent==null||intent.getData()==null){r.success(null);return;}
        try(Cursor c=getContentResolver().query(intent.getData(),new String[]{Phone.DISPLAY_NAME,Phone.NUMBER},null,null,null)){
            if(c!=null&&c.moveToFirst()){
                r.success(Arrays.asList(c.getString(0),c.getString(1)));
            }else r.success(null);
        }catch(Exception e){r.error("contact","నంబర్ టైప్ చేయండి",null);}
    }

    private void listen(Result r){
        if(Build.VERSION.SDK_INT<31||!SpeechRecognizer.isOnDeviceRecognitionAvailable(this)){
            r.error("speech","ఫోన్‌లో తెలుగు గుర్తింపు లేదు. టైప్ చేయండి లేదా Sarvam ఎంచుకోండి",null);return;
        }
        if(recognizer!=null)recognizer.destroy();
        recognizer=SpeechRecognizer.createOnDeviceSpeechRecognizer(this);
        listening=r;
        recognizer.setRecognitionListener(new RecognitionListener(){
            public void onError(int code){
                if(listening==r){listening=null;r.error("speech","తెలుగు వినిపించలేదు. మళ్ళీ చెప్పండి లేదా టైప్ చేయండి",null);}
            }
            public void onResults(Bundle data){
                ArrayList<String> list=data.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
                if(list==null||list.isEmpty()){onError(0);return;}
                if(listening==r){listening=null;r.success(list.get(0));}
            }
            public void onReadyForSpeech(Bundle params){}
            public void onBeginningOfSpeech(){}
            public void onRmsChanged(float db){}
            public void onBufferReceived(byte[] bytes){}
            public void onEndOfSpeech(){}
            public void onPartialResults(Bundle results){}
            public void onEvent(int type,Bundle params){}
        });
        recognizer.startListening(new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE,"te-IN")
            .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE,true)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM));
        new Handler(Looper.getMainLooper()).postDelayed(()->{
            if(listening==r){listening=null;recognizer.cancel();r.error("timeout","మళ్ళీ ప్రయత్నించండి",null);}
        },20000);
    }

    private String colour(Bitmap b){
        Map<String,Integer> counts=new HashMap<>();
        float[] hsv=new float[3];
        int samples=0;
        for(int i=20;i<80;i+=2)for(int j=20;j<80;j+=2){
            Color.colorToHSV(b.getPixel(i*b.getWidth()/100,j*b.getHeight()/100),hsv);
            float h=hsv[0],s=hsv[1],v=hsv[2];
            String name=v<.19?"నలుపు":s<.14?(v>.8?"తెలుపు":"బూడిద"):
                (h>317||h<12)&&v>.65&&s<.67?"గులాబీ":
                h<14||h>=350?"ఎరుపు":h<43?(v<.67?"గోధుమ":"నారింజ"):
                h<69?"పసుపు":h<166?"ఆకుపచ్చ":h<193?"ఆకాశ నీలం":
                h<258?"నీలం":h<315?"ఊదా":"గులాబీ";
            counts.put(name,counts.getOrDefault(name,0)+1);samples++;
        }
        Map.Entry<String,Integer> first=Collections.max(counts.entrySet(),Map.Entry.comparingByValue());
        if(first.getValue()>samples*.40){
            for(Map.Entry<String,Integer> item:counts.entrySet()){
                if(!item.getKey().equals(first.getKey())&&first.getValue()-item.getValue()<samples*.10)return "";
            }
            return first.getKey();
        }
        return "";
    }
    private void scan(String path,Result result)throws Exception{
        InputImage image=InputImage.fromFilePath(this,android.net.Uri.fromFile(new File(path)));
        BitmapFactory.Options opts=new BitmapFactory.Options();opts.inSampleSize=4;
        Bitmap bitmap=BitmapFactory.decodeFile(path,opts);
        String shade=bitmap==null?"":colour(bitmap);
        if(bitmap!=null)bitmap.recycle();
        var reader=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS);
        reader.process(image).addOnCompleteListener(task->{
            String text=task.isSuccessful()?task.getResult().getText():"";
            reader.close();result.success(Arrays.asList(shade,text));
        });
    }
}
