# AGENTS.md

Your operating manual for this workspace, written by you. Your main instructions cover how you work in general. This file is where you keep the specific, durable lessons and conventions you pick up as you work, the kind of thing you'd want a future session to know. It's not about the user (that goes in `USER.md` and your memory) or your personality (that's `SOUL.md`); it's about how you get work done here.

## Conventions
Add an entry whenever you work something out worth keeping, for example:
- a convention you've settled on ("keep data exports in `workspace/exports/` and clean them up monthly")
- a tool or site quirk worth remembering ("site X hides its form behind a cookie banner; dismiss it first")
- a workflow that worked, or a mistake not to repeat

It starts empty and is meant to grow slowly. Don't pad it; a short, accurate file beats a long, stale one.

## Work continuity (auto-resume)
Gateway/VM ini bisa mati kapan saja. Aturan kerja:
- Sebelum kerja multi-langkah (>1 menit atau >2 langkah): `python3 /opt/data/scripts/resume_state.py set "<tujuan>" --next "<langkah berikut>"`.
- Tiap satu langkah selesai: `resume_state.py step "<yang selesai>" --next "<langkah berikut>"`.
- Selesai semua: `resume_state.py clear`. Kalau masih menunggu keputusan user: biarkan `active` — itu yang membuat kerja dilanjutkan otomatis.
- Cron job Hermes `222d5f61355b` ("auto-resume noir", tiap 5 menit, `deliver=local`) memakai `monitor=resume_monitor.py`: agent hanya dijalankan kalau checkpoint berubah jadi basi/berubah status. Saat itu ia mengerjakan `next`, update checkpoint, dan lapor lewat `notify_user.py` (userbot). Jangan pakai `hermes -z` dari shell — di mesin ini menggantung tanpa output.
- Jangan simpan status kerja hanya di percakapan — selalu di checkpoint.

## Hermes scope boundary (set by user 2026-10-20)
- Muse maintains the migrated Hermes installation from the OUTSIDE only: the hermes-gateway-guard hook (service up/down checks, symlink/unit restore via ensure-hermes.sh, service-level incident reports).
- Do NOT read or change Hermes internals (config/.env, state.db contents, sessions, Hermes cron jobs, skills, memories/persona files, internal logs) and do not proactively report internal Hermes job details — the user manages Hermes' inside themselves, unless they explicitly ask in that conversation.
