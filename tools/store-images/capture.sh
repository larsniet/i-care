#!/bin/bash
# Captures the app's screens in every language, from a demo version with fixed times. See README.md.
# DEVICE=<udid> shoots on another simulator that has the demo, to split the work.
# capture.sh build | devices | shoot <phone|ipad|inner|outer|watch> [languages|all] [screens] | clean
set -euo pipefail
cd "$(dirname "$0")/../.."
HERE=$PWD/tools/store-images; OUT=$PWD/build/store-images; APP=$OUT/demo; PRODUCTS=$OUT/derived/Build/Products
mkdir -p "$OUT/raw"

name() { case $1 in phone) echo "iCare images iPhone";; ipad) echo "iCare images iPad";; inner|outer) echo "iCare images Duo";; watch) echo "iCare images Watch";; *) echo "unknown kind: $1" >&2; exit 1;; esac; }
udid() { [ -z "${DEVICE:-}" ] || { echo "$DEVICE"; return; }; xcrun simctl list devices available -j | python3 -c "import json,sys; print(next((d['udid'] for l in json.load(sys.stdin)['devices'].values() for d in l if d['name']==sys.argv[1]),''))" "$(name "$1")"; }
size() { case $1 in phone) echo 1320x2868;; ipad) echo 2064x2752;; inner) echo 2853x2007;; outer) echo 1398x2034;; watch) echo 416x496;; esac; }
# A screen captured before iCare has drawn is blank, and a much smaller file.
blank() { case $1 in phone) echo 100000;; ipad) echo 132000;; inner) echo 175000;; outer) echo 150000;; watch) echo 14000;; esac; }
region() { case $1 in ar) echo ar_SA;; ca) echo ca_ES;; cs) echo cs_CZ;; da) echo da_DK;; el) echo el_GR;; en) echo en_US;; es-419) echo es_MX;; he) echo he_IL;; hi) echo hi_IN;; ja) echo ja_JP;; ko) echo ko_KR;; ms) echo ms_MY;; nb) echo nb_NO;; sv) echo sv_SE;; uk) echo uk_UA;; vi) echo vi_VN;; zh-Hans) echo zh-Hans_CN;; zh-Hant) echo zh-Hant_TW;; pt-*) echo "${1/-/_}";; *) echo "$1_$(echo "$1" | tr a-z A-Z)";; esac; }

case ${1:-} in
build)
  rm -rf "$APP"; mkdir -p "$APP"
  git ls-files -z --cached --others --exclude-standard -- Shared iCare iCareWatch iCareWidget iCare.xcodeproj project.yml logo.png \
    | tar --null -T - -cf - | tar -xf - -C "$APP"
  patch -d "$APP" -p1 --fuzz=2 < "$HERE/demo.patch"
  xcodebuild -project "$APP/iCare.xcodeproj" -scheme iCare -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/derived" -quiet build
  ls -d "$PRODUCTS"/*/iCare*.app;;
devices)
  make_device() { [ -n "$(udid "$1")" ] || xcrun simctl create "$(name "$1")" "com.apple.CoreSimulator.SimDeviceType.$2" >/dev/null; }
  make_device phone iPhone-17-Pro-Max; make_device ipad iPad-Pro-13-inch-M5-12GB; make_device inner iPhone-Duo; make_device watch Apple-Watch-Series-11-46mm
  for k in phone ipad inner watch; do ( u=$(udid $k); xcrun simctl bootstatus "$u" -b >/dev/null
    if [ $k = watch ]; then xcrun simctl install "$u" "$PRODUCTS/Debug-watchsimulator/iCareWatch.app"
    else xcrun simctl install "$u" "$PRODUCTS/Debug-iphonesimulator/iCare.app"; xcrun simctl status_bar "$u" override --time 09:41 --batteryState discharging --batteryLevel 100 --wifiBars 3 --cellularBars 4; fi
    echo "ready $k $u" ) & done; wait;;
shoot)
  kind=$2; langs=${3:-all}; u=$(udid "$kind"); id=com.icareeye.app
  [ "$langs" != all ] || langs=$(python3 -c "import json;print(','.join(json.load(open('$HERE/captions.json'))))")
  case $kind in phone) screens=home,break,welcome,schedule,focus;; watch) screens=home,break,paused; id=$id.watchkitapp;; *) screens=home,welcome,break,history,settings;; esac
  display=(); [ $kind != outer ] || display=(--display=1); [ $kind != inner ] || display=(--display=3)
  bad=0
  for l in ${langs//,/ }; do for s in $(echo "${4:-$screens}" | tr , ' '); do
    f=$OUT/raw/$kind-$l-$s.png
    # Right after installing, a simulator can take a moment to know the app.
    for try in 1 2 3 4 5; do
      SIMCTL_CHILD_DEMO=$s xcrun simctl launch --terminate-running-process "$u" $id -AppleLanguages "($l)" -AppleLocale "$(region "$l")" >/dev/null 2>&1 && break
      [ $try -lt 5 ] || { echo "$kind $l $s: iCare won't open. Run devices first."; exit 1; }; sleep 3
    done
    sleep "${WAIT:-2}"
    for try in 1 2 3 4 5 6; do
      rm -f "$f"; xcrun simctl io "$u" screenshot ${display[@]+"${display[@]}"} --mask=ignored "$f" >/dev/null 2>&1 || true
      [ ! -f "$f" ] || [ "$(stat -f %z "$f")" -lt "$(blank "$kind")" ] || break
      [ $try -lt 6 ] || { echo "BLANK $kind $l $s"; bad=1; }; sleep 1
    done
    got=$(sips -g pixelWidth -g pixelHeight "$f" 2>/dev/null | awk '/pixel/{printf "%s%s", s, $2; s="x"}')
    [ "$got" = "$(size "$kind")" ] || { echo "WRONG SIZE $kind $l $s: ${got:-none}, need $(size "$kind")"; bad=1; }
  done; done
  echo "done $kind"; exit $bad;;
clean)
  for k in phone ipad inner watch; do u=$(udid $k); [ -z "$u" ] || xcrun simctl delete "$u"; done;;
*) sed -n 2,4p "$0"; exit 1;;
esac
