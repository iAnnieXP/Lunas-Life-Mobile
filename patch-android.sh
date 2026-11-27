#!/usr/bin/env bash
# Ajusta o projeto Android gerado: tela deitada, tela cheia, icones, nome.
set -e
A=android/app/src/main
MANIFEST=$A/AndroidManifest.xml

# 1) Sempre deitado (landscape)
sed -i 's#<activity#<activity android:screenOrientation="sensorLandscape"#' "$MANIFEST"
# 2) Tela nao apaga e usa hardware acelerado
sed -i 's#<application#<application android:hardwareAccelerated="true"#' "$MANIFEST"

# 3) Tela cheia imersiva (esconde barras do sistema)
JAVA=$(find $A/java -name MainActivity.java)
PKG=$(grep -m1 '^package' "$JAVA" | sed 's/package \(.*\);/\1/')
cat > "$JAVA" <<JEOF
package $PKG;

import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        immersive();
    }
    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) immersive();
    }
    private void immersive() {
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        WindowInsetsControllerCompat c = WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        if (c != null) {
            c.hide(WindowInsetsCompat.Type.systemBars());
            c.setSystemBarsBehavior(WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        }
    }
}
JEOF

# 4) Icones (todas as densidades) a partir de icon.png
python3 - <<'PY'
from PIL import Image
import os
src = Image.open('icon.png').convert('RGBA')
sizes = {'mdpi':48,'hdpi':72,'xhdpi':96,'xxhdpi':144,'xxxhdpi':192}
for d,s in sizes.items():
    p = f'android/app/src/main/res/mipmap-{d}'
    os.makedirs(p, exist_ok=True)
    im = src.resize((s,s), Image.LANCZOS)
    for n in ('ic_launcher.png','ic_launcher_round.png'):
        im.save(f'{p}/{n}')
    # foreground adaptativo (icone com margem de seguranca)
    fg = Image.new('RGBA',(s,s),(0,0,0,0)); k=int(s*0.66)
    fg.paste(src.resize((k,k), Image.LANCZOS), ((s-k)//2,(s-k)//2))
    fg.save(f'{p}/ic_launcher_foreground.png')
# remove os icones adaptativos em xml para valerem os PNGs acima
import glob
for f in glob.glob('android/app/src/main/res/mipmap-anydpi-v26/*.xml'):
    os.remove(f)
PY
echo "patch ok"
