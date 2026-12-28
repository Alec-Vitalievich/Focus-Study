set -eo pipefail
only=()
for test in $TESTS; do only+=("-only-testing:FlowTests/FlowTests/$test"); done
xcodebuild test-without-building -project PetalStudy.xcodeproj -scheme PetalStudy -destination "id=$DEVICE" -derivedDataPath "$RUNNER_TEMP/build" \
  "${only[@]}" CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO -resultBundlePath "$RUNNER_TEMP/screens.xcresult" | grep -E 'error:|Test Case.*(passed|failed)|Executed|PROBE|\*\*'
