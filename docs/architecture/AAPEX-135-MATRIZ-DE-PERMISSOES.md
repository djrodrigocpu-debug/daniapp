# AAPEx 1.3.5 — Matriz de Permissões

**Status:** especificação · **nenhum código escrito**
**Data:** 01/08/2026
**Fonte canônica:** [Decisões Empresariais](../business/AAPEX-135-DECISOES-EMPRESARIAIS.md) §D7

> **Autorização obrigatoriamente server-side. A interface não é barreira de segurança.**

---

## 1. Papéis

`app.role_code` já existe com exatamente os quatro papéis exigidos por D7:

```
admin · regional · coordinator · channel_manager
```

**Nenhum papel novo é criado.** O que muda é a **autoridade do `regional`**: hoje as RPCs de
catálogo são *admin-only*; D7 concede ao Gerente Regional gestão **dentro da própria região**.

### Como o escopo se resolve hoje

`user_scopes` (`user_id`, `role`, `region_id`, `coordination_id`, `unit_id`, `valid_from`,
`valid_to`, `active`) e as funções `app.has_role`, `app.is_admin`, `app.resolve_area_scope`,
`app.scoped_region_ids`, `app.scoped_coordination_ids`, `app.has_operation_access`.

> ⚠️ **Pendência A-07:** confirmar que a autoridade regional se resolve **apenas** por
> `user_scopes.region_id`. Se um regional puder ter mais de uma região, `scoped_region_ids` já
> devolve conjunto — mas a regra de negócio não foi declarada.

## 2. Matriz — catálogo

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Criar tema | ✅ global | ✅ **na própria região** | ❌ | ❌ |
| Editar tema (nova versão) | ✅ global | ✅ na própria região | ❌ | ❌ |
| Reordenar temas | ✅ global | ✅ na própria região | ❌ | ❌ |
| Inativar tema | ✅ global | ✅ na própria região | ❌ | ❌ |
| **Excluir tema com histórico** | ❌ | ❌ | ❌ | ❌ |
| Criar indicador | ✅ global | ✅ na própria região | ❌ | ❌ |
| Editar indicador (nova versão) | ✅ global | ✅ na própria região | ❌ | ❌ |
| Definir meta / tolerância / peso | ✅ global | ✅ na própria região | ❌ | ❌ |
| Marcar `include_in_monthly_audit` | ✅ global | ✅ na própria região | ❌ | ❌ |
| Inativar indicador | ✅ global | ✅ na própria região | ❌ | ❌ |
| **Excluir indicador com histórico** | ❌ | ❌ | ❌ | ❌ |
| Criar/editar critério (nova versão) | ✅ global | ✅ na própria região | ❌ | ❌ |
| Configurar ponderação regional | ✅ global | ✅ **da própria região** | ❌ | ❌ |

> **Nenhum papel exclui destrutivamente objeto com histórico** — nem o ADMIN. Não é permissão: é
> invariante do modelo (D3).

## 3. Matriz — Gestão Assistida

> **Vigente desde 22/08/2026 (migration 0054):** o **ADMINISTRADOR é superconjunto dos papéis** —
> decisão do proprietário, registrada em [Decisões Empresariais §12](../business/AAPEX-135-DECISOES-EMPRESARIAIS.md).
> A coluna ADMIN abaixo reflete isso. A redação anterior desta seção está preservada em **§13**.

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Abrir ciclo semanal | ✅ **global** | ❌¹ | ❌¹ | ✅ **seus parceiros** |
| Registrar valor realizado | ✅ global | ❌¹ | ❌¹ | ✅ seus parceiros |
| Registrar diagnóstico | ✅ global | ❌¹ | ❌¹ | ✅ seus parceiros |
| Criar plano, responsável, prazo | ✅ global | ❌¹ | ❌¹ | ✅ seus parceiros |
| Fechar ciclo | ✅ global | ❌¹ | ❌¹ | ✅ seus parceiros |
| **Editar meta durante o registro** | ❌ | ❌ | ❌ | ❌ |
| Consultar ciclos | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Exportar | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |

¹ *A execução é do GC responsável pelo parceiro **e do Administrador** (superconjunto, 22/08/2026).
Para REGIONAL e COORDENADOR a regra continua **não declarada — não presumir**: se a operação vier a
exigir que um deles registre em nome do GC, é decisão empresarial nova.*

