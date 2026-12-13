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
te_watch_game "$GAME_PID"
elapsed=$WATCH_ELAPSED
quiet=$WATCH_QUIET
evidence=$WATCH_EVIDENCE
case "$WATCH_VERDICT" in
  log-cap)
    kill "$GAME_PID" 2>/dev/null || true
    die "the log went silent because RimWorld STOPPED LOGGING, not because the
       game is blocked: it hit its own message cap, which is what happens when
       something throws every frame. That is a fault in the mod list under test.
       This is NOT the focus stall, whatever the timing looks like.

$evidence
       Log: $LOG"
    ;;
  startup-stall)
    kill "$GAME_PID" 2>/dev/null || true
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
    ;;
  runner-died)
    kill "$GAME_PID" 2>/dev/null || true
    printf 'Test.log: %s\n' "$TESTLOG" >&2
    die "DevTools' test runner died on an exception, ${elapsed}s in, and the game
       would have idled until the ${TIMEOUT}s ceiling; stopped pid $GAME_PID.
       The game wrote it to stderr only:
$(coroutine_errors)
       stderr: $TESTDATA/stderr.log"
    ;;
  timeout)
    kill "$GAME_PID" 2>/dev/null || true
    die "timed out after ${TIMEOUT}s; stopped pid $GAME_PID — check $LOG"
    ;;
esac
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
