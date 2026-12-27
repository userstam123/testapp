<!-- git-vault:readme -->
# testapp

🔒 **This repository is encrypted.** The source code and every release download are
AES-256 encrypted. Nothing readable is stored here without the key.

You need the **vault key** — 20 characters, written like `ABCD-EFGH-JKLM-NPQR-STUV`.

---

## 1. Decrypt the source code (any PC, ~30 seconds)

Only **Git** is needed —
Windows: install [Git for Windows](https://git-scm.com/download/win) and open **Git Bash**.
macOS / Linux: the normal Terminal.

```bash
git clone https://github.com/userstam123/testapp.git
cd testapp
bash decrypt.sh
```

Type the key when asked (dashes, spaces and lowercase don't matter).
The complete project appears in that folder. Done.

## 2. Decrypt a release download

1. Download the `.enc` file from the **Releases** page.
2. Put `decrypt.sh` next to it (`curl -LO https://raw.githubusercontent.com/userstam123/testapp/HEAD/decrypt.sh`), then run:

```bash
bash decrypt.sh NAME-OF-DOWNLOAD.zip.enc
```

The decrypted file (or folder, for `.tar.gz.enc`) appears next to the download.

## 3. Manual decryption (no script)

Works anywhere OpenSSL exists. Here, type the key in **CAPITALS with dashes**, exactly as on the note:

```bash
# source code (inside the cloned repo)
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -in vault/source.tar.gz.enc | tar -xz

# a release file  (e.g. game.zip.enc -> game.zip)
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -in game.zip.enc -out game.zip

# a release folder (*.tar.gz.enc)
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -in game.tar.gz.enc | tar -xz
```

## Troubleshooting

- Typed the key wrong? The script says so and lets you try again. **Esc** quits. Keys never contain **I, O, 0 or 1**.
- macOS: `unknown option -pbkdf2` → `brew install openssl` and use that `openssl`.

## Owner: edit and re-publish

On a PC with git-vault installed, inside this folder:

```bash
vault push      # asks for the key, encrypts, commits, pushes
```
