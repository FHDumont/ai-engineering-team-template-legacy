# Spec: testes de vagas e sessões estáveis sob carga, e lab parcial registrado (issues #358, #360)

Grupo: testes-e-lab. Duas fases em paralelo, em `end:auto-close`. Não compartilham arquivo de código.

Área sensível declarada (o ok desta spec vale como ok do merge dela, ADR-006): a fase #358 pode tocar `.method/scripts/sessions.sh` e `.method/scripts/lib/procs.sh` (caminhos `owner-ok` do método), só se a causa da falha estiver neles, e só para tornar a leitura de processos injetável ou corrigir a corrida achada. Nenhuma regra de quem pode ser encerrado muda: um processo do `Claude.app` nunca é parado.

Suposições (sem pergunta; cada fase repete as suas em "Decisões tomadas sem perguntar" no PR):

- #358: a causa não é conhecida. Os dois testes já usam pasta de cache temporária, então a hipótese da issue (estado global) não basta; a carga da máquina (load acima de 100 com várias validações) é a suspeita principal: espera com prazo fixo e ordem de criação dos processos. A fase prova a causa antes de corrigir.
- #358: se a correção couber só nos testes, `sessions.sh` e `procs.sh` não são tocados.
- #360: o registro `.worktrees/lab-active` é gravado antes de rodar o `up:`, para um lab parcial ficar alcançável; o `up` continua saindo diferente de 0 quando o comando falha.

## Fase #358 — test_machine_slots.sh e test_sessions.sh passam com validações paralelas na máquina

Fecha: #358. Paralela.

Objetivo: os dois testes dão o mesmo resultado com a máquina livre ou com três validações em paralelo, sem depender de tempo de espera fixo nem de processo de fora do teste.

Arquivos: `.method/scripts/tests/test_machine_slots.sh`, `.method/scripts/tests/test_sessions.sh`, `.method/scripts/tests/lib.sh` (se precisar); só com causa provada neles, `.method/scripts/validate.sh`, `.method/scripts/lib/slots.sh`, `.method/scripts/sessions.sh` e `.method/scripts/lib/procs.sh`. Área sensível: `sessions.sh` e `procs.sh` (`owner-ok`), nas condições acima.

Pronto quando:

- A falha foi reproduzida e a causa de cada uma está escrita no PR: "the suite ran once for the two calls" (esperado 1, veio 2) e "`--close-idle` nunca encerra filho do Claude.app". Reprodução: os dois testes rodados em laço com carga (várias cópias em paralelo, ou CPU ocupada), com a contagem de falhas antes da correção.
- Depois da correção, o mesmo laço com a mesma carga passa 20 vezes seguidas para cada teste; a saída vai no PR.
- Se a causa for defeito do script (duas suítes rodando para duas chamadas no mesmo worktree, ou risco real de encerrar filho do `Claude.app`), a correção é no script, com teste que falha no código antigo; se for só do teste, o script não muda.
- Nenhum dos dois testes lê processo, vaga ou trava de fora da pasta temporária dele.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. Reproduzir sob carga e achar a causa das duas falhas. modelo: sonnet · esforço: medium · motivo: peso strong de .method/scripts/lib/weights.tsv (bug sem causa clara)
2. Corrigir, com a prova das 20 execuções. modelo: sonnet · esforço: medium · motivo: peso strong de .method/scripts/lib/weights.tsv (corrida entre processos; pode tocar script que encerra sessões)

## Fase #360 — lab.sh registra o lab antes de subir, para um up que falha não ficar órfão

Fecha: #360. Paralela.

Objetivo: depois de um `up:` que falha no meio, `lab.sh status` e `lab.sh down` alcançam o que ficou no ar.

Arquivos: `.method/scripts/lab.sh`, `.method/scripts/tests/test_lab.sh`. Sem área sensível.

Pronto quando:

- Um teste novo falha no código antigo: `up:` que sai diferente de 0, depois `status` e `down`.
- Depois de um `up:` que falha, `status` aponta a pasta onde ele rodou, `down` roda o `down:` nela, e outro `up` roda o `down:` antes.
- O `lab.sh up` continua saindo diferente de 0 quando o `up:` falha, com a mensagem do comando.
- Sem `.github/lab` ou sem `up:`, continua sem criar registro nem link.
- Prova na parada: `validate.sh`, `check-docs.sh` e a CI do PR verdes.

1. Teste que falha e correção do registro. modelo: sonnet · esforço: medium · motivo: peso medium de .method/scripts/lib/weights.tsv (achado pequeno em script com teste)
