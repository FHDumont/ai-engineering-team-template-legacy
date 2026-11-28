# Spec: lab no worktree (issue #355)

Grupo: lab-no-worktree. Uma fase solo, em `end:auto-close`, aberta depois da fase #350 (as duas tocam `README.md`, `docs/process-design.md`, a skill `setup` e `.github/update-notice.md`).

Decisões do dono (28/11/2026, quadro do planejamento):

- Só o dono roda o script, no terminal. É exceção escrita à regra 1 do `AGENTS.md`; a filha só avisa que a fase está pronta para teste e cita o comando.
- O repo declara o lab num arquivo: comando de subir, comando de parar e arquivos fora do git a levar. Os scripts de lab que o repo já tem não mudam.
- `.env` e demais arquivos fora do git chegam ao worktree por link simbólico para o arquivo da `main`, nunca por cópia.
- Um lab por vez: o script para o que estiver no ar e sobe o escolhido.

Suposições (sem pergunta; a fase repete em "Decisões tomadas sem perguntar" no PR):

- O script é `.method/scripts/lab.sh`, com `up` (padrão), `down` e `status`. O dono pediu "um script no scripts"; em repo adotante `scripts/` é da aplicação, então ele mora na pasta do método.
- A declaração é `.github/lab`, arquivo do repositório (a atualização do método nunca sobrescreve), com linhas `up: <comando>`, `down: <comando>` e uma linha `link: <caminho>` por arquivo ou pasta fora do git. O template traz o arquivo só com comentários e exemplos; sem `up:` declarado o script sai com erro e diz o que declarar.
- Os comandos rodam com a pasta escolhida (o worktree ou a `main`) como diretório atual, e recebem `LAB_DIR`, `LAB_MAIN_DIR` e `LAB_ISSUE`. O script exporta `COMPOSE_PROJECT_NAME` com o slug do repo, se a variável não vier definida, para o lab da `main` e o de qualquer worktree serem o mesmo projeto do compose: mesmas portas, e o `down` funciona de qualquer pasta.
- Escolha do alvo: sem worktree de fase, a `main`; com um, ele; com vários, o script lista `#n — título` e pergunta. `lab.sh up <n>` e `lab.sh up --main` escolhem sem perguntar. Com vários e sem terminal para perguntar, erro com a lista.
- O lab ativo fica registrado em `.worktrees/lab-active` (fora do git). `up` com outro lab registrado roda antes o `down` dele. Se a pasta registrada já não existe (a fase fechou com o lab no ar), o `down` roda na `main`.
- O link só é criado quando o caminho existe na `main` e não existe no worktree; arquivo real no worktree nunca é trocado (aviso). Caminho de `link:` que o git não ignora gera aviso, porque o link poderia entrar num commit.
- Fim em `auto-close`: o template não tem lab de verdade, então a prova é a suíte com um repo falso. O teste do dono acontece no primeiro repo adotante que declarar o `.github/lab`.

## Fase #355 — lab.sh sobe e para o lab da fase sem entrar no worktree

Fecha: #355. Solo, depois da #350.

Objetivo: o dono roda um comando na raiz do repo e testa a fase: o script acha o worktree, leva o `.env` e sobe o lab com o comando que o repo já usa.

Arquivos: `.method/scripts/lab.sh` e `.method/scripts/tests/test_lab.sh` (novos), `.github/lab` (novo, exemplo), `.github/method-files.txt`, `AGENTS.md` (regra 1), `.claude/skills/execute/SKILL.md` (parada de lab-test), `.claude/skills/setup/SKILL.md` (pergunta do lab), `README.md`, `docs/process-design.md`, `docs/STATE.md`, `.github/update-notice.md`. Não toca `.method/scripts/setup-repo.sh`, `.method/scripts/close-phase.sh`, `.method/scripts/sessions.sh`, `.claude/settings.json` nem `.claude/hooks/`. Sem área sensível.

Pronto quando:

- `lab.sh` sem argumento: sem worktree sobe a `main`; com um worktree sobe ele; com vários pergunta qual. `up <n>` e `up --main` não perguntam.
- Depois do `up` num worktree, cada caminho `link:` que existe na `main` é um link simbólico no worktree para o arquivo da `main`; um arquivo real que já estava lá continua intacto, com aviso.
- O comando `up:` declarado roda com o worktree como diretório atual; o `down:` roda na pasta de onde o lab subiu, ou na `main` se ela sumiu.
- `up` com um lab já registrado roda o `down` dele antes; nunca ficam dois registrados.
- `status` diz qual lab está no ar (a `main` ou `#n — título`) ou que não há nenhum.
- Sem `.github/lab` ou sem `up:`, o script sai diferente de 0 e diz o que declarar, sem criar link nem registro.
- `test_lab.sh` cobre, com repo e comandos falsos e sem tocar o `$HOME` real: nenhum worktree, um, vários (resposta pela entrada), `up <n>`, link criado, arquivo real preservado, troca de lab com `down` antes, pasta registrada sumida, e a declaração ausente.
- A regra 1 do `AGENTS.md` cita o `lab.sh` como o único script que o dono roda; a parada de `end:lab-test` (skill `execute` e `process-design`) põe o comando no "Você precisa", sem a filha subir o lab.
- A skill `setup` preenche o `.github/lab` com a resposta da pergunta do lab; `README.md` explica o arquivo; a nota de atualização pede ao adotante que declare o lab dele.
- `--help` em inglês, como os outros scripts; `check-docs.sh` verde com o script novo na tabela do `process-design`.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. `lab.sh`, `.github/lab` e `test_lab.sh`. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (feature comum em script com teste)
2. `AGENTS.md`, skills `execute` e `setup`, `process-design`, `README.md`, `STATE.md` e nota de atualização. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (texto que os agentes dos adotantes seguem ao pé da letra)
