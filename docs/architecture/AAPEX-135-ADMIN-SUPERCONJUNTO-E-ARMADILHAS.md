# AAPEx 1.3.5 — Administrador superconjunto dos papéis, UI de critérios e catálogo de armadilhas

> **Decisão do proprietário, 22/08/2026:** *"o admin pode tudo no app"* — tudo que um Gerente de
> Canal, um Coordenador ou um Gerente Regional executa, o Administrador também executa.
> Materializada pela **migration 0054** (só local), espelhos de domínio, testes invertidos e
> documentação. Na mesma sessão a UI de critérios mensais (lacuna **L-1**) ganhou os campos de D4,
> "Nova versão" e "Inativar/Reativar". **Commitada localmente (3 commits sobre `a79a4a0`, sem
> `git push`) e APLICADA em homologação e produção no mesmo dia, sob autorização expressa, com
> backup lógico verificado antes.**

Data: 22/08/2026 · base `a79a4a0` · commits `6eaf402` (0054) · `02b2968` (UI de critérios) ·
`536371a` (docs) · `ce6b900` (aplicação remota) — **pushados** em 22/08/2026 sob autorização
expressa; **deploy da Vercel verificado por conteúdo servido** (`https://daniapp-gamma.vercel.app`,
bundle `index-a0785b6cf28a40b88f7520e60ffa2a11.js`, 2.132.963 bytes: "Criar nova vers" presente,
"Inativar" presente, versão 1.3.5, ref `plnbgdabciwygsmnyddy` ×1, homologação/staging ×0)

---

## 1. O que o proprietário pediu, literalmente

> *"mesmo após já ter sido citado diversas vezes que o admin pode tudo no app, ele continua
> bloqueado para funções de categorias inferiores à sua. Resolva isso … resolva todas essas outras
> armadilhas também."*

E, no meio da tarefa: *"guarde todos achados relevantes em artefatos e memórias para futuras
mudanças no app."*

## 2. O que bloqueava o admin — inventário medido no catálogo, não na documentação

Levantado por seis leitores independentes (SQL, domínio/telas, testes, docs, UI de critérios,
crítico de completude) sobre o repositório em `a79a4a0`:

| Camada | Ponto | Efeito |
|---|---|---|
| SQL 0039 | `app.is_assisted_operator` exigia papel `channel_manager` **e** vínculo | admin fora do escopo de execução |
| SQL 0041 | `open/save/close_assisted_cycle` — `if not app.has_role('channel_manager')` | *"apenas o gerente de canal responsavel executa a Gestao Assistida"* |
| SQL 0044 | `start_monthly_audit` — mesmo check | *"… executa a Auditoria Mensal"* |
| SQL 0043 | `save_action_plan` ramo assistido (`is_assisted_operator`) e ramo mensal (**autor**) | admin não criava plano de desvio nem de não conformidade |
| SQL 0044 | `save_criterion_answer`, `submit_monthly_audit` — gate por **autor** | admin não respondia nem enviava auditoria alheia |
| SQL 0044/0046 | `app.reserve_evidence_upload_legacy`, `app.remove_evidence_legacy` — gate por **autor** | admin não anexava nem removia evidência |
| SQL 0002 | `app.can_validate` só `coordinator` | escrita direta em `validations` recusava admin |
| Domínio | `canOperateAssisted`, `canOperateMonthly` (GC + vínculo), `canValidate` (só coordinator) | regra declarada contra o admin (não usada por tela) |
| Telas | **nenhum** bloqueio — os botões apareciam e o servidor recusava | "Sem permissão para este parceiro" |
| Testes | 7 afirmavam "admin recusado, e isso é testado" | impediam a mudança de passar |
| Docs | Matriz §3/§4/§5 (❌¹), D7, FASE-12B §6-A, PLANO, PROMPT | "regra não declarada — não presumir" |

**Nota ¹ da Matriz** era o fundamento de tudo: *"se a operação exigir que outro papel registre em
nome do GC, isso é regra de negócio ainda não declarada — não presumir"*. A regra foi declarada.

## 3. O que mudou

### 3.1 Migration `0054_admin_superset_operational_roles.sql` (aditiva, só local)

