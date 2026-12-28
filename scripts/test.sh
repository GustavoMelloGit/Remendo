#!/usr/bin/env bash
# Roda os testes, com ou sem o Xcode. Só com o Command Line Tools, o SwiftPM não acha o Swift Testing
# sozinho, embora ele venha instalado.
set -euo pipefail
cd "$(dirname "$0")/.."

FLAGS=()
CLT="$(xcode-select -p)/Library/Developer"
if [[ -d "$CLT/Frameworks/Testing.framework" ]]; then
    FLAGS=(
        -Xswiftc -F -Xswiftc "$CLT/Frameworks"
        -Xlinker -F -Xlinker "$CLT/Frameworks"
        -Xlinker -rpath -Xlinker "$CLT/Frameworks"
        -Xlinker -rpath -Xlinker "$CLT/usr/lib"
    )
fi

# O ${...+} é pro bash 3.2 do macOS, que trata array vazio como variável não definida.
swift test ${FLAGS[@]+"${FLAGS[@]}"} "$@"
