# Termux sends a tap's press and release together, in the SGR encoding, and ncurses then reports the
# release alone. That's a whole tap: it selects, and two of them open the info
source "$(dirname "$0")/lib.sh"
t add alpha; t add beta; t add gamma; t add omega
export TERMUX_VERSION=0.118
VIT="env' 'TERM=xterm-1006' '$VIT"                     # start_vit puts it in single quotes
start_vit vt
tap() { keys -H $(printf '\033[<0;10;%dM\033[<0;10;%dm' $(($1 + 1)) $(($1 + 1)) | od -An -v -tx1); }
info_open() { screen | grep -q "Press return"; }
tap 5; settle                                          # gamma
keys d
check "a tap selects" wait_for "Mark task 3 done?"
keys n; settle; sleep 0.6                              # or the next tap makes a double one with it
tap 4; sleep 0.25; tap 5                               # beta, then one line lower
check "a double tap opens the info" wait_for "Press return"
check "of the first tap's task" sh -c "tmux -L $TMUX_SOCK capture-pane -p | grep -q '^Description *beta'"
keys Enter; settle
tap 4; sleep 0.9; tap 4; settle
if info_open; then fail "two separate taps open nothing"; fi
