# ADR-009: Configuração fora do projeto fica sempre em $DUMONTECH_HOME; o método não interfere na subida

- Situação: vigente
- Data: 27/11/2026
- Fase/PR: fase #337

## Contexto

Uma primeira versão desta fase criou um script que carregava o `.env` na subida das aplicações e grupos declarados por repo. O dono a descartou sem merge: o escopo estava errado. Cada aplicação sobe do próprio jeito, com o próprio `.env`, em qualquer ambiente. Faltava só dizer onde ficam as chaves que a mesma máquina usa em várias aplicações, hoje as de login social.

## Decisão

- Configuração dentro do projeto ou do container (o `.env` do projeto, o `env_file` do compose, variáveis do container) é da aplicação, e o método não mexe: nenhum script do método carrega chaves para ela nem interfere na subida.
- Qualquer arquivo de configuração ou segredo fora do projeto, no host, fica sempre em `$DUMONTECH_HOME` (padrão `~/.dumontech`): `projetos/<repo>/` para o que é de um repo (inclusive a configuração de execução de um serviço do host, como LaunchAgent ou systemd) e `shared/` para o que é comum a várias aplicações; nunca `~/.config/<app>/`, `~/.<app>/` nem outra pasta. Cache (`~/.cache/`) não é configuração.
- `$DUMONTECH_HOME` é também do processo de desenvolvimento e do CI/CD: `shared/bots.env` e `projetos/<repo>/.env`.
- Única exceção: chave comum a várias aplicações da máquina fica em `$DUMONTECH_HOME/shared/`, hoje `login-social.env`; no futuro `smtp.env`, `pagamento.env`.
- Formato `NOME=valor`, como o `.env` do repo, com os nomes que as aplicações já usam; pasta 700, arquivo 600.
- Cada aplicação lê o arquivo compartilhado do jeito dela; o `.env` da aplicação vence o compartilhado.
- Regra de uso: o segredo de uma só aplicação fica no `.env` dela; só o mesmo valor em várias aplicações vai para `shared/`.
- Suposição (o dono não fechou): um arquivo por assunto, em vez de um arquivo único.

## Consequências

Os limites da máquina do método ficam em `$DUMONTECH_HOME/shared/machine-limits.env` (issue #350); o caminho antigo `~/.config/ai-method/machine-limits.env` nunca é lido, e o script só avisa o dono de que há arquivo antigo para ele apagar. O `check-env.sh` avisa (`warn:`, sem mudar o código de saída) quando um arquivo rastreado cita caminho de configuração do host fora de `$DUMONTECH_HOME`; os caminhos antigos do `.env` (`~/.<repo>/.env`, `~/.config/<repo>/.env`) seguem só lidos, como legado para migração.

Nada muda em produção nem no deploy. Quem quiser, lê o compartilhado na aplicação (por exemplo, um `env_file` a mais no compose, antes do `.env` dela); é opcional e de cada repo. O método não cria, não edita e não lê esses arquivos.
