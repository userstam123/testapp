#!/usr/bin/env bash
# git-vault decrypt helper — needs only bash + openssl + tar (all included with Git).
#   bash decrypt.sh               decrypt the project source into this folder
#   bash decrypt.sh FILE.enc ...  decrypt release downloads (output goes next to each file)
set -euo pipefail
ARGS=(-aes-256-cbc -pbkdf2 -iter 600000 -md sha256)
here=$(cd "$(dirname "$0")" && pwd)

if [[ -t 0 ]]; then read -rsp "Vault key: " raw; echo " (received)"; else read -r raw || true; fi
k=$(printf '%s' "$raw" | LC_ALL=C tr -cd 'A-Za-z0-9' | tr '[:lower:]' '[:upper:]')
[[ $k =~ ^[A-HJ-NP-Z2-9]{20}$ ]] || { echo "Not a valid key (format XXXX-XXXX-XXXX-XXXX-XXXX)." >&2; exit 1; }
export VAULT_PASS="${k:0:4}-${k:4:4}-${k:8:4}-${k:12:4}-${k:16:4}"
dec() { openssl enc -d "${ARGS[@]}" -pass env:VAULT_PASS -in "$1"; }
fail() { echo "Decryption failed - wrong key? (keys never contain I, O, 0 or 1)" >&2; exit 1; }

if [[ $# -eq 0 ]]; then
  src="$here/vault/source.tar.gz.enc"
  [[ -f $src ]] || { echo "No $src found." >&2; exit 1; }
  extra=$(cd "$here" && ls -A | grep -Ev '^(\.git|\.gitignore|\.gitattributes|README\.md|decrypt\.sh|LICENSE.*|vault)$' || true)
  if [[ -n $extra && -t 0 ]]; then
    read -rp "Files already exist here and may be overwritten. Continue? [y/N] " a
    [[ $a == [yY]* ]] || exit 1
  fi
  dec "$src" | tar -xz -C "$here" || fail
  echo "Done. Source decrypted into: $here"
else
  for f in "$@"; do
    [[ -f $f ]] || { echo "Not found: $f" >&2; exit 1; }
    case $f in
      *.tar.gz.enc) dec "$f" | tar -xz -C "$(dirname "$f")" || fail
                    echo "Done: folder extracted next to $f" ;;
      *.enc)        out=${f%.enc}
                    dec "$f" > "$out.part" || { rm -f "$out.part"; fail; }
                    mv -f "$out.part" "$out"; echo "Done: $out" ;;
      *)            echo "Skipping $f (not a .enc file)" >&2 ;;
    esac
  done
fi
