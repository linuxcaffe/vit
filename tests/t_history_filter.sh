# f opens with the current filter in the prompt; Up there, when it's the only one used, stopped vit
# ("Use of uninitialized value $str", 2026-12-23)
source "$(dirname "$0")/lib.sh"
t add alpha project:one; t add beta project:two
start_vit vt
prompt f "project:one"
check "filtered" bash -c "! tmux -L '$TMUX_SOCK' capture-pane -p | grep -q beta"
keys f; check "the prompt has the filter" wait_for "Filter: project:one"
keys Up; settle
check "vit is still running" bash -c "! tmux -L '$TMUX_SOCK' capture-pane -p | grep -q 'VIT-EXIT\|fatal'"
check "the filter stays" wait_for "Filter: project:one"
