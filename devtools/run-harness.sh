#!/usr/bin/env bash
#
# Run every test under DevTools, in an ISOLATED game instance.
#
#   devtools/run-harness.sh          # a four-mod list — the iteration loop
#   devtools/run-harness.sh --full   # your own mod list, copied — the release gate
#   devtools/run-harness.sh --with=khamenman.outfitstandsplus
#                                    # the four, plus one mod a case needs
#   devtools/run-harness.sh --with-after=khamenman.outfitstandsplus
#                                    # the same mod, loaded after this one
#
# Builds the shipping Release dll and the tests against it (their own assembly,
# in Tests/, which LoadFolders.xml loads only with DevTools; both ship, and
# both are committed), launches RimWorld
# 1.7 with `--pid MrBeverage.ShiftChange --test -e` against a throwaway
# save-data folder, and SmashPhil's DevTools test framework runs every case,
# one test each, then quits the game. It needs a DevTools build at Mods/DevTools that has
# SmashPhil/DevTools#17 (DEVTOOLS_NEEDS): the tests compile against that
# same dll, and DevTools joins the mod list just ahead of this mod. The verdict is
# the game's exit code read with the result line DevTools writes last in Test.log
# (0 passed, 1 a test failed, 2 nothing ran); an exit without that line is no
# verdict and exits 3. A test runner that dies on an exception stops the run at
# once. Test.log is the report.
#
# DevTools runs on RimWorld 1.7 only, which keeps Mods/ beside RimWorld.app.
# RIMWORLD_APP names the app; the default is the Steam install's.
#
# ISOLATION — the point of this script, and why it is not simpler
#
# RimWorld takes `-savedatafolder=<dir>`, and ConfigFolderPath sits under it
# (GenFilePaths.cs:93-110, :179) — so the test instance gets its own
# ModsConfig.xml, its own Saves/, its own Prefs. 1.7 has no -logfile: it writes
# its log, its caches and DevTools' Test.log under $HOME, so the game gets a HOME
# of its own at dist/testhome. Nothing under
# ~/Library/Application Support/RimWorld or the player's own logs is written.
#
# This replaced a version that swapped the real ModsConfig.xml back and forth.
# That worked, but it edited the live installation to run a test, and the day
# something went wrong mid-run it would have been the player's mod list.
#
# IT WILL NOT TOUCH A RUNNING GAME
#
# If RimWorld is running, this refuses and stops. It does not kill it, and
# nobody should reach for `pkill` to get past it: that instance is somebody's
# colony with unsaved progress in it. Ask, then quit it by hand.
#
# AND WITH --alongside IT STILL NEVER WRITES INTO THE DLL THAT GAME LOADED.
# Mods/ShiftChange is a symlink to this checkout, so a colony running beside
# the run loaded Assemblies/ShiftChange.dll from here, and with DevTools also
# Tests/Assemblies/ShiftChange.Tests.dll. Neither build writes those files: both
# compile into dist/build/, and deploy() swaps each one in by rename.
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$REPO/devtools/test-env.sh"
TESTDATA="$REPO/dist/testdata"
# Kept between runs, so 1.7's caches stay warm; the logs in it are cleared at
# every start.
TESTHOME="$REPO/dist/testhome"
BUILD="$REPO/dist/build"
CSPROJ="$REPO/Source/ShiftChange/ShiftChange.csproj"
DLL="$REPO/Assemblies/ShiftChange.dll"
# Generous, because it has to cover the slow case: --alongside a live colony
# has been measured at 300s, and once at more than 600s. A run that is going to
# pass takes ~20s, so a high ceiling costs nothing except when something is
# genuinely wrong.
#
# Historically the usual cause of a multi-minute run was NOT slowness: a
# backgrounded instance stalled at its loading screen, and a four-mod run was
# once observed at 715s that way (2026-08-17). That is fixed — the Prefs.xml
# block below seeds runInBackground, and an unfocused run now loads normally.
# The ceiling stays high because --full on a large list legitimately takes
# minutes.
TIMEOUT=1200

