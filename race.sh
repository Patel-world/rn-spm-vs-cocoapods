#!/usr/bin/env bash
# race.sh <spm|pods> <run>: create a fresh React Native app, then time setup, first build and rebuild.
set -euo pipefail
WAY=$1; RUN=$2; RN=0.89.1; CLI=21.1.2; ROOT=$PWD; OUT=$ROOT/out; mkdir -p "$OUT" work; cd work
now(){ python3 -c 'import time;print(time.time())'; }
timed(){ local name=$1; shift; local a b; a=$(now); "$@" > "$OUT/$name.log" 2>&1 || { tail -60 "$OUT/$name.log"; exit 1; }; b=$(now)
  python3 -c "import sys;print(f'{float(sys.argv[2])-float(sys.argv[1]):.1f}')" "$a" "$b" > "$OUT/$name.sec"; echo "$name: $(cat "$OUT/$name.sec")s"; }
export CI=1 NO_COLOR=1
# warm the npm cache first (not timed), so npm download speed does not decide the race
npx --yes @react-native-community/cli@$CLI init Warm --version $RN --skip-spm --install-pods false --skip-git-init > "$OUT/warm.log" 2>&1 || { tail -40 "$OUT/warm.log"; exit 1; }
rm -rf Warm
if [ "$WAY" = spm ]; then
  timed setup npx --yes @react-native-community/cli@$CLI init RaceApp --version $RN --skip-git-init
  P=(-project RaceApp.xcodeproj)
else
  timed setup npx --yes @react-native-community/cli@$CLI init RaceApp --version $RN --skip-git-init --skip-spm --install-pods true
  P=(-workspace RaceApp.xcworkspace)
fi
cd RaceApp/ios; ls -la | tee "$OUT/ios-files.txt"
if [ "$WAY" = pods ]; then test -d Pods; else test ! -d Pods; fi
SCHEME=RaceApp
B=(xcodebuild "${P[@]}" -scheme $SCHEME -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO -derivedDataPath "$ROOT/work/dd" -showBuildTimingSummary build)
timed first_build "${B[@]}"
echo "// one small change" >> RaceApp/AppDelegate.swift
timed rebuild "${B[@]}"
APP=$(find "$ROOT/work/dd/Build/Products" -maxdepth 2 -name RaceApp.app | head -1); test -n "$APP"
du -sk "$ROOT/work/RaceApp" | cut -f1 > "$OUT/project_kb.txt"
du -sk "$ROOT/work/RaceApp/node_modules" "$ROOT/work/RaceApp/ios" "$ROOT/work/dd" ~/Library/Caches/* ~/Library/Developer/Xcode/DerivedData 2>/dev/null | sort -rn | head -20 > "$OUT/sizes.txt" || true
{ sw_vers; xcodebuild -version; node -v; pod --version; sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize; } > "$OUT/machine.txt"
python3 - "$WAY" "$RUN" "$OUT" <<'P'
import json,sys
w,r,o=sys.argv[1:]; g=lambda n: float(open(f'{o}/{n}.sec').read())
d=dict(way=w,run=int(r),setup=g('setup'),first_build=g('first_build'),rebuild=g('rebuild'),project_mb=round(int(open(f'{o}/project_kb.txt').read())/1024))
json.dump(d,open(f'{o}/result.json','w')); print('RESULT',json.dumps(d))
P
[ -n "${SKIP_SIM:-}" ] && exit 0
# proof it really runs (not timed)
cd ..; (npx react-native start --port 8081 > "$OUT/metro.log" 2>&1 &)
UDID=$(xcrun simctl list devices available | grep -m1 -E 'iPhone 17 \(' | grep -oE '[0-9A-F-]{36}')
xcrun simctl bootstatus "$UDID" -b > /dev/null
for i in $(seq 60); do curl -sf localhost:8081/status >/dev/null && break; sleep 2; done
curl -s "localhost:8081/index.bundle?platform=ios&dev=true" -o /dev/null || true
xcrun simctl install "$UDID" "$APP"
xcrun simctl io "$UDID" recordVideo --codec h264 --force "$OUT/launch.mp4" & REC=$!
sleep 4; xcrun simctl launch "$UDID" "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Info.plist")"; sleep 22
xcrun simctl io "$UDID" screenshot "$OUT/launch.png"; kill -INT $REC; wait $REC || true
