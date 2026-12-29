# Installs this version over the last release, with a save that release wrote. Its timer ran out while the app was closed.
set -eo pipefail
id=studio.petalstudy.PetalStudy
git fetch -q --depth 1 origin tag v2.1.0
git worktree add -q "$RUNNER_TEMP/last" v2.1.0
(cd "$RUNNER_TEMP/last" && xcodebuild build -project PetalStudy.xcodeproj -scheme PetalStudy -destination "id=$DEVICE" -derivedDataPath "$RUNNER_TEMP/build-last" CODE_SIGNING_ALLOWED=NO | grep -E 'error:|\*\*')
products=Build/Products/Debug-iphonesimulator/PetalStudy.app
xcrun simctl uninstall "$DEVICE" $id
xcrun simctl install "$DEVICE" "$RUNNER_TEMP/build-last/$products"
xcrun simctl launch "$DEVICE" $id; sleep 6
xcrun simctl terminate "$DEVICE" $id
folder="$(xcrun simctl get_app_container "$DEVICE" $id data)/Library/Application Support"
mkdir -p "$folder"
cp Tests/Saves/2.1.0.json "$folder/Study.json"
xcrun simctl install "$DEVICE" "$RUNNER_TEMP/build/$products"
# The first launch can take a while here.
launched="$(xcrun simctl launch "$DEVICE" $id)"
for _ in {1..30}; do sleep 4; grep -q '"balance":820' "$(xcrun simctl get_app_container "$DEVICE" $id data)/Library/Application Support/Study.json" && break; done
sleep 4
ps -p "${launched##* }" -o pid,etime,time,command | cut -c1-150 || echo "The app isn’t running."
sample "${launched##* }" 2 2>/dev/null | grep -A45 'Call graph' | cut -c1-190 || true
xcrun simctl spawn "$DEVICE" log show --last 4m --style compact --predicate 'process == "PetalStudy" AND messageType >= 16' 2>/dev/null | tail -25 | cut -c1-300 || true
mkdir -p "$RUNNER_TEMP/shots"
xcrun simctl io "$DEVICE" screenshot "$RUNNER_TEMP/shots/Updated.png"
xcrun simctl terminate "$DEVICE" $id
python3 - "$(xcrun simctl get_app_container "$DEVICE" $id data)/Library/Application Support/Study.json" Tests/Saves/2.1.0.json <<'P'
import json, sys
new, old = (json.load(open(f)) for f in sys.argv[1:])
assert new["balance"] == 820 and len(new["history"]) == 2 and "current" not in new, (new["balance"], len(new["history"]))
assert new["rounds"] == 1 and new["exams"] == []
for key in old:
    if key not in ("balance", "history", "current", "owned", "met"): assert new[key] == old[key], key
# The finished timer counts as a session with whoever sat at the same table.
assert all(new["met"][name] - count in (0, 1) for name, count in old["met"].items()), new["met"]
assert set(new["owned"]) >= set(old["owned"])
print("The save from 2.1.0 came through, with the coins from its timer.")
P
