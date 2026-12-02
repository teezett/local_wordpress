#!/bin/sh
# Schreibt die Einstellungen einer Seite als Vorlage ohne Passwoerter nach sites-config/<SITE>.env.example.
#
# Quelle: .db.<SITE>.env. Werte von Schluesseln, die auf PASS, SECRET, TOKEN, PRIVATE oder KEY enden,
# werden durch CHANGE_ME ersetzt (init-site erzeugt daraus neue Zufallspasswoerter).
# Zeigt die Aenderungen gegenueber der bisherigen Vorlage; ohne Aenderung wird nichts geschrieben.
#
# Aufruf: scripts/export-site.sh <SITE>
set -eu

site=${1:-}
case "$site" in
  ''|*[!a-z0-9_-]*) echo "Aufruf: scripts/export-site.sh <site>   (nur a-z, 0-9, - und _)" >&2; exit 1 ;;
esac

src=".db.$site.env"
dst="sites-config/$site.env.example"
[ -r "$src" ] || { echo "$src nicht gefunden (make SITE=$site init-site?)" >&2; exit 1; }

mkdir -p sites-config
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

{
  echo "# Vorlage fuer Seite $site: ohne Passwoerter. \`make SITE=$site init-site\` erzeugt daraus .db.$site.env mit neuen Zufallspasswoertern."
  grep -v -E '^# (Vorlage fuer Seite|Seite) ' "$src" \
    | sed -E 's/^([A-Za-z0-9_]*(PASS|SECRET|TOKEN|PRIVATE|KEY))=.*/\1=CHANGE_ME/'
} > "$tmp"

if [ -f "$dst" ] && diff -q "$dst" "$tmp" >/dev/null; then
  echo "==> $dst ist aktuell, keine Aenderungen"
  exit 0
fi

if [ -f "$dst" ]; then
  echo "==> Aenderungen an $dst:"
  diff -u "$dst" "$tmp" | tail -n +3 || true
else
  echo "==> $dst neu angelegt"
fi
cp "$tmp" "$dst"
echo "    Danach committen: git add $dst"
