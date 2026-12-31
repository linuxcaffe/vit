# After a resize the screen is what a vit started at that size would show, colours and all: the
# report is read again for the new width
source "$(dirname "$0")/lib.sh"
cat >> "$TASKRC" <<'X'
color=on
color.alternate=on blue
report.vt.columns=id,project,description,due
report.vt.labels=ID,Proj,Description,Due
X
for w in alpha beta gamma omega; do
  t add "$w one two three four five six seven eight nine ten eleven" project:home due:2030-01-01
done
look() { tmux -L "$TMUX_SOCK" capture-pane -p -e; }
resize() { tmux -L "$TMUX_SOCK" resize-window -x "$1" -y "$2"; }
same_as() { local n=50; while (( n-- > 0 )); do [[ "$(look)" == "$1" ]] && return 0; sleep 0.1; done; return 1; }
start_vit vt
wide="$(look)"
resize 50 30; sleep 1; settle
keys C-l; sleep 0.5; settle; narrow="$(look)"          # ^L reads the report again
check "the two widths differ" test "$wide" != "$narrow"
resize 120 30
check "wider: as at the start" same_as "$wide"
resize 50 30
check "narrower: as after ^L" same_as "$narrow"
for x in 60 70 80 90 100 110 120; do resize $x 30; sleep 0.03; done
check "a dragged edge ends right too" same_as "$wide"
# shorter, as when a phone's keyboard opens: the selected line stays on the screen
keys G; settle
resize 120 9; settle
keys d
check "the last line is still selected" wait_for "done?"
check "and on the screen" sh -c "tmux -L $TMUX_SOCK capture-pane -p | grep -q omega"
keys n; settle
# resized in a prompt: right once the prompt is left
resize 120 30; settle; keys g g; settle; wide="$(look)"
keys /; sleep 0.3; resize 50 30; sleep 0.3; keys Escape; sleep 0.5; resize 120 30
check "after a prompt" wait_for "2030-01-01"
