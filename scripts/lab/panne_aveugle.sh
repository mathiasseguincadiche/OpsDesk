#!/usr/bin/env bash
# Entraînement au diagnostic (exercice 12) : provoque une panne sans la nommer.
# Outil fourni : ce n'est ni ton travail ni une preuve.
# Il agit uniquement sur une copie jetable de la pile locale (projet Compose « opsdesk-panne »,
# http://127.0.0.1:18080, données fictives). Il ne touche ni aux VM ni à K3s.
#
# Usage : scripts/lab/panne_aveugle.sh demarrer|injecter|reveler|annuler|supprimer
# Codes : 0 succès · 2 usage · 3 prérequis manquant · 4 action impossible dans cet état
set -euo pipefail

RACINE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
ETAT=${PANNE_ETAT:-${XDG_STATE_HOME:-$HOME/.local/state}/opsdesk-panne}
PROJET=opsdesk-panne
URL=http://127.0.0.1:18080
NOMBRE=6
# Ne jamais reprendre les identifiants, secrets ou tags du projet principal depuis le shell.
unset APP_VERSION APP_REVISION DB_IMAGE_TAG ENVIRONMENT DB_NAME DB_USER DB_PASSWORD
unset JWT_SECRET ADMIN_EMAIL ADMIN_PASSWORD SEED_DEMO_DATA ALLOW_REGISTRATION LOG_LEVEL
export HTTP_PORT=18080 API_PORT=18000 REGISTRY=localhost/opsdesk-panne

# Les contrôles sont obligatoires avant toute action, y compris supprimer.
verifier_moteur() {
  local contexte adresse
  case "${DOCKER_HOST:-}" in
    ''|unix:///*) ;;
    *) echec 4 "DOCKER_HOST distant ou non Unix : utilise le moteur Docker local du laboratoire" ;;
  esac
  contexte=$(docker context show) || echec 3 "contexte Docker introuvable"
  adresse=$(docker context inspect "$contexte" --format '{{.Endpoints.docker.Host}}') || echec 3 "adresse du moteur introuvable"
  [[ "$adresse" == unix:///* ]] || echec 4 "le contexte Docker n'est pas un socket Unix local"
  # DOCKER_CONTEXT est prioritaire sur DOCKER_HOST ; sinon un socket explicite est admis.
  if [[ -z "${DOCKER_CONTEXT:-}" && -n "${DOCKER_HOST:-}" ]]; then adresse=$DOCKER_HOST; fi
  MOTEUR=$adresse
}

verifier_proprietaire() {
  local action=$1 identite ressources
  identite=$(printf '%s\n%s' "$RACINE" "$MOTEUR")
  if [[ -f "$ETAT/proprietaire" ]]; then
    [[ $(cat "$ETAT/proprietaire") == "$identite" ]] || echec 4 "copie appartenant à un autre dépôt ou moteur Docker"
    return
  fi
  [[ "$action" == demarrer ]] || echec 4 "aucune copie créée par cet outil : action refusée"
  ressources=$(docker ps -aq --filter "label=com.docker.compose.project=$PROJET") || echec 3 "inventaire des conteneurs impossible"
  [[ -z "$ressources" ]] || echec 4 "projet Compose déjà présent, non identifié : ne rien supprimer"
  ressources=$(docker volume ls -q --filter "label=com.docker.compose.project=$PROJET") || echec 3 "inventaire des volumes impossible"
  [[ -z "$ressources" ]] || echec 4 "volumes préexistants, non identifiés : ne rien supprimer"
  ressources=$(docker network ls -q --filter "label=com.docker.compose.project=$PROJET") || echec 3 "inventaire des réseaux impossible"
  [[ -z "$ressources" ]] || echec 4 "réseaux préexistants, non identifiés : ne rien supprimer"
  mkdir -p "$ETAT"
  printf '%s\n' "$identite" > "$ETAT/proprietaire"
}

echec() { local code=$1; shift; printf 'ERREUR : %s\n' "$*" >&2; exit "$code"; }
dc() { docker compose --env-file /dev/null --project-directory "$RACINE" -p "$PROJET" -f "$RACINE/compose.yaml" "$@"; }
sql() { dc exec -T db psql -U opsdesk -d opsdesk -v ON_ERROR_STOP=1 -qc "$1"; }

# Redémarre un seul service avec un réglage modifié : surcharge <service> <variable> <valeur>
surcharge() {
  printf 'services:\n  %s:\n    environment:\n      %s: "%s"\n' "$1" "$2" "$3" > "$ETAT/surcharge.yaml"
  dc -f "$ETAT/surcharge.yaml" up -d --no-deps "$1" >/dev/null 2>&1 || echec 4 "injection non confirmée : lance « annuler » pour revenir à la copie initiale"
}

tirer() {
  local n restantes=()
  for ((n = 1; n <= NOMBRE; n++)); do
    grep -qx "$n" "$ETAT/faites" 2>/dev/null || restantes+=("$n")
  done
  if ((${#restantes[@]} == 0)); then
    : > "$ETAT/faites"
    for ((n = 1; n <= NOMBRE; n++)); do restantes+=("$n"); done
  fi
  shuf -n1 -e "${restantes[@]}"
}

injecter() {
  [[ ! -f "$ETAT/actif" ]] || echec 4 "une panne est déjà active : lance d'abord « annuler »"
  curl -fsS -m 10 "$URL/health/ready" >/dev/null 2>&1 || echec 4 "la copie n'est pas prête : lance « demarrer » ou « annuler »"
  local n
  # PANNE_SCENARIO est réservé aux contrôles automatiques de cet outil.
  n=${PANNE_SCENARIO:-$(tirer)}
  printf '%s' "$n" | base64 > "$ETAT/actif"
  case "$n" in
    1) dc stop db >/dev/null 2>&1 ;;
    2) surcharge backend DB_PASSWORD mot-de-passe-errone ;;
    3) surcharge frontend BACKEND_URL http://api-introuvable:8000 ;;
    4) docker network disconnect "${PROJET}_backend" "$(dc ps -q db)" >/dev/null ;;
    5) sql 'ALTER TABLE tickets RENAME TO tickets_ancien;' >/dev/null ;;
    6) surcharge backend JWT_SECRET autre-secret-de-laboratoire-0123456789abcdef ;;
    *) rm -f "$ETAT/actif"; echec 2 "scénario inconnu" ;;
  esac
  printf '%s\n' "Un utilisateur se plaint : « OpsDesk ne marche plus comme avant. »" \
    "À rejouer sur $URL : connexion, liste des tickets, ouverture d'un ticket." \
    "Écris tes faits et tes hypothèses avant d'agir. « reveler » seulement après ton diagnostic."
}

