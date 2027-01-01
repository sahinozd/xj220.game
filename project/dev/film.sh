# records film shots of one circuit: dev/film.sh OUT_DIR NAME CIRCUIT WIDTHxHEIGHT "shot:kind:place:seconds[:side];..."
cd "$(dirname "$0")/.."; W=${4%x*}; H=${4#*x}; O=$(cygpath -m "$1")
timeout ${TMO:-280} ../tools/Godot_v4.8-stable_win64.exe --path . --position 3858,54 --resolution $4 --fixed-fps 60 --write-movie "$O/$2.avi" --log-file "$O/$2.log" -- --at=3858,54,$W,$H --scale=1 --track=$3 "--film=$5" >"$O/$2.err" 2>&1 # the crash report, if any, is in .err
grep -E "SCRIPT ERROR|^ *at:.*gd|^FILM" "$O/$2.log" | head -20
