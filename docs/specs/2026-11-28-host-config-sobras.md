# Spec: limites da máquina em $DUMONTECH_HOME e aviso do check-env nos docs do repo (issues #350, #352)

Grupo: host-config-sobras. Duas fases em paralelo, em `end:auto-close`. Não compartilham arquivo de código: a #350 não toca `.method/scripts/check-env.sh` nem o teste dele, e a #352 só toca esses dois.

Decisões do dono (28/11/2026):

- #350: o caminho antigo `~/.config/ai-method/machine-limits.env` nunca é lido. Se existir, o script mostra uma mensagem ao dono dizendo que há arquivo antigo e que é para ele apagar.

Suposições (sem pergunta; cada fase repete as suas em "Decisões tomadas sem perguntar" no PR):

- #350: o arquivo novo é `$DUMONTECH_HOME/shared/machine-limits.env` (os limites valem para todos os repos da máquina). `AI_METHOD_CONFIG` continua trocando a pasta, como hoje.
- #350: os valores do arquivo antigo não são copiados pelo método. A mensagem diz o caminho antigo, o novo, e que o dono copia à mão o que quiser antes de apagar. Na primeira execução o arquivo novo nasce do `.example`, e a skill `setup` pergunta os limites de novo nesta máquina (falta a linha `# setup: confirmed`).
- #350: o aviso do arquivo antigo sai uma vez por execução, na saída de erro, sem mudar o código de saída.
- #350: repo adotante numa versão anterior segue lendo o caminho antigo até atualizar o método; a nota de atualização avisa.
- #352: "arquivo do método" é o que o manifest do método lista (o mesmo que o `method-diff.sh` usa); o resto é do repositório e entra no aviso. A exceção `ai-method` do aviso fica como está nesta fase.

## Fase #350 — os limites da máquina ficam em $DUMONTECH_HOME/shared, sem ler o caminho antigo

Fecha: #350. Paralela.

Objetivo: o método cumpre a própria regra da ADR-009: nenhum arquivo de configuração dele fica no host fora de `$DUMONTECH_HOME`.

Arquivos: `.method/scripts/lib/slots.sh`, `.method/scripts/lib/machine-limits.env.example`, os `--help` de `.method/scripts/machine-slots.sh`, `sessions.sh`, `new-phase.sh` e `validate.sh`, `.claude/skills/setup/SKILL.md`, `README.md`, `docs/process-design.md`, `docs/adr/ADR-009-*`, `.github/update-notice.md`, os testes que citam o caminho (`test_machine_slots.sh`, `tests/lib.sh`, `test_phase_texts.sh`, `test_validate*.sh`, `test_progress.sh`, `tests/template/test_readme_adoption.sh`). Não toca `.method/scripts/check-env.sh` nem `test_check_env_host_config.sh`. Sem área sensível.

Pronto quando:

- `slots_load_limits` lê e cria só `$DUMONTECH_HOME/shared/machine-limits.env` (pasta 700, como o resto de `$DUMONTECH_HOME`); `AI_METHOD_CONFIG` continua valendo.
- O caminho antigo nunca é lido: um teste põe um valor só no arquivo antigo e prova que ele não vale.
- Com o arquivo antigo presente, sai a mensagem ao dono (caminho antigo, caminho novo, "copie o que quiser e apague"); o método não apaga nem move. Um teste cobre a mensagem e a ausência dela sem o arquivo.
- Nenhum teste lê ou escreve o `$DUMONTECH_HOME` nem o `~/.config` reais da máquina.
- `README.md`, `docs/process-design.md`, a skill `setup`, o `.example` e os `--help` citam só o caminho novo; `grep -rn "config/ai-method"` no repo só acha a mensagem do arquivo antigo, o teste dela e a nota de atualização.
- A ADR-009 deixa de citar a pendência e diz onde ficam os limites.
- `.github/update-notice.md` diz ao adotante que os limites mudaram de lugar e que o arquivo antigo é para apagar.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. `slots.sh`, `.example`, testes. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (feature comum em script com teste; as vagas são de todos os repos da máquina)
2. Docs, `--help`, skill `setup`, ADR-009 e nota de atualização. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (texto que os agentes dos adotantes seguem)

## Fase #352 — o aviso do check-env.sh lê os docs e o .github do repositório

Fecha: #352. Paralela.

Objetivo: o aviso de caminho de configuração do host fora de `$DUMONTECH_HOME` pega também o que a #343 citava: docs de estado e arquivos de `.github/` que são do repositório.

Arquivos: `.method/scripts/check-env.sh`, `.method/scripts/tests/test_check_env_host_config.sh`. Sem área sensível.

Pronto quando:

- O aviso pula só os arquivos do método (pelo manifest) e o `.env.example`; docs e `.github/` do repositório entram.
- O teste cobre: `docs/STATE.md` que cita `~/.config/<app>/` gera o aviso; um workflow `deploy-*.yml` do repo que cita gera; arquivo do método que cita não gera.
- Neste repo (o template) o `check-env.sh` segue sem imprimir o aviso, antes e depois da fase #350.
- O código de saída do `check-env.sh` não muda.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. Regra do que pular, com o teste. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (achado pequeno em script com teste)
