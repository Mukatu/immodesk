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
# HORS_SITE_DERNIER_SEULEMENT (dans le fichier de réglages) : entrées séparées
# par des espaces, « projet » ou « projet:motif » (motif = glob de NOM de fichier).
#   projet        seul le fichier *.age le plus récent du projet est copié ;
#   projet:motif  parmi les fichiers qui correspondent au motif, seul le plus
#                 récent est copié ; les autres fichiers du projet suivent la
#                 règle normale (tous les *.age de moins de MAX_AGE).
# HORS_SITE_EXCLURE : entrées « projet:motif » ; ces fichiers ne partent jamais
# (l'exclusion prime sur tout). Ex. artisan:artisan-complete-*
# HORS_SITE_FRAICHEUR : entrées « projet:motif » ; le contrôle de fraîcheur du
# projet porte sur ces motifs. Ex. artisan:artisan-base-*.age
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
# Le fichier est lu par grep/cut, pas sourcé : les guillemets entourant la
# valeur sont conservés, on les retire pour les deux listes de règles.
sans_guillemets() {
  local v="$1"
  v="${v%\"}"; v="${v#\"}"; v="${v%\'}"; v="${v#\'}"
  printf '%s' "$v"
}
dernier_seulement="$(sans_guillemets "$(env_value HORS_SITE_DERNIER_SEULEMENT)")"
exclure="$(sans_guillemets "$(env_value HORS_SITE_EXCLURE)")"
fraicheur="$(sans_guillemets "$(env_value HORS_SITE_FRAICHEUR)")"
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
    curl -4 -fsS -m 20 -H "Priority: high" -d "$1" "$ntfy_url" >/dev/null \
      || logger -p user.err -t watuneed-hors-site "Notification ntfy impossible"
  fi
}

