# pictures at several places; usage: dev/shots.sh outdir [args]
o=$1; shift; mkdir -p $o; bash "$(dirname "$0")/run.sh" --shots=$o "$@"
