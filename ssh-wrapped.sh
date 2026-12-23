#!/usr/bin/env bash
set -euo pipefail

# Optional: set your username to only count YOUR key logins (leave empty for all)
MY_USER=""

# Optional: pass a custom log file as the first argument, otherwise auto-detect
get_logs() {
  if [[ $# -gt 0 && -f "$1" ]]; then
    zcat -f "$1"
  elif ls /var/log/auth.log* >/dev/null 2>&1; then
    zcat -f /var/log/auth.log*
  elif ls /var/log/secure* >/dev/null 2>&1; then
    zcat -f /var/log/secure*
  elif command -v journalctl >/dev/null 2>&1; then
    journalctl -u ssh -u sshd --since "1 year ago" --no-pager
  else
    echo "Error: Could not find SSH logs (auth.log, secure, or journalctl)." >&2
    exit 1
  fi
}

get_logs "$@" | awk -v my_user="$MY_USER" '
function pad(str, width) {
  return sprintf("%-" width "s", str)
}

/sshd/ && (/Accepted/ || /Failed/ || /Invalid user/ || /Connection closed by authenticating user/) {
  # Parse timestamp (handles ISO 2026-12-17T12:01:02... and classic Dec 17 12:01:02)
  if ($1 ~ /^[0-9]{4}-[0-9]{2}-[0-9]{2}/) {
    month = substr($1, 1, 7)
    day   = substr($1, 1, 10)
    hour  = substr($1, 12, 2)
  } else {
    month = $1
    day   = $1 " " sprintf("%02d", $2)
    split($3, t, ":")
    hour  = t[1]
  }

  total_attempts++
  attempts[month]++
  days[day]++
  hours[hour]++

  # Count successful key logins
  if ($0 ~ /Accepted publickey/) {
    if (my_user == "" || $0 ~ ("for " my_user " ")) {
      total_you++
      key_ok[month]++
    }
    next
  }

  # Everything else here is a failed/invalid/aborted attempt
  total_bots++

  # Extract source IP (matches "from 1.2.3.4" or IPv6)
  if (match($0, /from [0-9a-fA-F.:]+/)) {
    ip = substr($0, RSTART + 5, RLENGTH - 5)
    ips[ip]++
  }

  # Extract guessed username
  if ($0 ~ /Invalid user /) {
    if (match($0, /Invalid user [^ ]+/)) {
      u = substr($0, RSTART + 13, RLENGTH - 13)
      users[u]++
    }
  } else if ($0 ~ /Failed (password|publickey|none) for /) {
    if (match($0, /for (invalid user )?[^ ]+/)) {
      u = substr($0, RSTART + 4, RLENGTH - 4)
      sub(/^invalid user /, "", u)
      users[u]++
    }
  }
}

END {
  if (total_attempts == 0) {
    print "No SSH events found in the scanned logs."
    exit 0
  }

  print "============================================================"
  print "                     SSH WRAPPED"
  print "============================================================"
  printf "  Total attempts   : %d\n", total_attempts
  printf "  Your key logins  : %d (%.2f%%)\n", total_you, (total_you / total_attempts) * 100
  printf "  Unwanted knocks  : %d\n", total_bots

  # Find busiest day
  max_d = 0; best_d = "N/A"
  for (d in days) {
    if (days[d] > max_d) { max_d = days[d]; best_d = d }
  }
  printf "  Busiest day      : %s (%d attempts)\n", best_d, max_d

  # Find peak hour
  max_h = 0; best_h = "N/A"
  for (h in hours) {
    if (hours[h] > max_h) { max_h = hours[h]; best_h = h }
  }
  printf "  Peak hour        : %s:00 (%d attempts)\n", best_h, max_h
  print "\n--- Monthly Breakdown --------------------------------------"
  printf "%-10s %-12s %-12s %s\n", "MONTH", "ATTEMPTS", "YOUR LOGINS", "YOUR %"
  for (m in attempts) {
    pct = (attempts[m] > 0) ? (key_ok[m] / attempts[m]) * 100 : 0
    printf "%-10s %-12d %-12d %.2f%%\n", m, attempts[m], key_ok[m]+0, pct | "sort"
  }
  close("sort")

  print "\n--- Top 10 Attacking IPs -----------------------------------"
  for (ip in ips) {
    printf "%8d  %s\n", ips[ip], ip | "sort -rn | head -n 10"
  }
  close("sort -rn | head -n 10")

  print "\n--- Top 10 Guessed Usernames -------------------------------"
  for (u in users) {
    printf "%8d  %s\n", users[u], u | "sort -rn | head -n 10"
  }
  close("sort -rn | head -n 10")
  print "============================================================"
}
'
