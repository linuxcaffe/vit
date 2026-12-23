# Up in a prompt that already shows the only entry in its history: nothing older, and vit stays up
# ("Use of uninitialized value $str", 2026-12-23)
source "$(dirname "$0")/lib.sh"
t add alpha; t add beta
start_vit vt
select_text beta
prompt m "project:one"
wait_for "Press return"; keys Enter; settle
keys m; wait_for "Modify"
tmux -L "$TMUX_SOCK" send-keys -l "project:one"; wait_for "project:one"
keys Up; settle
check "vit is still running" bash -c "! tmux -L '$TMUX_SOCK' capture-pane -p | grep -q 'VIT-EXIT\|fatal'"
check "the text stays" wait_for "Modify: project:one"
keys Up; settle
keys Escape; settle
# with a second entry, Up still goes back through both
select_text beta
prompt m "project:two"
wait_for "Press return"; keys Enter; settle
keys m; wait_for "Modify"
keys Up; check "the latest" wait_for "Modify: project:two"
keys Up; check "the one before" wait_for "Modify: project:one"
keys Up; settle
check "nothing older" wait_for "Modify: project:one"
keys Down; check "and forward again" wait_for "Modify: project:two"
