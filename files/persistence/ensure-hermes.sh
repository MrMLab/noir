#!/usr/bin/env bash
# ensure-hermes.sh — jaring pengaman persistensi Hermes di device ini.
# Idempotent: kalau semua sehat, tidak mengubah apa pun.
# Memperbaiki: symlink /opt/data, symlink /root/.hermes, unit systemd, service mati.
set -u
LOG="$HOME/hermes-data/_persistence/ensure.log"
UNIT=hermes-gateway-db5bcef8.service
changed=0
note(){ echo "$(date -Is) $*" >> "$LOG"; [ "$changed" = 1 ] && echo "$*"; }

[ -L /opt/data ] || { ln -sfn /home/hatch/hermes-data /opt/data; changed=1; note "repaired: /opt/data symlink recreated"; }
[ -L /root/.hermes ] || { ln -sfn /home/hatch/.hermes /root/.hermes; changed=1; note "repaired: /root/.hermes symlink recreated"; }
if [ ! -f /etc/systemd/system/$UNIT ]; then
  cp "$HOME/hermes-data/_persistence/$UNIT" /etc/systemd/system/$UNIT
  systemctl daemon-reload; systemctl enable $UNIT; changed=1; note "repaired: systemd unit reinstalled from persistent backup"
fi
if ! systemctl is-active --quiet $UNIT; then
  systemctl start $UNIT; changed=1; note "repaired: gateway service was down, started"
fi
if [ "$changed" = 0 ]; then echo "healthy: gateway active, persistence links intact"; else echo "repair done, active=$(systemctl is-active $UNIT)"; fi
