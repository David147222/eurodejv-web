#!/usr/bin/env bash
# Nahraje sestavený web ze složky dist/ na hosting přes SFTP (WEDOS, platforma VEDOS.hosting).
#   nahrat-sftp.sh kontrola   jen se připojí, vypíše složku webu a porovná .htaccess, nic nemění
#   nahrat-sftp.sh nahrat     nahraje jen změněné soubory a smaže ty, které dřív nahrál a na webu už nejsou
# Cizí soubory na hostingu (záloha starého WordPressu) nechává být: maže jen to, co je v jeho seznamu
# .nahrane-soubory.txt ve složce webu.
# Proměnné: SFTP_SERVER, SFTP_USERNAME, SFTP_PASSWORD, SFTP_DIR (složka webu), SFTP_PORT (nepovinné, 22),
#           KLICE (otisky serveru, výchozí .github/sftp-known-hosts)
set -euo pipefail

rezim="${1:-kontrola}"
port="${SFTP_PORT:-22}"
klice="$(realpath -m "${KLICE:-.github/sftp-known-hosts}")"
seznam=".nahrane-soubory.txt"
chyba() { echo "::error::$*"; exit 1; }

for p in SFTP_SERVER SFTP_USERNAME SFTP_PASSWORD SFTP_DIR; do
  [ -n "${!p:-}" ] || chyba "Chybí $p (Settings → Secrets and variables → Actions)."
done

# Bez ověřeného klíče serveru se heslo nikam neposílá.
if [ ! -s "$klice" ]; then
  echo "Soubor s klíčem serveru chybí. Klíče, které server nabízí (porovnat s administrací WEDOSu a uložit do .github/sftp-known-hosts):"
  ssh-keyscan -H -T 15 -p "$port" "$SFTP_SERVER" | tee /tmp/klice-serveru
  ssh-keygen -lf /tmp/klice-serveru
  chyba "Heslo se neposlalo, nejdřív ulož klíč serveru do .github/sftp-known-hosts."
fi

prace="$(mktemp -d)"
trap 'rm -rf "$prace"' EXIT
export LFTP_PASSWORD="$SFTP_PASSWORD"
sftp() { # příkazy pro lftp přijdou na vstup
  { cat <<NAST
set cmd:fail-exit yes
set net:max-retries 3
set net:timeout 30
set sftp:auto-confirm no
set sftp:connect-program "ssh -a -x -o UserKnownHostsFile=$klice -o GlobalKnownHostsFile=/dev/null -o StrictHostKeyChecking=yes"
open --env-password -u "$SFTP_USERNAME" -p $port "sftp://$SFTP_SERVER"
cd "$SFTP_DIR"
NAST
    cat; } > "$prace/prikazy"
  lftp -f "$prace/prikazy"
}

if [ "$rezim" = kontrola ]; then
  # Výpis běhu je veřejný, proto jen počet a to, podle čeho se pozná správná složka.
  sftp <<<"cls -1a" > "$prace/obsah"
  echo "Připojení funguje, ve složce webu je $(wc -l < "$prace/obsah") položek. Z toho:"
  grep -xE 'index\.html|\.htaccess|pujcovna/?|foto/?|wp-content/?|\.nahrane-soubory\.txt' "$prace/obsah" || echo "(nic z nového webu, zkontroluj SFTP_DIR)"
  sftp <<<"get -O \"$prace\" .htaccess" || echo "Soubor .htaccess na hostingu není."
  if [ -f "$prace/.htaccess" ]; then
    echo "Rozdíl .htaccess (− hosting, + nový web):"
    diff -u "$prace/.htaccess" dist/.htaccess && echo "Žádný rozdíl." || true
  fi
  exit 0
fi
[ "$rezim" = nahrat ] || chyba "Neznámý režim $rezim."
[ -s dist/index.html ] || chyba "Web není sestavený (chybí dist/index.html)."

(cd dist && find . -type f ! -name "$seznam" -printf '%P\n' | LC_ALL=C sort | tr '\n' '\0' | xargs -0 sha256sum) > "$prace/novy"
# Seznam z minula. Když na hostingu není (první nahrání), nahraje se všechno a nic se nemaže.
sftp <<<"cls -1a" > "$prace/obsah"
if grep -qxF "$seznam" "$prace/obsah"; then
  sftp <<<"get \"$seznam\" -o \"$prace/stary\""
else
  : > "$prace/stary"
fi

LC_ALL=C sort "$prace/novy" > "$prace/a"; LC_ALL=C sort "$prace/stary" > "$prace/b"
LC_ALL=C comm -23 "$prace/a" "$prace/b" | cut -c67- > "$prace/nahrat"
LC_ALL=C comm -13 <(cut -c67- "$prace/novy" | LC_ALL=C sort) <(cut -c67- "$prace/stary" | LC_ALL=C sort) > "$prace/smazat"
echo "Nahraje se $(wc -l < "$prace/nahrat") souborů, smaže se $(wc -l < "$prace/smazat")."
sed 's/^/  + /' "$prace/nahrat"; sed 's/^/  - /' "$prace/smazat"

mkdir "$prace/balik"
(cd dist && tr '\n' '\0' < "$prace/nahrat" | xargs -0 -r cp --parents -t "$prace/balik")
{
  # nejdřív fotky, styly a skripty, pak stránky, úplně nakonec seznam
  echo "mirror -R --overwrite --no-perms --no-umask --parallel=4 --exclude-glob *.html \"$prace/balik\" ."
  echo "mirror -R --overwrite --no-perms --no-umask --parallel=4 \"$prace/balik\" ."
  while IFS= read -r f; do echo "rm -f \"$f\""; done < "$prace/smazat"
  echo "put \"$prace/novy\" -o \"$seznam\""
} | sftp
echo "Nahráno."
