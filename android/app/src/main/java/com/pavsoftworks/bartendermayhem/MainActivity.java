package com.pavsoftworks.bartendermayhem;

import android.app.Activity;
import android.os.Bundle;
import android.graphics.Color;
import android.view.View;
import android.graphics.Insets;
import android.widget.FrameLayout;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebResourceRequest;
import android.widget.Toast;

public class MainActivity extends Activity {
    private WebView web;
    private long lastBack = 0;
    @Override public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        web = new WebView(this);
        web.setBackgroundColor(Color.rgb(8, 11, 18));
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        web.getSettings().setAllowFileAccess(true);
        web.getSettings().setAllowContentAccess(false);
        web.getSettings().setMediaPlaybackRequiresUserGesture(true);
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                return !request.getUrl().toString().startsWith("file:///android_asset/");
            }
        });
        configureSafeContent();

        web.loadUrl("file:///android_asset/index.html");
    }
    private void configureSafeContent() {
        // Android 15+ enforces edge-to-edge for targetSdk 35. Use actual
        // system bar/cutout insets, including the gesture navigation area.
        getWindow().setStatusBarColor(Color.rgb(8, 11, 18));
        getWindow().setNavigationBarColor(Color.rgb(8, 11, 18));
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.rgb(8, 11, 18));
        root.addView(web, new FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            WindowInsetsController controller = getWindow().getInsetsController();
            if (controller != null) {
                controller.show(WindowInsets.Type.systemBars());
                controller.setSystemBarsAppearance(0,
                    WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS |
                    WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS);
            }
            root.setOnApplyWindowInsetsListener((view, windowInsets) -> {
                Insets insets = windowInsets.getInsetsIgnoringVisibility(
                    WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                view.setPadding(insets.left, insets.top, insets.right, insets.bottom);
                return WindowInsets.CONSUMED;
            });
        } else {
            // Earlier Android releases keep the standard system-bar fitted content.
            getWindow().getDecorView().setSystemUiVisibility(0);
            root.setFitsSystemWindows(true);
        }
        setContentView(root);
        root.requestApplyInsets();
    }
    @Override public void onBackPressed() {
        web.evaluateJavascript("(function(){if(typeof state==='undefined')return 'home';if(state==='playing'){pause();return 'handled'}if(state==='paused'||state==='result'){home();return 'handled'}if(!document.getElementById('modal').classList.contains('hidden')){closeModal();return 'handled'}return 'home'})()", value -> {
            if ("\"handled\"".equals(value)) return;
            long now = android.os.SystemClock.elapsedRealtime();
            if (now - lastBack < 2000) finish();
            else { lastBack = now; Toast.makeText(this, "Press back again to exit", Toast.LENGTH_SHORT).show(); }
        });
    }
    @Override protected void onPause() {
        super.onPause(); if(web!=null){web.evaluateJavascript("if(typeof state!=='undefined'&&state==='playing')pause()",null);web.onPause();}
    }
    @Override protected void onResume() { super.onResume(); if(web!=null)web.onResume(); }
    @Override protected void onDestroy() { if(web!=null){web.destroy();web=null;} super.onDestroy(); }
}
