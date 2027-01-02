#!/usr/bin/env bash
# Contrôle automatique de panne_aveugle.sh : chaque panne produit son symptôme, puis disparaît.
# Réservé à un runner jetable ou à un poste sans copie « opsdesk-panne » à conserver.
set -euo pipefail

ici=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
outil=$ici/panne_aveugle.sh
URL=http://127.0.0.1:18080
PANNE_ETAT=$(mktemp -d)
export PANNE_ETAT
trap 'PANNE_OUI=oui "$outil" supprimer >/dev/null 2>&1 || true; rm -rf "$PANNE_ETAT"' EXIT

code() { curl -s -o /dev/null -m 40 -w '%{http_code}' "$@" || true; }
attendre() {  # attendre <codes acceptés, ex. "502|504"> <arguments curl>
  local voulu=$1 obtenu=''; shift
  for _ in $(seq 1 20); do
    obtenu=$(code "$@")
    [[ "$obtenu" =~ ^($voulu)$ ]] && return 0
    sleep 3
  done
  echo "Attendu $voulu, obtenu $obtenu : $*" >&2
  return 1
}
jeton() {
  curl -fsS -m 20 -H 'Content-Type: application/json' \
    -d '{"email":"sophie.martin@opsdesk.local","password":"Demo1234!"}' "$URL/api/auth/login" |
    python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])'
}

"$outil" demarrer
for n in 1 2 3 4 5 6; do
  session=''
  if ((n >= 5)); then session=$(jeton); attendre 200 -H "Authorization: Bearer $session" "$URL/api/tickets"; fi
  PANNE_SCENARIO=$n "$outil" injecter >/dev/null
  case "$n" in
    1) attendre '503|502|504' "$URL/health/ready" ;;
    2) attendre '502|503|504' "$URL/health/ready" ;;
    3) attendre 502 "$URL/health/ready"; attendre 200 "$URL/healthz" ;;
    4) attendre '503|504' "$URL/health/ready" ;;
    5) attendre 200 "$URL/health/ready"; attendre 500 -H "Authorization: Bearer $session" "$URL/api/tickets" ;;
    6) attendre 401 -H "Authorization: Bearer $session" "$URL/api/tickets" ;;
  esac
  "$outil" reveler
  "$outil" annuler
  attendre 200 "$URL/health/ready"
  echo "OK scénario $n : symptôme observé puis service rétabli."
done
attendre 200 -H "Authorization: Bearer $(jeton)" "$URL/api/tickets"
echo "PASS : six pannes provoquées, observées et annulées sur la copie jetable."