> ✅ **IMPLEMENTADO em 01/08/2026** (migrations 0039–0041) e **ESTENDIDO em 22/08/2026** (0054).
> A execução é guardada por `app.is_assisted_operator(operation_id)`: devolve verdadeiro para o
> **Administrador** em qualquer operação que alcance, **ou** para o papel `channel_manager` **com**
> vínculo com aquela operação. A leitura usa `app.has_operation_access`, que é o alcance da linha
> *"Consultar ciclos"*.
>
> **O ator real fica registrado:** `recorded_by`, `closed_by`, `created_by` do plano recebem
> `auth.uid()`. Quem abriu continua sendo o autor do ciclo — o admin que fecha um ciclo aberto pelo
> GC aparece em `closed_by`, não em `author_user_id`.
>
> **A escrita direta não existe:** as tabelas novas não têm policy de `INSERT`/`UPDATE`/`DELETE`, e
> `authenticated` só recebe `SELECT`. Toda escrita passa por RPC `security definer` — inclusive para
> o admin (§8.2).

**O GC não edita metas, temas ou definições.** Ele consome o catálogo; não o altera.

## 4. Matriz — Auditoria Mensal

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Criar auditoria da competência | ✅ **global** | ❌¹ | ❌¹ | ✅ seus parceiros |
| Responder critérios | ✅ global² | ❌¹ | ❌¹ | ✅ seus parceiros (autor) |
| Anexar evidência | ✅ global² | ❌¹ | ❌¹ | ✅ seus parceiros (autor) |
| Marcar N/A com justificativa | ✅ global² | ❌¹ | ❌¹ | ✅ seus parceiros (autor) |
| Registrar plano de não conformidade | ✅ global² | ❌¹ | ❌¹ | ✅ seus parceiros (autor) |
| Enviar para validação | ✅ global² | ❌¹ | ❌¹ | ✅ seus parceiros (autor) |
| **Validar / aprovar** | ✅ ³ | ✅ região | ✅ **coordenação** | ❌ |
| Devolver | ✅ ³ | ✅ região | ✅ coordenação | ❌ |
| Consultar aprovada + PDF | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| **Alterar snapshot aprovado** | ❌ | ❌ | ❌ | ❌ |
| **Alterar critérios materializados** | ❌ | ❌ | ❌ | ❌ |

² *Desde 22/08/2026 (0054) o Administrador age também sobre auditoria **aberta por outro autor**:
as guardas de autoria de `save_criterion_answer`, `submit_monthly_audit`, `reserve_evidence_upload`,
`remove_evidence` e do plano de não conformidade abrem exceção para `app.is_admin()`. O autor
(`author_user_id`) continua sendo quem abriu; quem responde fica em `answered_by`; quem envia fica
em `evaluations.submitted_by` (coluna nova da 0054).*

³ *Anti-auto-validação vale para **todos**, inclusive o Administrador: `validate_evaluation` recusa
o **autor** e, desde a 0054, também **quem enviou** (`submitted_by`). Um admin que preencha e envie a
auditoria de um GC **não** pode aprová-la — o coordenador ou o regional aprovam. Provado em
`monthly_audit.integration.test.ts` ("ADMIN superconjunto (0054)").*

Os dois últimos são **imutáveis por gatilho**, não por permissão. Já provado: alterar snapshot pelo
PostgREST devolve `42501`.

## 5. Matriz — planos de ação

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Criar plano | ✅ **global** | ❌¹ | ❌¹ | ✅ seus parceiros |
| Atualizar status | ✅ global | ❌¹ | ❌¹ | ✅ seus parceiros |
| **Validar plano concluído** | ✅ ⚠️ | ✅ região ⚠️ | ✅ coordenação ⚠️ | ❌ |
| Consultar / exportar | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| **Gravar `overdue` manualmente** | ❌ | ❌ | ❌ | ❌ |

⚠️ **Anti-auto-validação preservada para todas as colunas:** `validated_by ≠ created_by`
(`app.guard_action_plan_write`, 0025). O Administrador que **cria** um plano — o que passou a poder
fazer em 22/08/2026 (0054) — **não o valida**; outro validador valida. Provado em
`action_plan_governance.integration.test.ts`.

