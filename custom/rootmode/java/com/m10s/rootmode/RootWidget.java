package com.m10s.rootmode;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;

public class RootWidget extends AppWidgetProvider {

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        updateAll(c);
    }

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        updateAll(c);
    }

    public static void updateAll(final Context context) {
        final Context ctx = context.getApplicationContext();
        new Thread(new Runnable() {
            public void run() {
                String chk = MainActivity.rootCheck();
                boolean on = chk.contains("uid=0") || chk.startsWith("magisk:");
                AppWidgetManager m = AppWidgetManager.getInstance(ctx);
                ComponentName cn = new ComponentName(ctx, RootWidget.class);
                int[] ids = m.getAppWidgetIds(cn);
                for (int id : ids) {
                    RemoteViews rv = new RemoteViews(ctx.getPackageName(), R.layout.widget_rootmode);
                    rv.setTextViewText(R.id.w_status, on ? "ROOT: ON" : "ROOT: OFF");
                    rv.setTextColor(R.id.w_status, on ? 0xFF2ECC71 : 0xFFFF5252);
                    rv.setTextViewText(R.id.w_sub, on ? "Magisk + modules active \u00b7 tap" : "Normal boot \u00b7 tap for how to enable");
                    Intent i = new Intent(ctx, MainActivity.class);
                    i.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    PendingIntent pi = PendingIntent.getActivity(ctx, 0, i,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
                    rv.setOnClickPendingIntent(R.id.w_root, pi);
                    m.updateAppWidget(id, rv);
                }
            }
        }).start();
    }
}
