package com.m10s.rootmode;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;

import java.io.BufferedReader;
import java.io.InputStreamReader;

public class MainActivity extends Activity {
    TextView status, info;
    Button btnRoot, btnSystem;

    public static String run(String cmd) {
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"/system/bin/sh", "-c", cmd});
            BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()));
            StringBuilder sb = new StringBuilder();
            String l;
            while ((l = r.readLine()) != null) sb.append(l).append('\n');
            p.waitFor();
            return sb.toString().trim();
        } catch (Exception e) {
            return "";
        }
    }

    /** returns output containing "uid=0" when Magisk is active & granted, else the last error text */
    public static String rootCheck() {
        String out = run("su -c id 2>&1");
        if (out.contains("uid=0")) return out;
        out = run("/debug_ramdisk/su -c id 2>&1");
        if (out.contains("uid=0")) return out;
        String v = run("magisk -v 2>&1");
        if (v.contains("MAGISK")) return "magisk:" + v;
        return "su:" + out + " | magisk:" + v;
    }

    public static String magiskVersion() {
        return run("su -c /debug_ramdisk/magisk -v 2>&1 || su -c magisk -v 2>&1 || /debug_ramdisk/magisk -v 2>&1 || true");
    }

    void refresh() {
        status.setText("Checking...");
        status.setTextColor(0xFFFFFFFF);
        new Thread(new Runnable() {
            public void run() {
                final String chk = rootCheck();
                final boolean on = chk.contains("uid=0") || chk.startsWith("magisk:");
                final String ver = on ? magiskVersion() : "";
                runOnUiThread(new Runnable() {
                    public void run() {
                        if (on) {
                            status.setText("ROOT: ACTIVE");
                            status.setTextColor(0xFF2ECC71);
                            info.setText("Magisk " + ver + "\nModules active: AdBlock hosts, GMS Doze, LSPosed/Firefds, IO tuning.\n\nA plain reboot turns root OFF. This button restarts through the Magisk recovery path, so root and modules come back.");
                        } else {
                            status.setText("ROOT: OFF");
                            status.setTextColor(0xFFFF5252);
                            info.setText("Normal boot: Magisk and modules are OFF.\n\nTO GET ROOT:\n1. Power off the phone.\n2. Hold VOL UP + POWER together.\n3. Release both when the SAMSUNG logo appears.\n\nRoot + modules will be active.\n\n[debug] " + chk);
                        }
                        btnRoot.setEnabled(on);
                        btnSystem.setEnabled(on);
                        RootWidget.updateAll(getApplicationContext());
                    }
                });
            }
        }).start();
    }

    void confirm(final String title, final String msg, final String cmd) {
        new AlertDialog.Builder(this)
            .setTitle(title)
            .setMessage(msg)
            .setPositiveButton("REBOOT", new DialogInterface.OnClickListener() {
                public void onClick(DialogInterface d, int w) {
                    new Thread(new Runnable() {
                        public void run() { MainActivity.run("su -c '" + cmd + "' 2>&1"); }
                    }).start();
                }
            })
            .setNegativeButton("Cancel", null)
            .show();
    }

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        setContentView(R.layout.activity_main);
        status = (TextView) findViewById(R.id.status);
        info = (TextView) findViewById(R.id.info);
        btnRoot = (Button) findViewById(R.id.btn_root);
        btnSystem = (Button) findViewById(R.id.btn_system);

        btnRoot.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                confirm("Reboot to ROOT mode?",
                    "The phone restarts through the Magisk recovery path and comes back with root + all modules active.",
                    "reboot recovery");
            }
        });
        btnSystem.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                confirm("Normal reboot?",
                    "After a normal reboot root and modules are OFF until you start with VOL UP + POWER.",
                    "reboot");
            }
        });
    }

    @Override
    protected void onResume() {
        super.onResume();
        refresh();
    }
}
