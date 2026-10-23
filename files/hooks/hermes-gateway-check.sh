#!/usr/bin/env bash
# hermes-gateway-check.sh — polling ringan utk hook hermes-gateway-guard.
# Poll 5 detik, nol token: sehat -> silent. Down -> perbaiki sendiri via
# ensure-hermes.sh (shell murni) dan CATAT insidennya ke incidents.jsonl.
# TIDAK ada wake per insiden. Wake hanya untuk laporan rangkuman 1 jam sekali,
# dan hanya kalau dalam sejam terakhir ada insiden atau gateway masih down.
set -euo pipefail
source "$HATCH_HOOK_RUNTIME"

UNIT="hermes-gateway-db5bcef8.service"
ENSURE="$HOME/hermes-data/_persistence/ensure-hermes.sh"
STATE_DIR="$HOME/hooks/state/hermes-gateway-guard"
STATE_FILE="$STATE_DIR/state.env"
INCIDENTS="$STATE_DIR/incidents.jsonl"
mkdir -p "$STATE_DIR"

DRY=0
[ "${HATCH_HOOK_DRY_RUN:-0}" = "1" ] && DRY=1

# Kunci serialisasi: poll perbaikan bisa berjalan > interval poll (5 dtk),
# jangan sampai dua poll tumpang tindih. Poll yang kalah kunci cukup diam.
if [ "$DRY" != "1" ]; then
  exec 9>"$STATE_DIR/poll.lock"
  if ! flock -n 9; then
    silent "another poll is still running" '{}'
  fi
fi

incident_since=0
incident_open=0
last_summary_ts=0
if [ -f "$STATE_FILE" ]; then
  # shellcheck disable=SC1090
  . "$STATE_FILE" || true
fi

save_state() {
  [ "$DRY" = "1" ] && return 0
  printf 'incident_since=%s\nincident_open=%s\nlast_summary_ts=%s\n' \
    "$incident_since" "$incident_open" "$last_summary_ts" > "$STATE_FILE"
}

record_incident() {
  # $1=event, $2=downtime_s (opsional). Hanya transisi, jadi file tetap kecil.
  [ "$DRY" = "1" ] && return 0
  printf '{"ts":%s,"event":"%s","downtime_s":%s}\n' "$(date +%s)" "$1" "${2:-0}" >> "$INCIDENTS"
}

now="$(date +%s)"
status="$(systemctl is-active "$UNIT" 2>/dev/null || true)"
log "check" "{\"status\":\"$status\",\"dry\":$DRY}"

if [ "$DRY" = "1" ]; then
  silent "dry-run: gateway status=$status, incident_open=$incident_open, last_summary_ts=$last_summary_ts" '{}'
fi

state_changed=0

# --- Transisi insiden + perbaikan otomatis (nol token) ---
if [ "$status" = "active" ] || [ "$status" = "activating" ]; then
  if [ "$incident_open" = "1" ]; then
    record_incident "repaired" "$((now - incident_since))"
    incident_open=0; incident_since=0; state_changed=1
  fi
else
  if [ "$incident_open" != "1" ]; then
    incident_open=1; incident_since="$now"; state_changed=1
    record_incident "down_detected" "0"
  fi
  ensure_out="$(bash "$ENSURE" 2>&1 || true)"
  sleep 8
  status="$(systemctl is-active "$UNIT" 2>/dev/null || true)"
  log "repair_attempt" "{\"after\":\"$status\"}"
  if [ "$status" = "active" ]; then
    record_incident "repaired" "$(( $(date +%s) - incident_since ))"
    incident_open=0; incident_since=0; state_changed=1
  fi
fi

# --- Rangkuman 1 jam sekali (satu-satunya wake) ---
if [ "$last_summary_ts" = "0" ]; then
  last_summary_ts="$now"; state_changed=1
fi

summary_payload=""
if [ $((now - last_summary_ts)) -ge 3600 ]; then
  window_start="$last_summary_ts"
  last_summary_ts="$now"; state_changed=1
  stats="$(python3 - "$INCIDENTS" "$window_start" <<'PY' 2>/dev/null || echo '0 0 0'
import json, sys
path, ws = sys.argv[1], int(sys.argv[2])
downs = repaired = downtime = 0
try:
    with open(path) as f:
        for line in f:
            try:
                e = json.loads(line)
            except Exception:
                continue
            if e.get("ts", 0) >= ws:
                if e.get("event") == "down_detected":
                    downs += 1
                elif e.get("event") == "repaired":
                    repaired += 1
                    downtime += int(e.get("downtime_s", 0))
except FileNotFoundError:
    pass
print(downs, repaired, downtime)
PY
)"
  read -r n_down n_repaired total_downtime <<< "$stats"
  still_down=0
  [ "$incident_open" = "1" ] && still_down=1
  if [ "${n_down:-0}" -gt 0 ] || [ "$still_down" = "1" ]; then
    summary_payload="$(printf '{"event":"hourly_summary","unit":"%s","window_start":%s,"window_end":%s,"downs":%s,"repaired":%s,"total_downtime_s":%s,"still_down":%s,"current_status":"%s"}' \
      "$UNIT" "$window_start" "$now" "${n_down:-0}" "${n_repaired:-0}" "${total_downtime:-0}" "$still_down" "$status")"
  fi
fi

[ "$state_changed" = "1" ] && save_state

if [ -n "$summary_payload" ]; then
  wake "Hourly Hermes health summary" "$summary_payload"
fi
silent "gateway $status, incident_open=$incident_open" '{}'
