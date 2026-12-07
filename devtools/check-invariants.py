#!/usr/bin/env python3
"""Static checks that need no game, no build and no network.

    ./devtools/check-invariants.py

Run it before pushing; CI runs the same script, so a green run here is a green
run there. Exits non-zero on the first category that fails, after reporting
every failure it found.

Each check exists because something broke that way, or because the failure is
silent in game — which is worse, since the symptom then arrives as a player's
screenshot rather than a red line.
"""

import os
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "Source")
# The shipping assembly's project folder, and the tests' own assembly beside it.
MOD_SOURCE = os.path.join(SOURCE, "ShiftChange")
TESTS_SOURCE = os.path.join(SOURCE, "ShiftChange.Tests")
TESTS_CSPROJ = os.path.join(TESTS_SOURCE, "ShiftChange.Tests.csproj")
KEYED = os.path.join(ROOT, "Languages", "English", "Keyed", "ShiftChange.xml")
PREVIEW = os.path.join(ROOT, "About", "Preview.png")

# The suffixes CompShiftStand.ByCatchment appends to a key, one per catchment
# kind ("" for a room). Keep the two in step.
CATCHMENT_SUFFIXES = ("", "Radius", "Area")

# Steam rejects a Workshop preview over 1 MiB. The game does not check:
# Workshop.cs:266-272 tests only that the file exists before handing it to
# SteamUGC.SetItemPreview, so an oversized one fails mid-publish as a bare
# result code, after the mod is already staged in Mods/.
PREVIEW_MAX = 1048576
PREVIEW_WARN = 1000000

# Keys we use that vanilla defines. Ours are all ShiftChange.*; anything else
# here is deliberate reuse and must be justified in this list.
VANILLA_KEYS = {
    "CommandThingSetOwnerLabel",
    # Patch_AllowRemovingTooltip matches the stand's "Allow removing items"
    # toggle by its vanilla LABEL (the command is an anonymous Command_Toggle
    # with no other handle) and APPENDS to its vanilla DESC rather than
    # replacing it, so vanilla's half stays translated in every language.
    "CommandAllowRemovingApparel",
    "CommandAllowRemovingApparelDesc",
    # The Serves menu opens vanilla's own Manage areas dialog under vanilla's
    # label for it, and greys New allowed area at vanilla's own cap with
    # vanilla's reason, so both read as the game's in every language.
    "ManageAreas",
    "MaxAreasReached",
}

failures = []
notes = []


def fail(category, message):
    failures.append("%s: %s" % (category, message))


def cs_files():
    for base, _, names in os.walk(SOURCE):
        if "obj" in base or "bin" in base:
            continue
        for name in names:
            if name.endswith(".cs"):
                yield os.path.join(base, name)


def rel(path):
    return os.path.relpath(path, ROOT)


# ---------------------------------------------------------------- hot reload

# Hot-swapped method bodies execute in a separate assembly and Unity's Mono
# honours only InternalsVisibleTo, so a `private` member or an auto-property's
# backing field throws FieldAccessException the first time a swapped body
# touches it. Both compile clean.
#
# These replace two shell greps that were anchored to the start of a line and
# to a single line respectively, and so missed `static private int x;`,
# `[Attr] private int y;`, `class N { private int z; }`, and EVERY multi-line
# auto-property — the `{` and the `get;` are never on the same line in the
# style this codebase actually writes.
PRIVATE_RE = re.compile(
    r"(?:^|[{;]|\]\s*)\s*(?:(?:static|readonly|volatile|unsafe|new|sealed|override|virtual|extern|partial|async)\s+)*"
    r"private\s+(?!protected)",
    re.M,
)
AUTOPROP_RE = re.compile(r"\{[^{}]*\b(?:get|set)\s*;[^{}]*\}", re.S)