# Nom de projet sûr : il devient un préfixe du bucket.
projet_valide() { [[ "$1" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; }

# Règles par projet, lues dans les deux réglages (projet:motif).
declare -A dernier_entier=() dernier_motifs=() exclure_motifs=() fraicheur_motifs=()

# analyser_regles <réglage> <liste> <motif_obligatoire 0|1> <tableau cible>
analyser_regles() {
  local reglage="$1" liste="$2" obligatoire="$3" cible="$4" e projet motif
  local -a items
  read -ra items <<<"$liste"
  for e in ${items[@]+"${items[@]}"}; do
    projet="${e%%:*}"
    projet_valide "$projet" || die "$reglage : nom de projet invalide dans « $e »."
    if [[ "$e" != *:* ]]; then
      [[ "$obligatoire" -eq 0 ]] || die "$reglage : « $e » doit être de la forme projet:motif."
      dernier_entier[$projet]=1
      continue
    fi
    motif="${e#*:}"
    [[ -n "$motif" ]] || die "$reglage : motif vide dans « $e »."
    [[ "$motif" != */* ]] || die "$reglage : le motif de « $e » est un nom de fichier, pas de « / »."
    case "$cible" in
      exclure) exclure_motifs[$projet]+=" $motif" ;;
      fraicheur) fraicheur_motifs[$projet]+=" $motif" ;;
      *) dernier_motifs[$projet]+=" $motif" ;;
    esac
  done
}
analyser_regles HORS_SITE_DERNIER_SEULEMENT "$dernier_seulement" 0 dernier
analyser_regles HORS_SITE_EXCLURE "$exclure" 1 exclure
analyser_regles HORS_SITE_FRAICHEUR "$fraicheur" 1 fraicheur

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
# Plus récent fichier *.age d'un dossier (hors *.partiel et exclus), éventuellement
# limité à un motif : dernier_local <dossier> <motif|''> <exclusions...>
dernier_local() {
  local dir="$1" motif="$2" args=(-maxdepth 1 -type f -name '*.age') m
  shift 2
  [[ -z "$motif" ]] || args+=(-name "$motif")
  for m in "$@"; do args+=(! -name "$m"); done
  find "$dir" "${args[@]}" -printf '%T@ %f\n' | sort -n | tail -n 1 | cut -d' ' -f2-
}
envoyer_dernier() {
  local nom="$1" dir="$2" dernier="$3" libelle="$4"
  if [[ -z "$dernier" ]]; then
    echo "$nom : aucun fichier $libelle, rien à copier."
  elif ! rclone copyto --immutable --s3-no-check-bucket \
    "$dir$dernier" "horssite:$bucket/$nom/$dernier"; then
    echo "Échec de la copie de $nom." >&2
    echec=1
  fi
}
declare -A exclus_projet=()
echo "== Copie vers $bucket (conservation ${MAX_AGE} au plus par passage)"
for dir in "$BACKUPS_ROOT"/*/; do
  [[ -d "$dir" ]] || continue
  nom="$(basename "$dir")"
  projet_valide "$nom" || { echo "Dossier ignoré : $nom"; continue; }
  projets+=("$nom")
  echo "-- $nom"
  entier="${dernier_entier[$nom]:-}"
  read -ra motifs_dernier <<<"${dernier_motifs[$nom]:-}"
  read -ra motifs_exclure <<<"${exclure_motifs[$nom]:-}"
  exclus_projet[$nom]="${exclure_motifs[$nom]:-}"
  # Filtres rclone : la première règle qui correspond l'emporte. Les exclusions
  # et les motifs « dernier seulement » passent donc AVANT « + *.age ».
  filtres_exclus=(--filter '- .en-cours.*/**')
  for m in ${motifs_exclure[@]+"${motifs_exclure[@]}"}; do filtres_exclus+=(--filter "- $m"); done
  filtres_copie=("${filtres_exclus[@]}")
  if [[ -z "$entier" ]]; then
    for m in ${motifs_dernier[@]+"${motifs_dernier[@]}"}; do filtres_copie+=(--filter "- $m"); done
  fi
  filtres_copie+=(--filter '+ *.age' --filter '- *' --max-depth 1)
  # copy seul : jamais de sync ni de suppression, côté local comme distant.
  if [[ -n "$entier" ]]; then
    # Mode « dernier fichier » : le plus récent seulement (hors *.partiel, exclus).
    envoyer_dernier "$nom" "$dir" \
      "$(dernier_local "$dir" '' ${motifs_exclure[@]+"${motifs_exclure[@]}"})" ".age"
    continue
  fi
  if ! rclone copy "${filtres_copie[@]}" --immutable --max-age "$MAX_AGE" --s3-no-check-bucket \
    "$dir" "horssite:$bucket/$nom/"; then
    echo "Échec de la copie de $nom." >&2
    echec=1
  fi
  for m in ${motifs_dernier[@]+"${motifs_dernier[@]}"}; do
    envoyer_dernier "$nom" "$dir" \
      "$(dernier_local "$dir" "$m" ${motifs_exclure[@]+"${motifs_exclure[@]}"})" "$m"
  done
done

# Fraîcheur : si un projet a une sauvegarde récente en local (hors fichiers
# exclus), la même doit exister en B2. Un projet sans sauvegarde récente n'est
# pas jugé ici : son propre minuteur d'écriture est en cause, pas la copie.
echo "== Contrôle de fraîcheur (moins de ${FRAICHEUR_H} h)"
# HORS_SITE_FRAICHEUR=projet:motif : pour ce projet, le contrôle porte sur
# chaque motif (un fichier du motif de moins de FRAICHEUR_H heures en local
# doit exister en B2), et non sur n'importe quel fichier du projet.
controle_motif() {
  local nom="$1" m="$2" liste
  if [[ -z "$(find "$BACKUPS_ROOT/$nom" -maxdepth 1 -type f -name "$m" -mmin -$((FRAICHEUR_H * 60)) -print -quit)" ]]; then
    echo "$nom ($m) : aucune sauvegarde locale récente, non contrôlé."
    return 0
  fi
  liste="$(rclone lsf --files-only --filter "+ $m" --filter '- *' --max-depth 1 \
    --max-age "${FRAICHEUR_H}h" "horssite:$bucket/$nom/")" || liste=""
  if [[ -z "$liste" ]]; then
    echo "$nom ($m) : AUCUNE copie hors site de moins de ${FRAICHEUR_H} h." >&2
    echec=1
  else
    echo "$nom ($m) : ok."
  fi
}
for nom in "${projets[@]}"; do
  if [[ -n "${fraicheur_motifs[$nom]:-}" ]]; then
    read -ra motifs_fraicheur <<<"${fraicheur_motifs[$nom]}"
    for m in "${motifs_fraicheur[@]}"; do controle_motif "$nom" "$m"; done
    continue
  fi
  read -ra motifs_exclure <<<"${exclus_projet[$nom]:-}"
  args_local=(-maxdepth 1 -type f -name '*.age' -mmin -$((FRAICHEUR_H * 60)))
  filtres_exclus=(--filter '- .en-cours.*/**')
  for m in ${motifs_exclure[@]+"${motifs_exclure[@]}"}; do
    args_local+=(! -name "$m")
    filtres_exclus+=(--filter "- $m")
  done
  if [[ -z "$(find "$BACKUPS_ROOT/$nom" "${args_local[@]}" -print -quit)" ]]; then
    echo "$nom : aucune sauvegarde locale récente, non contrôlé."
    continue
  fi
  recents="$(rclone lsf --files-only "${filtres_exclus[@]}" --filter '+ *.age' --filter '- *' \
    --max-depth 1 --max-age "${FRAICHEUR_H}h" "horssite:$bucket/$nom/")" || recents=""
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
