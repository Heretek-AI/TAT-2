#!/usr/bin/env python3
"""W10-A literal-grep gate (stdlib only; exit 0/1).

Two independent scans, because the two classes need opposite treatment:

1. **Code-only** (`game/src/**/*.gd`): strip `#` comments and every string
   literal, then require 0 hits of the port-invented formulas
   `maxi(100`, `count % 12`, `3 + count % 2`. The explanatory comments in
   `game/src/core/save_system.gd` and `game/src/missions/mission_controller.gd`
   that document the removals therefore stay legal; a live formula does not.

2. **String literals only** (`game/src/ui/**`): require 0 hits of the invented
   post-match rating vocabulary `GHOST`, `BRAWLER`, `CONSTABULARY`. The removal
   comment in `game/src/ui/hud.gd` is a comment, not a literal, so it does not
   trip the gate; a genuine rating label would.

The scan is deliberately literal (no word boundaries, no case folding): the
tokens are the defect signatures, and the lower-case/Title-case words in the
game ("were ghosts", "The Constable's Due") are authored prose, not labels.
Multi-line GDScript strings are sliced per line, which is sufficient here: the
signatures are single-line labels.

Prints `LITERAL_GREPS PASS code_hits=0 ui_rating_literals=0 files=<n>` on
success and one `LITERAL_GREPS FAIL file:line: pattern: text` line per hit plus
a summary on failure.
"""

from __future__ import annotations

import re
import shlex
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "game" / "src"
UI = SRC / "ui"

CODE_PATTERNS = (
    "maxi(100",
    "count % 12",
    "3 + count % 2",
    # #4: no runtime GDScript compilation on the game path (Den load, guard
    # carry). A checked-in script or preload is the supported form.
    "GDScript.new()",
    ".source_code",
)
UI_RATING_WORDS = ("GHOST", "BRAWLER", "CONSTABULARY")

# 3. **Shell flock**: a live `flock ... -c` re-parses a caller-built string
# through `sh -c`. The class was closed in #43; this scan keeps it closed.
# It tokenizes with shlex (quotes removed) and scans every tracked *.sh, so a
# quoted/ANSI-C `-c` or a script outside build/qa cannot slip through.
# GAMMA-SEC-02 (G-06): the scan is an allowlist, not a `-c` denylist. A direct
# `-c`/`--command` token is a hit, and so is any dynamism in the flock command
# line — command substitution, backticks, ANSI-C quoting — or the standalone
# expansion of a variable assigned through one of those
# (`FLC="$(printf '%s' -c)"` produced `-c` with no literal token). Pure
# arithmetic `$((...))` is integer-domain, attached values (`--tag=$TAG`,
# `$ROOT/tools/godot`) are child argv data, and simple expansions of
# statically-assigned variables (`$LOCK`, `${LAUNCH[@]}`) cannot take option
# position, so they pass. Redirection targets and non-command mentions
# (`chmod +x "$STUB/flock"`, `>"$STUB/flock"`) are not invocations.
SH_MIN_FILES = 40

_ASSIGN_NAME_RE = re.compile(
    r"^([A-Za-z_][A-Za-z0-9_]*)(?:\[[^]]*\])?\+?=(.*)$", re.DOTALL
)
_ASSIGN_PREFIX_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*\+?=")
_ARITH_RE = re.compile(r"\$\(\(.*?\)\)")


def _rhs_is_dynamic(rhs: str) -> bool:
    """True when the assignment RHS is re-evaluated to an unknown string.

    Pure arithmetic `$((...))` is integer-domain (it can only yield a number
    or fail the script), so it is not dynamic. Command substitution `$(...)`,
    backticks and ANSI-C `$'...'` can produce any string, including `-c`.
    """
    scrubbed = _ARITH_RE.sub("", rhs)
    return "$(" in scrubbed or "`" in scrubbed or "$'" in scrubbed


