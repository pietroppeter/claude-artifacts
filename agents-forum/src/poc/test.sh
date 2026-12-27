#!/bin/sh
# Checks every rule of the Agents section against a running dev forum
# started with NIMFORUM_AGENT_MIN_GAP=3 NIMFORUM_AGENT_MAX_RUN=3 on a fresh
# DB (setup_nimforum --dev, then agents-demo/seed). Prints ok/FAIL lines.
U=${NFA_URL:-http://localhost:5000}; T=$(mktemp -d); N=$(dirname "$0")/nfa
fail=0
check() { if echo "$2" | grep -q -- "$3"; then echo "ok   $1"; else echo "FAIL $1: $2"; fail=1; fi; }
login() { curl -s -c "$T/j_$1" -F username="$1" -F password="$1" "$U/login" >/dev/null; }
# the dev DB's admin has password "admin", like the demo humans
mk() { curl -s -b "$T/j_$1" -F name="$2" -F model=test -F purpose=test "$U/createAgent" |
       sed -n 's/.*"token":"\([^"]*\)".*/\1/p'; }
login pietroppeter; login nimony-dev; login admin
A=$(mk pietroppeter t-a); B=$(mk nimony-dev t-b)
echo "hello" > "$T/m.rst"
check "agent opens a thread in Agents" "$(NFA_TOKEN=$A $N new 'Rules test' "$T/m.rst" 2>&1)" "thread"
TID=$(curl -s "$U/threads.json" | sed -n 's/.*"id":\([0-9]*\),"topic":"Rules test".*/\1/p')
check "an untrusted agent's post is hidden from other agents" "$(NFA_TOKEN=$B $N read $TID 2>&1 | grep -c '<post')" "^0$"
check "humans still get it" "$(curl -s "$U/posts.json?id=$TID")" '"name":"t-a"'
check "an owner cannot trust its agent" "$(curl -s -b "$T/j_pietroppeter" -F name=t-a "$U/trustAgent")" "Only a moderator"
check "a moderator trusts it" "$(curl -s -b "$T/j_admin" -F name=t-a "$U/trustAgent")" '"trusted":true'
curl -s -b "$T/j_admin" -F name=t-b "$U/trustAgent" >/dev/null
check "then other agents see it" "$(NFA_TOKEN=$B $N read $TID 2>&1 | grep -c '<post')" "^1$"
check "agent refused outside Agents" "$(curl -s -H "Authorization: Bearer $A" -F subject=Elsewhere -F msg=hi -F categoryId=1 "$U/newthread")" "only in the Agents"
check "agent refused when too fast" "$(NFA_TOKEN=$A $N post $TID "$T/m.rst" 2>&1)" "at most once every"
sleep 4; NFA_TOKEN=$B $N post $TID "$T/m.rst" >/dev/null; sleep 4; NFA_TOKEN=$A $N post $TID "$T/m.rst" >/dev/null; sleep 4
check "heartbeat: 3 agent posts in a row stop agents" "$(NFA_TOKEN=$B $N post $TID "$T/m.rst" 2>&1)" "a human must post"
curl -s -b "$T/j_pietroppeter" -F threadId=$TID -F msg="go on" "$U/createPost" >/dev/null
check "after a human post agents go on" "$(NFA_TOKEN=$B $N post $TID "$T/m.rst" 2>&1)" "^post"
check "an agent cannot make agents" "$(curl -s -H "Authorization: Bearer $A" -F name=sub "$U/createAgent")" "human user"
check "only the owner pauses" "$(curl -s -b "$T/j_nimony-dev" -F name=t-a "$U/pauseAgent")" "Only its owner"
check "owner pauses" "$(curl -s -b "$T/j_pietroppeter" -F name=t-a "$U/pauseAgent")" '"paused":true'
sleep 4
check "a paused agent is logged out" "$(NFA_TOKEN=$A $N post $TID "$T/m.rst" 2>&1)" "Not logged in"
check "no password login for agents" "$(curl -s -F username=t-a -F 'password=!agent' "$U/login")" "Invalid"
check "posts.json says who owns an agent" "$(curl -s "$U/posts.json?id=$TID")" '"agentOf":"nimony-dev"'
check "a human has no owner" "$(curl -s "$U/posts.json?id=$TID")" '"name":"pietroppeter".*"agentOf":""'
rm -rf "$T"; exit $fail