def check_hot_reload():
    for path in cs_files():
        text = open(path, encoding="utf-8").read()
        stripped = re.sub(r"//[^\n]*", "", text)
        stripped = re.sub(r"/\*.*?\*/", "", stripped, flags=re.S)
        for match in PRIVATE_RE.finditer(stripped):
            line = stripped.count("\n", 0, match.start()) + 1
            fail("hot-reload", "%s:%d private member — this codebase is "
                 "internal-by-default" % (rel(path), line))
        for match in AUTOPROP_RE.finditer(stripped):
            body = match.group(0)
            # An expression-bodied or full property is fine; only `get;`/`set;`
            # with no body is an auto-property.
            if re.search(r"\b(?:get|set)\s*;", body) and "=>" not in body:
                line = stripped.count("\n", 0, match.start()) + 1
                fail("hot-reload", "%s:%d auto-property — its backing field is "
                     "private beyond reach of the IVT grants" % (rel(path), line))


# ------------------------------------------------------------ translation keys

# LoadedLanguage.TryGetTextFromKey sets translated = key and returns false with
# no log line, so a key that exists in code but not in the XML renders as the
# raw key on the player's screen and nothing anywhere says so.
def check_translation_keys():
    if not os.path.exists(KEYED):
        fail("keys", "no keyed file at %s" % rel(KEYED))
        return
    defined = set()
    for child in ET.parse(KEYED).getroot():
        if isinstance(child.tag, str):
            defined.add(child.tag)

    used = {}
    for path in cs_files():
        text = open(path, encoding="utf-8").read()
        for match in re.finditer(r'"([A-Za-z0-9_.]+)"\s*\.Translate\s*\(', text):
            used.setdefault(match.group(1), rel(path))
        # A key can also be held in a lookup table and translated through a
        # variable, which the inline form above cannot see — WorkTypeLabels
        # maps a work type's defName to the key that renames it. Matched
        # narrowly, as a two-string dictionary-initializer pair, so this stays
        # a second known shape rather than "any string that resembles a key".
        # The value must carry our own key prefix. Without that the pattern
        # also swallows ordinary two-element defName arrays — new[] { "Research",
        # "Crafting" } reads as a pair — and every one of them lands here as a
        # bogus "uses an undefined key".
        for match in re.finditer(
                r'\{\s*"[A-Za-z0-9_.]+"\s*,\s*"(ShiftChange\.[A-Za-z0-9_.]+)"\s*\}', text):
            used.setdefault(match.group(1), rel(path))
        # A third known shape: a key whose wording follows the stand's
        # catchment goes through CompShiftStand.ByCatchment, which appends the
        # mode's suffix. The base key and every variant are therefore in use,
        # and each must exist, since a missing variant renders as the raw key
        # in that mode only, where nobody testing room mode would see it.
        for match in re.finditer(r'ByCatchment\(\s*"(ShiftChange\.[A-Za-z0-9_.]+)"\s*\)', text):
            for suffix in CATCHMENT_SUFFIXES:
                used.setdefault(match.group(1) + suffix, rel(path))

    for key, where in sorted(used.items()):
        if key in defined or key in VANILLA_KEYS:
            continue
        fail("keys", "%s uses \"%s\" — not in %s, and not an allowed vanilla key"
             % (where, key, rel(KEYED)))

    for key in sorted(defined - set(used) - VANILLA_KEYS):
        fail("keys", "%s defines \"%s\" — nothing uses it" % (rel(KEYED), key))


# ---------------------------------------------------------------- XML bindings

