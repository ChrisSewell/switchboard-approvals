#!/bin/sh
# Switchboard Approvals: Claude Code PermissionRequest hook (plugin 1.0.0).
# Writes the request to a private spool and waits for Switchboard's answer. No answer means no
# decision, and Claude Code's own prompt (which stays up meanwhile) decides.
d="$HOME/.switchboard/claude"
umask 077
mkdir -p "$d/req" "$d/ans" 2>/dev/null || exit 0
chmod 700 "$HOME/.switchboard" "$d" "$d/req" "$d/ans" 2>/dev/null
n=$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
[ ${#n} -eq 32 ] || exit 0
cat > "$d/req/$n.tmp" || exit 0
printf '%s\n' "$$" > "$d/req/$n.pid"
mv "$d/req/$n.tmp" "$d/req/$n.json"
finish() { rm -f "$d/req/$n.json" "$d/req/$n.pid" "$d/ans/$n" "$d/ans/$n.tmp"; rmdir "$d/ans/$n.taken" 2>/dev/null; }
trap 'finish; exit 0' TERM INT HUP
i=0
while [ "$i" -lt "${SWITCHBOARD_WAIT_TICKS:-220}" ]; do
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