| Item | Antes | Depois |
|---|---|---|
| `app.is_assisted_operator(op)` | GC **e** vínculo | `(is_admin() and has_operation_access(op))` **ou** (GC **e** vínculo) |
| 4 checks inline de papel (0041 ×3, 0044 ×1) | `if not app.has_role('channel_manager')` | `if not (app.is_admin() or app.has_role('channel_manager'))` |
| Frases de recusa (para Regional/Coordenador) | "apenas o gerente de canal responsavel executa …" | "… **ou um administrador** executa …" |
| `save_action_plan` ramo mensal | só o autor | autor **ou** admin |
| `save_criterion_answer`, `submit_monthly_audit` | só o autor | autor **ou** admin |
| `app.reserve_evidence_upload_legacy`, `app.remove_evidence_legacy` | só o autor | autor **ou** admin |
| **`evaluations.submitted_by`** | não existia | coluna anulável; `submit_monthly_audit` grava `v_uid` |
| `validate_evaluation` | recusa o autor | recusa o autor **e quem enviou** |
| `app.can_validate` | só coordinator; recusa autor | coordinator **ou** admin; recusa autor e remetente |

**Técnica:** patch textual sobre o corpo vigente (`pg_get_functiondef` + `replace`) com trecho
**único obrigatório** — zero ou duas ocorrências fazem a migration falhar alto (utilitário
`app.admin_superset_patch_0054`, descartado ao final). Nenhum corpo foi copiado de arquivo antigo
(lição da 0044). Trechos de **uma linha** por causa do CRLF (ver §7).

**Por que `submitted_by`:** com o admin podendo enviar auditoria aberta por outro, "autor" e
"remetente" deixaram de coincidir, e a anti-auto-validação (Masterplan §5.3, T02) olhava só o autor.
Sem a coluna o admin preencheria, enviaria e aprovaria o mesmo documento. O DTO dos snapshots
serializa a **view** `ui_evaluations` (lista de colunas congelada), então a coluna nova **não entra**
no payload assinado — os códigos de integridade históricos não mudam.

### 3.2 Domínio e tela

- `src/domain/assisted/policy.ts` `canOperateAssisted` e `src/domain/monthlyAudit/policy.ts`
  `canOperateMonthly`: bypass `isAdmin(subject)` (o admin nunca tem `assignedOperationIds`).
- `src/domain/authz/policy.ts` `canValidate`: coordinator **ou** admin; anti-autoaprovação antes.
- `ValidationsScreen`: *"O gerente de canal deverá corrigir"* → *"O autor da avaliação deverá
  corrigir e reenviar."*

### 3.3 Testes — invertidos com a razão escrita, nunca apagados em silêncio

`assisted_management` (admin abre sem vínculo; registra, cria plano e fecha ciclo do GC),
`monthly_audit` (bloco **"ADMIN superconjunto (0054)"**: inicia; responde; anexa e remove
evidência — a dele e a do GC; envia auditoria alheia e **não** a valida; como autor também não;
`submitted_by` nulo do histórico continua validável por terceiro), `authorization_surface`
(retrato do banco muda no caminho positivo; Regional/Coordenador recebem a frase nova; contagens
da trilha 2→3), `action_plan_governance` (admin criador não valida o próprio plano),
`assisted/policy.test`, `monthlyAudit/policy.test`, `authz/policy.test`, `screenState.test`.

### 3.4 Lacuna L-1 — UI de critérios mensais (`CatalogSection › ConfigCard`)

A frase do laboratório ("não existe UI") era parcialmente imprecisa: havia código + pergunta +
publicar. Faltavam — e agora existem: descrição, orientação, ordem, obrigatório, evidência
obrigatória, permite N/A, exige justificativa (só com N/A); **Nova versão** (única forma de alterar
critério publicado — excluir é recusado por gatilho); **Inativar/Reativar**; status e flags por
versão em texto; **código do indicador no cartão** (`CONFIG_SELECT` ganhou
`indicator_definitions(code)`). Helpers puros `describeCriterionFlags` e `latestVersion`, prova
estática `src/screens/catalogCriteriaForm.test.ts`. **Continua não exercitada por humano** — a
ressalva L-1 só cai depois desse gate.

### 3.5 Documentação

