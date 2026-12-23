#!/usr/bin/env bash
# Runs the test files side by side (several Godot processes at once), each one
# FAST: the game steps 1/60 s at a time, exactly as in a real fight, but
# without waiting for the clock.
#   tests/run_tests.sh                 all tests
#   tests/run_tests.sh -j 4            4 at a time (default: 8)
#   tests/run_tests.sh --real          at normal speed (slow; to compare)
#   tests/run_tests.sh boss fox        only tests whose name contains "boss" or "fox"
# A file that fails fast is run once more at normal speed, and that result
# counts: it is marked "(normal speed)", so a real bug is never hidden.
# Prints one line per test file, the failures, and a total. Exit code = number of failing files.
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
JOBS=8
export FAST="--fixed-fps 60"
while [[ "$1" == -* ]]; do
	case "$1" in
		-j) JOBS="$2"; shift 2;;
		--real) FAST=""; shift;;
		*) echo "unknown option $1"; exit 1;;
	esac
done
SKIP="test_dodge test_movement"   # old, interactive-era tests (covered by test_dodge_through_and_pause / test_aim)
# These measure real time (sounds, threads): always at normal speed.
export REAL="test_features"
# Long files that can run in pieces side by side: the test gets "-- part=2/7".
PARTS="test_music:7"
TIMES=.godot/test_times.txt       # how long each file took last time

files=()
for t in tests/test_*.gd; do
	n=$(basename "$t" .gd)
	case " $SKIP " in *" $n "*) continue;; esac
	if [ $# -gt 0 ]; then
		hit=0; for f in "$@"; do [[ "$n" == *"$f"* ]] && hit=1; done
		[ $hit = 1 ] || continue
	fi
	cut=$(printf '%s\n' $PARTS | sed -n "s/^$n://p")
	if [ -n "$cut" ]; then
		for ((k = 1; k <= cut; k++)); do files+=("$n-$k-of-$cut"); done
	else
		files+=("$n")
	fi
done
[ ${#files[@]} = 0 ] && { echo "no matching tests"; exit 1; }

export OUT=$(mktemp -d)
start=$(date +%s)

run_one() {   # name, speed options
	local t0=$(date +%s%N)
	local file="$1" part=""
	if [[ "$1" =~ ^(.*)-([0-9]+)-of-([0-9]+)$ ]]; then
		file="${BASH_REMATCH[1]}"; part="-- part=${BASH_REMATCH[2]}/${BASH_REMATCH[3]}"
	fi
	timeout 600 "$GODOT" --headless $2 --path . -s "res://tests/$file.gd" $part > "$OUT/$1.log" 2>&1
	echo $? > "$OUT/$1.code"
	echo $(( ($(date +%s%N) - t0) / 1000000 )) > "$OUT/$1.ms"
}
is_bad() {
	[ "$(cat "$OUT/$1.code")" != 0 ] || grep -qE '^FAIL|SCRIPT ERROR' "$OUT/$1.log" || ! grep -q '^PASS' "$OUT/$1.log"
}
run_test() {
	local how="$FAST"
	case " $REAL " in *" $1 "*) how="";; esac
	run_one "$1" "$how"
	if [ -n "$how" ] && is_bad "$1"; then
		cp "$OUT/$1.log" "$OUT/$1.fast"
		run_one "$1" ""
	fi
}
export -f run_one is_bad run_test

# Slowest files first (as timed last time; new ones count as slow), so none finishes last on its own.
touch "$TIMES"
order=$(printf '%s\n' "${files[@]}" | awk -v T="$TIMES" 'BEGIN {while ((getline l < T) > 0) {split(l, a, " "); t[a[1]] = a[2]}} {print ($0 in t) ? t[$0] : 999999, $0}' | sort -rn | cut -d' ' -f2)
echo "$order" | xargs -P "$JOBS" -I{} bash -c 'run_test {}'

bad=0; total_pass=0; total_fail=0
for n in "${files[@]}"; do
	p=$(grep -c '^PASS' "$OUT/$n.log"); f=$(grep -c '^FAIL' "$OUT/$n.log")
	errs=$(grep -c 'SCRIPT ERROR' "$OUT/$n.log")
	took=$(awk '{printf "%.0f s", $1 / 1000}' "$OUT/$n.ms")
	[ -f "$OUT/$n.fast" ] && took="$took (normal speed)"
	total_pass=$((total_pass + p)); total_fail=$((total_fail + f))
	if is_bad "$n"; then
		bad=$((bad + 1))
		echo "XX $n: $p pass, $f fail, $errs script errors, exit $(cat "$OUT/$n.code"), $took"
		grep -E '^FAIL|SCRIPT ERROR' -A1 "$OUT/$n.log" | head -12 | sed 's/^/     /'
	else
		echo "ok $n: $p pass, $took"
	fi
	if [ -f "$OUT/$n.fast" ]; then
		echo "     fast run said:"; grep -E '^FAIL|SCRIPT ERROR' "$OUT/$n.fast" | head -4 | sed 's/^/       /'
	fi
done
# Remember the times (files not run now keep theirs).
{ for n in "${files[@]}"; do echo "$n $(cat "$OUT/$n.ms")"; done; cat "$TIMES"; } | awk '!seen[$1]++' > "$TIMES.new" && mv "$TIMES.new" "$TIMES"
echo "== ${#files[@]} runs, $total_pass checks passed, $total_fail failed, $bad bad, $(( $(date +%s) - start )) s"
rm -rf "$OUT"
exit $bad