# XML names C# types as strings. Rename the type and the def keeps the old
# name: the comp never attaches, the mod loads without error, the stands look
# entirely normal, and nothing happens. AGENTS.md notes these names are scribed
# into saves, which makes renaming them a deliberate multi-file act — exactly
# the edit that drops one.
def check_xml_bindings():
    declared = set()
    for path in cs_files():
        text = open(path, encoding="utf-8").read()
        for match in re.finditer(r"\b(?:class|struct)\s+([A-Za-z0-9_]+)", text):
            declared.add(match.group(1))

    # Only where XML actually names a TYPE: a Class="" attribute, or an
    # element whose name ends in Class (compClass, driverClass, thingClass,
    # workerClass). Deliberately NOT every "ShiftChange.*" string — the keyed
    # language file is full of ShiftChange.-prefixed translation KEYS, which
    # are not types and are checked separately by check_translation_keys.
    binding = re.compile(
        r'(?:Class\s*=\s*"ShiftChange\.([A-Za-z0-9_]+)"'
        r'|<[A-Za-z0-9_]*[Cc]lass>\s*ShiftChange\.([A-Za-z0-9_]+)\s*</)'
    )
    for base, _, names in os.walk(ROOT):
        if any(part in base for part in (".git", "obj", "bin", "dist", "Languages")):
            continue
        for name in names:
            if not name.endswith(".xml"):
                continue
            path = os.path.join(base, name)
            try:
                text = open(path, encoding="utf-8").read()
            except OSError:
                continue
            for match in binding.finditer(text):
                named = match.group(1) or match.group(2)
                if named not in declared:
                    line = text.count("\n", 0, match.start()) + 1
                    fail("bindings", "%s:%d names ShiftChange.%s — no such type in Source/"
                         % (rel(path), line, named))


# -------------------------------------------------------------------- preview

def check_preview():
    if not os.path.exists(PREVIEW):
        fail("preview", "no About/Preview.png")
        return
    size = os.path.getsize(PREVIEW)
    if size > PREVIEW_MAX:
        fail("preview", "About/Preview.png is %d bytes, over Steam's %d limit"
             % (size, PREVIEW_MAX))
    elif size > PREVIEW_WARN:
        notes.append("About/Preview.png is %d bytes — %.1f%% of Steam's %d "
                     "limit, so any re-export is likely to cross it"
                     % (size, 100.0 * size / PREVIEW_MAX, PREVIEW_MAX))


# ---------------------------------------------------------- workshop comments

# The comment posted under the Workshop item at each update lives in
# media/comments/comment-v*.txt. Steam takes at most 1,000 characters in a
# comment, so a longer draft cannot be posted as written, and the file then
# disagrees with what went out: the v1.4.4, v1.4.7 and v1.4.9 drafts were
# committed at 1,026, 1,035 and 1,170 characters, each cut while posting, and
# stayed that way until they were copied back from Steam. Counted without the
# file's final newline, each newline once. A comment or change note left in
# media/ itself fails too, since the length check reads only media/comments/.
COMMENT_MAX = 1000
COMMENT_NAME = re.compile(r"comment-v.+\.txt")
CHANGELOG_NAME = re.compile(r"changelog-v.+\.bbcode")


def check_workshop_comments():
    media = os.path.join(ROOT, "media")
    if not os.path.isdir(media):
        return
    for name in sorted(os.listdir(media)):
        if COMMENT_NAME.fullmatch(name):
            fail("comment", "media/%s belongs in media/comments/" % name)
        elif CHANGELOG_NAME.fullmatch(name):
            fail("comment", "media/%s belongs in media/changelogs/" % name)
    comments = os.path.join(media, "comments")
    if not os.path.isdir(comments):
        return
    for name in sorted(os.listdir(comments)):
        if not COMMENT_NAME.fullmatch(name):
            continue
        with open(os.path.join(comments, name), encoding="utf-8") as handle:
            text = handle.read().rstrip("\n")
        if len(text) > COMMENT_MAX:
            fail("comment", "media/comments/%s is %d characters; Steam takes at "
                 "most %d in a Workshop comment" % (name, len(text), COMMENT_MAX))


# ------------------------------------------------------------ private tracking

