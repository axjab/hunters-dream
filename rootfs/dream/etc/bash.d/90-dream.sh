# Shared interactive banner; never run trust checks in the common image.
case $- in
    *i*) ;;
    *) return ;;
esac
[ -t 1 ] || return
if [[ -v DREAM_SHELL_INFO_SHOWN ]]; then return; fi
export DREAM_SHELL_INFO_SHOWN=1

if command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
case "${DREAM_VARIANT:-dream}" in
    dream|outpost|workshop)
        version_file="/usr/share/${DREAM_VARIANT:-dream}/version"
        if [ -r "$version_file" ]; then
            printf '%s version: %s\n' "${DREAM_VARIANT:-dream}" "$(< "$version_file")"
        fi
        unset version_file
        ;;
esac
