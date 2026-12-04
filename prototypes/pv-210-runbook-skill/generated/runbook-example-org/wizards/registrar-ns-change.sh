#!/usr/bin/env bash
# PROTOTYPE (PV-210). Stages only: the ph-build:wizard library is elided.
# The `act` escalation for "Move nameservers to a new DNS provider", step E2.
# The registrar has no API, so a human performs the change and the run waits
# for this wizard's closing summary. Click paths are UNVERIFIED.
#
# The calling task passes the target nameservers. This wizard captures no
# secrets and writes nothing to ENV_FILE. It records the human's confirmations
# into the run log that ph-ops:write-safety opened.

# ... wizard library ...

# ── STAGES ────────────────────────────────────────────────────────────────
: "${RUN_LOG:?run log path required: launch from the runbook task}"
: "${NEW_NS_1:?}" "${NEW_NS_2:?}"

TOTAL_STAGES=4
TOTAL_MINUTES=10

banner "example.org: change nameservers at the registrar"

stage "Sign in and find the domain" 3
open_url "https://registrar.example/domains"   # real URL comes from FACTS.md
step "Sign in with your own account. The agent has no registrar credential."
step "Open example.org → Nameservers."

stage "Read before you write" 2
say "Write down what is there now. The rollback restores it."
ask OLD_NS "Current nameservers, comma-separated:"
printf 'old_ns=%s\n' "$OLD_NS" >> "$RUN_LOG"
ask LOCK_STATE "Registrar lock (on/off):"
printf 'registrar_lock=%s\n' "$LOCK_STATE" >> "$RUN_LOG"

stage "Make the change" 3
warn "Point of no return. Resolvers cache the old NS set for up to 48 hours."
say "Set the nameservers to:"
step "$NEW_NS_1"
step "$NEW_NS_2"
confirm "Have you saved exactly these two nameservers and nothing else?" || die "Stopped before the change. Nothing to roll back."
printf 'ns_changed_at=%s\n' "$(date -u +%FT%TZ)" >> "$RUN_LOG"

stage "Hand back" 2
say "The agent now runs the propagation check (E3 verify)."
note "If the registrar lock was on, it may need re-enabling after the change. Record what you did."
ask LOCK_AFTER "Registrar lock now (on/off):"
printf 'registrar_lock_after=%s\n' "$LOCK_AFTER" >> "$RUN_LOG"

finish
