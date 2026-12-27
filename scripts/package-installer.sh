#!/usr/bin/env bash
# Gera o build/Remendo.pkg (instalador do macOS) a partir do build/Remendo.app já montado pelo build.sh.
# O nome não leva a versão pra que releases/latest/download/Remendo.pkg sempre funcione.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Remendo.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP/Contents/Info.plist")
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir "$WORK/root"
ditto "$APP" "$WORK/root/Remendo.app"

pkgbuild --analyze --root "$WORK/root" "$WORK/components.plist"
# Relocável, o Installer gravaria por cima de qualquer outra cópia do Remendo que achasse no disco.
/usr/libexec/PlistBuddy -c "Set :0:BundleIsRelocatable false" "$WORK/components.plist"
# O preinstall já apagou o app antigo: pular a cópia por ele ser mais novo deixaria o Mac sem nenhum.
/usr/libexec/PlistBuddy -c "Set :0:BundleIsVersionChecked false" "$WORK/components.plist"

pkgbuild --root "$WORK/root" --component-plist "$WORK/components.plist" \
    --scripts Support/installer/scripts --install-location /Applications \
    --identifier com.gustavo.remendo.pkg --version "$VERSION" "$WORK/app.pkg"
productbuild --distribution Support/installer/distribution.xml --resources Support/installer/resources \
    --package-path "$WORK" build/Remendo.pkg

echo "Pronto: build/Remendo.pkg"
