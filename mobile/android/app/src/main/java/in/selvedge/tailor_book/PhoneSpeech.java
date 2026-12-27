package in.selvedge.tailor_book;

import android.content.Intent;
import android.graphics.*;
import android.media.*;
import android.os.*;
import android.provider.ContactsContract;
import android.provider.ContactsContract.CommonDataKinds.Phone;
import android.speech.*;
import android.speech.tts.*;
import java.io.*;
import java.util.*;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.Result;

final class PhoneSpeech {
 private final android.app.Activity activity;
 private SpeechRecognizer recognizer;
 private Result listening;
 PhoneSpeech(android.app.Activity activity){this.activity=activity;}
 void cancel(){
    if(listening!=null){Result old=listening;listening=null;old.error("cancelled","Speech interrupted",null);}
    if(recognizer!=null){recognizer.destroy();recognizer=null;}
 }
    void finish(boolean keep){
        if(!keep) cancel();
        else if(listening!=null && recognizer!=null) recognizer.stopListening();
    }
    void listen(Result r,String locale){
        if(Build.VERSION.SDK_INT<31||!SpeechRecognizer.isOnDeviceRecognitionAvailable(activity)){
            r.error("speech","On-device speech unavailable",null);return;
        }
        cancel();
        recognizer=SpeechRecognizer.createOnDeviceSpeechRecognizer(activity);
        listening=r;
        recognizer.setRecognitionListener(new RecognitionListener(){
            public void onError(int code){
                if(listening==r){listening=null;r.error("speech","Recognition failed",null);}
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
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE,locale)
            .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE,true)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM));
        new Handler(Looper.getMainLooper()).postDelayed(()->{
            if(listening==r){listening=null;recognizer.cancel();r.error("timeout","Timeout",null);}
        },20000);
    }

}
