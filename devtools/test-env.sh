# Sourced, not run: the isolated game that devtools/run-harness.sh and
# devtools/test-game.sh both start the tests in. One copy, so the two ways of
# running them cannot drift apart: what one isolates, the other does too.
#
#   REPO=<checkout> . devtools/test-env.sh
#   TESTDATA=... TESTHOME=...    the caller's own folders, then
#   te_game_paths                 and the te_ steps below, in the order
#                                 run-harness.sh calls them
#
# die() exits the caller; a caller that must report a failure some other way
# defines its own after sourcing this.

# Derived from $HOME, never written out. These were absolute paths carrying a
# home directory, in a public repository — and they made the scripts run on
# exactly one machine. Override either for a non-default Steam library.
STEAM_GAME="$HOME/Library/Application Support/Steam/steamapps/common/RimWorld"
APP="${RIMWORLD_APP:-$STEAM_GAME/RimWorld.app}"
LIVE_CONFIG="${RIMWORLD_CONFIG:-$HOME/Library/Application Support/RimWorld/Config/ModsConfig.xml}"

# The DevTools build the tests need: their allowances use the stack-qualified attributes that
# pull request adds.
DEVTOOLS_NEEDS="DevTools from SmashPhil/DevTools develop at b624960 or later"

# The seeded runInBackground value, overridable ONLY so the A/B that justified
# it can be re-run without editing this file:
#
#   HARNESS_RUN_IN_BACKGROUND=False devtools/run-harness.sh
#
# True is the shipped default and the one every ordinary run should use. See
# the Prefs.xml block below for what it does and does not explain.
RUN_IN_BACKGROUND="${HARNESS_RUN_IN_BACKGROUND:-True}"

# Harmony, Core, Odyssey (the outfit stand is Odyssey content) and us. Vanilla
# Apparel Expanded is deliberately absent: the fixture falls back to vanilla
# apparel, displaces two garments instead of one, and drops the VEF Core
# dependency VAE drags in.
MINIMAL_MODS=(
  brrainz.harmony
  ludeon.rimworld
  ludeon.rimworld.odyssey
  mrbeverage.shiftchange
)

# --with=<packageId>, repeatable: a mod added to the minimal list, for a case
# that tests us against it and is a known gap without it. It goes in ahead of
# this mod, which sorts after the mods it patches (About.xml's loadAfter). Not
# with --full, whose list is yours as it stands. Its own dependencies are not
# followed, so name those too. Ids are written lowercase, as the game writes
# them: ModsConfig.IsActive lowercases only its argument, so a mixed-case entry
# in the file never matches.
EXTRA_MODS=()

# --with-after=<packageId>, repeatable: the same, but loaded after this mod,
# against its loadAfter. loadAfter only warns, so a hand-sorted list can load
# them this way round; this is how a case shows it works in both orders.
EXTRA_AFTER=()

