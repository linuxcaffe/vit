# characters beyond Latin-1 (✓, emoji, CJK) are drawn as themselves, in the report, the header and the
# prompt, and the columns after them stay in place. Perl's addstr sent their raw bytes (user.indicator
# columns: 🦫 came out as control characters, and the rest of the row was lost)
source "$(dirname "$0")/lib.sh"
export LC_ALL=C.UTF-8
cat >> "$TASKRC" <<RC
nicedates=on
uda.user.type=string
uda.user.indicator=🦫
report.w.columns=id,user.indicator,due,project,description
report.w.labels=ID,U,Due,Proj,Description
report.w.sort=description+
report.w.filter=status:pending
context.café.read=project:p
context=café
RC
t add project:p user:djp due:today "aaa one"
t add project:p due:today "bbb ✓ two é 日本"
t add project:p "ccc three"
start_vit w
row() { screen | grep -F -- "$1"; }
check "emoji drawn" grep -q '🦫' <<<"$(row aaa)"
check "✓, é and CJK drawn" grep -q 'bbb ✓ two é 日本' <<<"$(row bbb)"
check "the row goes on after an emoji" grep -qE '🦫 Today +p +aaa one' <<<"$(row aaa)"
check "context in the header" wait_for "context: café"
# 🦫 is two columns wide but one character: its row has one character less before the description
a=$(row aaa | python3 -c 'import sys; print(sys.stdin.read().index("aaa"))')
c=$(row ccc | python3 -c 'import sys; print(sys.stdin.read().index("ccc"))')
check "columns stay in place ($a, $c)" test "$((a + 1))" = "$c"
prompt f "description.has:✓"
check "✓ in the filter" wait_for "filter: description.has:✓"
check "filtered" test -z "$(row aaa)"
