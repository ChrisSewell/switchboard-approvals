#!/bin/sh
# Switchboard Approvals: Claude Code PermissionRequest hook (plugin 1.1.0).
# Writes the request to a private spool and waits for Switchboard's answer. No answer means no
# decision, and Claude Code's own prompt (which stays up meanwhile) decides.
d="$HOME/.switchboard/claude"
umask 077
# only real folders this user owns: never a symlink, never a spool another user made
for x in "$HOME/.switchboard" "$d" "$d/req" "$d/ans"; do
  [ -L "$x" ] && exit 0
  [ -e "$x" ] && { [ -d "$x" ] && [ -O "$x" ] || exit 0; }
done
mkdir -p "$d/req" "$d/ans" 2>/dev/null || exit 0
chmod 700 "$HOME/.switchboard" "$d" "$d/req" "$d/ans" 2>/dev/null || exit 0
t=${SWITCHBOARD_WAIT_TICKS:-220}
case $t in ''|*[!0-9]*) t=220 ;; esac
# requests left by a hook that was killed (its pid gone): remove them and their answers
for p in "$d"/req/*.pid; do
  [ -f "$p" ] || continue
  o=$(sed -n 1p "$p")
  case $o in ''|*[!0-9]*) ;; *) kill -0 "$o" 2>/dev/null && continue ;; esac
  b=${p##*/}; b=${b%.pid}
  rm -f "$d/req/$b.json" "$d/req/$b.tmp" "$d/req/$b.fmt" "$d/req/$b.pid" "$d/ans/$b" "$d/ans/$b.tmp"
  rmdir "$d/ans/$b.taken" 2>/dev/null
done
# a half-read request from a 1.0.0 hook (it wrote its pid after the input)
for p in "$d"/req/*.tmp; do
  [ -f "$p" ] || continue
  [ -f "${p%.tmp}.pid" ] || rm -f "$p"
done
n=$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
[ ${#n} -eq 32 ] || exit 0
finish() { rm -f "$d/req/$n.json" "$d/req/$n.tmp" "$d/req/$n.fmt" "$d/req/$n.pid" "$d/ans/$n" "$d/ans/$n.tmp"; rmdir "$d/ans/$n.taken" 2>/dev/null; }
trap 'finish; exit 0' TERM INT HUP
# the pid first: whatever is left after a kill is found by it and removed
printf '%s\n' "$$" > "$d/req/$n.pid" || exit 0
head -c 1048577 > "$d/req/$n.tmp" || { finish; exit 0; }
# a request over 1 MB isn't passed on at all (never half of one)
[ "$(wc -c < "$d/req/$n.tmp" | tr -d ' ')" -le 1048576 ] || { finish; exit 0; }
printf '%s\n' 2 > "$d/req/$n.fmt"
mv "$d/req/$n.tmp" "$d/req/$n.json"
i=0
while [ "$i" -lt "$t" ]; do
  if [ -f "$d/ans/$n" ]; then
    a=$(sed -n 1p "$d/ans/$n"); k=$(sed -n 2p "$d/ans/$n")
    finish
    [ "$k" = "$n" ] || exit 0
    case "$a" in
      allow) printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"allow"}}}' ;;
      deny) printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"deny","message":"Denied from Switchboard"}}}' ;;
    esac
    exit 0
  fi
  sleep 0.5
  i=$((i + 1))
done
finish
exit 0
