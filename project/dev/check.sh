# looks for script errors in every script, a few at a time
cd "$(dirname "$0")/.."; export N=${1:-6}
ls scripts/*.gd | xargs -P 6 -I{} sh -c 'timeout 40 ../tools/Godot_v4.8-stable_win64.exe --headless --path . --check-only -s {} 2>&1 | grep -A1 -E "Parse Error|Compile Error|SCRIPT ERROR" | head -$N'
echo "checked $(ls scripts/*.gd | wc -l) scripts"
