#!/bin/sh
# Lists every GDScript warning of the project, the way the editor's Script tab shows them.
#
# Two modes, because they answer two different questions:
#
#   sh tests/warnings.sh godot              what the editor shows: one headless run with --debug,
#                                           no copy, ~12 s over 715 scripts
#   sh tests/warnings.sh godot audit [skip] every code the engine knows, escalated to "error" in a
#                                           throwaway copy, so rules disabled by default report too
#
# Why not through the API: `GDScript` has no get_warning* methods in 4.7.2 — ClassDB holds nothing
# with "warn" in it — and a warning setting changed while the engine runs is not read back by the
# analyzer. Setting the code to 2 in project.godot after launch changes nothing.
#
# Why --debug: the analyzer then prints every hit with its file and line as a plain WARNING, all of
# them rather than the first, and the project stays untouched. Checked on 4.7.2 with one file:
# `--check-only` printed nothing, `--check-only --verbose` only engine noise, `--debug` printed
# both warnings with their lines.
#
# Usage:
#   sh tests/warnings.sh ~/Godot_v4.7.2-stable_linux.x86_64
#   sh tests/warnings.sh ~/Godot_v4.7.2-stable_linux.x86_64 audit inferred_declaration,unsafe_call
set -e
GODOT=${1:-godot}
MODE=${2:-}
SKIP=${3:-}
SRC=$(cd "$(dirname "$0")/.." && pwd)
TMP=${TMPDIR:-/tmp}/re4-warnings
OUT=${TMPDIR:-/tmp}/re4-warnings.txt
: > "$OUT"

if [ "$MODE" != "audit" ]; then
	# The project as it is. --debug is the whole trick: it makes the analyzer talk.
	"$GODOT" --headless --debug --path "$SRC" --script tests/warn_scan.gd 2>&1 \
		| awk '/^WARNING: /{
			msg = $0
			sub(/^WARNING: /, "", msg)
			if ((getline at) > 0 && at ~ /GDScript::reload \(res:\/\//) {
				sub(/^ *at: GDScript::reload \(res:\/\//, "", at)
				sub(/\)$/, "", at)
				print at "\t" msg
			}
		}' > "$OUT"
else
	# Every code the engine knows, raised to "error" before launch, on a copy of the project.
	rm -rf "$TMP"
	mkdir -p "$TMP"
	tar -cf - -C "$SRC" --exclude=.godot --exclude='*.uid' --exclude=tests/tmp . | tar -xf - -C "$TMP"

	# The codes come from the engine itself, so a new Godot release needs no edit here.
	"$GODOT" --headless --path "$TMP" --script tests/warn_codes.gd 2>/dev/null \
		| sed -n 's/^S //p' > "$TMP/codes.txt"

	python3 - "$TMP" "$SKIP" <<'PY'
import sys
tmp, skip = sys.argv[1], {s for s in sys.argv[2].split(',') if s}
codes = [c.strip() for c in open(tmp + '/codes.txt')]
codes = [c for c in codes if not c.endswith('/enable') and not c.endswith('/directory_rules')]
kept = [c for c in codes if c.split('/')[-1] not in skip]
body = ''.join('%s=2\n' % c for c in kept)
path = tmp + '/project.godot'
text = open(path).read()
if '\n[debug]' in text:
	text = text.replace('\n[debug]\n', '\n[debug]\n' + body, 1)
else:
	text = text + '\n[debug]\n\n' + body
open(path, 'w').write(text)
print('codes: %d escalated, %d skipped' % (len(kept), len(codes) - len(kept)))
PY

	"$GODOT" --headless --path "$TMP" --script tests/warn_scan.gd 2>&1 \
		| awk '/Warning treated as error/ {
			msg = $0
			sub(/^.*Parse Error: /, "", msg)
			sub(/ \(Warning treated as error\.\)$/, "", msg)
			if ((getline at) > 0) {
				sub(/^ *at: GDScript::reload \(res:\/\//, "", at)
				sub(/^ *at: GDScript::reload \(/, "", at)
				sub(/\)$/, "", at)
				print at "\t" msg
			}
		}' > "$OUT"
fi

echo "mode:     ${MODE:-editor}"
echo "warnings: $(wc -l < "$OUT")"
echo "files:    $(cut -f1 "$OUT" | cut -d: -f1 | sort -u | wc -l)"
echo
echo "== by message"
cut -f2 "$OUT" | sort | uniq -c | sort -rn | head -20
echo
echo "== by file"
cut -f1 "$OUT" | cut -d: -f1 | sort | uniq -c | sort -rn | head -20
echo
echo "full list: $OUT  (path:line<TAB>message)"
