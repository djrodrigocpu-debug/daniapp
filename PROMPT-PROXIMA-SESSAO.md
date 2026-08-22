# PROMPT PARA A PRÓXIMA SESSÃO — AAPEx 1.3.5 PUBLICADA E ATIVADA

> **Antes de colar:** conferir que a árvore está limpa e que `main` local e
> `origin/main` apontam para o **mesmo** commit.

> ## ✅ FASE 12 e FASE 12-B ENCERRADAS — sem pendência bloqueante
>
> **Fase 12 (publicação)** — 02/08/2026: migrations `0036–0051` aplicadas em
> `plnbgdabciwygsmnyddy`, merge `--no-ff` em `main`, deployment **Ready**,
> **`SMOKE PRODUÇÃO APROVADO`**. Relatório em `AAPEX-135-FASE-12-PRODUCAO.md`.
>
> **Fase 12-B (ativação)** — 02/08/2026: decisões `T:A · M:A · A-04:A · A-02:A · A-03:A`
> aprovadas pelo responsável e registradas em `AAPEX-135-DECISOES-EMPRESARIAIS.md §9`.
> **Backfill executado e idempotente**: tema `GERAL` + 13 configurações regionais na região
> RPS, com metas/tolerâncias/pesos **idênticos ao catálogo vigente (13/13, zero divergentes)**.
> Relatório em `AAPEX-135-FASE-12B-ATIVACAO.md`.
>
> **SEGUNDA RODADA (opção 4):** o modelo legado saiu de operação. Migration **0052**,
> cutover **02/08/2026** nas DUAS frequências, botões removidos da interface e as
> **5 avaliações + 64 respostas EXPURGADAS**. Produção começa com zero dado operacional.
>
> **Gestão Assistida ATIVA e único caminho semanal. Auditoria Mensal DESLIGADA.
> Cutover ATIVO. Ponderação VAZIA.**
>
> Smoke pelo **Caminho A (Administrador)**: versão, dashboard, 14 operações e 13
> configurações confirmados. **LIMITAÇÃO REGISTRADA:** a abertura de ciclo pela interface,
> com um Gerente de Canal, **NÃO foi exercitada em produção** — credenciais de GC não
> localizadas, e o responsável não autorizou redefinir senha real nem criar conta sintética.
>
> **A Fase 13 NÃO foi iniciada.**

---

## Estado a confirmar

```
main       = origin/main                 ponta documental da Fase 12-B
           ba6b7bf                       merge --no-ff que publicou a 1.3.5
           e964488                       fecho documental da Fase 12
branch     aapex-1.3.5-assisted-management-monthly-audit  = origin, ponta 11a10c7
árvore     limpa
versão     1.3.5 · build 9              PUBLICADA
migrations 0001-0054 · próximo livre 0055   (0053 tolerância %, 0054 admin superconjunto)
testes     ver o rodapé da última sessão — nunca copiar número antigo
REPORT_FORMAT_VERSION          1.3.3   (PRESERVAR)
MONTHLY_REPORT_FORMAT_VERSION  1.3.5

producao      plnbgdabciwygsmnyddy   0001-0052, Local = Remote 52/52
                                     tema GERAL + 13 config. regionais PUBLICADAS
                                     region_weightings 0 · audit_criteria 0
                                     cutover 2026-08-02 ATIVO (America/Sao_Paulo)
                                     evaluations 0 · evaluation_answers 0 · snapshots 0
                                     assisted_cycles 0 · action_plans 1 · audit_logs 3
homologacao   qjvpkaurihjvzktlinhp   51 migrations, fixture sintetica — CLI vinculada a ela
staging       qcixfsdyfpankpatbays   CONGELADO e INTOCADO
```

**Diante de divergência não compreendida: PARE.**

## O que as Fases 12 e 12-B provaram (não repetir)

