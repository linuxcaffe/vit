# new results (f's filter, a context) start at the top, however far down the last ones were
source "$(dirname "$0")/lib.sh"
printf 'context.work.read=+work\ncontext.work.write=+work\n' >> "$TASKRC"
for i in $(seq 10 69); do
  tag=; (( i % 2 )) && tag=',"tags":["odd"]'; (( i >= 30 )) && tag=',"tags":["work"]'
  echo "{\"description\":\"item$i\",\"status\":\"pending\"$tag}"
done | t import -
start_vit vt
keys G; check "at the end" wait_for item69
prompt f "+odd"                              # 10 tasks: fewer than the lines scrolled past
check "filter: first task shown" wait_for item11
check "filter: last task shown" wait_for item29
keys G; settle
keys f; sleep 0.2; keys BSpace BSpace BSpace BSpace Enter; settle
check "filter cleared: from the top" wait_for item10
keys G; check "at the end again" wait_for item69
prompt f "+work"                             # 40 tasks: the selected one is among them, still the top
check "filter with the selected task in it: from the top" wait_for item30
keys d; sleep 0.2; keys y; settle
check "the first task is the selected one" test "$(field 'description:item30' '.[0].status')" = completed
keys f; sleep 0.2; keys BSpace BSpace BSpace BSpace BSpace Enter; settle
keys G; check "at the end, no filter" wait_for item69
keys @; wait_for ":!r task context"; type_text "work"; keys Enter; settle
check "context set" wait_for "context: work"
check "context: from the top" wait_for item31
