# Spec: configuração fora do projeto fica sempre em $DUMONTECH_HOME (issue #343)

Grupo: config-do-host. Uma fase solo, em `end:auto-close`.

Decisões do dono (28/11/2026, no quadro do planejamento):

- A regra entra na própria ADR-009, reescrita; não há ADR nova.
- O `~/.config/ai-method/machine-limits.env` do próprio método não muda nesta fase: vai na issue #350. Lá, o caminho antigo nunca é lido; se ele existir, o script avisa o dono de que há arquivo antigo para ele apagar.
- A fase toca `.env.example` (caminho `owner-ok`), só comentário; o ok desta spec vale como ok do merge dessa área (ADR-006).

Suposições (sem pergunta; a fase repete em "Decisões tomadas sem perguntar" no PR):

- O aviso mora no `.method/scripts/check-env.sh` (roda na abertura de cada fase e já tem linhas `warn:`), não no `setup-repo.sh --check`, que precisa continuar limpo para a fase abrir.
- O aviso só lê arquivos rastreados pelo git e casa caminhos de configuração do host: `~/.config/`, `$HOME/.config/`, `${HOME}/.config/` e `~/.<slug-do-repo>/`. Cache (`~/.cache/`) não é configuração e fica de fora.
- Ficam fora do aviso as citações do próprio método: `ai-method` (pendência da issue #350) e as linhas de legado do `secret.sh` e do `init-env.sh`.
- Os caminhos antigos do `.env` no `secret.sh` (`~/.<repo-slug>/.env`, `~/.config/<repo-slug>/.env`) continuam lidos, como a issue pede: só leitura, para migração. O código do `secret.sh` não muda, só o comentário.

## Fase #343 — a regra do $DUMONTECH_HOME escrita, com aviso para caminho de configuração fora dele

Fecha: #343. Solo.

Objetivo: nenhum agente lê a ADR-009 como liberdade para guardar configuração em qualquer lugar do host. Dentro do projeto ou do container é da aplicação; fora do projeto, no host, é sempre `$DUMONTECH_HOME`.

Arquivos: `docs/adr/ADR-009-*` e `docs/adr/INDEX.md` (título, se mudar), `docs/process-design.md` (onde fala de segredos, `.env` e `$DUMONTECH_HOME`), `docs/BOTS.md` (se repetir a regra antiga), `.env.example`, `.method/scripts/lib/secret.sh` (só comentário), `.method/scripts/check-env.sh` e um teste dele, `.github/update-notice.md`. Área sensível: `.env.example` (`owner-ok`), só comentário. Não toca `.method/scripts/lib/slots.sh` nem o `machine-limits.env`.

Pronto quando:

- A ADR-009 reescrita diz, com estas palavras: configuração dentro do projeto ou do container (o `.env` do projeto, o `env_file` do compose, variáveis do container) é da aplicação, e o método não mexe; qualquer arquivo de configuração ou segredo fora do projeto, no host, fica sempre em `$DUMONTECH_HOME` (padrão `~/.dumontech`): `projetos/<repo>/` para o que é de um repo (inclusive a configuração de execução de um serviço do host, como LaunchAgent ou systemd) e `shared/` para o que é comum a várias aplicações; nunca `~/.config/<app>/`, `~/.<app>/` nem outra pasta.
- A ADR-009 cita o `machine-limits.env` do método como pendência, com a issue #350, e mantém o que já decidia sobre `shared/` (formato, permissões, precedência do `.env` da aplicação).
- `docs/process-design.md` e `.env.example` repetem a regra onde falam de `$DUMONTECH_HOME`; os caminhos antigos do `.env` aparecem como legado, só leitura, para migração, também no comentário do `secret.sh`.
- `check-env.sh` imprime uma linha `warn:` por arquivo rastreado que cita caminho de configuração do host fora de `$DUMONTECH_HOME`, com o arquivo e a regra; não apaga nem move nada e não muda o código de saída.
- Um teste novo cobre: repo falso com `~/.config/<app>/agent.env` num script gera o aviso; repo sem citação não gera; citação de `~/.cache/` não gera. Neste repo (o template) o `check-env.sh` não imprime o aviso.
- `.github/update-notice.md` pede ao repo adotante que migre esses arquivos por uma issue própria.
- `git diff --stat` da fase não lista `.method/scripts/lib/slots.sh`, `.github/sensitive-paths` nem `.method/scripts/check-docs.sh`.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. ADR-009, `process-design`, `.env.example`, `docs/BOTS.md` e o comentário do `secret.sh`. modelo: sonnet · esforço: medium · motivo: peso strong de .method/scripts/lib/weights.tsv (regra de segredos e credenciais que os agentes dos adotantes seguem)
2. Aviso no `check-env.sh`, com o teste. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (feature comum em script com teste)
3. Nota de atualização em `.github/update-notice.md`. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (texto que a filha do adotante segue ao pé da letra)
