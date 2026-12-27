package in.selvedge.tailor_book;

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

final class PhoneAudio {
 private final android.app.Activity activity;
 private TextToSpeech tts;
 private MediaRecorder recorder;
 private MediaPlayer player;
 private File clip;
 private boolean ready,preparing;
 PhoneAudio(android.app.Activity activity){
    this.activity=activity;
    tts=new TextToSpeech(activity,status->ready=status==TextToSpeech.SUCCESS);
 }
 void stop(){silence();releaseMic();}
 void destroy(){stop();tts.shutdown();}
 void handle(io.flutter.plugin.common.MethodCall call,Result r){
   try{
    switch(call.method){
    case "stop":silence();r.success(null);break;
                    case "speaking":
                        r.success((tts!=null&&tts.isSpeaking())||(player!=null&&(preparing||player.isPlaying())));break;
                    case "speak":
                        silence();
                        String locale=call.argument("locale");
                        boolean supported=false;
                        if(ready&&tts.getVoices()!=null){
                            for(Voice v:tts.getVoices()){
                                if(!v.isNetworkConnectionRequired()&&Locale.forLanguageTag(locale).getLanguage().equals(v.getLocale().getLanguage())&&tts.setVoice(v)==TextToSpeech.SUCCESS){supported=true;break;}
                            }
                        }
                        r.success(supported&&tts.speak((String)call.argument("text"),TextToSpeech.QUEUE_FLUSH,null,"order")==TextToSpeech.SUCCESS);break;
                    case "play":
                        silence();
                        File audio=new File(activity.getCacheDir(),"reply.wav");
                        try(FileOutputStream stream=new FileOutputStream(audio)){stream.write((byte[])call.arguments);}
                        player=new MediaPlayer();player.setDataSource(audio.getPath());preparing=true;player.setOnPreparedListener(mp->{preparing=false;mp.start();});player.setOnErrorListener((mp,w,e)->true);player.prepareAsync();audio.delete();
                        r.success(null);break;
                    case "peak": r.success(recorder.getMaxAmplitude());break;
                    case "start":
                        silence();releaseMic();
                        clip=new File(activity.getCacheDir(),"voice.m4a");
                        recorder=new MediaRecorder();
                        recorder.setAudioSource(MediaRecorder.AudioSource.MIC);
                        recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4);
                        recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);
                        recorder.setAudioSamplingRate(16000);
                        recorder.setAudioEncodingBitRate(64000);
                        recorder.setMaxDuration(26000);
                        recorder.setOutputFile(clip.getPath());
                        recorder.prepare();recorder.start();r.success(null);break;
                    case "finish":
                        try{recorder.stop();r.success(clip.getPath());clip=null;}
                        finally{releaseMic();}break;
    default:r.notImplemented();}
   }catch(Exception error){stop();r.error("audio","Audio unavailable",null);}
 }
    private void releaseMic(){
        if(clip!=null){clip.delete();clip=null;}
        if(recorder!=null){recorder.release();recorder=null;}
    }
    private void silence(){
        preparing=false;
        if(player!=null){player.release();player=null;}
        if(tts!=null)tts.stop();
    }
}