> **Criar/atualizar plano pelo admin:** o ramo assistido de `save_action_plan` passa por
> `app.is_assisted_operator` (admin-aware desde a 0054); o ramo mensal abre exceção para
> `app.is_admin()` na guarda de autoria; o legado sempre exigiu só `has_operation_access`.
> `update_action_status` nunca restringiu o admin.

> ✅ **Achado O-11 FECHADO em 02/08/2026.** O teste dirigido levou o plano até `done` — estado a
> partir do qual `app.action_transition_allowed('done','validated')` devolve **verdadeiro**, o que
> o teste também afirma — e só então tentou validar. A recusa veio da **regra de ator**:
> *"apenas coordenacao, regional ou administracao registram validado"*. Um coordenador que **criou**
> o plano recebe *"quem criou o plano nao pode valida-lo"*, e um coordenador que não o criou
> **valida com sucesso**. Nenhuma regra foi enfraquecida para o teste passar.
> `src/db/monthly_audit.integration.test.ts`.

`overdue` é **derivado da data**; gravação manual já é recusada.

## 6. Matriz — dashboard, matriz e exportação

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Dashboard | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Matriz de desempenho | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Exportar Gestão Assistida | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Exportar Auditoria Mensal | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Exportar Planos | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Exportar Resumo | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |

> **O escopo do arquivo exportado é resolvido no servidor.** Um filtro que peça mais do que o papel
> alcança devolve **apenas o permitido** — nunca erro que revele a existência do que ficou de fora.

## 7. Implementação

### 7.1 Onde a regra mora

1. **RLS** — leitura e escrita direta por PostgREST;
2. **RPC `security definer`** — verificação de papel e escopo **antes** de qualquer efeito;
3. **Gatilho** — invariantes que não são permissão (imutabilidade, exclusão com histórico,
   anti-auto-validação).

A interface **espelha** a regra para não oferecer o que será recusado. **Nunca é a barreira.**

### 7.2 Ordem de verificação nas RPCs

Padrão já estabelecido em 0031, a ser mantido:

```
1. ator não nulo         -> recusa 'ator nao identificado'
2. papel                 -> recusa 'apenas administrador' / 'sem permissao'
3. escopo                -> recusa 'operacao fora do escopo'
4. estado                -> recusa 'nao esta em rascunho/devolvida'
5. efeito
```

Inverter 2 e 3 vaza existência: *“fora do escopo”* a quem não tinha nem o papel já revela que o
objeto existe.

### 7.3 Autoridade regional — o que é novo

Hoje: `app.is_admin` guarda as RPCs de catálogo. Provado: `admin_create_operation` e
`admin_activate_confirmed_user` devolvem *"apenas administrador"* a não-admins.

Passa a existir um **segundo nível**: `admin OR (regional AND alvo dentro de scoped_region_ids)`.
Função proposta: `app.can_manage_catalog(target_region_id uuid)`.

**Isso é mudança de modelo de autorização, não um `if` a mais.** Cada RPC de catálogo precisa saber
**a que região o objeto pertence** — e temas e indicadores hoje **não têm região**.

> ✅ **A-08 RESOLVIDA em 01/08/2026 — modelo híbrido.** Ver
> [ADR-135-001](ADR-135-001-ESCOPO-GLOBAL-REGIONAL.md). Nem (a) nem (b) isoladas: tema e indicador
> ganham **escopo** (`global` com região nula, administrado só pelo ADMIN; `regional` com região
> obrigatória, administrado pelo ADMIN ou pelo Regional da própria região) **e** toda operação passa
> por uma **configuração regional versionada** — é ela que carrega tema, meta, tolerância, peso,
> ordem, flags de módulo e critérios. Assim `app.can_manage_catalog(target_region_id)` sempre tem a
> que região perguntar: a do objeto regional, ou a da configuração.
>
> Leitura de objeto regional é restrita à própria região por `app.reaches_region(region_id)`.

## 8. Testes negativos obrigatórios

