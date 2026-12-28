#!/usr/bin/env bash
# Publica uma release a partir deste Mac. A versão sai dos commits desde a última tag:
#   fix: -> patch   feat: -> minor   feat!: / BREAKING CHANGE -> major
# Commits de outros tipos (chore:, docs:...) não geram release.
#   scripts/release.sh            -> testa, compila, assina e publica no GitHub
#   scripts/release.sh --dry-run  -> só mostra a versão e as notas
set -euo pipefail
cd "$(dirname "$0")/.."

# SHA-1 do certificado das releases já publicadas. Outro certificado, mesmo com o nome "Remendo",
# tiraria a permissão de Acessibilidade de quem atualizar.
CERT_SHA1="40220E5778DABEEC41FB2C213E0C7CDA372B6CF0"
SPARKLE_BIN=".build/artifacts/sparkle/Sparkle/bin"

fail() { echo "Release não publicada: $1" >&2; exit 1; }

command -v npx > /dev/null || fail "falta o Node.js (npx)."
GITHUB_TOKEN=$(gh auth token) || fail "entre no GitHub com: gh auth login"
export GITHUB_TOKEN

[[ "$(git branch --show-current)" == main ]] || fail "vá pra main."
[[ -z "$(git status --porcelain)" ]] || fail "há mudanças sem commit."
git fetch --quiet --tags origin main
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail "a main local está diferente da origin/main."

IDENTITIES=$(security find-identity -p codesigning)
[[ "$IDENTITIES" == *"$CERT_SHA1"* ]] \
    || fail "o certificado \"Remendo\" das releases não está no Keychain. Abra o .p12 pra importar."

swift package resolve
EXPECTED_KEY=$(/usr/libexec/PlistBuddy -c "Print :SUPublicEDKey" Support/Info.plist)
PUBLIC_KEY=$("$SPARKLE_BIN/generate_keys" --account remendo -p) \
    || fail "a chave do Sparkle não está no Keychain. Importe com: $SPARKLE_BIN/generate_keys --account remendo -f <arquivo>"
[[ "$PUBLIC_KEY" == "$EXPECTED_KEY" ]] || fail "a chave do Sparkle no Keychain não é a do app."

scripts/test.sh

npx --yes -p semantic-release@24 -p @semantic-release/exec@6 \
    -p conventional-changelog-conventionalcommits@8 semantic-release --no-ci "$@"
