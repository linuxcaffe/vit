# Without gittw, s runs task sync (taskd) as before
source "$(dirname "$0")/lib.sh"
t add alpha
start_vit vt
keys s
# neither sync is set up here, and task says so: 2.6 "Taskserver is not configured", 2.7 "Sync is not set up"
check "task sync ran" wait_for "Error while executing command \`task sync'"
check "task said why" grep -qE "Taskserver is not configured|Sync is not set up" <<<"$(screen)"
keys Enter
