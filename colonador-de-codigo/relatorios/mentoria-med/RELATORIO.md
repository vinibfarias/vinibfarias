# Engenharia reversa — Mentoria Estratégia MED (`/meu-painel`)

**Alvo:** `mentoria.med.estrategia.com`
**Material analisado:** o pacote estático (HTML + bundle JS/CSS) que o servidor entrega para o
navegador de qualquer visitante, antes de qualquer login — é o mesmo conteúdo que "ver código-fonte"
mostra. Ferramenta: REA (`analyze-javascript-application`) + leitura manual do bundle.
**Data:** 2026-12-02

## 0. O que este relatório cobre e o que ele não cobre

Isso é importante para não gerar expectativa errada: um app de página única (SPA) manda para
**qualquer navegador**, logado ou não, o mesmo arquivo JavaScript — é ele que decide, já dentro do
navegador, o que mostrar depois do login. Então o que segue é **tudo que existe no lado do
cliente**: rotas, telas, regras de permissão, e cada chamada de API que o front-end faz.

O que **não está e não pode estar** nesse arquivo, porque o navegador nunca recebe isso:
- o código do servidor/backend (linguagem, banco de dados, infraestrutura);
- senhas ou tokens de sessão de qualquer conta real;
- dados de outros alunos/mentores (nomes, notas, provas) — isso só existe depois do login, vindo
  do servidor, e não foi acessado.

Ou seja: o que abaixo está descrito é a **planta do apartamento**, não o que tem dentro dos armários.

## 1. Stack técnica identificada

| Camada | Tecnologia | Evidência |
|---|---|---|
| Framework front-end | **Vue 3** (Composition API) | referência a `vuejs.org/error-reference`; padrão `ref()`/`computed()` minificados; `createApp(...).use(router).mount("#app")` |
| Roteamento | **Vue Router 4**, histórico HTML5 (`createWebHistory`) | array `routes:[...]` com `path`/`component`/`meta.roles` |
| Build | **Vite**, bundle único (sem code-splitting) | nomes de arquivo com hash (`index-45Kcw0L6.js`), `import.meta`, sem `import()` dinâmico encontrado |
| Fontes | Google Fonts — família **Figtree** | `<link>` no `<head>` |
| Cliente HTTP | `fetch` nativo, wrapper próprio (função `me`, ver §4) | `fetch("/api"+e,{credentials:"include",...})` |
| CDN/proxy | **Cloudflare** | cabeçalhos `cf-ray`, `server: cloudflare`, HSTS |
| Nenhum código foi executado — tudo abaixo é análise estática de texto (AST), não observação de runtime. | | |

## 2. Rotas e controle de acesso (Vue Router)

Encontrado o registro completo do roteador, incluindo o **guard de autenticação/autorização**
(`router.beforeEach`):

```js
const rotasPublicas = new Set(["/login","/ativar","/esqueci-senha","/redefinir-senha"]);
router.beforeEach(async (to) => {
  if (rotasPublicas.has(to.path)) return true;
  usuario ??= await GET_me().catch(() => null);      // GET /api/me, cacheado em memória
  if (!usuario) return "/login";
  if (to.meta.roles && !to.meta.roles.includes(usuario.role))
    return usuario.role === "aluno" ? "/meu-painel" : "/";
  return true;
});
```

| Rota | Componente (nome real) | Papéis permitidos | Observação |
|---|---|---|---|
| `/login` | `Login` | público | |
| `/ativar` | `Ativar` | público | ativação de conta por token |
| `/esqueci-senha` | `EsqueciSenha` | público | |
| `/redefinir-senha` | `RedefinirSenha` | público | |
| `/onboarding` | `Onboarding` | `aluno` | preferências iniciais do aluno |
| `/` | `Cockpit` | `mentor`, `admin` | painel do mentor (visão de todos os alunos) |
| `/aluno/:id` | `AlunoDetalhe` | `mentor`, `admin` | ficha completa de um aluno |
| `/aluno/:id/painel` | **`MeuPainel`** | `mentor`, `admin` | mentor vê o painel do aluno em "modo espelho" |
| `/aluno/:id/plano` | `Plano` | `mentor`, `admin` | idem, para o plano de estudos |
| **`/meu-painel`** | **`MeuPainel`** | **`aluno`** | **a tela pedida — ver detalhe no §5** |
| `/plano` | `Plano` | `aluno` | |
| `/ajustar-plano` | `AjustarPlano` | `aluno` | |
| `/desempenho` | `Desempenho` | `aluno` | |
| `/admin` | `Admin` | `admin` | gestão de usuários/mentores/carteiras |
| `/conta` | `Conta` | qualquer logado | troca de senha, dados da conta |

