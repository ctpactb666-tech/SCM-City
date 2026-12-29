package com.amen.tunertest;
import android.app.Instrumentation;
import android.app.Activity;
import android.os.Bundle;
import com.amen.scmcity.CityTuner;
import java.io.*;

// Runs only in the separate instrumentation APK. Never opens a station.
public final class RadioCheck extends Instrumentation {
    @Override public void onCreate(Bundle args) { super.onCreate(args); start(); }
    @Override public void onStart() {
        Bundle result = new Bundle();
        File file = new File(getTargetContext().getCacheDir(), "check.wav");
        try {
            // Eight seconds of silence.
            try (DataOutputStream out = new DataOutputStream(new FileOutputStream(file))) {
                out.writeBytes("RIFF");
                out.writeInt(Integer.reverseBytes(128036));
                out.writeBytes("WAVEfmt ");
                out.writeInt(Integer.reverseBytes(16));
                out.writeShort(256);
                out.writeShort(256);
                out.writeInt(Integer.reverseBytes(8000));
                out.writeInt(Integer.reverseBytes(16000));
                out.writeShort(512);
                out.writeShort(4096);
                out.writeBytes("data");
                out.writeInt(Integer.reverseBytes(128000));
                out.write(new byte[128000]);
            }
            CityTuner.volume(20);
            CityTuner.tune(file.getAbsolutePath());
            for(int i=0; i<150 && CityTuner.status()==1; i++) Thread.sleep(100);
            if(CityTuner.status()!=2) throw new IllegalStateException("start "+CityTuner.status());
            CityTuner.volume(40);
            CityTuner.silence();
            if(CityTuner.status()!=0) throw new IllegalStateException("stop");
            CityTuner.tune(file.getAbsolutePath()+".missing");
            for(int i=0; i<150 && CityTuner.status()==1; i++) Thread.sleep(100);
            if(CityTuner.status()!=3) throw new IllegalStateException("error");
            result.putString("result","PLAYER_OK");
        } catch(Throwable t) { result.putString("error", t.toString()); }
        finally { CityTuner.silence(); file.delete(); }
        finish(Activity.RESULT_OK,result);
    }
}
