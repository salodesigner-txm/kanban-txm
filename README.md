# Kanban TXM

Quadro kanban colaborativo com a identidade visual da TXM Methods. Funciona no navegador. Os dados, o login e os anexos ficam num projeto **Supabase** seu, e a página pode ser publicada no **GitHub Pages**.

## O que tem

- **Quadro** com sete etapas: Backlog, Análise / Planejamento, A fazer, Em andamento, Em revisão / Teste, Aguardando / Bloqueado e Concluído. As colunas podem ser recolhidas.
- **Cartões** com título, descrição, início, prazo, prioridade, responsável, anexos e links. A primeira imagem anexada vira a capa do cartão.
- **Gantt** com as tarefas e os marcos do projeto.
- **Calendário** mensal.
- **Projeto**: nome, cliente, objetivo, datas, prazos e marcos, progresso e registro de atividades.
- **Equipe**: cadastro com nome, e-mail e WhatsApp. Papéis de Dono, Administrador e Participante. Avisos pelo WhatsApp com a mensagem já escrita.

## Como o acesso funciona

- O **dono** é definido pelo e-mail informado no arquivo `supabase/schema.sql`.
- Só **administradores** cadastram participantes, na aba Equipe. O e-mail cadastrado é a chave de entrada: a pessoa cria uma conta com esse mesmo e-mail e passa a ver o quadro.
- Quem não foi cadastrado consegue criar uma conta, mas **não vê nem grava nada**. As regras ficam no banco (Row Level Security), não só na tela.
- Só o dono torna alguém administrador. Remover uma pessoa da equipe corta o acesso dela.
- Anexos ficam num bucket **privado** e só abrem para participantes, por links temporários.

## Instalação (cerca de 15 minutos)

### 1. Criar o projeto no Supabase

1. Crie uma conta em [supabase.com](https://supabase.com) e clique em **New project**. Escolha a região **South America (São Paulo)** e guarde a senha do banco.
2. Quando o projeto estiver pronto, abra **SQL Editor → New query**.
3. Cole o conteúdo de [`supabase/schema.sql`](supabase/schema.sql). **Na última linha, troque `seu-email@exemplo.com` pelo e-mail do dono** e clique em **Run**.

### 2. Configurar o login

Em **Authentication → URL Configuration**:

- **Site URL**: o endereço onde o quadro vai ficar, por exemplo `https://salodesigner-txm.github.io/kanban-txm/`.
- **Redirect URLs**: adicione o mesmo endereço.

Opcional, mas recomendado para equipes: o envio de e-mails embutido no Supabase tem um limite baixo de mensagens por hora. Para não travar confirmações e links de acesso, configure um SMTP próprio em **Authentication → Emails → SMTP Settings**, com o e-mail da TXM, Brevo, Resend ou outro. Também é possível desligar a confirmação de e-mail em **Authentication → Sign In / Providers → Email → Confirm email**. O controle de quem entra continua valendo, porque o acesso depende de o administrador ter cadastrado o e-mail.

### 3. Ligar a página ao projeto

Em **Project Settings → API** (ou **Data API**), copie a **Project URL** e a chave **anon / publishable**. Cole as duas em [`config.js`](config.js) e faça o commit.

A chave anon é pública por natureza. O que protege os dados são as regras do banco. **Nunca** coloque a chave `service_role` / `secret` neste arquivo.

### 4. Publicar no GitHub Pages

No repositório, abra **Settings → Pages → Build and deployment → Deploy from a branch**, escolha `main` e `/ (root)` e salve. Em um ou dois minutos o quadro estará em `https://salodesigner-txm.github.io/kanban-txm/`.

### 5. Primeiro acesso

1. O dono abre o endereço, clica em **Criar conta** com o e-mail definido no passo 1 e preenche o cadastro.
2. Na aba **Equipe**, o dono cadastra os participantes e, se quiser, marca administradores.
3. Cada participante abre o mesmo endereço e cria a conta com o e-mail que foi cadastrado.

## Limites do plano gratuito do Supabase

500 MB de banco, 1 GB de arquivos e 50 mil usuários ativos por mês. Projetos gratuitos **pausam depois de uma semana sem uso** e voltam com um clique no painel. Para uso contínuo com clientes, considere o plano Pro. Confira os valores atuais em [supabase.com/pricing](https://supabase.com/pricing).

## Avisos por WhatsApp

Os botões abrem o WhatsApp (`wa.me`) com a mensagem pronta. Alguém precisa apertar enviar. O envio automático exigiria a API oficial do WhatsApp Business.

## Estrutura

| Arquivo | O que é |
|---|---|
| `index.html` | O quadro: HTML, CSS e JavaScript num arquivo só, sem etapa de build |
| `config.js` | Endereço e chave pública do seu projeto Supabase |
| `supabase/schema.sql` | Tabelas, regras de acesso, tempo real e bucket de anexos |
| `claude-artifact/index.html` | Versão original, que roda como artefato dentro do Claude |

---

TXM Methods · txm-methods.com