# This repository is public. The backlog and decision log that drive it are not,
# and their identifiers mean nothing to a reader here — a bare "as the tracker
# decided" reference in a source comment points at a document nobody outside
# can open, and leaks how the work is organised into a mod's shipped source.
#
# No literal identifier appears in this file, deliberately: it is on the skip
# list below, so an example written here would be the one place the check
# cannot see.
#
# Write the REASON in the comment instead; the tracking item is where the
# argument lives, not what a stranger reading the code needs.
#
# Caught by hand in review after eight of them reached a pushed branch in one
# session (2026-08-17). Everything below the repo root is scanned except this
# script and the untracked agent context file.
TRACKING_ID = re.compile(r"\b(?:BL|DEC)-\d{3}\b")
TRACKING_SKIP_DIRS = {".git", "obj", "bin", "dist", "node_modules"}
TRACKING_SKIP_FILES = {"check-invariants.py", "CLAUDE.md"}
TRACKING_EXTS = (".cs", ".py", ".sh", ".md", ".xml", ".yml", ".yaml", ".csproj", ".bbcode")


def check_private_tracking_refs():
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in TRACKING_SKIP_DIRS]
        for name in names:
            if name in TRACKING_SKIP_FILES or not name.endswith(TRACKING_EXTS):
                continue
            path = os.path.join(base, name)
            try:
                text = open(path, encoding="utf-8").read()
            except (UnicodeDecodeError, OSError):
                continue
            for number, line in enumerate(text.splitlines(), 1):
                match = TRACKING_ID.search(line)
                if match:
                    fail("tracking-ref",
                         "%s:%d references %s — the tracker is private; state the "
                         "reason in the comment instead"
                         % (rel(path), number, match.group(0)))


# ------------------------------------------------------------- home-dir paths

# An absolute home path in a tracked file does two bad things at once: it names
# the author in a PUBLIC repository, and it pins the script to exactly one
# machine. Both were true here — run-harness, run-scene, publish-workshop and
# rimworld-profile all carried `/Users/<name>/Library/...`, and a media tool
# reached out to a downloads folder for a font.
#
# `$HOME`, `~` and `os.path.expanduser` are all fine and deliberately NOT
# matched: they are the portable forms this check exists to push people toward.
# Only a literal absolute home directory is rejected. Linux and macOS shapes
# both, so a contributor on either produces the same failure.
HOME_PATH = re.compile(r"/(?:Users|home)/[A-Za-z0-9._-]+/")

# Vocabulary from the private working notes that means nothing to a reader of
# this repository. "principal" was the worst of it — 26 comments cited decisions
# as "(principal, DATE)", which names an internal role rather than saying the
# useful part, that the choice was deliberate and why.
INTERNAL_VOCAB = re.compile(r"\bprincipals?\b", re.IGNORECASE)


def check_home_paths():
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in TRACKING_SKIP_DIRS]
        for name in names:
            if name in TRACKING_SKIP_FILES or not name.endswith(TRACKING_EXTS):
                continue
            path = os.path.join(base, name)
            try:
                text = open(path, encoding="utf-8").read()
            except (UnicodeDecodeError, OSError):
                continue
            for number, line in enumerate(text.splitlines(), 1):
                match = INTERNAL_VOCAB.search(line)
                if match:
                    fail("internal-vocab",
                         "%s:%d says %s — that is private working vocabulary. Say "
                         "what a stranger needs instead: that the choice was "
                         "deliberate, and why."
                         % (rel(path), number, match.group(0)))
                match = HOME_PATH.search(line)
                if match:
                    fail("home-path",
                         "%s:%d hardcodes %s — this repository is public, and the "
                         "path pins the script to one machine. Use $HOME, ~ or "
                         "os.path.expanduser, with an env override where the "
                         "location can differ."
                         % (rel(path), number, match.group(0)))


# ------------------------------------------------------------ comment history

# AGENTS.md, "Comments": a comment states the fact the code depends on and
# carries no history. A date says when something was learned, not what is true,
# and a `File.cs:123` citation into the game goes stale with every update and
# points a contributor at a decompile they do not have. Both are mechanical to
# spot, so neither is left to review. History belongs in git and CHANGELOG.md.
#
# Only the comment part of a line is read: string literals are blanked first, so
# a date or a path inside a string, which is code, passes.
COMMENT_DATE = re.compile(r"\b(?:19|20)\d{2}-(?:0[1-9]|1[0-2])(?:-\d{2})?\b")
COMMENT_CITATION = re.compile(r"\b[\w.]+\.(?:cs|xml):\d+")
STRING_LITERAL = re.compile(r'@"(?:""|[^"])*"|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])\'')


