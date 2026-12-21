# the rest of a row, after its text, has the row's own style, not its last word's: a word coloured
# by itself at the end (clog's rules, through tw) ran on to the edge of the screen
source "$(dirname "$0")/lib.sh"
cat >> "$TASKRC" <<RC
color=on
color.keyword.themed=on color52
RC
fake_cmd tw <<'FAKE'
#!/bin/sh
# colour "urgent" as clog does: its own background, then back to the row's
case "$*" in
  *_forcecolor=on*) task "$@" | perl -pe 's/((?:\e\[[0-9;]*m)?)([^\e]*?)urgent/$1$2\e[0m\e[44murgent\e[0m$1/; s/(\e\[0m)\e\[48;5;52m( *\e\[0m)?\s*$/$1\n/' ;;
  *) exec task "$@" ;;
esac
FAKE
t add aaa; t add plainx urgent; t add themed urgent
start_vit vt
check "listed" wait_for "themed urgent"
row() { tmux -L "$TMUX_SOCK" capture-pane -p -e | grep -a "$1"; }
check "coloured" grep -qa '44murgent' <<<"$(row plain)"
check "plain row: blue stops after the word" test -z "$(row plain | grep -aE 'urgent +(.\[[0-9;]*m)*$')"
check "themed row goes on in its own background" grep -qaE '44murgent.*48;5;52m +' <<<"$(row themed)"
