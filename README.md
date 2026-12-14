# Kanban TXM

Quadro kanban colaborativo com a identidade visual da TXM Methods.

## O que tem

- **Quadro** com sete etapas: Backlog, Análise / Planejamento, A fazer, Em andamento, Em revisão / Teste, Aguardando / Bloqueado e Concluído. As colunas podem ser recolhidas.
- **Cartões** com título, descrição, início, prazo, prioridade, responsável, anexos (imagem, PDF e texto) e links. A primeira imagem anexada vira a capa do cartão.
- **Gantt** com as tarefas e os marcos do projeto.
- **Calendário** mensal.
- **Projeto**: nome, cliente, objetivo, início, término, prazos e marcos, progresso e registro de atividades.
- **Equipe**: cadastro com nome, e-mail e WhatsApp, papéis de Dono, Administrador e Participante, e avisos por WhatsApp com a mensagem já escrita.

## Importante: onde o quadro funciona

Este `index.html` foi feito para rodar como **artefato do Claude**. Os dados compartilhados, a identificação de quem está usando e o envio de anexos vêm da plataforma do Claude, pela função `claude.use("db" | "user" | "assets")`.

Aberto fora do Claude (GitHub Pages, servidor próprio), a interface aparece, mas **não carrega nem salva nada**. Para funcionar sozinho, é preciso trocar essas três partes por um serviço de backend, como Firebase ou Supabase:

| No Claude | Substituto fora do Claude |
|---|---|
| `db`: documentos `cards`, `members`, `roles/main`, `project/info`, `log` | banco de dados (Firestore, Postgres) |
| `user`: `id()` e `isOwner()` | autenticação (login com e-mail ou Google) |
| `assets`: `upload` e `delete`, arquivos servidos em `/_blob/<id>` | armazenamento de arquivos |

Os avisos por WhatsApp abrem `wa.me` com a mensagem pronta. O envio automático exigiria a API oficial do WhatsApp Business.

## Estrutura

Um único arquivo, `index.html`, com HTML, CSS e JavaScript, sem etapa de build. Usa a fonte Figtree, carregada do Google Fonts.

---

TXM Methods · txm-methods.com
