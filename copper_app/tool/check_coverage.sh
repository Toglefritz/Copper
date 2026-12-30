#!/usr/bin/env bash
# Usage: bash tool/check_coverage.sh <threshold-percent>
# Run from copper_app. Reads coverage/lcov.info, drops files listed in
# coverage_exclusions.md (bullets: "- path/relative/to/copper_app: reason"),
# sums LF/LH over the rest, prints the percentage, exits 1 below the threshold.
# Also fails if a non-excluded lib/**/*.dart file is absent from lcov (lcov only
# lists files loaded by tests, so such files would otherwise be silently ignored).
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 <threshold-percent>" >&2
  exit 2
fi
threshold="$1"
case "$threshold" in
  ''|*[!0-9.]*) echo "Invalid threshold: $threshold" >&2; exit 2 ;;
esac

cd "$(dirname "$0")/.."
lcov="coverage/lcov.info"
exclusions="coverage_exclusions.md"

if [ ! -f "$lcov" ]; then
  echo "ERROR: $lcov not found. Run 'flutter test --coverage' first." >&2
  exit 1
fi

excluded_list="$(mktemp)"
trap 'rm -f "$excluded_list"' EXIT
if [ -f "$exclusions" ]; then
  # Lines of the form "- path: reason" -> path
  sed -n 's/^- \([^: ][^:]*\):.*$/\1/p' "$exclusions" > "$excluded_list"
fi

# Files present in lcov
lcov_files="$(sed -n 's/^SF://p' "$lcov" | sed 's#^\./##' | sort -u)"

# Check for lib files that never appear in lcov and are not excluded.
missing=""
while IFS= read -r f; do
  [ -z "$f" ] && continue
  if ! printf '%s\n' "$lcov_files" | grep -Fxq -- "$f" \
     && ! grep -Fxq -- "$f" "$excluded_list"; then
    missing="$missing$f"$'\n'
  fi
done < <(find lib -name '*.dart' -type f | sort)

result="$(awk -v exfile="$excluded_list" '
  BEGIN { while ((getline line < exfile) > 0) ex[line] = 1 }
  /^SF:/ { f = substr($0, 4); sub(/^\.\//, "", f); skip = (f in ex); next }
  /^LF:/ { if (!skip) lf += substr($0, 4); next }
  /^LH:/ { if (!skip) lh += substr($0, 4); next }
  END { printf "%d %d\n", lf, lh }
' "$lcov")"
lf="${result% *}"
lh="${result#* }"

status=0
if [ -n "$missing" ]; then
  echo "ERROR: lib files missing from lcov (never loaded by tests) and not excluded:" >&2
  printf '%s' "$missing" | sed 's/^/  - /' >&2
  status=1
fi

if [ "$lf" -eq 0 ]; then
  echo "ERROR: no executable lines found after exclusions (empty denominator)." >&2
  exit 1
fi

pct="$(awk -v h="$lh" -v t="$lf" 'BEGIN { printf "%.2f", h * 100 / t }')"
echo "Line coverage: $pct% ($lh/$lf lines), threshold $threshold%"

if awk -v p="$pct" -v t="$threshold" 'BEGIN { exit !(p + 0 < t + 0) }'; then
  echo "FAIL: coverage $pct% is below $threshold%." >&2
  status=1
fi
exit $status
