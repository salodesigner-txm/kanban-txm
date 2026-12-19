# Kanban TXM

Quadro kanban colaborativo com a identidade visual da TXM Methods. Funciona no navegador. Os dados, o login e os anexos ficam num projeto **Supabase** seu, e a página pode ser publicada no **GitHub Pages**.

## O que tem

- **Vários projetos ao mesmo tempo**: o oblongo rosa troca de projeto ou mostra **Todos os projetos** juntos, com a cor de cada projeto nos cartões, no Gantt e no calendário.
- **Quadro** com sete etapas: Backlog, Análise / Planejamento, A fazer, Em andamento, Em revisão / Teste, Aguardando / Bloqueado e Concluído. Cada coluna mostra o percentual de tarefas que concentra.
- **Cartões** com título, descrição, início, prazo, prioridade, responsável, anexos e links. A primeira imagem anexada vira a capa.
- **Gantt** e **Calendário**, com os marcos dos projetos.
- **Projeto**: lista de todos os projetos a que a pessoa tem acesso, com progresso. Cada projeto tem cliente, objetivo, datas, marcos e registro de atividades.
- **Equipe**: participantes de cada projeto, com nome, e-mail e WhatsApp, e avisos pelo WhatsApp com a mensagem já escrita.

## Papéis e acesso

| Papel | Quem define | O que pode |
|---|---|---|
| **Dono** | e-mail no `supabase/schema.sql` | tudo, inclusive nomear e retirar gestores |
| **Gestor** | o dono, na aba Equipe | ver todos os projetos juntos, criar projetos e administrar qualquer um |
| **Administrador** | por projeto, um administrador ou gestor | editar o projeto, incluir e retirar pessoas dele |
| **Participante** | por projeto | ver e editar as tarefas do projeto |

- Cada pessoa só vê os projetos de que participa. O gestor vê todos.
- **Só entra quem foi convidado.** O administrador convida a pessoa pelo e-mail, em Equipe → **Convidar participante**. Na tela de abertura, o quadro só envia o código de acesso para e-mails convidados (do dono, de gestores ou de participantes de algum projeto). Qualquer outro e-mail recebe o aviso de que precisa de convite.
- Ao convidar, o quadro oferece um botão para mandar o convite pelo WhatsApp, já com o endereço do quadro e o e-mail que a pessoa deve usar.
- Contatos (e-mail e WhatsApp) só aparecem para quem divide algum projeto com a pessoa.
- Todas essas regras ficam no banco (Row Level Security), não só na tela.
- Anexos ficam num bucket **privado**, separados por projeto, e só abrem para quem participa dele.

## Instalação (cerca de 15 minutos)

### 1. Criar o projeto no Supabase

1. Crie uma conta em [supabase.com](https://supabase.com) e clique em **New project**. Escolha a região **South America (São Paulo)** e guarde a senha do banco.
2. Quando o projeto estiver pronto, abra **SQL Editor → New query**.
3. Cole o conteúdo de [`supabase/schema.sql`](supabase/schema.sql). **Na última linha, troque `seu-email@exemplo.com` pelo e-mail do dono** e clique em **Run**.

### 2. Configurar o login por código

Ninguém usa senha: a pessoa digita o e-mail na tela de abertura, recebe um **código de acesso** e o digita para entrar.

1. Em **Authentication → URL Configuration**, preencha a **Site URL** com o endereço do quadro, por exemplo `https://salodesigner-txm.github.io/kanban-txm/`.
2. Em **Authentication → Emails → Templates**, edite **os dois** modelos a seguir para que mostrem o código, trocando o link `{{ .ConfirmationURL }}` por `{{ .Token }}`:
   - **Magic link** (ou "Magic link or OTP"), usado por quem já entrou antes;
   - **Confirm sign up**, usado no primeiro acesso de cada e-mail.

   Sugestão de texto para os dois:

   ```html
   <h2>Seu código de acesso ao Kanban TXM</h2>
   <p>Digite este código na tela de entrada: <strong>{{ .Token }}</strong></p>
   <p>Ele vale por 1 hora. Se você não pediu, ignore este e-mail.</p>
   ```

3. Recomendado: o envio de e-mails embutido no Supabase tem um limite baixo de mensagens por hora. Para equipes, configure um SMTP próprio em **Authentication → Emails → SMTP Settings**, com o e-mail da TXM, Brevo, Resend ou outro.

Por padrão, cada pessoa pode pedir um código a cada 60 segundos, e o código vence em 1 hora. Quem recebe o código mas não foi cadastrado num projeto entra e vê só um aviso de que ainda não tem acesso.

> Se você já tinha rodado o `schema.sql` antes, rode de novo a versão atual: ele pode ser executado mais de uma vez sem apagar dados.

### 3. Ligar a página ao projeto

Em **Project Settings → API** (ou **Data API**), copie a **Project URL** e a chave **anon / publishable**. Cole as duas em [`config.js`](config.js) e faça o commit.

A chave anon é pública por natureza. O que protege os dados são as regras do banco. **Nunca** coloque a chave `service_role` / `secret` neste arquivo.

### 4. Publicar no GitHub Pages

No repositório, abra **Settings → Pages → Build and deployment → Deploy from a branch**, escolha `main` e `/ (root)` e salve. Em um ou dois minutos o quadro estará em `https://salodesigner-txm.github.io/kanban-txm/`.

### 5. Primeiro acesso

1. O dono abre o endereço, digita o e-mail definido no passo 1, confirma o código que chega por e-mail e preenche o cadastro.
2. No oblongo rosa, **Novo projeto** cria o primeiro projeto.
3. Com o projeto selecionado, a aba **Equipe** inclui participantes e administradores. O dono também nomeia gestores ali.
4. Cada participante abre o mesmo endereço e entra com o e-mail que foi cadastrado, usando o código que recebe.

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