| Prova | Resultado |
|---|---|
| Backup pré-publicação | `producao-pre-135-20260802-2013` — 52 arquivos, 192 linhas |
| Backup pré-ativação | `producao-pre-135-ativacao-20260802-2146` — 66 arquivos, 193 linhas, **com cópia espelho** |
| **PITR** | **DESABILITADO** e sem backup físico — o export lógico é o único recurso |
| Migrations em produção | `0036–0051`, `migration list` **51/51 sem divergência** |
| Esquema × homologado | **idêntico em 10 categorias**, com `c=38 f=116 p=45 u=27` |
| Dado histórico | **inalterado** — 4 avaliações, 48 respostas, 0 snapshots, 1 plano, 0 trilha |
| Bundle servido | **1 único JWT** (`ref` de produção, `role: anon`), zero refs proibidos |
| Página em produção | `VERSÃO 1.3.5` · `Autenticação corporativa (Supabase)` · sem erro |
| Sondas negativas | 16 recusas; anon lê `[]` via REST em tabelas com 17/4/14/1 linhas |
| Signup público | **desligado** (`signup_disabled`) |
| **Backfill** | tema `GERAL` + **13 configurações**, valores **13/13 idênticos** ao catálogo vigente |
| **Idempotência** | reexecução em simulação: `A CRIAR: 0`, zero alterações |
| Auditoria Semanal após o backfill | **`weeklyAuditClosed: false`**, 16 itens intactos |
| Ponderação | `configured: false · "Ponderacao nao configurada"` — servidor não inventa |

## Pendências abertas

| # | Pendência | Estado em produção |
|---|---|---|
| ~~**BACKFILL**~~ ✅ | ~~configuração regional do catálogo legado~~ | **EXECUTADO** — tema `GERAL` + 13 configurações publicadas, idempotente |
| **Critérios mensais** 🔴 | nenhum definido | **0** em `audit_criteria`. Bloqueia ligar a Auditoria Mensal |
| ~~**A-02**~~ ✅ | data de cutover | **ATIVADO em 02/08/2026** — fecha semanal E mensal (0052) |
| ~~**A-03**~~ ✅ | os drafts | **EXPURGADOS** — 5 avaliações e 64 respostas, com inventário e trilha |
| **A-04** | pesos empresariais reais | **não configurada por decisão** — `region_weightings` vazia |
| **A-01** | regra de status para `target_band` | **inerte**: 10 `higher_better`, 3 `lower_better`, zero `target_band` |
| **A-07** | autoridade regional | sem mudança |
| **Gate 17 · Etapa B** 🔴 | **leitor de tela não exercitado** | **única dívida técnica aberta** da 1.3.5 |
| **40 códigos** | remedição | exigiria o staging congelado |

> **A-02, A-03 e A-04 não estão pendentes por esquecimento: foram decididas como
> "não ativar agora".** Reabri-las é decisão nova do responsável, não continuação.

## Se a próxima sessão for ligar a Auditoria Mensal

```
1. definir os CRITERIOS mensais por indicador (decisao empresarial, nao existe nenhum)
2. publica-los pelo catalogo regional
3. so entao virar include_in_monthly_audit para true
4. A-04 (pesos) passa a ter efeito visivel, porque o eixo de processo ganha nota
5. A-02 (cutover) so depois de confianca operacional na Gestao Assistida
```

**Armadilha resolvida:** a cláusula de escape da 0047, que mantinha a semanal aberta para quem
tivesse rascunho, foi **removida pela 0052**. Não há mais rascunho e não há mais escape.

**Armadilha ENCERRADA em 22/08/2026 (migration 0054 — admin superconjunto):** até então
`is_assisted_operator` exigia `channel_manager` **com vínculo** e o **admin não abria** ciclo nem
iniciava Auditoria Mensal; a Matriz §3 nota ¹ tratava isso como "regra não declarada". O proprietário
declarou: **tudo que GC, Coordenador ou Regional podem executar, o admin também pode.** A 0054
estendeu `is_assisted_operator`, os quatro checks inline de papel, as cinco guardas de AUTORIA da
Auditoria Mensal (responder, enviar, reservar/remover evidência, plano de não conformidade) e
`app.can_validate`. **A anti-auto-validação continua** e ganhou `evaluations.submitted_by`: quem
ENVIA não valida (o admin que preenche e envia auditoria alheia não a aprova). Regional e
Coordenador **não mudaram**. Ver Matriz §13 e Decisões §12. A 0054 foi **APLICADA em 22/08/2026
na homologação `qjvpkaurihjvzktlinhp` (restaurada da pausa pelo proprietário) e na produção
`plnbgdabciwygsmnyddy`** — `migration list` 54/54 nos dois, 22/22 validações, contagens idênticas
antes/depois; backup lógico pré-0054 em `E:\AACE_Backups\producao-pre-0054-20260822-1839`
(+ espelho em `C:\Users\Asus\Documents\AACE_Backups_espelho`). Commits **pushados**
(`main` = `origin/main` = `ce6b900` + este fecho) e **deploy da Vercel verificado por conteúdo
servido** em 22/08/2026: bundle `index-a0785b6c…js` com a UI nova de critérios, versão 1.3.5,
ref de produção e zero refs de homologação/staging.

