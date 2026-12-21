#!/usr/bin/env bash
# Runs the test files side by side (several Godot processes at once).
#   tests/run_tests.sh                 all tests, 6 at a time
#   tests/run_tests.sh -j 8            8 at a time
#   tests/run_tests.sh boss fox        only tests whose name contains "boss" or "fox"
# Prints one line per test file, the failures, and a total. Exit code = number of failing files.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
JOBS=6
if [ "$1" = "-j" ]; then JOBS="$2"; shift 2; fi
SKIP="test_dodge test_movement"   # old, interactive-era tests (covered by test_dodge_through_and_pause / test_aim)

files=()
for t in tests/test_*.gd; do
	n=$(basename "$t" .gd)
	case " $SKIP " in *" $n "*) continue;; esac
	if [ $# -gt 0 ]; then
		hit=0; for f in "$@"; do [[ "$n" == *"$f"* ]] && hit=1; done
		[ $hit = 1 ] || continue
	fi
	files+=("$n")
done
[ ${#files[@]} = 0 ] && { echo "no matching tests"; exit 1; }

out=$(mktemp -d)
start=$(date +%s)
# Slowest tests first, so they don't finish last on their own.
order=$(printf '%s\n' "${files[@]}" | awk '{p = ($0 ~ /music|phase2|all_bosses|hitboxes|combat|new_moves/) ? 0 : 1; print p, $0}' | sort | cut -d' ' -f2)
echo "$order" | xargs -P "$JOBS" -I{} bash -c '
	timeout 600 "$0" --headless --path . -s res://tests/{}.gd > "$1/{}.log" 2>&1
	echo $? > "$1/{}.code"' "$GODOT" "$out"

bad=0; total_pass=0; total_fail=0
for n in "${files[@]}"; do
	p=$(grep -c '^PASS' "$out/$n.log"); f=$(grep -c '^FAIL' "$out/$n.log")
	errs=$(grep -c 'SCRIPT ERROR' "$out/$n.log")
	total_pass=$((total_pass + p)); total_fail=$((total_fail + f))
	if [ "$f" != 0 ] || [ "$errs" != 0 ] || [ "$p" = 0 ]; then
		bad=$((bad + 1))
		echo "XX $n: $p pass, $f fail, $errs script errors"
		grep -E '^FAIL|SCRIPT ERROR' "$out/$n.log" | head -5 | sed 's/^/     /'
	else
		echo "ok $n: $p pass"
	fi
done
echo "== ${#files[@]} files, $total_pass checks passed, $total_fail failed, $bad bad files, $(( $(date +%s) - start )) s"
rm -rf "$out"
exit $bad
