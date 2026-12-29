#!/bin/zsh
set -e
SDK="$HOME/Library/Android/sdk"
BT="$SDK/build-tools/35.0.0"
AJ="$SDK/platforms/android-35/android.jar"
cd "${0:A:h}"
rm -rf build && mkdir -p build/gen build/classes build/dex
"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -o build/base.apk -I "$AJ" --manifest AndroidManifest.xml --java build/gen --min-sdk-version 29 --target-sdk-version 30 build/res.zip
javac -source 8 -target 8 -Xlint:-options -classpath "$AJ" -d build/classes $(find build/gen java -name '*.java')
"$BT/d8" --release --lib "$AJ" --min-api 29 --output build/dex $(find build/classes -name '*.class')
cp build/base.apk build/app.apk
(cd build/dex && zip -q ../app.apk classes.dex)
"$BT/zipalign" -f -p 4 build/app.apk build/aligned.apk
KS="$PWD/debug.keystore"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -alias key -storepass android -keypass android -dname "CN=RootMode" -keyalg RSA -keysize 2048 -validity 10000 >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:android --key-pass pass:android --out "$OLDPWD/rootmode.apk" build/aligned.apk
ls -la "$OLDPWD/rootmode.apk"
