package com.amen.scmcity;

import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.os.Handler;
import android.os.HandlerThread;
import java.util.concurrent.atomic.AtomicInteger;

/** A single Android decoder. Only the worker looper owns the MediaPlayer. */
public final class CityTuner {
    private static final Handler worker;
    private static final AtomicInteger generation = new AtomicInteger();
    private static MediaPlayer player;
    private static volatile int state; // 0 off, 1 loading, 2 playing, 3 error
    private static volatile float level = .65f;
    static {
        HandlerThread thread = new HandlerThread("SCM-radio");
        thread.start();
        worker = new Handler(thread.getLooper());
    }
    private CityTuner() {}
    public static int status() { return state; }
    public static void volume(int percent) {
        level = Math.min(100, Math.max(0, percent)) / 100f;
        worker.post(() -> {
            if (player != null && state == 2) player.setVolume(level, level);
        });
    }
    private static void dispose() {
        MediaPlayer old = player;
        player = null;
        if (old != null) old.release();
    }
    private static void fail(int id) {
        if (generation.get() != id) return;
        state = 3;
        dispose();
    }
    public static void silence() {
        generation.incrementAndGet();
        state = 0;
        worker.post(CityTuner::dispose);
    }
    public static void tune(String source) {
        int id = generation.incrementAndGet();
        state = 1;
        worker.post(() -> {
            if (id != generation.get()) return;
            dispose();
            try {
                MediaPlayer p = new MediaPlayer();
                player = p;
                p.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build());
                p.setOnPreparedListener(mp -> {
                    if (mp != player || id != generation.get()) return;
                    try {
                        mp.setVolume(level, level);
                        mp.start();
                        state = 2;
                    } catch (IllegalStateException e) { fail(id); }
                });
                p.setOnErrorListener((mp, what, extra) -> {
                    if (mp == player) fail(id);
                    return true;
                });
                p.setOnCompletionListener(mp -> { if (mp == player) fail(id); });
                p.setDataSource(source);
                p.prepareAsync();
                worker.postDelayed(() -> {
                    if (player == p && state == 1) fail(id);
                }, 18000);
            } catch (Exception e) { fail(id); }
        });
    }
}
