#!/usr/bin/env bash
# Copie hors site AUTOMATIQUE des sauvegardes chiffrées de tous les projets du
# serveur vers Backblaze B2 (API compatible S3), avec rclone.
#   hors-site.sh                                        copie + contrôle de fraîcheur
#   hors-site.sh --lister <projet>                      fichiers distants du projet
#   hors-site.sh --recuperer <projet> <AAAAMMJJ> <dossier>
#                                                       rapatrie les fichiers d'un jour
# Lancé toutes les 6 h par watuneed-hors-site.timer, en root (il lit plusieurs
# /var/backups/<projet>). Commun aux projets : il ne connaît que le dossier
# /var/backups/<projet>/ et les fichiers <projet>-*.age qu'ils y déposent.
#
# Sûreté : copie seule, jamais de sync ni de suppression ; --immutable refuse
# d'écraser un fichier déjà envoyé. Les fichiers sont déjà chiffrés par age
# côté serveur, rien n'est jamais envoyé en clair. L'effacement côté B2 est
# interdit par Object Lock (docs/10 § 15) : un serveur compromis ne peut pas
# détruire les copies.
#
# Réglages : /etc/watuneed/hors-site.env (root, 600), lu sans être exécuté.
# Aucun secret sur la ligne de commande : le remote rclone « horssite » est
# défini par variables d'environnement. Variables : HORS_SITE_ENV (fichier de
# réglages), BACKUPS_ROOT (défaut /var/backups), MAX_AGE (défaut 72h),
# FRAICHEUR_H (défaut 26).
# HORS_SITE_DERNIER_SEULEMENT (dans le fichier de réglages) : liste de projets,
# séparés par des espaces, dont seul le fichier *.age le plus récent est copié à
# chaque passage (ex. artisan, qui écrit un dump toutes les 15 minutes).
set -euo pipefail

HORS_SITE_ENV="${HORS_SITE_ENV:-/etc/watuneed/hors-site.env}"
BACKUPS_ROOT="${BACKUPS_ROOT:-/var/backups}"
MAX_AGE="${MAX_AGE:-72h}"
FRAICHEUR_H="${FRAICHEUR_H:-26}"

die() { echo "ERREUR : $*" >&2; exit 1; }

usage() {
  echo "Usage : hors-site.sh [--lister <projet> | --recuperer <projet> <AAAAMMJJ> <dossier>]" >&2
  exit 2
}

# Valeur d'une variable du fichier de réglages (sans l'exécuter comme du shell).
env_value() {
  grep -E "^$1=" "$HORS_SITE_ENV" 2>/dev/null | tail -n 1 | cut -d= -f2- || true
}

[[ -r "$HORS_SITE_ENV" ]] || die "$HORS_SITE_ENV absent ou illisible (à lancer en root)."
endpoint="$(env_value HORS_SITE_ENDPOINT)"
bucket="$(env_value HORS_SITE_BUCKET)"
key_id="$(env_value HORS_SITE_KEY_ID)"
key_secret="$(env_value HORS_SITE_KEY_SECRET)"
ntfy_url="$(env_value ALERT_NTFY_URL)"
dernier_seulement=" $(env_value HORS_SITE_DERNIER_SEULEMENT) "
for v in endpoint bucket key_id key_secret; do
  [[ -n "${!v}" ]] || die "réglage $v manquant dans $HORS_SITE_ENV (voir hors-site.env.example)."
done
command -v rclone >/dev/null 2>&1 || die "rclone introuvable (apt install rclone)."

# Remote « horssite » défini à la volée : pas de rclone.conf, rien sur disque.
export RCLONE_CONFIG=/dev/null
export RCLONE_CONFIG_HORSSITE_TYPE=s3
export RCLONE_CONFIG_HORSSITE_PROVIDER=Other
export RCLONE_CONFIG_HORSSITE_ENDPOINT="$endpoint"
export RCLONE_CONFIG_HORSSITE_ACCESS_KEY_ID="$key_id"
export RCLONE_CONFIG_HORSSITE_SECRET_ACCESS_KEY="$key_secret"

# Seuls les fichiers chiffrés terminés, à la racine du dossier du projet :
# ni *.partiel (écriture en cours), ni dossiers .en-cours.* (travail en cours).
filters=(--filter '- .en-cours.*/**' --filter '+ *.age' --filter '- *' --max-depth 1)

