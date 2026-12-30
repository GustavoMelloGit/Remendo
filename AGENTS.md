# Remendo

App de barra de menus do macOS em Swift. O [README](README.md) é pra quem usa o app. O [CONTRIBUTING](CONTRIBUTING.md) explica a estrutura, como criar um fix e como a release funciona. O [GLOSSARY](GLOSSARY.md) define os termos do projeto: use esses nomes no código e nos textos.

## Fluxo de trabalho

- **Worktree sempre.** Todo desenvolvimento acontece em uma worktree própria, com branch criada da `origin/main` atualizada. O checkout principal fica sempre na `main`, atualizado. Só troque a branch dele se o usuário pedir explicitamente.
- **Checkout principal fora do esperado.** Se ele estiver em outra branch ou com mudanças que não são suas, não mexa. Pode ser outra sessão trabalhando. Avise o usuário.
- **Terminou um ajuste:** com os testes passando e o consumo dentro do limite, faça o commit e instale o app sem pedir confirmação. O usuário avalia no app instalado.
- **"Pode ir pra main", "pode ir pra produção" ou equivalente:** faça tudo de uma vez, sem confirmar cada passo: push, PR, merge e release. O merge sozinho não publica nada.
- Sem essa fala, não faça push, PR nem release.
- **Depois do merge:** atualize a `main` do checkout principal, publique a release a partir dele e remova a worktree se ela estiver limpa.

## Comandos

- **Testes:** `scripts/test.sh`. O `swift test` puro falha em Mac só com o Command Line Tools.
- **Consumo:** `./build.sh && scripts/check-footprint.sh`. Se passar do limite, otimize. Só aumente o limite se o usuário concordar.
- **Instalar:** `VERSION=<última versão publicada> ./build.sh install`. Sem `VERSION`, o app sai com a versão do `Info.plist` e o Sparkle oferece a publicada por cima.
  Instalar reinicia o app. Antes, confira se `pmset -g` não mostra `SleepDisabled 1`, que indica uma sessão do Keep awake ativa.
- **Release:** `scripts/release.sh`, na `main`. Com `--dry-run`, só mostra a versão e as notas. No fim, confira se a release saiu do rascunho e se o `appcast.xml` aponta pra versão nova.

## Não faça

- Não gere certificado nem chave do Sparkle novos. Outro certificado tira a permissão de Acessibilidade de quem atualizar, e outra chave quebra a atualização automática. Se sumirem do Keychain, peça os originais ao usuário.
- Não crie workflow de release nem de testes no GitHub Actions. A fila dos runners de macOS já derrubou releases, então tudo roda no Mac.
