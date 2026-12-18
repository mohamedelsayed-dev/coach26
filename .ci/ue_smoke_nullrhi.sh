#!/usr/bin/env bash
# Headless logic smoke: no display, no GPU, null RHI. Runs the project's own
# automation tests (Source/RematchLike/RLMatchLogicTests.cpp, filter "Rematch")
# inside a real UnrealEditor-Cmd process.
#
# The editor is NOT told to Quit from ExecCmds: that can race the automation
# report. It exits on -TestExit="Automation Test Queue Empty", which fires only
# after the queue drains and the report is written. The step also refuses to
# pass unless the exported report directory actually contains files.
set -uo pipefail
UE_ROOT=${UE_ROOT:?UE_ROOT not set}
PROJECT=${PROJECT:?PROJECT not set}
OUT=${OUT:-$PWD/smoke}
FILTER=${FILTER:-Rematch}
EXPECT=${EXPECT:-9}
LIMIT=${LIMIT:-1800}
mkdir -p "$OUT"
LOG=$OUT/nullrhi-smoke.log
: > "$LOG"
CMD=$UE_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd
[ -x "$CMD" ] || { echo "::error::UnrealEditor-Cmd missing or not executable at $CMD"; exit 2; }
[ -f "$PROJECT" ] || { echo "::error::uproject missing at $PROJECT"; exit 2; }
echo "editor: $CMD"
echo "tests : $FILTER (expecting $EXPECT)"
timeout --signal=INT --kill-after=60 "$LIMIT" "$CMD" "$PROJECT" \
  -ExecCmds="Automation RunTests $FILTER" \
  -TestExit="Automation Test Queue Empty" \
  -ReportExportPath="$OUT/report" \
  -nullrhi -unattended -nopause -nosplash -nosound \
  -stdout -FullStdOutLogOutput -abslog="$LOG"
rc=$?
pass=$(grep -c 'Test Completed. Result={Success}' "$LOG" 2>/dev/null || true)
fail=$(grep -c 'Test Completed. Result={Fail}' "$LOG" 2>/dev/null || true)
notrun=$(grep -c 'Test Completed. Result={NotRun}' "$LOG" 2>/dev/null || true)
pass=${pass:-0}; fail=${fail:-0}; notrun=${notrun:-0}
report_files=$(find "$OUT/report" -type f 2>/dev/null | wc -l | tr -d ' ')
echo "exit=$rc success=$pass fail=$fail notrun=$notrun report_files=$report_files"
echo "--- automation lines ---"
grep -E 'LogAutomationController|LogAutomationCommandLine' "$LOG" 2>/dev/null | tail -60 || true

# hygiene: the smoke log must never carry signed engine URLs or credentials
if grep -qiE 'X-Amz-Signature|X-Amz-Credential|UE_ZIP_URL|epicgames\.com/.*(download|Build)' "$LOG" 2>/dev/null; then
  echo "::error::smoke log contains secret-looking material; refusing to publish it"
  exit 3
fi

if [ "$fail" -gt 0 ] || [ "$pass" -lt "$EXPECT" ] || [ "$report_files" -lt 1 ]; then
  echo "--- log tail ---"
  tail -60 "$LOG"
  echo "::error::null-RHI smoke failed: exit=$rc pass=$pass fail=$fail expected=$EXPECT report_files=$report_files"
  exit 1
fi
if [ "$rc" -ne 0 ]; then
  echo "note: editor exit=$rc but the queue completed and the report landed; treating as pass"
fi
echo "null-RHI smoke: $pass tests passed inside UnrealEditorCmd, report in $OUT/report"