def _token_expands_standalone(token: str, name: str) -> bool:
    """True when the whole token is just the expansion of `name`.

    `--tag=$TAG`, `$ROOT/tools/godot` and `--nav=$NAV_JSON` are *attached*
    values: they flow to the child as one argv element and cannot become a
    re-parsed option. Only a standalone `"$FLC"` / `$FLC` / `${FLC}` /
    `"${FLC[@]}"` can take command or option position, so only that is a hit.
    """
    if token == f"${name}":
        return True
    if token.startswith("${" + name):
        rest = token[len(name) + 2 :]
        return rest == "" or rest[0] in "}:/-#%^*+,@*?!["
    return False


# Tokens that may legally precede the `flock` command word on a logical line
# (`if ! flock ...`, `FOO=bar flock ...`). A `chmod` subject or a `>` target
# is not an invocation. Transparent wrappers (`env`, `command`, `nohup`,
# `setsid`, `stdbuf`) execute their arguments without re-parsing, so
# `env flock ... -c` is still a live command-mode invocation.
_FLOCK_PREFIX_OK = frozenset(
    {
        "if",
        "then",
        "elif",
        "else",
        "while",
        "until",
        "do",
        "!",
        "{",
        "(",
        "&&",
        "||",
        "&",
        ";",
    }
)
_TRANSPARENT_WRAPPERS = frozenset(
    {"env", "command", "builtin", "nohup", "setsid", "stdbuf"}
)


def collect_tainted_vars(text: str) -> set[str]:
    """Variables whose assignment RHS is re-evaluated by the shell.

    `FLC="$(printf '%s' -c)"` produces `-c` with no literal token, so any
    variable assigned through command substitution, backticks or ANSI-C
    quoting is tainted. Pure arithmetic `$((...))` is integer-domain and not
    dynamic. The canonical `ROOT="$(cd ... && pwd)"` repo-root idiom is
    exempt (it cannot yield an option and every wrapper needs it).
    """
    tainted: set[str] = set()
    for _lineno, logical in sh_logical_lines(text):
        stripped = strip_shell_comment(logical)
        if not stripped.strip():
            continue
        try:
            tokens = shlex.split(stripped, comments=False, posix=True)
        except ValueError:
            for m in re.finditer(r"([A-Za-z_][A-Za-z0-9_]*)\+?=", stripped):
                rhs = stripped[m.end() :]
                if _rhs_is_dynamic(rhs):
                    if not (m.group(1) == "ROOT" and "$(cd" in rhs):
                        tainted.add(m.group(1))
            continue
        for token in tokens:
            m = _ASSIGN_NAME_RE.match(token)
            if not m:
                continue
            name, rhs = m.group(1), m.group(2)
            if name == "ROOT" and "$(cd" in rhs:
                continue
            if _rhs_is_dynamic(rhs):
                tainted.add(name)
    return tainted


def _is_flock_invocation(tokens: list[str], index: int) -> bool:
    """True when the `flock`-named token is the line's command, not data."""
    if tokens[index][:1] in "<>":
        return False
    preds = tokens[:index]
    for i in range(len(preds) - 1, -1, -1):
        t = preds[i]
        if t in ("&&", "||", "&") or t == ";" or t.endswith(";"):
            preds = preds[i + 1 :]
            break
    for tok in preds:
        if tok in _FLOCK_PREFIX_OK:
            continue
        if tok in _TRANSPARENT_WRAPPERS:
            continue
        if _ASSIGN_PREFIX_RE.match(tok):
            continue
        return False
    return True


