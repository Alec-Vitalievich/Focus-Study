# Runs the UI tests named in TESTS, or all of them. Needs a name for the results and a simulator.
set -eo pipefail
only=()
for test in $TESTS; do only+=("-only-testing:FlowTests/FlowTests/$test"); done
xcodebuild test-without-building -project PetalStudy.xcodeproj -scheme PetalStudy -destination "id=$2" -derivedDataPath "$RUNNER_TEMP/build" \
  "${only[@]}" CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO -resultBundlePath "$RUNNER_TEMP/$1.xcresult" | grep -E 'error:|Test Case.*(passed|failed)|Executed|PROBE|\*\*'