def comment_part(line):
    """The text after a line's `//`, or None, with string literals blanked."""
    code = STRING_LITERAL.sub('""', line)
    start = code.find("//")
    return None if start < 0 else code[start:]


def check_comment_history():
    for path in cs_files():
        lines = open(path, encoding="utf-8").read().split("\n")
        for number, line in enumerate(lines, 1):
            comment = comment_part(line)
            if comment is None:
                continue
            match = COMMENT_DATE.search(comment)
            if match:
                fail("comment-history",
                     "%s:%d dates a comment (%s) — say what is true, and leave when "
                     "it was learned to git and CHANGELOG.md"
                     % (rel(path), number, match.group(0)))
            match = COMMENT_CITATION.search(comment)
            if match:
                fail("comment-history",
                     "%s:%d cites %s — line numbers move with every game update; "
                     "name the type and method in words instead"
                     % (rel(path), number, match.group(0)))


# ----------------------------------------------------------------- patch roots

# ModContentPack.LoadPatches discards EVERY operation in a file whose root is
# not exactly <Patch>, with one log line as the only symptom. The engine walks
# Patches/ with SearchOption.AllDirectories, so this must recurse too — the
# shell check it replaces globbed Patches/*.xml and would miss a compat patch
# in a subfolder.
def check_patch_roots():
    patches = os.path.join(ROOT, "Patches")
    if not os.path.isdir(patches):
        return
    for base, _, names in os.walk(patches):
        for name in names:
            if not name.endswith(".xml"):
                continue
            path = os.path.join(base, name)
            root = ET.parse(path).getroot().tag
            if root != "Patch":
                fail("patch-root", "%s root is <%s> — must be <Patch>, or every "
                     "operation in the file is silently discarded" % (rel(path), root))


# -------------------------------------------------------------- harness gating

# The harness's cases are DevTools tests in an assembly of their own,
# Source/ShiftChange.Tests, built into Tests/, which the game loads only while
# DevTools is active and which the packaging steps hold back
# (check-shipped-tests.py checks both).
# So the shipping project holds no harness or test code at all, the mod loads
# the same without DevTools, and the tests run against the very dll that
# ships. Three properties keep it that way, none of them visible
# at a glance:
#
#   1. Nothing under Source/ShiftChange is harness or test code: no file named
#      for the harness, none that uses DevTools. Either would compile into the
#      shipping dll and put the harness in a player's install.
#
#   2. No dev-only launch flag is read there either.
#
#   3. The shipping project defines no HARNESS, so a HARNESS guard there only
#      means something in a file the tests compile too (the fixture primitives
#      they share with the scene stages). Such a file is guarded whole, and any
#      other file there that names HARNESS is dead code waiting to be wired in.
#
# check-shipped-dll.py asserts the outcome on the artifact; this asserts the
# shape of the source, which is where the mistake is actually made. Neither
# subsumes the other: a self-contained harness file named something else
# entirely passes rule 1 here and is caught there by the "harness" token sweep.
def tests_linked_sources():
    """The files under the mod's project that the tests' project compiles too."""
    linked = set()
    for include in re.findall(r'<Compile Include="([^"]+)"',
                              open(TESTS_CSPROJ, encoding="utf-8").read()):
        linked.add(os.path.normpath(os.path.join(TESTS_SOURCE, include)))
    return linked