# Set by the caller from its own options before te_write_mods_config.
FULL=0
ALONGSIDE=0

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
realpath_of() { python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$1"; }

# The game, its Mods folder and the logs it writes under TESTHOME.
te_game_paths() {
  # 1.6's binary is "RimWorld by Ludeon Studios" in RimWorldMac.app, where DevTools
  # does not run.
  GAME_DIR="$(dirname "$APP")"
  BIN="$APP/Contents/MacOS/RimWorld"
  [ -x "$BIN" ] \
    || die "no RimWorld 1.7 binary in $APP. DevTools runs on 1.7 only; set RIMWORLD_APP
         to its RimWorld.app."
  # Data, Mods and Version.txt sit inside the app from 1.7.5031 (2026-12-06), beside it before.
  DATA_DIR="$GAME_DIR"
  if [ -f "$APP/Version.txt" ]; then DATA_DIR="$APP"; fi
  MODS_DIR="$DATA_DIR/Mods"
  LOG="$TESTHOME/Library/Application Support/Ludeon Studios/RimWorld by Ludeon Studios/Logs/Player.log"
  TESTLOG="$TESTHOME/Library/Application Support/ludeon.rimworld/Test.log"
}

# Stops unless no RimWorld is running, or ALONGSIDE=1.
te_refuse_running_game() {
  # The instance this script starts is tracked by PID and is the only one it ever
  # waits on or signals. Another instance already running is somebody's colony
  # with unsaved progress in it — the safe default is to stop, and `--alongside`
  # is the deliberate opt-in for when that has been confirmed free or the machine
  # can carry both.
  #
  # Whatever happens, this script never kills a game it did not start. If you are
  # about to reach for `pkill` to get past this message: don't. Ask.
  #
  # 1.6's process is "RimWorld by Ludeon Studios" and 1.7's is "RimWorld"; either
  # one is somebody's game, whichever layout this run uses.
  if { pgrep -x "RimWorld by Ludeon Studios" >/dev/null || pgrep -x RimWorld >/dev/null; } \
    && [ "$ALONGSIDE" = "0" ]
  then
    die "RimWorld is already running, and this script will not touch it.
         Confirm that instance is free and quit it by hand, or pass --alongside
         (HARNESS_ALONGSIDE=1 under dotnet test) to start a second, fully
         isolated one beside it."
  fi
}

# Workshop mods, Harmony among them, load only while Steam runs.
te_require_steam() {
  pgrep -x steam_osx >/dev/null \
    || die "Steam is not running, and without it no Workshop mod loads, Harmony included."
}

# Sets DEVTOOLS_DLL to the DevTools build the game will load, and checks it.
te_devtools_dll() {
  # The build compiles against the DevTools dll the game will load, for the same
  # reason the load-path check below exists: what is tested is what the game reads.
  [ -e "$MODS_DIR/DevTools" ] \
    || die "the tests need a build of $DEVTOOLS_NEEDS at $MODS_DIR/DevTools"
  DEVTOOLS_DLL="$(realpath_of "$MODS_DIR/DevTools")/1.7/Assemblies/DevTools.dll"
  [ -f "$DEVTOOLS_DLL" ] \
    || die "no DevTools.dll at $DEVTOOLS_DLL; build $DEVTOOLS_NEEDS"
  # An older build would fail in the compiler, far from the reason.
  grep -a -q WarningsAllowedFromAttribute "$DEVTOOLS_DLL" \
    || die "$DEVTOOLS_DLL has no WarningsAllowedFrom; build $DEVTOOLS_NEEDS"
}

# Stops unless Mods/ShiftChange is this checkout.
te_check_load_path() {
  # THE BUILD IS NOT THE THING THE GAME LOADS.
  #
  # -savedatafolder isolates Config, Saves and Prefs, but NOT the mod itself:
  # the game reads Mods/ShiftChange out of the app bundle, and whatever that
  # resolves to is what gets tested. Three ways it has pointed somewhere else:
  # a release-staging COPY left in place (twice, and a green run silently
  # asserted against pre-fix bits), and a git worktree, where the build lands in
  # one checkout while the symlink still names another.
  #
  # Without this check the failure is a PASS, which is the worst shape a test
  # result can take. Compare canonical paths and refuse.
  MODS_ENTRY="$MODS_DIR/ShiftChange"
  [ -e "$MODS_ENTRY" ] || die "no Mods/ShiftChange entry — the game cannot load this mod at all"
  ENTRY_REAL="$(realpath_of "$MODS_ENTRY")"
  REPO_REAL="$(realpath_of "$REPO")"
  if [ "$ENTRY_REAL" != "$REPO_REAL" ]
  then
    die "the game would NOT load the checkout under test.

         tested: $REPO_REAL
         loads:  $ENTRY_REAL

         Point Mods/ShiftChange at the checkout under test and run again. If the
         entry is a real directory rather than a symlink, it is release-staging
         residue — park it, do not delete it, and restore the symlink."
  fi
}

# A fresh TESTDATA holding the mod list: FULL, EXTRA_MODS and EXTRA_AFTER choose it.
te_write_mods_config() {
  rm -rf "$TESTDATA"
  mkdir -p "$TESTDATA/Config"

  if [ "$FULL" = "1" ]
  then
    [ -f "$LIVE_CONFIG" ] || die "no live ModsConfig.xml to copy from"
    # Read-only copy. The live file is never written.
    cp "$LIVE_CONFIG" "$TESTDATA/Config/ModsConfig.xml"
    printf 'mod list: yours, copied (not swapped)\n'
    # DevTools goes in just ahead of this mod, unless the list has it already.
    python3 - "$TESTDATA/Config/ModsConfig.xml" <<'PY' || die "could not add DevTools to the copied mod list"
import sys
import xml.etree.ElementTree as ET

path = sys.argv[1]
tree = ET.parse(path)
active = tree.getroot().find("activeMods")
ids = [(li.text or "").strip().lower() for li in active]
if "mrbeverage.shiftchange" not in ids:
    sys.exit("Shift Change is not active in the copied mod list")
if "smashphil.devtools" not in ids:
    at = ids.index("mrbeverage.shiftchange")
    li = ET.Element("li")
    li.text = "smashphil.devtools"
    li.tail = active[at - 1].tail if at > 0 else active.text
    active.insert(at, li)
    tree.write(path, encoding="utf-8", xml_declaration=True)
PY
    printf 'mod list: plus DevTools, ahead of this mod\n'
  else
    if [ -f "$DATA_DIR/Version.txt" ]
    then
      version="  <version>$(head -n 1 "$DATA_DIR/Version.txt" | tr -d '\r\n')</version>"
    else
      version="$(grep -m1 '<version>' "$LIVE_CONFIG" 2>/dev/null)" \
        || die "no Version.txt in $DATA_DIR and no version in $LIVE_CONFIG to stamp the mod list with"
    fi
    {
      printf '<?xml version="1.0" ?>\n<ModsConfigData>\n'
      printf '%s\n  <activeMods>\n' "$version"
      for mod in "${MINIMAL_MODS[@]}"
      do
        if [ "$mod" = "mrbeverage.shiftchange" ]
        then
          printf '    <li>smashphil.devtools</li>\n'
          for extra in ${EXTRA_MODS[@]+"${EXTRA_MODS[@]}"}
          do
            printf '    <li>%s</li>\n' "$extra"
          done
        fi
        printf '    <li>%s</li>\n' "$mod"
      done
      for extra in ${EXTRA_AFTER[@]+"${EXTRA_AFTER[@]}"}
      do
        printf '    <li>%s</li>\n' "$extra"
      done
      printf '  </activeMods>\n  <knownExpansions>\n'
      printf '    <li>ludeon.rimworld.odyssey</li>\n'
      printf '  </knownExpansions>\n</ModsConfigData>\n'
    } > "$TESTDATA/Config/ModsConfig.xml"
    xmllint --noout "$TESTDATA/Config/ModsConfig.xml" || die "generated mod list is not well-formed"
    printf 'mod list: minimal (%s mods and DevTools, isolated)\n' \
      "$(( ${#MINIMAL_MODS[@]} + ${#EXTRA_MODS[@]} + ${#EXTRA_AFTER[@]} ))"
  fi
}

# The game's Prefs.xml in TESTDATA.
te_write_prefs() {
  # SEED Prefs.xml, AND THE REASON IS THE STALL.
  #
  # A fresh -savedatafolder has no Prefs.xml, so the test instance starts on
  # RimWorld's DEFAULTS — and the default is fullscreen. On macOS that instance
  # then asks for a fullscreen space it cannot have, logs
  #
  #   setPresentationOptions called with NSApplicationPresentationFullScreen
  #   when there is no visible fullscreen window; this call will be ignored
  #
  # and is left with no compositing window at all: the log stops around line 50
  # and the process sits near 0% CPU until something kills it.
  #
  # THIS IS NOT A PROVEN FIX, and the first version of this comment claimed it
  # was. Seeding windowed prefs was followed by one clean pass and then, on the
  # very next run, an identical stall (2026-09-04, 1 for 2). The pass also came
  # straight after an attempt where the window was being fronted by hand, so
  # focus was never controlled for; the measurement below controls it. Windowed
  # and muted is kept because it is the right shape for a throwaway test
  # instance, not because it cures anything.
  #
  # runInBackground, WHICH IS THE STALL FIX.
  #
  # `runInBackground` is one of RimWorld's own preferences (Verse/PrefsData.cs:68)
  # and it DEFAULTS TO FALSE — the field has no initializer, and PrefsData.Apply()
  # hands it straight to Unity as `Application.runInBackground` (:153). A fresh
  # -savedatafolder therefore produced a test instance with it OFF, while a real
  # player's config, having been through the options screen, may well have it on.
  # That was an uncontrolled difference between the instance that stalls and the
  # instance that does not, and it went unnoticed through every session that
  # debugged this.
  #
  # MEASURED 2026-09-11, and it is THE FIX. Six runs on the minimal list with
  # focus deliberately held on another application for the whole of every run:
  #
  #   True  -> PASSED 3/3, startup in 20s
  #   False -> STALLED 3/3, log frozen at 48 lines, ~0.8% CPU, killed at 120s
  #
  # Then --full against the real mod list, unfocused and unattended end to end:
  # 35 passed, 0 failed, 3 known gaps in 166s, with the game never once holding
  # the foreground. That is the whole point of the flag being here.
  #
  # WHY IT LANDS EARLY ENOUGH TO MATTER, because a wrong prediction was written
  # in this very comment three days before the measurement. Prefs.Init() ENDS
  # with an unqualified Apply() (Prefs.cs:861) — a grep for `Prefs.Apply` does not
  # find it — and Prefs.Init() runs inside Root.CheckGlobalInit() (Root.cs:104),
  # right after the version banner. PrefsData.Apply() then sets the flag (:153)
  # and IMMEDIATELY reconfigures the resolution (:154-161). So the flag is set
  # just before a Unity window/surface rebuild, which is exactly the operation
  # that needs a live update loop — and exactly what the asset-unload block at
  # the end of every stalled log is.
  #
  # Root.cs:72 sets the same flag true unconditionally, which is what the earlier
  # prediction leaned on. It is TOO LATE: it sits after CheckGlobalInit() returns,
  # and with the pref false an unfocused instance never gets that far.
  #
  # Written into the throwaway folder
  # that is rm -rf'd at the top of every run; the real Prefs.xml is never read or
  # touched. Only the keys that matter are set — RimWorld fills in every absent
  # field with its own default.
  {
    printf '<?xml version="1.0" encoding="utf-8"?>\n<PrefsData>\n'
    printf '  <screenWidth>1280</screenWidth>\n'
    printf '  <screenHeight>720</screenHeight>\n'
    printf '  <fullscreen>False</fullscreen>\n'
    printf '  <runInBackground>%s</runInBackground>\n' "$RUN_IN_BACKGROUND"
    # The game runs with -NoWindow, and at the system's UI scale it measures
    # itself under its 1024x768 floor and logs "Resolution too small" once, which
    # fails whichever DevTools test is running. Both scaling keys are needed for a
    # UI scale of 1.
    printf '  <uiScale>1</uiScale>\n'
    printf '  <scaleRelativeToSystem>True</scaleRelativeToSystem>\n'
    printf '  <ignoreSystemScaling>True</ignoreSystemScaling>\n'
    printf '  <volumeMaster>0</volumeMaster>\n'
    printf '</PrefsData>\n'
  } > "$TESTDATA/Config/Prefs.xml"
  xmllint --noout "$TESTDATA/Config/Prefs.xml" || die "generated Prefs.xml is not well-formed"
  printf 'display: none (-NoWindow), muted, runInBackground=%s\n' "$RUN_IN_BACKGROUND"
}

# TESTHOME, with this run's logs cleared.
te_prepare_home() {
  # The game's own HOME. The folder must exist before the game asks for it,
  # DevTools' log folder too (without it the run never finishes), and the Steam
  # link keeps the Workshop reachable from it. The logs go, so every one read
  # below was written by this run.
  mkdir -p "$TESTHOME/Library/Application Support/ludeon.rimworld"
  ln -sfn "$HOME/Library/Application Support/Steam" "$TESTHOME/Library/Application Support/Steam"
  rm -f "$LOG" "$(dirname "$LOG")/Player-prev.log" "$TESTLOG"
}