reveler() {
  [[ -f "$ETAT/actif" ]] || echec 4 "aucune panne active"
  case "$(base64 -d "$ETAT/actif")" in
    1) echo "Le service db était arrêté." ;;
    2) echo "L'API avait un mauvais mot de passe de base (DB_PASSWORD)." ;;
    3) echo "L'interface visait une mauvaise adresse d'API (BACKEND_URL)." ;;
    4) echo "Le conteneur db avait été retiré du réseau interne." ;;
    5) echo "La table tickets avait été renommée : les sondes restaient vertes." ;;
    6) echo "Le secret des jetons (JWT_SECRET) avait changé : les sessions étaient invalides." ;;
  esac
}

annuler() {
  [[ -f "$ETAT/actif" ]] || echec 4 "aucune panne active"
  dc up -d --wait db >/dev/null 2>&1 || true
  if [[ "$(base64 -d "$ETAT/actif")" == 5 ]]; then
    sql 'ALTER TABLE IF EXISTS tickets_ancien RENAME TO tickets;' >/dev/null
  fi
  dc up -d --force-recreate --wait --wait-timeout 180 >/dev/null 2>&1 || echec 4 "la remise en état a échoué : voir « docker compose -p $PROJET ps -a »"
  base64 -d "$ETAT/actif" >> "$ETAT/faites"; echo >> "$ETAT/faites"
  rm -f "$ETAT/actif" "$ETAT/surcharge.yaml"
  echo "Copie remise en état."
}

supprimer() {
  local reponse=${PANNE_OUI:-}
  [[ -n "$reponse" ]] || read -r -p "Supprimer la copie jetable $PROJET et ses données fictives ? (oui/non) " reponse
  [[ "$reponse" == oui ]] || echec 4 "abandon"
  dc down -v --remove-orphans
  rm -f "$ETAT/actif" "$ETAT/faites" "$ETAT/surcharge.yaml" "$ETAT/proprietaire"
}

command -v docker >/dev/null || echec 3 "Docker est absent"
docker compose version >/dev/null 2>&1 || echec 3 "le plugin Docker Compose est absent"
case "${1:-}" in
  demarrer|injecter|reveler|annuler|supprimer) ;;
  *) echec 2 "usage : $0 demarrer|injecter|reveler|annuler|supprimer" ;;
esac
verifier_moteur
verifier_proprietaire "$1"

case "$1" in
  demarrer)
    dc up -d --build --wait --wait-timeout 300
    echo "Copie prête : $URL. Connecte-toi dans le navigateur avant de lancer « injecter »."
    ;;
  injecter) injecter ;;
  reveler) reveler ;;
  annuler) annuler ;;
  supprimer) supprimer ;;
  *) echec 2 "usage : $0 demarrer|injecter|reveler|annuler|supprimer" ;;
esac