Matriz §3/§4/§5 reescritas, §12 com nota de supersessão, **§13 nova**; Decisões **§12 nova** e
D7 anotado; FASE-12B §6-A com caixa de supersessão; PLANO Fase 3 anotado; MIGRACAO com 0052/0053/
0054 e **próximo livre 0055**; PROMPT-PROXIMA-SESSAO corrigido (0053 vs 0052 vs 0054; "armadilha
que permanece" virou "armadilha encerrada").

## 4. O que NÃO mudou, de propósito

- **Regional e Coordenador** continuam consultando e validando, sem executar — para eles a nota ¹
  segue "não declarada". É decisão nova, não continuação.
- **Anti-auto-validação** — estendida, não enfraquecida.
- **Escrita direta RPC-only**, imutabilidade de snapshot e critérios materializados, cutover e
  expurgo admin-only, catálogo por `can_manage_catalog`.
- Evidência: reserva → upload → confirmação exigem o **mesmo ator** (inclusive admin).
- **Nenhum ambiente remoto** foi tocado: homologação, staging e produção seguem como em 03/08.
  A 0054 precisa de autorização expressa de `db push`.

## 5. Verificação (REAL LOCAL, PGlite 18 com 54 migrations)

| Verificação | Resultado |
|---|---|
| `0054` aplica e `db reset` reaplica (`schema.integration`) | 12/12 |
| `tsc --noEmit` | 0 erros |
| Suíte completa (`vitest run`) | **2.367 verdes em 139 arquivos** (eram 2.342 em 138 no `a79a4a0`; +25 casos, +1 arquivo) |
| `npm run build:web` (preflight + `expo export --clear`) | exportado; bundle 2.1 MB |
| Bundle contém a UI nova ("Criar nova versão", "Exige justificativa", "Orientação ao auditor", copy de Validações) | sim |
| Bundle aponta para a homologação (`.env` local), zero `service_role` | sim — ref `qjvpkaurihjvzktlinhp`; produção/staging ausentes |
| Smoke humano, leitor de tela | **NÃO EXECUTADOS** |

### 5.1 Aplicação remota (REAL REMOTO, 22/08/2026, autorização expressa)

Ordem canônica **homologação → produção**. A homologação estava **pausada** (INACTIVE há 19
dias) e foi restaurada pelo proprietário no painel antes do push.

| Ambiente | Antes | Ato | Depois |
|---|---|---|---|
| Homologação `qjvpkaurihjvzktlinhp` | 53 remotas · dry-run = só 0054 · marcador do laboratório = 1 | `db push --linked --yes` via guarda (`AAPEX_ALVO=homologacao`) | **54/54, 0 divergentes** · 22/22 validações · contagens idênticas (194 planos · 112 ciclos · 1.456 medições · 28 auditorias · 2.119 eventos) |
| Produção `plnbgdabciwygsmnyddy` | backup lógico **verificado por hash** (45 tabelas · 192 linhas · 65 arquivos + README) em `E:\AACE_Backups\producao-pre-0054-20260822-1839` + espelho em `C:` · 53 remotas · dry-run = só 0054 · marcador = 0 · unidades reais | `db push --linked --yes` via guarda | **54/54, 0 divergentes** · 22/22 validações · contagens idênticas (17 usuários · 14 operações · 0 avaliações · 0 ciclos · 3 planos · 13 eventos · 13 configs · 0 critérios) |

Validação pós-push: `scratchpad/fase12/validacao-0054.sql` (22 consultas: marcador de alvo,
54 migrations, corpos das 12 funções com os trechos novos, coluna `submitted_by` anulável,
utilitário descartado, `anon` sem EXECUTE, `authenticated` com EXECUTE nas 8 RPCs, legados sem
EXECUTE, RLS forçada 44/44, 0 gatilhos desabilitados, contagens).

**PITR continua desabilitado** — o export lógico pré-0054 é o único artefato de recuperação; o
`README_RESTORE.txt` traz o runbook (funções a partir de `funcoes.json`, `drop column`, registro
da migration).

## 6. Pendências depois desta sessão

| # | Pendência | Natureza |
|---|---|---|
| ~~1~~ ✅ | ~~`git push` de `main`~~ — **feito em 22/08/2026** (`a79a4a0..ce6b900`); deploy da Vercel verificado por conteúdo servido (ver cabeçalho) | concluído |
| 3 | Gate humano da UI de critérios (L-1) e da Gestão Assistida pelo admin na interface real — agora possível no ambiente publicado | gate humano |
| 4 | Regional/Coordenador executarem em nome do GC? | decisão empresarial (não presumir) |
| 5 | Definição empresarial dos critérios mensais (o que bloqueia ligar a Mensal) | decisão empresarial |
| 6 | A-04 pesos · A-01 `target_band` · A-07 · Gate 17 Etapa B · 40 códigos | inalteradas |
| 7 | Documentação canônica publicada (Dossiê/Histórico/manuais) ainda em 1.3.3 | republicação |

## 7. Catálogo de armadilhas — para futuras mudanças no app

Cada uma custou ao menos uma rodada em alguma sessão. Conferir antes de mexer na área.

| # | Armadilha | Como evitar |
|---|---|---|
| A1 | **Patch textual de função via `pg_get_functiondef` + `replace()` quebra com CRLF.** `core.autocrlf=true`: as migrations antigas estão em CRLF no working tree; o corpo vivo das funções (PGlite **e** produção, pushada daqui) carrega `\r\n`. Trecho multilinha em LF → 0 ocorrências | trechos de **uma linha**; exigir exatamente 1 ocorrência; falhar alto |
| A2 | **Copiar corpo de função legada** de arquivo antigo perde guardas de migrations posteriores (0044 perdeu a 0027) | `pg_get_functiondef` sobre o vigente; wrapper que **delega primeiro** (O-16) |
| A3 | **Contagens de trilha** em testes que compartilham banco (`authorization_surface`) quebram ao acrescentar caso positivo | procurar `count(*)`/`toBe(n)`; atualizar com a razão |
| A4 | **Asserção que passa pelo motivo errado** (negativa contra objeto já aprovado prova imutabilidade, não a regra) | manter objeto em rascunho só para negativas; ler a MENSAGEM |
| A5 | **`app.has_role` não é superconjunto**: `has_role('channel_manager')` é falso para admin | gates por papel: `is_admin() or has_role(...)`; no domínio, `isAdmin(subject)` (admin sem `assignedOperationIds`) |
| A6 | **Autor ≠ remetente** depois da 0054 | segregação olha `author_user_id` **e** `submitted_by` |
| A7 | **Revogar por lista** deixa `REFERENCES`/`TRIGGER` (O-17) | `revoke all … from anon, public, authenticated` + `grant select` |
| A8 | **`score` anulável** (RT-16): `Number(score)` sem `null` vira zero | defender "sem dado" em banco, adapter, domínio, tela, arquivo |
| A9 | **Tolerância é % da meta** nos dois motores (`indicatorStatus.ts` e `assisted/policy.ts` + `app.assisted_status_of`) | 0053; nunca absoluto |
| A10 | **CLI Supabase reaponta `project-ref` para produção sozinha** no meio do lote | marcador no SQL (`system_settings`) + religar antes de cada chamada |
| A11 | **PowerShell**: variáveis case-insensitive, `-Args` colide com `$Args`, `$script:` varia com dot-source, `-Exclude` sem curinga não filtra | suspeitar do shell antes do servidor |
| A12 | **Vercel**: nome do bundle não é hash de conteúdo; polling rápido dispara Security Checkpoint 403 | verificar por conteúdo servido, poucas tentativas |
| A13 | **Tabela nova com enum de `app`** some do `db reset` se não entrar em `supabase/rollback/0001_core_schema.down.sql` | sempre registrar no down |
| A14 | **Lista de filtro vazia ≠ conjunto vazio** (RT-14) | `app.filter_len` |
| A15 | **Payloads**: `admin-provision-users` usa `body.options`; `update_action_status` usa vocabulário da UI (`completed`); filtros `periodFrom/periodTo` | ver `aapex-135-armadilhas-runtime` |
| A16 | **Admin "não abre ciclo"** em qualquer doc/teste anterior a 22/08 é **registro histórico**, não regra | Matriz §13, Decisões §12 |

## 8. Arquivos alterados nesta sessão

`supabase/migrations/0054_admin_superset_operational_roles.sql` (novo) ·
`src/domain/assisted/policy.ts` · `src/domain/monthlyAudit/policy.ts` · `src/domain/authz/policy.ts` ·
`src/domain/catalog/policy.ts` · `src/data/repositories/CatalogRepository.ts` ·
`src/screens/admin/CatalogSection.tsx` · `src/screens/ValidationsScreen.tsx` ·
testes: `src/db/{assisted_management,monthly_audit,authorization_surface,action_plan_governance}.integration.test.ts`,
`src/domain/{assisted/policy,assisted/screenState,monthlyAudit/policy,authz/policy,catalog/policy}.test.ts`,
`src/data/repositories/catalogRepository.test.ts`, `src/screens/catalogCriteriaForm.test.ts` (novo) ·
docs: Matriz, Decisões, FASE-12B, PLANO, MIGRACAO, `PROMPT-PROXIMA-SESSAO.md`, este relatório.
