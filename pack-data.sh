#!/usr/bin/env bash
# pack-data.sh — pak data arsitektur VM ini untuk dipindah ke VM tujuan.
# Menghasilkan SATU arsip tar (tanpa kompresi berat agar cepat & aman diverifikasi)
# berisi: hermes-data/ (data live Hermes: config+.env+sessions+persona+memory)
#         .hermes/     (runtime Hermes Agent terinstall)
# plus file .sha256 untuk verifikasi byte-identical di sisi tujuan.
#
# PENTING soal konsistensi snapshot:
# - Jalankan dengan gateway BERHENTI untuk snapshot beku yang konsisten:
#     sudo systemctl stop hermes-gateway-db5bcef8
#   ... pack ... lalu nyalakan lagi:
#     sudo systemctl start hermes-gateway-db5bcef8
# - Kalau gateway dibiarkan jalan, state.db tetap aman (WAL) tapi hitungan
#   sessions/messages di tujuan bisa berbeda sedikit dari MANIFEST.md.
#
# Arsip ini MENGANDUNG RAHASIA (token bot Telegram di hermes-data/.env dan
# API key provider di hermes-data/config.yaml). Perlakukan seperti kredensial:
# pindahkan hanya lewat jalur aman milikmu, jangan unggah ke tempat publik.
set -euo pipefail

OUT_DIR="$(cd "$(dirname "$0")" && pwd)/archive"
mkdir -p "$OUT_DIR"
STAMP="$(date +%Y%m%d-%H%M%S)"
ARCHIVE="$OUT_DIR/vm-architecture-$STAMP.tar"
HOME_DIR="${HOME:?HOME tidak ter-set}"

cd "$HOME_DIR"
echo "[pack] membuat $ARCHIVE ..."
# Pack LIVE aman: peringatan "file changed" khas snapshot live ditoleransi
# (tar exit 1); yang dianggap gagal beneran hanya exit >= 2.
set +e
tar --sort=name --owner=0 --group=0 --numeric-owner \
    --warning=no-file-changed --warning=no-file-removed \
    -cf "$ARCHIVE" hermes-data .hermes
TAR_RC=$?
set -e
if [ "$TAR_RC" -ge 2 ]; then
  echo "[pack] GAGAL: tar exit $TAR_RC" >&2
  exit "$TAR_RC"
fi
echo "[pack] menghitung sha256 ..."
( cd "$OUT_DIR" && sha256sum "$(basename "$ARCHIVE")" > "$(basename "$ARCHIVE").sha256" )
ls -lh "$ARCHIVE"*
echo "[pack] selesai. Pindahkan file .tar dan .sha256 ke VM tujuan,"
echo "       lalu ikuti PROMPT.md langkah 1 untuk verifikasi."