# How long to allow for the game to reach RIMWORLD'S OWN startup, as opposed to
# finishing the run. Separate from TIMEOUT because the two failures are nothing
# alike, and conflating them cost a 20-minute wait to learn a fact that was
# available after sixty seconds (2026-09-04).
#
# The stall is entirely characteristic: Unity's preamble completes, the log
# stops around line 49 in the PhysX/asset-unload block, and the process sits
# near 0% CPU forever. It never recovers on its own, so waiting out TIMEOUT
# learns nothing that the first minute did not already say.
#
# SO THE TEST IS "HAS THE LOG STOPPED GROWING", NOT "HAS IT REACHED A MARKER".
# This was elapsed-only until 2026-09-05, and it killed a perfectly healthy
# --full run at 120s: a large mod list takes minutes to reach `with mods:`,
# and that run was 761 lines deep and still printing mod banners when the
# guard shot it. The marker measures MOD-LIST SIZE as much as health, which is
# exactly what a release gate runs against. A frozen log is the signal; a
# growing one is a slow load and must be allowed to finish. STARTUP_GRACE is
# now a floor before the question is asked at all, not a deadline.
#
# ON 1.7 A FROZEN LOG IS NOT ENOUGH EITHER. A large list's load writes nothing
# between the key-binding warnings and `with mods:`, and a --full run was shot
# 84s into that silence at 97% CPU (2026-11-07). So the process must also be
# idle (idle() below): the stall sits near 1% CPU, a silent load near 100%.
#
# WHAT WE GREP FOR, AND TWO WRONG ANSWERS BEFORE THIS ONE.
#
# Not the version banner: `RimWorld 1.6.4871 rev597` IS printed before the
# stall (line 21 of a stalled log), so it looks like startup and is not.
#
# Not `Loaded assemblies` either, though it sits at line 68 of a large
# modlist's log and looks perfect there. THAT LINE IS PRINTED BY A MOD, not by
# RimWorld — it does not exist on the four-mod minimal list, so it reported a
# PASSING run as a stall the first time it ran (2026-09-04). Picking a marker
# off a heavily-modded log and calling it native is the trap; the control has
# to be a log from the mod list the check will actually run against.
#
# `with mods:` is Verse's own, from both "Initializing new game with mods:" and
# "Loading game from file … with mods:", so it covers DevTools' new games and
# the save-load cases alike, on any mod list. Verified present in a minimal-list
# log AND the full-list one, and absent from every stalled log.
STARTUP_GRACE=120

# How long the log must be COMPLETELY SILENT, past that floor, before the run
# is called stalled. A loading game writes constantly; the stall writes nothing
# ever again.
STALL_QUIET=60