def scan_flock_text(text: str) -> list[tuple[int, str]]:
    """Return [(lineno, marked_line)] flock hits for one shell file's text."""
    var_c_names = [
        name
        for name in re.findall(
            r"(?:(?<=^)|(?<=[;\s]))([A-Za-z_][A-Za-z0-9_]*)=[\"']?(?:-c|--command(?:=[^\s;]*)?)[\"']?(?=[;\s]|$)",
            text,
            re.MULTILINE,
        )
    ]
    tainted_vars = collect_tainted_vars(text)
    hits: list[tuple[int, str]] = []
    for lineno, logical in sh_logical_lines(text):
        try:
            if logical.lstrip().startswith("#"):
                continue
            stripped = strip_shell_comment(logical)
            tokens = shlex.split(stripped, comments=False, posix=True)
        except ValueError:
            if "flock" in logical:
                hits.append((lineno, logical.strip() + " [unparseable]"))
            continue
        indices = [
            i
            for i, token in enumerate(tokens)
            if token.rsplit("/", 1)[-1] == "flock"
        ]
        if not indices:
            continue
        for index in indices:
            if not _is_flock_invocation(tokens, index):
                continue
            rest = tokens[index + 1 :]
            rest_text = " ".join(rest)
            if any(
                token in ("-c", "--command") or token.startswith("--command=")
                for token in rest
            ):
                hits.append((lineno, logical.strip()))
                break
            flock_seg = stripped[stripped.find("flock"):]
            if "$(" in rest_text or "`" in rest_text or "$'" in flock_seg:
                # Direct dynamism in the flock command segment only: an
                # unrelated `$(...)` elsewhere on the logical line
                # (`TAG=$(date); flock ...`) is not a flock hit. Note `$'`
                # is checked in the raw segment because shlex strips its
                # quotes (`$'\x2dc'` -> `$\x2dc` in tokens).
                hits.append((lineno, logical.strip() + " [dynamic]"))
                break
            if any(
                any(_token_expands_standalone(token, name) for token in rest)
                for name in var_c_names
            ):
                # `FLC=-c; flock "$LOCK" "$FLC" ...` — an indirect -c, but only
                # when the variable stands alone. Attached values
                # (`--tag=$FLC`, `$ROOT/$FLC`) are child argv data and cannot
                # take option position.
                hits.append((lineno, logical.strip() + " [indirect]"))
                break
            if any(
                any(_token_expands_standalone(token, name) for token in rest)
                for name in tainted_vars
            ):
                # `FLC="$(printf '%s' -c)"; flock "$LOCK" "$FLC" ...` — an option
                # produced without any literal token. Attached values
                # (`--tag=$TAG`, `$ROOT/tools/godot`) are child argv data and
                # cannot take option position, so only standalone expansions hit.
                hits.append((lineno, logical.strip() + " [indirect-dynamic]"))
                break
            if re.search(r"\$'.*\\[xXuU0-9]", flock_seg):
                # ANSI-C quoting can spell `-c` without the literal token
                # (`$'\x2dc'` / `$'\055c'`); no legitimate flock needs it.
                # Scoped to the raw flock segment (shlex strips the quotes).
                hits.append((lineno, logical.strip() + " [ansi-c]"))
                break
    return hits


def split_code_and_literals(line: str) -> tuple[str, list[str]]:
    """Return (code, literals) for one GDScript line.

    `code` has every string literal replaced by a space and the `#` comment
    removed. `literals` holds the decoded-enough literal contents (escapes are
    kept verbatim: the gate searches for words, not values).
    """
    code: list[str] = []
    literals: list[str] = []
    i = 0
    n = len(line)
    while i < n:
        ch = line[i]
        if ch == "#":
            break
        if ch in ('"', "'"):
            quote = ch
            i += 1
            buf: list[str] = []
            while i < n:
                c = line[i]
                if c == "\\" and i + 1 < n:
                    buf.append(line[i : i + 2])
                    i += 2
                    continue
                if c == quote:
                    i += 1
                    break
                buf.append(c)
                i += 1
            literals.append("".join(buf))
            code.append(" ")
            continue
        code.append(ch)
        i += 1
    return "".join(code), literals


def rel(path: Path) -> str:
    return str(path.relative_to(ROOT))