> ✅ **TODOS VERDES em 02/08/2026** (Fase 6), em `src/db/authorization_surface.integration.test.ts`,
> contra PGlite com as migrations 0001–0045. Cada um acompanhado da comparação de um **retrato de
> 30 campos** do banco, tirado imediatamente antes e depois da recusa — receber exceção não é prova
> de que nada aconteceu.

Acrescentam-se aos 18 já existentes, no mesmo formato
(`[RECUSADO] ação / esperado / mensagem literal do servidor`):

| # | Tentativa | Esperado | Mensagem literal do servidor |
|---|---|---|---|
| 19 ✅ | GC cria tema | sem permissão | `sem permissao para administrar o catalogo desta regiao` |
| 20 ✅ | GC edita meta de indicador | sem permissão | idem |
| 21 ✅ | GC marca `include_in_monthly_audit` | sem permissão | idem |
| 22 ✅ | Coordenador cria indicador | sem permissão | idem |
| 23 ✅ | Regional edita tema **de outra região** | fora do escopo | `tema inexistente ou fora do escopo` |
| 24 ✅ | Regional configura indicador **de outra região** | fora do escopo | `sem permissao para administrar o catalogo desta regiao` |
| 25 ✅ | Excluir tema com histórico | recusado por gatilho | `tema TEMA-… em uso por configuracao regional: inative em vez de excluir` |
| 26 ✅ | Excluir indicador com histórico | recusado por gatilho | `indicador IND-… configurado por alguma regiao: inative em vez de excluir` |
| 27 ✅ | Publicar indicador auditável **sem critério ativo** | recusado | `auditoria mensal exige ao menos um criterio publicado e ativo para este indicador na regiao` |
| 28 ✅ | Abrir 2º ciclo semanal na mesma semana | recusado pela unicidade | `duplicate key value violates unique constraint "assisted_cycles_week_uk"` |
| 29 ✅ | Fechar ciclo com desvio **sem** diagnóstico/plano | recusado | recusa nomeando o indicador |
| 30 ✅ | GC abre ciclo em parceiro de outro GC | fora do escopo | `operacao fora do escopo` |
| 31 ✅ | GC valida o **próprio** plano concluído | recusado por regra de ator | `quem criou o plano nao pode valida-lo` |
| 32 ✅ | Alterar critério materializado de auditoria criada | recusado | `permission denied for table evaluation_criteria` (grant) · `auditoria aprovada nao aceita alteracao` (gatilho) |
| 33 ✅ | `anon` em cada uma das **25 RPCs novas** | recusa antes do corpo | `permission denied for function <nome>` |
| 34 ✅ | `anon` em cada uma das **11 tabelas novas** | sem privilégio | `permission denied for table <nome>` |
| 35 ✅ | Exportar fora do escopo | recusa uniforme, zero linhas | **FORMA CANÔNICA MEDIDA em 02/08/2026** (Fase 9). Nos **quatro** módulos de `export_dataset`, um parceiro fora do escopo responde `operacao inexistente ou fora do escopo` — **a mesma frase** de um UUID que não existe. Zero linhas voltam junto com o erro, e o retrato de nove campos do banco fica idêntico. `src/db/export_dataset.integration.test.ts` |
| 36 ✅ | Gravar `overdue` manualmente | recusado | `vencido e derivado da data, nao e escolha manual` — pela RPC **e** pela escrita direta |

### 8.1 Ordem de verificação — conferida, e um defeito encontrado

A ordem `ator → papel → escopo → estado → efeito` foi conferida nas 25 RPCs novas. **Duas funções a
violavam**, e não eram novas: os *wrappers* que a 0044 criou para `submit_evaluation` e
`get_official_audit_report_data` liam `evaluation_model` e recusavam com mensagem própria **antes**
de a função legada verificar o alcance do chamador. Varrer UUIDs distinguia um UUID inexistente de
uma auditoria mensal de outra região.

Achado **O-16**, corrigido pela migration **0045**: o wrapper só fala do modelo para quem
atravessaria a autorização da própria função legada; nos demais casos delega, e a recusa é a de
sempre. `app.submit_evaluation_legacy` e `app.official_audit_report_legacy` **não foram tocadas**.

### 8.2 Escrita direta — as onze tabelas novas são RPC-only, e isso foi medido