for arg in "$@"
do
  case "$arg" in
    --full) FULL=1 ;;
    --alongside) ALONGSIDE=1 ;;
    --with=?*) EXTRA_MODS+=("$(printf '%s' "${arg#--with=}" | tr '[:upper:]' '[:lower:]')") ;;
    --with-after=?*) EXTRA_AFTER+=("$(printf '%s' "${arg#--with-after=}" | tr '[:upper:]' '[:lower:]')") ;;
    *) printf 'unknown option: %s (--full | --alongside | --with=<packageId> | --with-after=<packageId>)\n' "$arg" >&2; exit 2 ;;
  esac
done

[ "$FULL" = "0" ] || [ "$(( ${#EXTRA_MODS[@]} + ${#EXTRA_AFTER[@]} ))" = "0" ] \
  || die "--with and --with-after add to the minimal list, and --full does not use it"

te_game_paths

# WHAT THE STALL LOOKED LIKE, PRINTED RATHER THAN ASSERTED.
#
# Every session that has debugged this paid twenty minutes to learn the log had
# stopped around line 49 — a fact available in one second. The bail-out message
# used to state a cause and show no evidence for it, so the next reader had to
# reproduce the stall to see anything at all.
#
# Sampled BEFORE the kill, because `ps` needs the process alive and "blocked,
# not slow" is the entire diagnosis: a stalled instance sits near 0% CPU with
# real CPU time already banked, which is a different shape from a slow load.
#
# The frontmost reading is here because every previous record of this failure
# says "focus state unknown" or "self-reported". A run that stalls should say
# what had the foreground at the time, without anyone having to remember.
stall_evidence() {
  lines=$(wc -l < "$LOG" 2>/dev/null | tr -d ' ' || printf 0)
  # ps pads its columns, and the point of this block is that it can be read at
  # a glance. Trim to one space so the three labels line up.
  cpu=$(ps -o %cpu=,time= -p "$GAME_PID" 2>/dev/null | sed 's/^ *//;s/  */ /g' \
    || printf '(process gone)')
  [ -n "$cpu" ] || cpu='(process gone)'
  front=$(osascript -e \
    'tell application "System Events" to get name of first process whose frontmost is true' \
    2>/dev/null || printf '(unavailable)')
  printf '       log lines:    %s\n' "$lines"
  printf '       cpu / time:   %s\n' "$cpu"
  printf '       frontmost:    %s\n' "$front"
  printf '       last 5 lines:\n'
  tail -n 5 "$LOG" 2>/dev/null | sed 's/^/         | /'
}

# kill -0 also succeeds on a child that has exited and not been waited for yet,
# so a zombie counts as gone.
alive() {
  kill -0 "$1" 2>/dev/null || return 1
  case "$(ps -o stat= -p "$1" 2>/dev/null)" in
    Z*) return 1 ;;
  esac
  return 0
}

# Whether a process is using next to no CPU. The stall sits near 1%; a 1.7 load of
# a large list writes nothing for over a minute while it works at ~100%. ps reports
# a decaying average, so a process that has just gone idle reads high for a while,
# which only delays the verdict. A process ps cannot see is not idle: alive() is
# the check for that.
idle() {
  local cpu
  cpu=$(ps -o %cpu= -p "$1" 2>/dev/null | tr -d ' ')
  [ -n "$cpu" ] && [ "${cpu%%.*}" -lt 10 ]
}

# 1.7's coroutine scheduler catches an exception that escapes a coroutine, ends
# that coroutine and writes the exception to stderr only, never to Player.log.
# When the coroutine is DevTools' test runner, the game then idles with nothing
# left to quit it. These print each such exception with its first frames.
coroutine_errors() {
  grep -A8 '^\[Coroutine\]' "$TESTDATA/stderr.log" 2>/dev/null | sed 's/^/  | /'
}
runner_coroutine_died() {
  grep -A40 '^\[Coroutine\]' "$TESTDATA/stderr.log" 2>/dev/null \
    | grep -q 'DevTools\.Testing\.TestRunner\.TestRoutine'
}

te_refuse_running_game
te_require_steam

te_devtools_dll

# The dlls the game loads are the ones on disk, not the ones in your editor.
#
# Two builds. First the mod's plain Release build, the dll that ships: the
# tests run against it as it is. Then the tests, an assembly of their own
# (Source/ShiftChange.Tests), compiled against that dll, the DevTools dll above
# and the game this run starts. LoadFolders.xml loads their folder, Tests/,
# only while DevTools is active, so the mod list below is what turns them on.
#
# Both into dist/build/, not the folders the game reads: -p:OutputPath moves
# the mod build's copy step and the csproj's CleanDevArtifacts sweep together,
# and -p:TestsDir the tests' copy, so nothing here has touched the load path
# yet. The dll checks are what prove the redirects took. An OutDir set anywhere
# beats OutputPath, and a build sent elsewhere that way still reports success.
TESTS_CSPROJ="$REPO/Source/ShiftChange.Tests/ShiftChange.Tests.csproj"
TESTS_DLL="$REPO/Tests/Assemblies/ShiftChange.Tests.dll"
rm -rf "$BUILD/release" "$BUILD/tests"
dotnet build "$CSPROJ" -c Release "-p:OutputPath=$BUILD/release/" >/dev/null \
  || die "the Release build failed — fix that first"
[ -f "$BUILD/release/ShiftChange.dll" ] \
  || die "the Release build succeeded but left no dll in $BUILD/release/.
       Something overrides OutDir, so the build went somewhere else, possibly
       straight into Assemblies/. Find out where before running this again."
dotnet build "$TESTS_CSPROJ" -c Release "-p:GameDir=$APP/Contents/MacOS/" \
  "-p:DevToolsDll=$DEVTOOLS_DLL" "-p:ShiftChangeDll=$BUILD/release/ShiftChange.dll" \
  "-p:TestsDir=$BUILD/tests/" >/dev/null \
  || die "the tests' build failed — fix that first"
[ -f "$BUILD/tests/ShiftChange.Tests.dll" ] \
  || die "the tests' build succeeded but left no dll in $BUILD/tests/.
       Something overrides TestsDir, so the copy went somewhere else, possibly
       straight into Tests/Assemblies/. Find out where before running this again."
# Release with nothing of the debug scenes or the tests in it, as it ships.
python3 "$REPO/devtools/check-shipped-dll.py" "$BUILD/release/ShiftChange.dll" >/dev/null \
  || die "the Release build is not a shipping build: run
         python3 devtools/check-shipped-dll.py $BUILD/release/ShiftChange.dll"

te_check_load_path
printf 'game: RimWorld 1.7, %s\n' "$APP"
printf 'load path: %s\n' "$ENTRY_REAL"
printf 'devtools: %s\n' "$DEVTOOLS_DLL"

# SWAP A BUILT DLL IN BY RENAME, NEVER BY WRITING INTO THE ONE A GAME LOADED.
#
# RimWorld loads Assemblies/ShiftChange.dll with Assembly.LoadFrom, which can
# keep the file mapped for as long as the game runs, and writing into a mapped
# file can change bytes under a live process. mv only swaps the directory
# entry: a game that loaded the old file keeps it, the next one to start gets
# the new one, and one starting mid-swap finds one complete dll or the other.
# The tests' dll is the same case for a game running with DevTools.
#
# A plain build into Assemblies/ promises none of that. On macOS with the .NET 9
# SDK it happens to spare a running game, because MSBuild's copy unlinks the old
# file and clones the new one in its place (measured 2026-09-23), though the
# path is empty for a moment in between. Where the runtime cannot clone (a
# volume without clone support, source and destination on different volumes, a
# symlinked destination) it truncates the existing file and writes into it.
#
# The .new sits beside its target because a rename is only atomic within one
# filesystem; from anywhere else, mv falls back to copying.
deploy() {
  rm -f "$2.new"
  if cp "$1" "$2.new" && mv -f "$2.new" "$2"
  then
    return 0
  fi
  rm -f "$2.new"
  return 1
}

# Both dlls are the ones a player's game would load from this checkout, and
# both are committed and ship: the mod's, and the tests, which load only with
# DevTools. So nothing needs putting back when the run ends, and a
# run that passes leaves the pair to commit.
#
# Then the csproj's own CleanDevArtifacts, pointed back at Assemblies/, which
# must still hold exactly the one dll. That target only deletes, and -t runs it
# without building anything. It also deletes the .dll_orig a hot Debug session
# polls, so a run beside one ends that session's reload, as any Release build
# does (docs/DEVELOPMENT.md).
deploy "$BUILD/release/ShiftChange.dll" "$DLL" \
  || die "could not deploy the Release build into Assemblies/"
dotnet msbuild "$CSPROJ" -nologo -v:q -t:CleanDevArtifacts -p:Configuration=Release >/dev/null \
  || die "CleanDevArtifacts failed; check Assemblies/ by hand"
extra="$(ls -A "$REPO/Assemblies" | grep -vxF 'ShiftChange.dll' || true)"
[ -z "$extra" ] \
  || die "Assemblies/ must hold only ShiftChange.dll, and also holds:
$extra"
mkdir -p "$(dirname "$TESTS_DLL")"
deploy "$BUILD/tests/ShiftChange.Tests.dll" "$TESTS_DLL" \
  || die "could not deploy the tests into Tests/Assemblies/"
# The checkout as CI and the packaging steps check it: the gate, the folders,
# and a test dll built from the sources as they are now.
python3 "$REPO/devtools/check-shipped-tests.py" >/dev/null \
  || die "the checkout's tests are not shippable: run python3 devtools/check-shipped-tests.py"

te_write_mods_config
te_write_prefs
te_prepare_home

printf 'save data: %s\n' "$TESTDATA"
printf 'launching…\n'

# The binary directly, not `open`: `open` returns before the child exists and
# gives no PID back, so the only way to wait would be "is ANY RimWorld running",
# which is precisely the check that cannot tell this instance from someone's
# colony. Launching it here makes $! ours, and ours alone.
#
# The subshell execs the game, so $! is still the game. Started outside Steam,
# it takes its app id from the environment, and it starts from the game folder
# as Steam would start it. Steam's own lines go to stderr.
( cd "$GAME_DIR" && exec env HOME="$TESTHOME" SteamAppId=294100 SteamGameId=294100 \
    "$BIN" --pid MrBeverage.ShiftChange --test -e -NoWindow "-savedatafolder=$TESTDATA" ) \
  >"$TESTDATA/stdout.log" 2>"$TESTDATA/stderr.log" &
GAME_PID=$!
printf 'pid: %s\n' "$GAME_PID"

# Only ever this pid. If the run times out we stop OUR instance and leave every
# other one alone.
elapsed=0
started=0
logsize=0
quiet=0
until [ "$elapsed" -ge "$TIMEOUT" ]
do
  sleep 5
  elapsed=$((elapsed + 5))

  # Growth, sampled every tick. A load that is progressing writes on every one
  # of these; the stall writes on none.
  size=$(wc -c < "$LOG" 2>/dev/null || printf 0)
  if [ "$size" -gt "$logsize" ]
  then
    logsize=$size
    quiet=0
  else
    quiet=$((quiet + 5))
  fi

  if [ "$started" -eq 0 ] && grep -q "with mods:" "$LOG" 2>/dev/null
  then
    started=1
    printf 'reached RimWorld startup after ~%ss\n' "$elapsed"
  fi

  # Short-circuit the stall. Bail here rather than at TIMEOUT: a game whose log
  # has gone silent before its own startup is blocked, not slow, and no stalled
  # run has ever recovered. All three conditions are required — see STARTUP_GRACE.
  if [ "$started" -eq 0 ] && [ "$elapsed" -ge "$STARTUP_GRACE" ] && [ "$quiet" -ge "$STALL_QUIET" ] \
     && idle "$GAME_PID"
  then
    evidence="$(stall_evidence)"
    kill "$GAME_PID" 2>/dev/null || true

    # A GAME THROWING EVERY FRAME ALSO GOES SILENT, AND LOOKS IDENTICAL.
    #
    # RimWorld stops logging entirely after "Reached max messages limit", so a
    # per-frame exception storm presents to a liveness check exactly as a stall
    # does. Bailing out is the right move either way — but blaming the window
    # for a mod fault sends the next reader somewhere there is nothing to find.
    # This mode was known on 2026-09-05 and went unhandled until now.
    if grep -q "Reached max messages limit" "$LOG" 2>/dev/null
    then
      die "the log went silent because RimWorld STOPPED LOGGING, not because the
       game is blocked: it hit its own message cap, which is what happens when
       something throws every frame. That is a fault in the mod list under test.
       This is NOT the focus stall, whatever the timing looks like.

$evidence
       Log: $LOG"
    fi

    die "stalled before RimWorld started (log silent ${quiet}s, ${elapsed}s in).

       This is NOT a mod-wiring problem: Unity's preamble finished and the game
       stopped before loading any assembly. A near-zero CPU reading below
       confirms it is blocked rather than slow; a busy one means look elsewhere.

$evidence
       This USED to mean the window was not frontmost, and that cause is fixed:
       the seeded Prefs.xml sets runInBackground, which makes an unfocused
       instance load normally (measured, 3/3 either way). So if you are seeing
       this, check that first — HARNESS_RUN_IN_BACKGROUND is not set to False,
       and the Prefs.xml written above really does carry the key. Fronting the
       window by hand is still a valid way to get unblocked once.

       Log: $LOG"
  fi

  # A dead test runner never quits the game, so stop at once rather than at TIMEOUT.
  if runner_coroutine_died
  then
    kill "$GAME_PID" 2>/dev/null || true
    printf 'Test.log: %s\n' "$TESTLOG" >&2
    die "DevTools' test runner died on an exception, ${elapsed}s in, and the game
       would have idled until the ${TIMEOUT}s ceiling; stopped pid $GAME_PID.
       The game wrote it to stderr only:
$(coroutine_errors)
       stderr: $TESTDATA/stderr.log"
  fi

  alive "$GAME_PID" || break
done

if alive "$GAME_PID"
then
  kill "$GAME_PID" 2>/dev/null || true
  die "timed out after ${TIMEOUT}s; stopped pid $GAME_PID — check $LOG"
fi
CODE=0
wait "$GAME_PID" || CODE=$?
printf 'game exited after ~%ss\n\n' "$elapsed"

[ -f "$LOG" ] || die "no log at $LOG — the game wrote none where this script looks"

# 1.7 prints a stack trace under every log line; the copy this script prints
# from leaves them out.
READABLE="$TESTDATA/Player.readable.log"
grep -v '^    at ' "$LOG" > "$READABLE" || true

# A native crash first, with its own message: it leaves no verdict, and a
# sibling mod once reported one as the stall. By this point the game EXITED by
# itself. A stall never does; the loop above stops those with their own message.
if grep -q "Native Crash Reporting" "$LOG"
then
  printf 'the game CRASHED (native). Top frames:\n' >&2
  grep -E "^#([0-9]|1[0-5]) " "$LOG" | cut -c1-140 >&2 || true
  printf '\n' >&2
  die "native crash: neither the stall nor a wiring problem. See $LOG"
fi

# DevTools' verdict. A pass or a fail needs DevTools' own last line as well as
# the exit code: it writes that line just before it quits, and a game stopped any
# other way can still exit 0.
if [ -f "$TESTLOG" ]
then
  cat "$TESTLOG"
  printf '\nTest.log: %s\n' "$TESTLOG"
else
  printf 'this run wrote no Test.log\n'
fi
printf 'Player.log: %s\n' "$LOG"
VERDICT=""
if grep -q "Test runner finished. Result: Passed" "$TESTLOG" 2>/dev/null
then
  VERDICT=0
elif grep -q "Test runner finished. Result: Failed" "$TESTLOG" 2>/dev/null
then
  VERDICT=1
fi
case "$CODE:$VERDICT" in
  0:0) printf 'devtools run: PASSED\n' ;;
  1:1) printf 'devtools run: FAILED (exit 1): a test failed\n' ;;
  2:*) printf 'devtools run: NOTHING RAN (exit 2); Player.log says why\n' ;;
  *)
    printf 'last lines of the log:\n' >&2
    tail -n 5 "$READABLE" | sed 's/^/  | /' >&2
    if [ -n "$(coroutine_errors)" ]
    then
      printf 'exceptions the game wrote to stderr only:\n%s\n' "$(coroutine_errors)" >&2
    fi
    printf 'devtools run: no verdict (exit %s): the test runner never finished\n' "$CODE"
    [ "$CODE" = "0" ] && CODE=3
    ;;
esac
exit "$CODE"