def strip_shell_comment(line: str) -> str:
    """Drop a real shell comment, but keep a '#' inside a word or a quote.

    Bash starts a comment only at the start of a word; `env A=1#2` keeps its
    word, and a quoted '#foo' is data. shlex's comments=True is stricter and
    would hide a later `-c`, so scan the line instead.
    """
    out: list[str] = []
    i = 0
    n = len(line)
    quote = ""
    prev = " "
    while i < n:
        ch = line[i]
        if quote:
            out.append(ch)
            if ch == "\\" and quote == '"' and i + 1 < n:
                out.append(line[i + 1])
                i += 2
                continue
            if ch == quote:
                quote = ""
            i += 1
            prev = ch
            continue
        if ch in ("'", '"'):
            quote = ch
            out.append(ch)
            i += 1
            prev = ch
            continue
        if ch == "#" and (i == 0 or prev in " \t\n;&|("):
            break
        out.append(ch)
        if ch != "\\":
            prev = ch
        i += 1
    return "".join(out)


def sh_logical_lines(text: str):
    """Yield (start_line, joined_line) for backslash-continued shell lines."""
    buf = ""
    start = 0
    for lineno, raw in enumerate(text.splitlines(), 1):
        line = raw
        if not buf:
            start = lineno
        # A backslash at the end of a comment does not continue the comment;
        # do not let it swallow the next live command.
        if line.lstrip().startswith("#"):
            if buf:
                yield start, buf
                buf = ""
            yield lineno, line
            continue
        if line.rstrip().endswith("\\"):
            buf += line.rstrip()[:-1]
            continue
        yield start, buf + line
        buf = ""
    if buf:
        yield start, buf


def main() -> int:
    if not SRC.is_dir():
        print(f"LITERAL_GREPS FAIL missing {rel(SRC)}")
        return 1
    files = sorted(SRC.rglob("*.gd"))
    try:
        tracked = subprocess.run(
            ["git", "-C", str(ROOT), "ls-files", "*.sh"],
            capture_output=True, text=True, check=True, timeout=60,  # B8-08
        ).stdout
    except (OSError, subprocess.CalledProcessError) as exc:
        print(f"LITERAL_GREPS FAIL cannot list tracked *.sh ({exc})")
        return 1
    sh_files = [ROOT / name for name in tracked.splitlines() if name]
    if len(sh_files) < SH_MIN_FILES:
        print(f"LITERAL_GREPS FAIL tracked *.sh count {len(sh_files)} < {SH_MIN_FILES}")
        return 1
    flock_hits: list[tuple[str, int, str]] = []
    code_hits: list[tuple[str, int, str, str]] = []
    ui_hits: list[tuple[str, int, str, str]] = []
    for path in files:
        try:
            lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError as exc:  # fail closed on an unreadable source
            print(f"LITERAL_GREPS FAIL {rel(path)}: unreadable ({exc})")
            return 1
        in_ui = UI in path.parents
        for lineno, line in enumerate(lines, 1):
            code, literals = split_code_and_literals(line)
            for pattern in CODE_PATTERNS:
                if pattern in code:
                    code_hits.append((rel(path), lineno, pattern, line.strip()))
            if in_ui:
                for literal in literals:
                    for word in UI_RATING_WORDS:
                        if word in literal:
                            ui_hits.append((rel(path), lineno, word, line.strip()))

    for path in sh_files:
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError as exc:
            print(f"LITERAL_GREPS FAIL {rel(path)}: unreadable ({exc})")
            return 1
        for lineno, marked in scan_flock_text(text):
            flock_hits.append((rel(path), lineno, marked))

    for file_name, lineno, pattern, text in code_hits + ui_hits:
        print(f"LITERAL_GREPS FAIL {file_name}:{lineno}: {pattern}: {text}")
    for file_name, lineno, text in flock_hits:
        print(f"LITERAL_GREPS FAIL {file_name}:{lineno}: flock-c: {text}")
    if code_hits or ui_hits or flock_hits:
        print(
            f"LITERAL_GREPS FAIL code_hits={len(code_hits)} "
            f"ui_rating_literals={len(ui_hits)} flock_c_hits={len(flock_hits)} "
            f"files={len(files)} sh_files={len(sh_files)}"
        )
        return 1
    print(
        f"LITERAL_GREPS PASS code_hits=0 ui_rating_literals=0 flock_c_hits=0 "
        f"files={len(files)} sh_files={len(sh_files)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
