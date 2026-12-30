#!/usr/bin/env bash
# Mede quanto o Remendo gasta parado, com o painel fechado, e falha se passar dos limites abaixo.
# Mede cópias do build/Remendo.app com identificador próprio, então o Remendo instalado continua rodando.
#   ./build.sh && scripts/check-footprint.sh
set -euo pipefail
cd "$(dirname "$0")/.."

# Passou do limite: otimize. Só aumente se o gasto a mais for uma escolha, e diga o motivo no commit.
MAX_CPU=1          # ‰ de um núcleo
MAX_WAKEUPS=180    # por minuto; olhar a área de transferência gasta 120
MAX_MEMORY=20      # MB
MAX_SIZE=10        # MB do app no disco

SETTLE=8    # segundos até a abertura do app parar de pesar
SAMPLE=30   # segundos medidos

APP="build/Remendo.app"
ID="com.gustavo.remendo.footprint"
[[ -d "$APP" ]] || { echo "Falta o $APP. Rode ./build.sh antes." >&2; exit 1; }

WORK=$(mktemp -d)
PIDS=()
cleanup() {
    for pid in ${PIDS[@]+"${PIDS[@]}"}; do kill "$pid" 2>/dev/null || true; done
    wait 2>/dev/null || true
    for name in history memory; do
        defaults delete "$ID.$name" 2>/dev/null || true
        # O `defaults` deixa o arquivo vazio pra trás.
        rm -f "$HOME/Library/Preferences/$ID.$name.plist"
    done
    rm -rf "$WORK"
}
trap cleanup EXIT

# launch <nome> <histórico ligado?>: abre uma cópia sem atalhos, sem links e sem procurar atualizações.
launch() {
    local copy="$WORK/$1.app" plist="$WORK/$1.app/Contents/Info.plist"
    ditto "$APP" "$copy"
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $ID.$1" -c "Set :SUEnableAutomaticChecks false" \
        -c "Delete :CFBundleURLTypes" -c "Delete :CFBundleDocumentTypes" "$plist"
    codesign --force --sign - "$copy" 2>/dev/null
    defaults write "$ID.$1" windowMover.enabled -bool false
    defaults write "$ID.$1" clipboardHistory.shortcut -data 5b5d
    defaults write "$ID.$1" clipboardHistory.enabled -bool "$2"
    # Pasta de usuário vazia, pra não carregar as cópias fixadas.
    mkdir "$WORK/$1.home"
    CFFIXED_USER_HOME="$WORK/$1.home" "$copy/Contents/MacOS/Remendo" > /dev/null 2>&1 &
    PIDS+=($!)
}

# O histórico guarda o que estiver copiado, e uma imagem grande mudaria a memória. Por isso a memória
# sai de uma cópia sem ele, e o processador da outra, porque é ele que fica olhando a área de transferência.
launch history true
launch memory false
swiftc -o "$WORK/footprint" scripts/footprint.swift
sleep "$SETTLE"
"$WORK/footprint" "${PIDS[0]}" "$SAMPLE" > "$WORK/history.txt" &
SAMPLER=$!
"$WORK/footprint" "${PIDS[1]}" "$SAMPLE" > "$WORK/memory.txt"
wait "$SAMPLER"
read -r CPU WAKEUPS _ < "$WORK/history.txt"
read -r _ _ MEMORY < "$WORK/memory.txt"
SIZE=$(du -sk "$APP" | awk '{ printf "%.1f", $1 / 1024 }')

STATUS=0
# check <nome> <valor> <limite> <unidade>
check() {
    local mark="ok"
    if awk -v value="$2" -v limit="$3" 'BEGIN { exit !(value > limit) }'; then
        mark="PASSOU DO LIMITE"
        STATUS=1
    fi
    echo "$1: $2 $4 (limite $3) $mark"
}
check "Processador" "$CPU" "$MAX_CPU" "‰"
check "Despertares" "$WAKEUPS" "$MAX_WAKEUPS" "por minuto"
check "Memória" "$MEMORY" "$MAX_MEMORY" "MB"
check "Tamanho" "$SIZE" "$MAX_SIZE" "MB"
exit "$STATUS"
