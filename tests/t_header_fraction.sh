# the header: "N/TOTAL tasks", TOTAL being the report with no context and no typed filter
source "$(dirname "$0")/lib.sh"
t add alpha project:home; t add beta project:home; t add gamma project:work; t add old project:home; t description:old done
echo 'context.h=project:home' >> "$TASKRC"
# header REGEX — wait for it on the first line: the screen can hold still before vit redraws
header() {
  local n=50
  while (( n-- > 0 )); do screen | head -1 | grep -qE "$1" && return 0; sleep 0.1; done
  return 1
}
start_vit vt
check "whole report" header ' 3 tasks$'
keys :; sleep 0.2; type_text "vt project:work"; keys Enter; settle
check "typed filter" header ' 1/3 tasks$'
t context h
keys :; sleep 0.2; type_text "vt"; keys Enter; settle
check "context" header ' 2/3 tasks$'
keys :; sleep 0.2; type_text "completed"; keys Enter; settle
check "completed counts its own" header ' 1 task$'
