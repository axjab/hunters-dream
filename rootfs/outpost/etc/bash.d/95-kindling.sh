# Optional, human-requested login diagnostics. Explicit command remains available.
case $- in
    *i*) ;;
    *) return ;;
esac
[ -t 1 ] || return
[[ ${OUTPOST_CHECK_KINDLING:-0} == 1 ]] || return
[[ -v OUTPOST_KINDLING_SHOWN ]] && return
export OUTPOST_KINDLING_SHOWN=1
if outpost-kindling-status --quiet; then
    printf 'Kindling: Kindled\n'
else
    printf 'Kindling: Unkindled\n'
fi
