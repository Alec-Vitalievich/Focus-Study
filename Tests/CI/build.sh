# Builds the app and its UI tests, and makes a simulator for them.
set -eo pipefail
DEVELOPER_DIR="$(find /Applications -maxdepth 1 -name 'Xcode_[0-9]*.app' | grep -E '/Xcode_[0-9.]+[.]app$' | sort -V | tail -1)/Contents/Developer"
export DEVELOPER_DIR
echo "DEVELOPER_DIR=$DEVELOPER_DIR" >> "$GITHUB_ENV"
xcodebuild -version
runtime="$(xcrun simctl list runtimes available | grep -E '^iOS' | tail -1 | grep -oE 'com[.]apple[^ ]+$')"
device="$(xcrun simctl create Check "iPhone 17" "$runtime")"
echo "RUNTIME=$runtime" >> "$GITHUB_ENV"
echo "DEVICE=$device" >> "$GITHUB_ENV"
xcrun simctl boot "$device"
xcodebuild build-for-testing -project PetalStudy.xcodeproj -scheme PetalStudy -destination "id=$device" -derivedDataPath "$RUNNER_TEMP/build" CODE_SIGNING_ALLOWED=NO > "$RUNNER_TEMP/build.log" ||
  { grep -E 'error:|\*\*' "$RUNNER_TEMP/build.log"; exit 1; }
grep -E 'App/.*warning:|SSU|error:' "$RUNNER_TEMP/build.log" | sort -u | head -30 || true
app="$RUNNER_TEMP/build/Build/Products/Debug-iphonesimulator/PetalStudy.app"
grep -o 'StartStudying' "$app/Metadata.appintents/extract.actionsdata" | head -1
xcrun simctl bootstatus "$device" > /dev/null