`INSERT`, `UPDATE`, `DELETE` e `TRUNCATE` diretos são recusados nas onze — **inclusive dentro do
próprio escopo do ator, e inclusive para o ADMIN**. *"A UI não chama diretamente"* não foi aceito
como controle em nenhum ponto.

## 9. Pendências

| # | Pendência |
|---|---|
| **A-07** | A autoridade regional se resolve apenas por `user_scopes.region_id`? A Fase 1 usa `app.scoped_region_ids()`, que já devolve conjunto, e por isso **não depende** da resposta. A Fase 6 provou o isolamento entre duas regiões com um regional em cada |
| ~~**A-08**~~ ✅ | **Resolvida** — modelo híbrido, [ADR-135-001](ADR-135-001-ESCOPO-GLOBAL-REGIONAL.md) |
| ~~**O-11**~~ ✅ | **Fechado** na Fase 5 e **reprovado** na Fase 6 |
| ~~**O-16**~~ ✅ | **Fechado pela 0045** — fronteira de modelo antes da de escopo nos dois wrappers |
| ~~**O-17**~~ ✅ | **Fechado pela 0045** — `authenticated` retinha `REFERENCES` e `TRIGGER` nas seis tabelas de catálogo de 0036–0038, e criava gatilho em `public.themes`. Medido, não presumido |
| ~~**O-18**~~ ✅ | **FECHADO pela 0046** em 02/08/2026. As três RPCs respondem `avaliacao inexistente ou fora do escopo` para inexistente **e** para fora do alcance, com o mesmo SQLSTATE. A fronteira uniformizada é o **escopo**, e só ele: quem alcança a operação já vê a linha por RLS e continua recebendo `sem permissao` quando não é o autor. `app.submit_evaluation_legacy` e `app.official_audit_report_legacy` **não foram tocadas** |
| ~~**A-10**~~ ✅ | **RESOLVIDA em 02/08/2026.** Deixou de ser bloqueio de homologação |
| ~~**A-11**~~ ✅ | **RESOLVIDA em 02/08/2026** |

## 10. Permissões acrescentadas pelas Fases 7, 8 e 9 (02/08/2026)

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Configurar **cutover** da auditoria semanal | ✅ | ❌ | ❌ | ❌ |
| Ler parâmetros do sistema (`client_readable`) | ✅ | ✅ | ✅ | ✅ |
| **Configurar ponderação regional** | ✅ global | ✅ **da própria região** | ❌ | ❌ |
| Consultar estado da ponderação | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| Painel gerencial e Matriz | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |
| **Exportar** (quatro módulos, CSV e XLSX) | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |

**O cutover é ADMIN-only e não é inferência.** O Regional administra o **catálogo da própria
região** (D7); o cutover é parâmetro **nacional** — desligar a auditoria semanal de uma região só não
é uma operação que exista.

**A exportação do GC também não é inferência:** está na linha *"Exportar"* de §6, que concede aos
quatro papéis, cada um no próprio escopo. Quem recorta é `app.dashboard_operations`, no servidor.

## 11. Permissões acrescentadas pela Fase 10 (02/08/2026)

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| **Emitir o Relatório Oficial da Auditoria Mensal** | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |

**Não é inferência:** está na linha *"Consultar aprovada + PDF"* de §4, que concede aos quatro
papéis, cada um no próprio escopo. Quem recorta é `app.has_operation_access`, no **passo 2** de
`get_monthly_audit_report_data` — antes de a função dizer qualquer coisa sobre o objeto.

A RPC recusa, nesta ordem: ator · **escopo** · modelo · estado · snapshot. O passo do escopo usa a
**mesma frase** para o inexistente e para o alheio, e isso foi medido lado a lado.

**A trilha reusa `log_official_audit_report_export` (0035)**, e isso é deliberado: ela não tem
guarda de modelo, deriva o snapshot do próprio servidor e recusa código de integridade que não seja
hexadecimal. Um segundo registrador daria dois eventos para o mesmo fato.

**Todas as recusas destas fases foram medidas com retrato do banco antes e depois** — nas baterias
`weekly_audit_cutover`, `dashboard_matrix_weighting` e `export_dataset`. E a bateria da Fase 6 foi
**estendida** para cobrir a superfície nova: **13 tabelas e 32 RPCs**, e não uma bateria paralela.