Três papéis (roles) de usuário existem no sistema: **`aluno`**, **`mentor`**, **`admin`**.
`/meu-painel` e `/aluno/:id/painel` renderizam **o mesmo componente** (`MeuPainel`): quando é o
mentor acessando pelo `:id`, a tela entra em "modo espelho" (ícone de olho) e fica só leitura num
ponto (presença de `aluno` nos props via rota).

## 3. Catálogo completo de endpoints da API

Base: **mesma origem**, prefixo **`/api`** (sem domínio cruzado — o front e o back ficam no mesmo
host, atrás do Cloudflare). 53 chamadas distintas foram localizadas no bundle:

### Autenticação / conta
| Método | Caminho | Corpo | Usado em |
|---|---|---|---|
| POST | `/api/login` | `{email, senha}` | `Login` |
| POST | `/api/logout` | — | menu do app |
| GET | `/api/me` | — | guard de rotas, `Conta` |
| POST | `/api/senha` | `{senhaAtual, senhaNova}` | `Conta` |
| POST | `/api/ativar` | `{token, senha}` | `Ativar` |
| POST | `/api/esqueci-senha` | `{email}` | `EsqueciSenha` |
| POST | `/api/redefinir-senha` | `{token, senha}` | `RedefinirSenha` |
| POST | `/api/usuarios/:id/senha` | `{senhaNova}` | `Admin` (reset de senha de terceiro) |

### Painel do aluno / plano de estudos
| Método | Caminho | Corpo | Usado em |
|---|---|---|---|
| GET | `/api/hoje?aluno=:id` | — | `MeuPainel` |
| GET | `/api/plano?aluno=:id` | — | `Plano` |
| POST | `/api/plano/ajustar` | livre | `AjustarPlano` |
| POST | `/api/plano/prova` | `{semana, provaId[, extra\|slot, remover]}` | `Plano` (inserir/remover simulado na semana) |
| POST | `/api/onboarding` | livre | `Onboarding` |
| POST | `/api/preferencias` | livre | `MeuPainel` (dias de estudo / hora de início) |
| POST | `/api/estagios` | `{estagios}` | — |
| GET | `/api/intencoes?aluno=:id` | — | `MeuPainel`, `AlunoDetalhe` ("intenções"/metas) |
| POST | `/api/intencoes/desfazer` | `{chave, alunoId}` | idem |
| POST | `/api/antecipar` | `{temaId, semana, alunoId}` | antecipar tema da semana seguinte |
| GET | `/api/antecipar/temas?aluno=:id` | — | idem |

### Tarefas (itens do cronograma)
| Método | Caminho | Corpo |
|---|---|---|
| POST | `/api/tarefas/:id/status` | `{status}` — alterna feita/pendente |
| POST | `/api/tarefas/:id/dia` | `{dia}` — mover tarefa (drag-and-drop) |
| POST | `/api/tarefas/:id/mover` | `{dia}` — usado pelo mentor em `AlunoDetalhe` |
| POST | `/api/tarefas/:id/ignorar` | — |
| DELETE | `/api/tarefas/:id` | — |

### Agenda / calendário
| Método | Caminho | Corpo |
|---|---|---|
| POST | `/api/agenda/token` | — gera token para a URL `.ics` (ver §5) |

### Simulados / provas
| Método | Caminho | Corpo |
|---|---|---|
| GET | `/api/provas` | — |
| POST | `/api/provas` | livre |
| DELETE | `/api/provas/:id` | — |
| GET | `/api/provas-feitas?aluno=:id` | — |
| POST | `/api/provas-feitas` | livre |
| DELETE | `/api/provas-feitas/:id` | — |
| GET | `/api/acervo-provas` | — banco de provas disponíveis |
| POST | `/api/simular` | livre |

### Mentor / Admin (gestão)
| Método | Caminho | Corpo |
|---|---|---|
| GET | `/api/cockpit` | — visão geral dos alunos do mentor |
| POST | `/api/alertas/:id/tratar` | `{nota}` |
| GET | `/api/alunos/:id` | — |
| GET | `/api/alunos/:id/snapshot?semana=` | — |
| GET\|POST | `/api/alunos/:id/relatorio[?mes=]` | `{conteudo}` |
| POST | `/api/alunos/:id/prontuario` | `{tipo, texto}` |
| POST | `/api/alunos/:id/acesso` | livre |
| POST | `/api/alunos/:id/convite` | — convite/reenvio |
| POST | `/api/alunos/:id/cronograma` | — |
| POST | `/api/alunos/:id/ingest` | — |
| POST | `/api/alunos/:id/material` | `{material}` |
| POST | `/api/alunos/:id/mentor` | `{mentorId}` — trocar mentor do aluno |
| POST | `/api/alunos` | livre — cadastrar aluno |
| GET | `/api/mentores` | — |
| GET | `/api/carteiras` | — ("carteiras" de alunos por mentor) |
| GET\|POST | `/api/usuarios` | livre |

