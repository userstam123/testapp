#!/usr/bin/env bash
# git-vault decrypt helper — needs only bash + openssl + tar (all included with Git).
#   bash decrypt.sh               decrypt the project source into this folder
#   bash decrypt.sh FILE.enc ...  decrypt release downloads (output goes next to each file)
# Typed the key wrong? Just try again. Press Esc to quit.
set -uo pipefail
ARGS=(-aes-256-cbc -pbkdf2 -iter 600000 -md sha256)
here=$(cd "$(dirname "$0")" && pwd)
tty=0; [[ -t 0 ]] && tty=1
T=0.05; (( BASH_VERSINFO[0] < 4 )) && T=1

# Hidden key input: shows * per character, Backspace works, paste works, Esc quits.
ask_key() {
  local c n s=''
  printf 'Vault key (Esc = quit): ' >&2
  while IFS= read -rsn1 c; do
    if [[ $c == $'\e' ]]; then
      if IFS= read -rsn1 -t "$T" n; then          # arrow keys etc. send Esc + a code: skip just that code
        if [[ $n == "[" || $n == O ]]; then
          while IFS= read -rsn1 -t "$T" n; do [[ $n =~ [A-Za-z~] ]] && break; done
        fi
        continue
      fi
      echo >&2; return 1
    elif [[ -z $c ]]; then echo >&2; break        # Enter
    elif [[ $c == $'\x7f' || $c == $'\b' ]]; then
      [[ -n $s ]] && { s=${s%?}; printf '\b \b' >&2; }
    else s+=$c; printf '*' >&2; fi
  done
  RAW=$s
}
normalize() {
  local k; k=$(printf '%s' "$1" | LC_ALL=C tr -cd 'A-Za-z0-9' | tr '[:lower:]' '[:upper:]')
  [[ $k =~ ^[A-HJ-NP-Z2-9]{20}$ ]] || return 1
  printf '%s-%s-%s-%s-%s' "${k:0:4}" "${k:4:4}" "${k:8:4}" "${k:12:4}" "${k:16:4}"
}
dec() { VAULT_PASS="$KEY" openssl enc -d "${ARGS[@]}" -pass env:VAULT_PASS -in "$1" 2>/dev/null; }
check() { dec "$1" > "$2" || return 1; [[ $1 != *.tar.gz.enc ]] || gzip -t < "$2" 2>/dev/null; }

source_mode=0
if [[ $# -eq 0 ]]; then
  source_mode=1
  files=("$here/vault/source.tar.gz.enc")
  [[ -f ${files[0]} ]] || { echo "No ${files[0]} found." >&2; exit 1; }
  extra=$(cd "$here" && ls -A | grep -Ev '^(\.git|\.gitignore|\.gitattributes|README\.md|decrypt\.sh|LICENSE.*|vault)$' || true)
  if [[ -n $extra && $tty == 1 ]]; then
    read -rp "Files already exist here and may be overwritten. Continue? [y/N] " a
    [[ $a == [yY]* ]] || exit 2
  fi
else
  files=("$@")
  for f in "${files[@]}"; do [[ -f $f ]] || { echo "Not found: $f" >&2; exit 1; }; done
fi

tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
while :; do
  if (( tty )); then ask_key || { echo "Cancelled." >&2; exit 2; }
  else IFS= read -r RAW || RAW=''; fi
  if ! KEY=$(normalize "$RAW"); then
    echo "  That's not a valid key (format XXXX-XXXX-XXXX-XXXX-XXXX). Try again." >&2
  elif check "${files[0]}" "$tmp"; then
    break
  else
    echo "  Wrong key - try again. (Keys never contain I, O, 0 or 1.)" >&2
  fi
  (( tty )) || exit 1
done

status=0
for i in "${!files[@]}"; do
  f=${files[$i]}
  if (( i > 0 )) && ! check "$f" "$tmp"; then echo "Could not decrypt $f with this key." >&2; status=1; continue; fi
  if (( source_mode )); then
    tar -xz -C "$here" < "$tmp" && echo "Done. Source decrypted into: $here" || status=1
  else
    case $f in
      *.tar.gz.enc) tar -xz -C "$(dirname "$f")" < "$tmp" && echo "Done: folder extracted next to $f" || status=1 ;;
      *.enc)        cp "$tmp" "${f%.enc}" && echo "Done: ${f%.enc}" || status=1 ;;
      *)            echo "Skipping $f (not a .enc file)" >&2 ;;
    esac
  fi
done
exit $status