---

## 12. Matriz — Auditoria Semanal/Mensal LEGADA (lacuna fechada em 02/08/2026)

**Esta seção nasceu de um defeito real.** Até 02/08/2026 esta matriz cobria catálogo, Gestão
Assistida, Auditoria Mensal, planos e painel — e **não tinha uma linha sequer sobre o modelo
legado**. Quando um clique de administrador criou uma avaliação em produção, não havia
documento contra o qual confrontar o comportamento. A regra existia só no código, desde as
migrations `0006` e `0031`.

### O que a regra SEMPRE foi, e ninguém tinha escrito

| Ação | ADMIN | REGIONAL | COORDENADOR | GC |
|---|---|---|---|---|
| Iniciar checklist legado (`start_evaluation`) | ✅¹ | ✅¹ | ✅¹ | ✅¹ |
| Responder itens | ✅¹ | ✅¹ | ✅¹ | ✅¹ |
| Enviar (`submit_evaluation`) | ✅¹ | ✅¹ | ✅¹ | ✅¹ |
| Validar (`validate_evaluation`) | ✅¹ | ✅¹ | ✅¹ | ❌ auto-validação |
| Consultar histórico | ✅ global | ✅ região | ✅ coordenação | ✅ seus parceiros |

¹ *A guarda é `app.has_operation_access(operation_id)` — **alcance da operação**, e nada mais.
Diferente da Gestão Assistida, o modelo legado **nunca** exigiu papel específico para iniciar.*

> **O contraste que gerava falso diagnóstico (registro histórico, válido até 22/08/2026):**
>
> | | Iniciar exigia | Consequência |
> |---|---|---|
> | **Legado** | `has_operation_access` | o **admin abria** checklist |
> | **Gestão Assistida** | `is_assisted_operator` (papel `channel_manager` **+** vínculo) | o **admin NÃO abria** ciclo |
>
> Os dois modelos conviviam de propósito, e confundi-los fazia um bloco vazio na tela do
> administrador parecer defeito de escopo.
>
> **SUPERSEDIDO em 22/08/2026 (migration 0054):** `app.is_assisted_operator` passou a devolver
> verdadeiro para o Administrador. O contraste deixou de existir — o admin abre ciclo e inicia
> auditoria mensal em qualquer parceiro. Ver **§13**.

### O estado a partir de 02/08/2026

**O modelo legado está FECHADO.** A migration `0052` estende o cutover às duas frequências e
remove a cláusula de escape: `start_evaluation` recusa **qualquer** abertura nova, para
**qualquer** papel, com

```
modelo legado encerrado em 02/08/2026: use a Gestao Assistida (semanal)
ou a Auditoria Mensal por criterios
```

Medido em produção: **4 recusas em 4 tentativas** — administrador e gerente de canal, semanal e
mensal.

**A consulta ao histórico permanece**, com o mesmo alcance da tabela acima. Desligar não é
apagar.

### Expurgo administrativo — permissão nova da 0052

| Ação | ADMIN | REGIONAL | COORDENADOR | GC | anon |
|---|---|---|---|---|---|
| `admin_purge_legacy_evaluations` | ✅ | ❌ | ❌ | ❌ | ❌ sem grant |

E o administrador **também é recusado** se houver qualquer avaliação fora de rascunho,
snapshot oficial, validação, diagnóstico, arquivo de evidência ou plano vinculado. **A
permissão não basta: o estado precisa autorizar.** Provado em homologação, onde a RPC recusou
por existirem 2 aprovadas.

### A lacuna que continua aberta

Se o modelo legado for algum dia **reaberto**, a pergunta *"quem deveria poder iniciar
checklist legado?"* volta — e ela **nunca foi decidida empresarialmente**, só herdada do
código. Não reabrir sem decidir. (A decisão de 22/08/2026 a responde **para o Administrador**,
que é superconjunto; para Regional, Coordenador e GC continua em aberto.)

---

## 13. Administrador como SUPERCONJUNTO dos papéis (22/08/2026 · migration 0054)