## 4. Como o front-end fala com a API (função `me`)

Toda chamada passa por um wrapper único (nome minificado, reconstituído aqui):

```js
async function chamarApi(caminho, opcoes = {}) {
  const resp = await fetch("/api" + caminho, {
    credentials: "include",                         // envia cookies de sessão
    headers: opcoes.body ? { "Content-Type": "application/json" } : {},
    ...opcoes,
    body: opcoes.body ? JSON.stringify(opcoes.body) : undefined,
  });
  const dados = await resp.json().catch(() => ({}));
  if (resp.status === 403 && dados.codigo === "acesso_expirado" && caminho !== "/login") {
    window.location.href = "/login?motivo=acesso_expirado";
  }
  if (!resp.ok) throw new Error(dados.erro || `HTTP ${resp.status}`);
  return dados;
}
```

**Autenticação:** `credentials:"include"` + nenhum token encontrado em `localStorage`/`sessionStorage`
→ a sessão é mantida por **cookie** definido pelo servidor (provavelmente `HttpOnly`, já que o
JavaScript não o lê em nenhum ponto do bundle). Isso é uma boa prática — o token de sessão não fica
exposto a XSS via `localStorage`.

Os únicos usos de `localStorage` encontrados são de **preferência de interface**, não de sessão:
- `mentoria:modoSemana` / `mentoria:modoSemana:espelho` — lembra se o usuário prefere visão
  "calendário" ou "lista" na tela do plano.

## 5. Detalhe da tela pedida: `/meu-painel` (componente `MeuPainel`)

Esta tela é o painel central do aluno — e também é reaproveitada para o mentor (`/aluno/:id/painel`,
em modo "espelho"). No carregamento, dispara `GET /api/hoje` e `GET /api/intencoes` para o aluno em
questão. Funcionalidades identificadas no código:

- **Redirecionamento de onboarding:** se `aluno.onboarding_done` for falso, empurra para `/onboarding`.
- **Visão por semana:** abas "semana atual" / "próxima semana", cada uma com lista de tarefas e soma
  de horas planejadas.
- **Contagem regressiva** até `aluno.data_prova` (semanas restantes).
- **Toggle de tarefa concluída/pendente** → `POST /api/tarefas/:id/status`.
- **Arrastar tarefa para outro dia** (drag-and-drop) → `POST /api/tarefas/:id/dia`, com rollback
  visual se a chamada falhar.
- **Ignorar tarefa** → `POST /api/tarefas/:id/ignorar`.
- **"Intenções" (metas) e desfazer intenção** → `GET/POST /api/intencoes*`.
- **Badges de gamificação:** níveis `"inicio"`/`"avancado"`, progresso `atual/meta`, data de
  desbloqueio (`desbloqueada_em`); a tela mostra até 3 badges mais próximas de serem completadas.
- **Preferências de estudo editáveis:** dias da semana (`dias_estudo`) e horário de início
  (`hora_inicio`), salvos via `POST /api/preferencias`.
- **Exportação de agenda (.ics):** gera um link
  `https://<host>/api/ics/<token>.ics` via `POST /api/agenda/token`, copiado para a área de
  transferência com `navigator.clipboard`. O link do Google Calendar (`calendar.google.com/calendar/render`
  e `.../addbyurl`) é usado para a pessoa assinar essa agenda no Google.
  **Observação de segurança:** esse link contém um token que funciona como segredo de acesso
  (quem tiver a URL lê a agenda da pessoa) — é um padrão comum (iCal feeds), mas vale o aluno não
  compartilhar esse link publicamente.
- **Modo "espelho"** (quando acessado por um mentor via `/aluno/:id/painel`): mostra um ícone de olho
  indicando visualização de terceiro; a chave de preferência de view muda para
  `mentoria:modoSemana:espelho` (não interfere na preferência pessoal do mentor).

## 6. Outras telas (resumo, 1 linha cada)

