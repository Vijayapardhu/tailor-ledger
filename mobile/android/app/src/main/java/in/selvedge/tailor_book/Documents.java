package in.selvedge.tailor_book;

import android.app.Activity;
import android.content.Intent;
import io.flutter.plugin.common.MethodChannel.Result;
import java.io.*;
import java.util.concurrent.ExecutorService;

final class Documents {
    private final Activity activity;
    private final ExecutorService io;
    private Result pending;
    private static final int EXPORT = 831, IMPORT = 832;
    Documents(Activity activity, ExecutorService io) {
        this.activity = activity;
        this.io = io;
    }
    void choose(String method, Result callback) {
        if (pending != null) throw new IllegalStateException();
        boolean export = method.equals("export");
        Intent intent = new Intent(export ? Intent.ACTION_CREATE_DOCUMENT : Intent.ACTION_OPEN_DOCUMENT);
        intent.setType("application/json").addCategory(Intent.CATEGORY_OPENABLE);
        intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true);
        if (export) intent.putExtra(Intent.EXTRA_TITLE, "kuttu-backup.json");
        activity.startActivityForResult(intent, export ? EXPORT : IMPORT);
        pending = callback;
    }
    boolean result(int code, int status, Intent data) {
        if (code != EXPORT && code != IMPORT) return false;
        Result callback = pending;
        pending = null;
        if (callback == null) return true;
        if (status != Activity.RESULT_OK || data == null || data.getData() == null) {
            callback.success(false);
            return true;
        }
        io.execute(() -> {
            File temp = new File(activity.getNoBackupFilesDir(),"transfer.tmp");
            try (InputStream input = code == EXPORT ? new FileInputStream(temp) :
                        activity.getContentResolver().openInputStream(data.getData());
                 OutputStream output = code == IMPORT ? new FileOutputStream(temp) :
                        activity.getContentResolver().openOutputStream(data.getData(),"wt")) {
                byte[] buffer = new byte[65536];
                int length, total = 0;
                while ((length = input.read(buffer)) != -1) {
                    total += length;
                    if (total > 48 * 1024 * 1024) throw new IOException();
                    output.write(buffer,0,length);
                }
                output.flush();
            } catch (Exception e) {
                activity.runOnUiThread(() -> callback.error("backup","File unavailable",null));
                return;
            }
            activity.runOnUiThread(() -> callback.success(true));
        });
        return true;
    }
}
