#!/usr/bin/env bash
#
# The game dotnet test starts. Point RIMWORLD_EXE at this script:
#
#   RIMWORLD_EXE="$PWD/devtools/test-game.sh" dotnet test Source/ShiftChange.Tests/ShiftChange.Tests.csproj -c Release
#
# DevTools' test adapter runs this with the game's arguments (the package id,
# --test, the port it listens on, -NoWindow and any filter). It sets up the
# same isolated game run-harness.sh does (devtools/test-env.sh) in folders of
# its own, dist/testdata-dotnet and dist/testhome-dotnet, then replaces itself
# with the game, so the process the adapter waits on and stops is the game.
#
# The adapter passes nothing else through, so the options run-harness.sh takes
# on its command line come from the environment here:
#
#   HARNESS_FULL=1                    your own mod list, copied
#   HARNESS_WITH="a.b c.d"            mods added ahead of this one
#   HARNESS_WITH_AFTER="a.b"          mods added after this one
#   HARNESS_ALONGSIDE=1               start beside a RimWorld already running
#   RIMWORLD_APP=<path>/RimWorld.app  another 1.7 install, such as a lab copy
#
# It does not build anything: dotnet test builds the tests, against the mod's
# dll as it is in Assemblies/, so build the mod first after changing it.
#
# A setup failure is reported to the adapter as one failed test, named
# GameSetup, carrying the reason: a refusal through die, and any other exit
# before the game starts through the EXIT trap. Without that the adapter would
# wait for a game that never started. A successful exec replaces this script,
# so the trap never runs once the game is up. The message is DevTools' TestMessage, one line of
# JSON per result and one to end the session, as DevTools' TcpBridge writes it.
#
# The game's own output goes to dist/testdata-dotnet/stdout.log and
# stderr.log, its log to dist/testhome-dotnet/.../Player.log, and DevTools'
# step-by-step report to dist/testhome-dotnet/Library/Application
# Support/ludeon.rimworld/Test.log.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$REPO/devtools/test-env.sh"

TESTDATA="$REPO/dist/testdata-dotnet"
TESTHOME="$REPO/dist/testhome-dotnet"

PORT=""
SESSION=""
prev=""
for arg in "$@"
do
  case "$prev" in
    --port) PORT="$arg" ;;
    --session) SESSION="$arg" ;;
  esac
  prev="$arg"
done

# Sends the reason to the adapter as a failed test, then ends the session.
report_failure() {
  [ -n "$PORT" ] && [ -n "$SESSION" ] || return 0
  python3 -I - "$PORT" "$SESSION" "$1" "$REPO/Tests/Assemblies/ShiftChange.Tests.dll" <<'PY' || true
import json, socket, sys

port, session, reason, source = sys.argv[1:5]
# MessageType: TestResult 1, SessionComplete 2. Status: Failed 0.
lines = [
    {"SessionId": session, "MessageType": 1, "Name": "GameSetup",
     "FullName": "ShiftChange.Tests.GameSetup", "Status": 0, "Duration": 0,
     "Message": "devtools/test-game.sh did not start the game: " + reason,
     "StackTrace": None, "Source": source},
    {"SessionId": session, "MessageType": 2, "Name": None, "FullName": None,
     "Status": 0, "Duration": 0, "Message": None, "StackTrace": None,
     "Source": None},
]
with socket.create_connection(("127.0.0.1", int(port)), timeout=10) as s:
    s.sendall("".join(json.dumps(line) + "\n" for line in lines).encode("utf-8"))
PY
}

REPORTED=0
die() {
  printf 'error: %s\n' "$1" >&2
  report_failure "$1"
  REPORTED=1
  exit 1
}
on_exit() {
  local status=$?
  [ "$status" = 0 ] || [ "$REPORTED" = 1 ] \
    || report_failure "a setup command failed (exit status $status) before the game started"
}
trap on_exit EXIT

[ "${HARNESS_FULL:-0}" = "1" ] && FULL=1
[ "${HARNESS_ALONGSIDE:-0}" = "1" ] && ALONGSIDE=1
for mod in ${HARNESS_WITH:-}
do
  EXTRA_MODS+=("$(printf '%s' "$mod" | tr '[:upper:]' '[:lower:]')")
done
for mod in ${HARNESS_WITH_AFTER:-}
do
  EXTRA_AFTER+=("$(printf '%s' "$mod" | tr '[:upper:]' '[:lower:]')")
done
[ "$FULL" = "0" ] || [ "$(( ${#EXTRA_MODS[@]} + ${#EXTRA_AFTER[@]} ))" = "0" ] \
  || die "HARNESS_WITH and HARNESS_WITH_AFTER add to the minimal list, and HARNESS_FULL does not use it"

te_game_paths
te_refuse_running_game
te_require_steam
te_devtools_dll
te_check_load_path
te_write_mods_config >/dev/null
te_write_prefs >/dev/null
te_prepare_home

cd "$GAME_DIR"
exec env HOME="$TESTHOME" SteamAppId=294100 SteamGameId=294100 \
  "$BIN" "$@" "-savedatafolder=$TESTDATA" \
  >"$TESTDATA/stdout.log" 2>"$TESTDATA/stderr.log"