| Componente | Função | Principais chamadas |
|---|---|---|
| `Login` | autenticação | `POST /login` |
| `Cockpit` | painel do mentor — lista/alertas de todos os alunos | `GET /cockpit`, `POST /alertas/:id/tratar` |
| `AlunoDetalhe` | ficha completa de um aluno, visão do mentor | `/alunos/:id/*` (snapshot, relatório, prontuário, material, acesso) |
| `Admin` | gestão de usuários, mentores e "carteiras" | `/usuarios`, `/mentores`, `/carteiras`, `/provas` |
| `Conta` | dados da conta e troca de senha | `GET /me`, `POST /senha` |
| `Desempenho` | métricas de desempenho do aluno | `GET /hoje` (+ outras) |
| `Onboarding` | formulário inicial pós-ativação | `POST /onboarding` |
| `Ativar` / `EsqueciSenha` / `RedefinirSenha` | fluxo de recuperação/ativação de conta | respectivos endpoints |

## 7. Integrações externas encontradas

- **Google Fonts** (`fonts.googleapis.com`) — fonte "Figtree".
- **Google Calendar** (`calendar.google.com/calendar/render` e `/addbyurl`) — assinar a agenda `.ics`.
- Link de marketing para **`med.estrategia.com/cadernos-e-simulados/...`** (site institucional, fora
  do app).
- Referência a `gTag` no código (nome de variável compatível com Google Tag/Analytics), sem endpoint
  de terceiro explícito capturado no bundle estático.
- **Cloudflare** como CDN/WAF na frente do domínio.
- Nenhum SDK de pagamento, chat de suporte, ou error-tracking (Sentry, Stripe, Intercom etc.) foi
  encontrado no bundle.

## 8. Design tokens (CSS)

```
--brand: #17181b      --brand-2: #2e3138     --brand-3: #4a4e57    --brand-deep: #0b0c0e
--gold: #c9b683        --gold-deep: #9a7b3f   --gold-soft: #f3ecdc
--ink: #191a1d         --ink-2: #4c4f56       --ink-3: #8b8e95
--paper: #f4f4f4       --paper-2: #ebebec     --card: #ffffff
--line: #e3e3e5        --line-2: #c9cacd
--purple: #8e3a7f      --purple-soft: #f3e3f0   --red: #c0392f    --red-soft: #f9e3e0
fonte: var(--font-body) / var(--font-mono) (Figtree + mono)
```

## 9. Evidências e procedência

| Arquivo analisado | SHA-256 |
|---|---|
| `app/assets/index-45Kcw0L6.js` (259.192 bytes) | `c3a859c9b92880dab20c610e848210c9b4d56444251eff6330ea0a2799b3bbc5` |
| `app/assets/index-B36qHdcw.css` (35.202 bytes) | `1a375acad99b352873fe99baa6e0b603eb83e5165281f38eb5b98554c040bc0c` |
| `html/index.html` e `html/meu-painel.html` (idênticos, 724 bytes) | `5552da7eccfc974b4a60f49832c7012eafdd9f19d51c493ea3effbf1d720a390` |

- Análise estrutural via REA: `rea analyze-javascript-application`, evidência
  `ev_78b6472cb7ec96f4d1efecd27269e06a08de0358ce3aa459104c39daec80333f` (84.331 nós de AST
  visitados, 37 achados, 17 rotas/endpoint confirmados pela view `javascript-facts`).
- Leitura manual complementar do bundle (busca por padrões: `fetch`, `localStorage`, rotas,
  `__name` dos componentes Vue) — todo trecho citado neste relatório tem a localização exata no
  arquivo-fonte (linha/coluna) disponível em `evidencias/mentoria-med/`.
- Arquivos salvos em `colonador-de-codigo/evidencias/mentoria-med/`: cabeçalhos HTTP da resposta,
  resumo de evidência do REA, lista de rotas detectadas e o trecho reconstituído do `setup()` de
  `MeuPainel`.

## 10. Limitações (ditas pelo próprio REA)

- É análise estática de texto; nenhum código foi executado — nomes dinâmicos, obfuscação ou
  construção de string em runtime podem esconder caminhos adicionais.
- Nomes de variáveis minificados (`e`, `t`, `U`...) foram inferidos pelo contexto; os nomes
  *reais* de componente (`MeuPainel`, `Cockpit` etc.) vieram da propriedade `__name` que o Vue
  manteve no build — isso é bônus, não garantido em todo build Vite/Vue.
- O grafo semântico do REA bateu no limite de 20.000 nós por arquivo e 512 estados de alias;
  isso é configurável (`max_semantic_nodes_per_file`, `semantic_precision.alias_selections`) caso
  se queira uma segunda passada mais profunda no mesmo bundle.