alerte() {
  logger -p user.err -t watuneed-hors-site "$1"
  if [[ -n "$ntfy_url" ]]; then
    curl -fsS -m 20 -H "Priority: high" -d "$1" "$ntfy_url" >/dev/null \
      || logger -p user.err -t watuneed-hors-site "Notification ntfy impossible"
  fi
}

# Nom de projet sûr : il devient un préfixe du bucket.
projet_valide() { [[ "$1" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; }

case "${1:-}" in
  --lister)
    [[ $# -eq 2 ]] || usage
    projet_valide "$2" || die "nom de projet invalide : $2"
    exec rclone lsl "${filters[@]}" "horssite:$bucket/$2/"
    ;;
  --recuperer)
    [[ $# -eq 4 ]] || usage
    projet="$2" jour="$3" dest="$4"
    projet_valide "$projet" || die "nom de projet invalide : $projet"
    [[ "$jour" =~ ^[0-9]{8}$ ]] || die "date attendue au format AAAAMMJJ (ex. 20261207)."
    umask 077
    mkdir -p "$dest"
    # Le jour est lu dans le NOM du fichier (…-AAAAMMJJ…, avec ou sans heure).
    # Filtres propres : avec ceux de la copie, « + *.age » retiendrait tous les jours.
    rclone copy --max-depth 1 --filter "+ *${jour}*.age" --filter '- *' \
      "horssite:$bucket/$projet/" "$dest"
    ls -l "$dest"
    echo "Fichiers rapatriés dans $dest, toujours chiffrés. Les déchiffrer avec la clé"
    echo "privée age gardée hors serveur : age -d -i <clé privée> -o <sortie> <fichier.age>"
    echo "(ou les donner à restore.sh --cle, docs/10 § 15)."
    exit 0
    ;;
  "") ;;
  *) usage ;;
esac

echec=0
projets=()
echo "== Copie vers $bucket (conservation ${MAX_AGE} au plus par passage)"
for dir in "$BACKUPS_ROOT"/*/; do
  [[ -d "$dir" ]] || continue
  nom="$(basename "$dir")"
  projet_valide "$nom" || { echo "Dossier ignoré : $nom"; continue; }
  projets+=("$nom")
  echo "-- $nom"
  # copy seul : jamais de sync ni de suppression, côté local comme distant.
  if [[ "$dernier_seulement" == *" $nom "* ]]; then
    # Mode « dernier fichier » : le plus récent seulement (hors *.partiel).
    dernier="$(find "$dir" -maxdepth 1 -type f -name '*.age' -printf '%T@ %f\n' \
      | sort -n | tail -n 1 | cut -d' ' -f2-)"
    if [[ -z "$dernier" ]]; then
      echo "$nom : aucun fichier .age, rien à copier."
    elif ! rclone copyto --immutable --s3-no-check-bucket \
      "$dir$dernier" "horssite:$bucket/$nom/$dernier"; then
      echo "Échec de la copie de $nom." >&2
      echec=1
    fi
  elif ! rclone copy "${filters[@]}" --immutable --max-age "$MAX_AGE" --s3-no-check-bucket \
    "$dir" "horssite:$bucket/$nom/"; then
    echo "Échec de la copie de $nom." >&2
    echec=1
  fi
done

# Fraîcheur : si un projet a une sauvegarde récente en local, la même doit
# exister en B2. Un projet sans sauvegarde récente n'est pas jugé ici : son
# propre minuteur d'écriture est en cause, pas la copie.
echo "== Contrôle de fraîcheur (moins de ${FRAICHEUR_H} h)"
for nom in "${projets[@]}"; do
  if [[ -z "$(find "$BACKUPS_ROOT/$nom" -maxdepth 1 -type f -name '*.age' -mmin -$((FRAICHEUR_H * 60)) -print -quit)" ]]; then
    echo "$nom : aucune sauvegarde locale récente, non contrôlé."
    continue
  fi
  recents="$(rclone lsf --files-only "${filters[@]}" --max-age "${FRAICHEUR_H}h" \
    "horssite:$bucket/$nom/")" || recents=""
  if [[ -z "$recents" ]]; then
    echo "$nom : AUCUNE copie hors site de moins de ${FRAICHEUR_H} h." >&2
    echec=1
  else
    echo "$nom : ok ($(wc -l <<<"$recents") fichier(s) récents en B2)."
  fi
done

if [[ $echec -ne 0 ]]; then
  alerte "Copie hors site en échec sur $(hostname) — voir journalctl -u watuneed-hors-site"
  exit 1
fi
echo "Copie hors site terminée."
