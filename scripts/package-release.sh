#!/usr/bin/env bash
# Chamado pelo semantic-release (prepareCmd) com a versão calculada pelos commits.
# Gera build/Remendo-<versão>.zip assinado com EdDSA, o build/appcast.xml apontando pra ele (os dois
# são do Sparkle) e o build/Remendo.pkg, que é o que as pessoas baixam pra instalar.
# O 2º argumento são as release notes (markdown) em base64; o Sparkle renderiza nativo.
# A chave do Sparkle vem do Keychain (conta "remendo").
#   scripts/package-release.sh 1.2.3 [notas-em-base64]
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$1"
TAG="v$VERSION"
ZIP="build/Remendo-$VERSION.zip"
REPO="${GITHUB_REPOSITORY:-GustavoMelloGit/Remendo}"
# Tira o título "## [x.y.z](link) (data)": o diálogo do Sparkle já mostra a versão.
NOTES=$(echo "${2:-}" | base64 --decode | sed '1{/^#/d;}')

# A release sobe todo build/Remendo-*.zip, então os das versões anteriores não podem ficar aqui.
rm -f build/Remendo-*.zip
VERSION="$VERSION" ./build.sh
# Nada foi publicado ainda: se passar do limite, a release para aqui.
scripts/check-footprint.sh
ditto -c -k --keepParent build/Remendo.app "$ZIP"
scripts/package-installer.sh

SIG=$(.build/artifacts/sparkle/Sparkle/bin/sign_update --account remendo "$ZIP")

cat > build/appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Remendo</title>
    <item>
      <title>$VERSION</title>
      <pubDate>$(date -R)</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <description sparkle:format="markdown"><![CDATA[$NOTES]]></description>
      <enclosure url="https://github.com/$REPO/releases/download/$TAG/Remendo-$VERSION.zip" type="application/octet-stream" $SIG />
    </item>
  </channel>
</rss>
XML
