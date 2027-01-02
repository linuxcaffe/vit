# the same report, read again with fewer tasks, never leaves the screen scrolled past them;
# a report that still fills the screen keeps its place
source "$(dirname "$0")/lib.sh"
for i in $(seq 10 69); do echo "{\"description\":\"item$i\",\"status\":\"pending\"}"; done | t import -
start_vit vt
keys G; check "at the end" wait_for item69
t add aardvark
keys C-l; settle
check "same report: still at the end" wait_for item69
check "not back at the top" bash -c "! tmux -L $TMUX_SOCK capture-pane -p | grep -q aardvark"
t rc.bulk=0 rc.confirmation=no description.startswith:item6 delete
t rc.bulk=0 rc.confirmation=no description.startswith:item5 delete
t rc.bulk=0 rc.confirmation=no description.startswith:item4 delete
check "30 tasks deleted" test "$(field status:pending length)" = 31
keys C-l; settle
check "the last task left is shown" wait_for item39
check "with a full screen above it" wait_for item20
