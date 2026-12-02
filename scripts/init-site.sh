#!/bin/sh
# Legt die lokale Config .db.<SITE>.env und die Datenordner fuer eine Seite an.
#
# Quelle: sites-config/<SITE>.env.example, sonst .db.template.env.
# Jedes CHANGE_ME wird durch ein neues Zufallspasswort ersetzt (nur lokal gueltig).
# Bestehende Configs werden nie ueberschrieben.
#
# Aufruf: scripts/init-site.sh <SITE>
set -eu

site=${1:-}
case "$site" in
  ''|*[!a-z0-9_-]*) echo "Aufruf: scripts/init-site.sh <site>   (nur a-z, 0-9, - und _)" >&2; exit 1 ;;
esac

target=".db.$site.env"
example="sites-config/$site.env.example"
[ -f "$example" ] || example=".db.template.env"

[ ! -e "$target" ] || { echo "$target existiert bereits, nichts geaendert" >&2; exit 1; }
command -v openssl >/dev/null || { echo "openssl fehlt" >&2; exit 1; }

umask 077
: > "$target"
while IFS= read -r line; do
  while :; do
    case "$line" in
      *CHANGE_ME*) pw=$(openssl rand -hex 12); line=${line%%CHANGE_ME*}$pw${line#*CHANGE_ME} ;;
      *) break ;;
    esac
  done
  printf '%s\n' "$line" >> "$target"
done < "$example"

mkdir -p "sites/$site/db-backups" "sites/$site/wp-content/plugins" "sites/$site/wp-content/themes" \
         "sites/$site/wp-content/uploads" "sites/$site/wp-content/languages"

echo "==> $target erstellt (aus $example)"
if [ "$example" = ".db.template.env" ]; then
  echo "    Vorlage ohne Seitenangaben: PROD_URL, Versionen und Ports bitte in $target anpassen."
else
  echo "    Passwoerter neu erzeugt. Ports und Remotes pruefen, dann: make SITE=$site fetch-backups restore-all"
fi
grep -q '^UPDRAFT_REMOTE=' "$target" && echo "    Hinweis: den rclone-Remote aus UPDRAFT_REMOTE ggf. mit 'rclone config' neu einrichten."
exit 0
