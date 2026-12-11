# shellcheck shell=sh
# /etc/profile resets PATH; restore persistent per-user tool locations afterward.
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH" ;;
esac
export PATH
export NPM_CONFIG_PREFIX="$HOME/.local"
