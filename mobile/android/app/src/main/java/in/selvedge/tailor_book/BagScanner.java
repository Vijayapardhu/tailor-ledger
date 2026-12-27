package in.selvedge.tailor_book;

import android.app.Activity;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.Uri;
import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.text.Text;
import com.google.mlkit.vision.text.TextRecognition;
import com.google.mlkit.vision.text.latin.TextRecognizerOptions;
import io.flutter.plugin.common.MethodChannel.Result;
import java.io.File;
import java.util.Arrays;

final class BagScanner {
    private final Activity activity;
    BagScanner(Activity activity) { this.activity=activity; }

    private CoverFeatures estimate(String path) throws Exception {
        BitmapFactory.Options opts = new BitmapFactory.Options();
        opts.inJustDecodeBounds=true;
        BitmapFactory.decodeFile(path,opts);
        opts.inJustDecodeBounds=false;
        opts.inSampleSize=1;
        while (Math.max(opts.outWidth,opts.outHeight)/opts.inSampleSize>768) opts.inSampleSize*=2;
        Bitmap original=BitmapFactory.decodeFile(path,opts);
        if (original==null) throw new java.io.IOException("Unreadable photo");
        int w=original.getWidth(), h=original.getHeight();
        float scale=Math.min(1f,384f/Math.max(w,h));
        w=Math.max(1,Math.round(w*scale));
        h=Math.max(1,Math.round(h*scale));
        Bitmap small=Bitmap.createScaledBitmap(original,w,h,true);
        if (original!=small) original.recycle();
        int[] pixels=new int[w*h];
        small.getPixels(pixels,0,w,0,0,w,h);
        small.recycle();
        return new CoverFeatures(pixels,w,h);
    }

    // OCR is optional evidence. Never turn it into the spoken description here.
    private String[] candidate(Text text) {
        String best="";
        int area=0;
        StringBuilder lines=new StringBuilder();
        for (Text.TextBlock block:text.getTextBlocks()) for (Text.Line line:block.getLines()) {
            var box=line.getBoundingBox();
            String s=line.getText().replace("®","").replace("™","").trim();
            if (line.getConfidence()>=.70f) lines.append(s).append("\n");
            if (box==null || line.getConfidence()<.75f || s.length()>36 ||
                    !s.matches("[A-Za-z0-9][A-Za-z0-9 &.'-]{1,35}")) continue;
            if (s.replace(" ","").equalsIgnoreCase("shoppingmall")) continue;
            if (s.matches("[A-Za-z]( [A-Za-z]){2,}")) s=s.replace(" ","");
            int size=box.height();
            if (size>area) {area=size; best=s;}
        }
        return new String[]{best,lines.toString()};
    }

    void scan(String path,Result result) throws Exception {
        CoverFeatures f=estimate(path);
        try {
            InputImage image=InputImage.fromFilePath(activity,Uri.fromFile(new File(path)));
            var reader=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS);
            reader.process(image).addOnCompleteListener(task->{
                String[] letters=task.isSuccessful()?candidate(task.getResult()):new String[]{"",""};
                reader.close();
                result.success(Arrays.asList(f.colour,letters[0],f.pattern,letters[1]));
            });
        } catch (Exception unavailable) {
            activity.runOnUiThread(()->result.success(Arrays.asList(f.colour,"",f.pattern,"")));
        }
    }
}
