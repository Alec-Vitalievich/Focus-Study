# Prints small copies of the test pictures into the log, where they can be read without downloading anything.
set -eo pipefail
shots="$RUNNER_TEMP/shots"
mkdir -p "$shots"
for phone in iphone small; do
  [ -d "$RUNNER_TEMP/$phone.xcresult" ] || continue
  xcrun xcresulttool export attachments --path "$RUNNER_TEMP/$phone.xcresult" --output-path "$RUNNER_TEMP/$phone-attachments" > /dev/null
  python3 - "$RUNNER_TEMP/$phone-attachments" "$shots" $phone <<'P'
import json, re, shutil, sys
from pathlib import Path
source, target = map(Path, sys.argv[1:3])
n = 0
for test in json.loads((source/"manifest.json").read_text()):
    for a in test["attachments"]:
        file = source/a["exportedFileName"]
        if file.suffix.lower() not in (".png", ".jpg", ".jpeg", ".heic"): continue
        n += 1
        name = re.sub(r"_\d+_[0-9A-F-]{36}", "", Path(a["suggestedHumanReadableName"]).stem)
        shutil.copy(file, target/f"{sys.argv[3]} {n:02} {re.sub('[^A-Za-z0-9 ]', '', name)}{file.suffix}")
P
done
for file in "$shots"/*; do
  sips -s format jpeg -s formatOptions 60 --resampleWidth 400 "$file" --out "$RUNNER_TEMP/small.jpg" > /dev/null
  echo "PICTURE $(basename "${file%.*}")"
  base64 -b 2000 -i "$RUNNER_TEMP/small.jpg"
  echo "END"
done
