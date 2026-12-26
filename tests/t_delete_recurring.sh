# D on a recurring instance deletes that instance only (plan decision F)
source "$(dirname "$0")/lib.sh"
echo 'recurrence.limit=3' >> "$TASKRC"
t add zz rec due:today recur:daily
t vt
# Not a count of pending tasks: 2.6 makes several instances ahead, 2.7 keeps one open and makes
# the next when it's deleted
before=$(field status:pending '.[].uuid')
start_vit vt
select_text "zz rec"
keys D; sleep 0.2; keys y; settle
gone=$(field status:deleted '.[].uuid')
check "one deleted" test "$(wc -w <<<"$gone")" = 1
check "it was an open instance" grep -qxF -- "$gone" <<<"$before"
check "the other instances are still pending" test -z \
  "$(comm -23 <(grep -vxF -- "$gone" <<<"$before" | sort) <(field status:pending '.[].uuid' | sort))"
check "the template still recurs" test "$(field status:recurring length)" = 1