## Restrições permanentes

- **Staging `qcixfsdyfpankpatbays` continua CONGELADO.** Não vincular, não consultar.
- Migrations **aditivas** apenas; próximo número livre **0055** (0054 aplicada em homologação e produção em 22/08/2026).
- Autoria exclusiva `djrodrigocpu-debug <djrodrigocpu@gmail.com>`; **nenhuma menção a IA**.
- Sem force-push, sem rebase, sem amend, sem reescrita de histórico.
- `REPORT_FORMAT_VERSION 1.3.3` **preservada**; `MONTHLY_REPORT_FORMAT_VERSION 1.3.5`.
- **RT-16:** `score` é **anulável**. Todo `Number(score)` sem checar `null` reintroduz o
  defeito que a 1.3.5 existe para eliminar.

---

## Variante curta

```
Continue a AAPEx 1.3.5. As FASES 12 e 12-B estao CONCLUIDAS: a 1.3.5 esta
PUBLICADA e OPERACIONALMENTE ATIVADA desde 02/08/2026. Leia
docs/architecture/AAPEX-135-FASE-12-PRODUCAO.md e
docs/architecture/AAPEX-135-FASE-12B-ATIVACAO.md antes de qualquer coisa.

Producao plnbgdabciwygsmnyddy em 0001-0051, Local = Remote 51/51. Deployment
Ready, smoke do proprietario aprovado. Dois backups em E:\AACE_Backups:
producao-pre-135-20260802-2013 (antes da publicacao) e
producao-pre-135-ativacao-20260802-2146 (antes do backfill, com espelho em C:).
PITR DESABILITADO — esses exports sao o unico recurso de recuperacao.

PROIBIDO tocar o staging congelado qcixfsdyfpankpatbays. A CLI ficou vinculada
a homologacao qjvpkaurihjvzktlinhp, sem nenhuma escrita.

O BACKFILL FOI EXECUTADO: tema GERAL + 13 configuracoes regionais publicadas na
regiao RPS, com metas/tolerancias/pesos IDENTICOS ao catalogo vigente (13/13,
zero divergentes) e idempotencia provada.

O MODELO LEGADO FOI ENCERRADO (migration 0052): cutover 2026-08-02 ativo nas
DUAS frequencias, botoes removidos da interface, e as 5 avaliacoes com 64
respostas EXPURGADAS por RPC auditada. Producao esta com evaluations 0,
evaluation_answers 0 e snapshots 0. A trilha tem 3 eventos, incluindo o
evaluation.created preservado. Backup e inventario com hash por registro em
E:\AACE_Backups\producao-pre-expurgo-legado-20260802-2334 (espelho em C:).

A Gestao Assistida e agora o UNICO caminho semanal, e esta ATIVA. Por decisao,
A-04 segue vazia. A-01 esta INERTE (zero target_band). O que bloqueia a
Auditoria Mensal e a ausencia de CRITERIOS mensais, que nao existem em producao.

RESSALVA QUE CONTINUA ABERTA: o gate 17 Etapa B (leitor de tela) NAO foi
exercitado; dispensado pelo responsavel. Nao declarar "25/25 sem ressalvas".

NAO E PENDENCIA: assisted_cycles = 0 e nenhum ciclo real foi aberto pela
interface. Por decisao do responsavel em 03/08/2026 isso NAO e gate de release
— o primeiro ciclo nasce do uso normal. A logica esta provada em PGlite com as
mesmas 52 migrations e a autorizacao esta provada em producao por impersonacao.

Migrations aditivas apenas, proximo numero livre 0055. A 0053 (tolerancia %)
e a 0054 (ADMIN SUPERCONJUNTO DOS PAPEIS, 22/08/2026) estao em homologacao
E em producao (54/54, validadas). main = origin/main (pushado em 22/08) e
a Vercel serve o bundle novo (verificado por conteudo: UI de criterios,
1.3.5, ref de producao). Autoria exclusiva do proprietario e sem mencao a
IA. A Fase 13 NAO foi iniciada.
```
