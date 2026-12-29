# > runs the picker (tw-fzf) in the report's context, without the selected task; Esc (130) comes straight back
source "$(dirname "$0")/lib.sh"
printf 'context.work.read=project:work\n' >> "$TASKRC"
t add project:work alpha; t add project:work beta
fake_cmd fzf <<< '#!/bin/sh'
fake_cmd tw-fzf <<FAKE
#!/bin/sh
echo "\$*" >> "$T/pick.log"
[ -e "$T/esc" ] && exit 130
[ -e "$T/broken" ] && exit 2
task rc.verbose=nothing rc.confirmation=no 1 modify gamma >/dev/null 2>&1
echo PICKED
FAKE
start_vit vt
select_text beta
keys '>'
check "ran" wait_for "PICKED"
check "what it says stays until Return" wait_for "Press return"
keys Enter
check "the report is read again" wait_for "gamma"
check "no context" test "$(tail -1 "$T/pick.log")" = "--context=none"
touch "$T/esc"
keys '>'; sleep 1; settle
check "Esc comes straight back" wait_for "gamma"
check "it ran again" test "$(wc -l < "$T/pick.log")" = 2
check "no error" bash -c "! tmux -L '$TMUX_SOCK' capture-pane -p | grep -q 'Error\|Press return'"
t context work
keys C-l; prompt : "vt"; settle
prompt : "fzf +x garden"; sleep 1; settle
check "the context, and :fzf's words" test "$(tail -1 "$T/pick.log")" = "--context=work +x garden"
rm "$T/esc"; touch "$T/broken"
keys '>'
check "a failure is shown" wait_for "Error while executing"
keys Enter; settle
rm "$BIN/tw-fzf"
keys '>'
check "without it, vit says what's missing" wait_for "needs fzf and tw-fzf"