def check_harness_gating():
    if not os.path.isfile(TESTS_CSPROJ):
        fail("harness", "%s is missing" % rel(TESTS_CSPROJ))
        return
    linked = tests_linked_sources()
    for path in linked:
        if not path.startswith(MOD_SOURCE + os.sep) or not os.path.isfile(path):
            fail("harness", "the tests link %s, which is not a file of the mod's "
                 "project" % rel(path))
    for path in cs_files():
        if not path.startswith(MOD_SOURCE + os.sep):
            continue
        text = open(path, encoding="utf-8").read()
        lines = text.split("\n")
        if "Harness" in os.path.basename(path) or re.search(r"^\s*using DevTools\b", text, re.M):
            fail("harness", "%s is harness or test code in the mod's project — it "
                 "would compile into the shipping dll; it belongs in %s"
                 % (rel(path), rel(TESTS_SOURCE)))
        if "CommandLineArgPassed" in text:
            fail("harness", "%s reads a launch flag — dev-only flags are not a "
                 "player's to carry" % rel(path))
        guards = [i for i, line in enumerate(lines)
                  if line.lstrip().startswith("#") and re.search(r"\bHARNESS\b", line)]
        if not guards:
            continue
        if os.path.normpath(path) not in linked:
            fail("harness", "%s names HARNESS, which the mod's project never defines "
                 "and the tests do not compile this file" % rel(path))
            continue
        guard = whole_file_guard(lines)
        if len(guards) > 1 or guard is None or "HARNESS" not in guard:
            fail("harness", "%s is shared with the tests, so its HARNESS guard is "
                 "whole-file: one `#if` as its first code line, `#endif` as its "
                 "last" % rel(path))
        if any(line.strip() == "#else" for line in lines):
            fail("harness", "%s has an `#else` under its guard — that is shipping "
                 "code living inside a dev file; move it out" % rel(path))


# ------------------------------------------------------------------ dev folder

# Source/ShiftChange/Dev/ holds what compiles only into a dev build: the scene
# stages and the debug menu (SCENES), the hot-reload rig (DEBUG), and the
# fixtures the stages share with the tests. Every file there is guarded whole,
# and no file in the mod's project guarded whole by a dev symbol sits anywhere
# but Dev/, so everything else there is what ships. An inline `#if DEBUG` in a
# shipping file (HarmonyInit) is not a whole-file guard and stays allowed. The
# tests' own project ships nothing, so this does not look at it.
DEV_SYMBOLS = {"SCENES", "DEBUG", "HARNESS"}


def whole_file_guard(lines):
    """The condition of the #if that opens a file's code, when its #endif closes it."""
    code = [i for i, line in enumerate(lines)
            if line.strip() and not line.lstrip().startswith("//")]
    if not code or not lines[code[0]].startswith("#if"):
        return None
    depth = 0
    for i in code:
        directive = lines[i].strip()
        if directive.startswith("#if"):
            depth += 1
        elif directive.startswith("#endif"):
            depth -= 1
            if depth == 0:
                return lines[code[0]][3:].strip() if i == code[-1] else None
    return None


def check_dev_folder():
    for path in cs_files():
        if not path.startswith(MOD_SOURCE + os.sep):
            continue
        guard = whole_file_guard(open(path, encoding="utf-8").read().split("\n"))
        symbols = set(re.findall(r"[A-Za-z_]\w*", guard or ""))
        dev_only = bool(symbols) and symbols <= DEV_SYMBOLS
        if "/Dev/" in path:
            if not dev_only:
                fail("dev", "%s is in Dev/ but is not guarded whole by SCENES, DEBUG "
                     "or HARNESS — it would ship" % rel(path))
        elif dev_only:
            fail("dev", "%s is dev-only (`#if %s` around the whole file) but sits "
                 "outside Dev/ — move it there, so the tree shows what ships"
                 % (rel(path), guard))


def main():
    check_hot_reload()
    check_translation_keys()
    check_xml_bindings()
    check_preview()
    check_workshop_comments()
    check_patch_roots()
    check_private_tracking_refs()
    check_home_paths()
    check_comment_history()
    check_harness_gating()
    check_dev_folder()

    for note in notes:
        print("note: %s" % note)
    for failure in failures:
        print("FAIL %s" % failure)
    if failures:
        print("\n%d problem(s)" % len(failures))
        return 1
    print("static invariants: all clear")
    return 0


if __name__ == "__main__":
    sys.exit(main())
