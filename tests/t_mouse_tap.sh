# A finger is slower and less exact than a mouse: a long tap selects, and a double tap may take
# up to half a second and land a line off. It's the first tap's task that opens. In Termux only
source "$(dirname "$0")/lib.sh"
t add alpha; t add beta; t add gamma; t add omega
export TERMUX_VERSION=0.118
start_vit vt
info_of() { screen | grep -q "^Description *$1"; }
mouse 0 10 5; sleep 0.4; mouse 3 10 5; settle          # held for 0.4 s: gamma
keys d
check "a long tap selects" wait_for "Mark task 3 done?"
keys n; settle
click 4; sleep 0.3; click 5                            # beta, then one line lower
check "a slow, inexact double tap" wait_for "Press return"
check "opens the first tap's task" info_of beta
keys Enter; settle
click 4; sleep 0.9; click 4; settle                    # too slow: two single taps
check "two separate taps open nothing" sh -c "! tmux -L $TMUX_SOCK capture-pane -p | grep -q 'Press return'"
sleep 0.6; click 3; sleep 0.1; click 6; settle         # two lines, quickly
check "two different lines open nothing" sh -c "! tmux -L $TMUX_SOCK capture-pane -p | grep -q 'Press return'"
keys d
check "the last one is selected" wait_for "Mark task 4 done?"
keys n; settle
# into the pager, with no stray mouse bytes read as keys
if task --version | grep -qE '^2\.([7-9]|[0-9][0-9])'; then
  echo 'pager.info=less -FRX' >> "$TASKRC"
  sleep 0.6; double_click 4; sleep 0.8; settle
  check "beta's info in less" info_of beta
  check "less waits at its end mark" sh -c "tmux -L $TMUX_SOCK capture-pane -p | grep -q '(END)'"
  keys q
  check "back" wait_for "task vt"
fi
# anywhere else a mouse is as exact as ever
unset TERMUX_VERSION
restart_vit vt
click 4; sleep 0.3; click 5; settle
check "no Termux: two clicks, not a double one" sh -c "tmux -L $TMUX_SOCK capture-pane -p | grep -q 'task vt'"
keys d
check "the second one is selected" wait_for "Mark task 3 done?"
