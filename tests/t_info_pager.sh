# pager.info=less (Taskwarrior 2.7): info starts at its top, and one q comes back to the report, also
# when it's short. Another pager, or an older task: "Press return", as ever
source "$(dirname "$0")/lib.sh"
t add alpha; t add beta
for i in $(seq 40); do t 2 annotate "note $i"; done
echo 'pager.info=less -FRX' >> "$TASKRC"
shown() { screen | grep -q "^Description *$1"; }
start_vit vt
if ! task --version | grep -qE '^2\.([7-9]|[0-9][0-9])'; then
  select_text alpha; keys Enter
  check "2.6 waits for return" wait_for "Press return"
  exit 0
fi
for name in beta alpha; do                     # longer than the screen, then shorter
  select_text $name; keys Enter; sleep 0.5; settle
  check "$name's info, from the top" shown $name
  check "$name: no question" sh -c "! tmux -L $TMUX_SOCK capture-pane -p | grep -q 'Press return'"
  keys q
  check "$name: q comes back" wait_for "task vt"
done
sed -i 's/^pager.info=.*/pager.info=cat/' "$TASKRC"
select_text alpha; keys Enter
check "another pager: vit waits" wait_for "Press return"
keys Enter
