# Remendo

App de barra de menu do macOS que reúne pequenos consertos para incômodos do dia a dia.

## Language

**Fix**:
Um conserto independente para um incômodo do macOS, com página própria nos ajustes.
_Avoid_: Feature, módulo, plugin

**Painel**:
O que abre ao clicar no ícone do Remendo na barra de menu: medidores, uma linha por fix e o rodapé. Os medidores e cada linha podem ser escondidos ou reordenados nos ajustes; o rodapé, não.
_Avoid_: Popover, dropdown

**Medidor**:
Anel do painel que mostra quanto de um recurso do Mac está ocupado: processador, GPU, memória ou espaço no disco principal. Cada um pode ser escondido sozinho nos ajustes.
_Avoid_: Indicador, gráfico

**Sessão acordada**:
Período em que o Mac continua ligado com a tampa fechada, com hora para acabar ou até o usuário encerrar.
_Avoid_: Modo acordado

**Troca de sessão**:
Substituição da duração de uma sessão acordada em andamento, contada a partir do momento da troca, sem que o Mac volte a poder dormir no meio.
_Avoid_: Reinício, extensão

**Limpeza**:
Período em que o teclado fica bloqueado para ser limpo. Acaba quando o usuário desbloqueia com o mouse ou quando chega ao limite de tempo.
_Avoid_: Bloqueio de teclado, modo limpeza

**Cópia fixada**:
Cópia que o usuário marcou pra ficar no histórico. Não conta nos limites, vai pro disco e só sai quando ele desafixa ou remove.
_Avoid_: Favorito
