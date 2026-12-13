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
# It builds nothing: dotnet test builds the mod and the tests before it starts
# this (ShiftChange.Tests.csproj, BuildShiftChangeFirst).
#
# The adapter waits on one connection with no time limit, so nothing here may
# end without telling it. A setup failure is reported as one failed test,
# GameSetup, carrying the reason: a refusal through die, any other exit before
# the game starts through the EXIT trap. Once the game is starting, the game
# talks to devtools/test-relay.py, which passes its results on, and a watchdog
# applies run-harness.sh's rules (test-env.sh's te_watch_game): a game that
# stalls before RimWorld's startup, loses DevTools' test runner, or passes the
# ceiling is stopped. Either way, a game that stops before DevTools reports the
# end of the run comes back as one failed test, GameRun, with the reason, and
# dotnet test ends. The messages are DevTools' TestMessage, one line of JSON
# per result and one to end the session.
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

# The dll dotnet test is running, so a GameSetup or GameRun result is counted
# with the others: the adapter names it nowhere, and dotnet test builds it into
# bin/<configuration>/, so the newest one there.
SOURCE="$(/bin/ls -t "$REPO"/Source/ShiftChange.Tests/bin/*/ShiftChange.Tests.dll 2>/dev/null | head -n 1 || true)"
[ -n "$SOURCE" ] || SOURCE="$REPO/Tests/Assemblies/ShiftChange.Tests.dll"
VERDICT="$TESTDATA/run.verdict"
RELAY_UP=0

# Sends the reason to the adapter as a failed test, then ends the session. Once
# the relay holds the adapter's connection, the reason goes to it instead.
report_failure() {
  if [ "$RELAY_UP" = 1 ]
  then
    printf 'GameSetup\tdevtools/test-game.sh did not start the game: %s\n' "$1" > "$VERDICT.tmp"
    mv -f "$VERDICT.tmp" "$VERDICT"
    return 0
  fi
  [ -n "$PORT" ] && [ -n "$SESSION" ] || return 0
  python3 -I - "$PORT" "$SESSION" "$1" "$SOURCE" <<'PY' || true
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

# Writes the reason the game stopped, for the relay, then stops it. A game that
# exits by itself has a reason only if it crashed. It runs without set -e, so
# no failing command can end it quietly and leave the game unwatched.
watchdog() {
  set +e
  te_watch_game "$GAME_PID"
  local reason=""
  case "$WATCH_VERDICT" in
    log-cap) reason="RimWorld stopped logging at its message cap, ${WATCH_ELAPSED}s in, which is what a mod throwing every frame does; the game was stopped.
$WATCH_EVIDENCE" ;;
    startup-stall) reason="the game stalled before RimWorld started (log silent ${WATCH_QUIET}s, ${WATCH_ELAPSED}s in) and was stopped.
$WATCH_EVIDENCE" ;;
    runner-died) reason="DevTools' test runner died on an exception, ${WATCH_ELAPSED}s in, and would never have quit the game; it was stopped. The game wrote it to stderr only:
$(coroutine_errors)" ;;
    timeout) reason="the run passed its ${TIMEOUT}s ceiling and the game was stopped." ;;
    exited)
      if grep -q "Native Crash Reporting" "$LOG" 2>/dev/null
      then
        reason="the game crashed (native)."
      fi ;;
  esac
  [ -n "$reason" ] || return 0
  printf 'GameRun\t%s\nPlayer.log: %s\nstderr: %s\n' "$reason" "$LOG" "$TESTDATA/stderr.log" > "$VERDICT.tmp"
  mv -f "$VERDICT.tmp" "$VERDICT"
  [ "$WATCH_VERDICT" = exited ] || kill "$GAME_PID" 2>/dev/null || true
}

# Run by hand, with no adapter to report to, the game starts as it is.
if [ -n "$PORT" ] && [ -n "$SESSION" ]
then
  rm -f "$VERDICT" "$TESTDATA/relay.port"
  python3 -I "$REPO/devtools/test-relay.py" "$PORT" "$SESSION" "$SOURCE" "$VERDICT" \
    >"$TESTDATA/relay.port" 2>"$TESTDATA/relay.log" &
  for _ in $(seq 40)
  do
    [ -s "$TESTDATA/relay.port" ] && break
    sleep 0.25
  done
  RELAY_PORT="$(head -n 1 "$TESTDATA/relay.port")"
  [ -n "$RELAY_PORT" ] || die "the relay to the test adapter did not start; see $TESTDATA/relay.log"
  RELAY_UP=1

  # The game connects to the relay, not the adapter.
  args=()
  prev=""
  for arg in "$@"
  do
    if [ "$prev" = "--port" ]; then args+=("$RELAY_PORT"); else args+=("$arg"); fi
    prev="$arg"
  done
  set -- "${args[@]}"

  # exec keeps this pid, so the game is the process the adapter waits on and
  # stops, and the one the watchdog watches.
  GAME_PID=$$
  watchdog >"$TESTDATA/watch.log" 2>&1 &
fi

cd "$GAME_DIR"
exec env HOME="$TESTHOME" SteamAppId=294100 SteamGameId=294100 \
  "$BIN" "$@" "-savedatafolder=$TESTDATA" \
  >"$TESTDATA/stdout.log" 2>"$TESTDATA/stderr.log"