**Decisão do proprietário**, tomada em 22/08/2026 e registrada em
[Decisões Empresariais §12](../business/AAPEX-135-DECISOES-EMPRESARIAIS.md): *tudo que um Gerente
de Canal, um Coordenador ou um Gerente Regional pode fazer, o Administrador também pode.* Até então
as seções §3, §4 e §5 marcavam ❌¹ para o ADMIN na execução da Gestão Assistida, da Auditoria
Mensal e dos planos, amparadas na nota ¹ — *"regra de negócio ainda não declarada — não presumir"*.
A regra foi declarada.

### O que mudou no servidor

| Ponto | Antes | Depois (0054) |
|---|---|---|
| `app.is_assisted_operator(op)` | papel `channel_manager` **e** vínculo | `app.is_admin() and has_operation_access(op)` **ou** (GC **e** vínculo) |
| `open_assisted_cycle` · `save_assisted_entry` · `close_assisted_cycle` · `start_monthly_audit` | `if not app.has_role('channel_manager')` | `if not (app.is_admin() or app.has_role('channel_manager'))` |
| Frase de recusa (Regional/Coordenador) | *"apenas o gerente de canal responsavel executa …"* | *"apenas o gerente de canal responsavel **ou um administrador** executa …"* |
| `save_action_plan` ramo mensal | só o **autor** da auditoria | autor **ou** admin |
| `save_criterion_answer` · `submit_monthly_audit` | só o **autor** | autor **ou** admin; `submitted_by` registra quem enviou |
| `app.reserve_evidence_upload_legacy` · `app.remove_evidence_legacy` | só o **autor** | autor **ou** admin (reserva → upload → confirmação continuam exigindo o mesmo ator) |
| `validate_evaluation` | recusa o autor | recusa o autor **e quem enviou** (`submitted_by`) |
| `app.can_validate` (policy de escrita direta em `validations`) | só `coordinator` | `coordinator` **ou** admin; recusa autor e remetente |

### O que NÃO mudou

- **REGIONAL e COORDENADOR**: continuam consultando e validando, sem executar. Para eles a nota ¹
  segue valendo.
- **Anti-auto-validação**: ninguém valida a própria avaliação (autor **ou** remetente) nem o próprio
  plano (`created_by`). O admin está dentro da regra, não fora.
- **Escrita direta**: as onze tabelas novas continuam RPC-only, inclusive para o admin (§8.2).
- **Catálogo, cutover, expurgo, ponderação**: já eram admin-global; nada a estender.

### Como foi provado

Suíte PGlite com as 54 migrations: `assisted_management.integration.test.ts` (admin abre sem
vínculo, registra, cria plano e fecha ciclo aberto pelo GC; Coordenador/Regional seguem recusados),
`monthly_audit.integration.test.ts` (bloco *"ADMIN superconjunto (0054)"*: inicia, responde, anexa
e remove evidência, envia auditoria alheia e **não** a valida; como autor também não; auditoria
anterior à 0054 com `submitted_by` nulo continua validável), `authorization_surface.integration.test.ts`
(retrato do banco muda no caminho positivo do admin; Regional/Coordenador recebem a frase nova),
`action_plan_governance.integration.test.ts` (admin criador não valida o próprio plano) e os
espelhos de domínio `assisted/policy.test.ts`, `monthlyAudit/policy.test.ts`, `authz/policy.test.ts`.

> **Nenhuma asserção foi apagada em silêncio.** Os testes que afirmavam "admin recusado" foram
> invertidos com a razão escrita no próprio arquivo, como manda a convenção do projeto.

### Redação anterior de §3 (preservada)

> *A execução é do GC responsável pelo parceiro. Se a operação exigir que outro papel registre em
> nome do GC, isso é regra de negócio ainda não declarada — não presumir.* — **`app.is_admin()`
> NÃO é atalho aqui, e isso é testado.** Um administrador que tente abrir, registrar ou fechar
> recebe *"apenas o gerente de canal responsavel executa a Gestao Assistida"* — a mesma recusa que
> um coordenador ou um regional.

Essa leitura valeu de 01/08/2026 a 22/08/2026 e foi **o motivo** de o administrador ver o bloco da
Gestão Assistida vazio e os botões recusarem — comportamento que o proprietário classificou como
bloqueio indevido, e não como regra desejada.
