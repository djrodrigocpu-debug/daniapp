-- ---------------------------------------------------------------------------
-- AAPEX 1.3.5 — Migration 0054: o Administrador é SUPERCONJUNTO dos papéis
-- ---------------------------------------------------------------------------
-- DECISÃO DO PROPRIETÁRIO (22/08/2026). Tudo que um Gerente de Canal, um
-- Coordenador ou um Gerente Regional pode executar, o Administrador também
-- pode: abrir, registrar e fechar o ciclo da Gestão Assistida; criar,
-- responder, anexar evidência e enviar a Auditoria Mensal; criar e atualizar
-- planos de ação em qualquer origem.
--
-- O QUE ESTAVA BLOQUEANDO O ADMIN, medido no catálogo das migrations 0001–0053:
--
--   (a) `app.is_assisted_operator` (0039) exigia papel `channel_manager` E
--       vínculo com a operação — `app.is_admin()` "deliberadamente não era
--       atalho", conforme a Matriz de Permissões §3 nota ¹, que declarava a
--       regra "ainda não decidida". Agora está decidida.
--   (b) `open_assisted_cycle`, `save_assisted_entry`, `close_assisted_cycle`
--       (0041) e `start_monthly_audit` (0044) repetiam, em linha, a exigência
--       de papel `channel_manager` ANTES de consultar `is_assisted_operator`.
--   (c) `save_action_plan` (0043) recusava o plano da Gestão Assistida por
--       `is_assisted_operator` e o plano da Auditoria Mensal por AUTORIA.
--   (d) `save_criterion_answer` e `submit_monthly_audit` (0044) recusavam por
--       AUTORIA: "apenas o autor da auditoria ...".
--   (e) `app.reserve_evidence_upload_legacy` e `app.remove_evidence_legacy`
--       (corpos da 0044, movidos pela 0046) recusavam por AUTORIA.
--   (f) `app.can_validate` (0002) só reconhecia `coordinator` — a escrita
--       direta em `validations` recusava o admin, embora `validate_evaluation`
--       já o aceitasse.
--
-- O QUE NÃO MUDA: a anti-auto-validação. Ninguém valida a própria avaliação e
-- ninguém valida o próprio plano — inclusive o Administrador. E esta migration
-- FECHA a única brecha que a decisão abriria: um administrador que ENVIE uma
-- auditoria aberta por outro (autor ≠ admin) poderia, em seguida, aprová-la,
-- porque a segregação olhava só o autor. `evaluations.submitted_by` passa a
-- registrar quem enviou, e `validate_evaluation` recusa também quem enviou.
--
-- REGIONAL e COORDENADOR NÃO MUDAM. A decisão de 22/08/2026 é sobre o
-- Administrador; para os outros dois papéis a regra da nota ¹ continua "não
-- declarada — não presumir".
--
-- TÉCNICA. As funções de 0041/0043/0044 são alteradas por PATCH TEXTUAL sobre o
-- corpo VIGENTE (`pg_get_functiondef`), nunca por cópia do arquivo antigo: é a
-- lição da 0044 (copiar corpo perdeu, em silêncio, uma guarda da 0027). Cada
-- trecho substituído precisa ocorrer EXATAMENTE UMA vez; se ocorrer zero ou
-- duas, a migration falha alto em vez de produzir função errada.
--
-- ADITIVA: uma coluna anulável nova, nenhuma linha reescrita, nenhuma tabela,
-- tipo, gatilho, policy ou índice novo. Aplicada primeiro em PGlite (suíte),
-- como todas as anteriores.
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- 0. Utilitário de patch textual, descartado ao final
-- ---------------------------------------------------------------------------
create or replace function app.admin_superset_patch_0054(
  p_fn   regprocedure,
  p_from text[],
  p_to   text[]
) returns void
  language plpgsql as $$
declare
  v_def text;
  v_i   int;
  v_n   int;
begin
  select pg_get_functiondef(p_fn) into v_def;
  if v_def is null then
    raise exception '0054: funcao % nao encontrada', p_fn;
  end if;
  if coalesce(array_length(p_from, 1), 0) <> coalesce(array_length(p_to, 1), 0)
     or coalesce(array_length(p_from, 1), 0) = 0 then
    raise exception '0054: pares de substituicao invalidos para %', p_fn;
  end if;
  for v_i in 1 .. array_length(p_from, 1) loop
    v_n := (length(v_def) - length(replace(v_def, p_from[v_i], ''))) / length(p_from[v_i]);
    if v_n <> 1 then
      raise exception '0054: em % esperava exatamente 1 ocorrencia de [%], encontrou %',
        p_fn, p_from[v_i], v_n;
    end if;
    v_def := replace(v_def, p_from[v_i], p_to[v_i]);
  end loop;
  execute v_def;
end $$;

-- ---------------------------------------------------------------------------
-- 1. `app.is_assisted_operator` — o admin passa a ser operador em toda
--    operação que alcança
-- ---------------------------------------------------------------------------
-- Mesma assinatura, mesmos chamadores (0040, 0041, 0043, 0044). O ramo do GC é
-- preservado palavra por palavra; o que entra é o primeiro disjunto.
-- `app.has_operation_access` para o admin é "a operação existe" — inexistente
-- continua devolvendo falso.
create or replace function app.is_assisted_operator(p_operation_id uuid) returns boolean
  language sql stable security definer set search_path = public, app as $$
  select auth.uid() is not null
     and p_operation_id is not null
     and (
       (app.is_admin() and app.has_operation_access(p_operation_id))
       or (
         app.has_role('channel_manager')
         and (
           exists (
             select 1 from public.operation_assignments a
              where a.operation_id = p_operation_id
                and a.user_id = auth.uid()
                and a.active
                and (a.valid_to is null or a.valid_to > now())
           )
           or exists (
             select 1 from public.operations o
              where o.id = p_operation_id and o.channel_manager_user_id = auth.uid()
           )
         )
       )
     )
$$;

comment on function app.is_assisted_operator(uuid) is
  'Quem EXECUTA Gestao Assistida e Auditoria Mensal nesta operacao: o Gerente de Canal vinculado OU o Administrador (superconjunto, decisao de 22/08/2026 — 0054). Regional e Coordenador continuam consultando.';

revoke all on function app.is_assisted_operator(uuid) from public, anon;
grant execute on function app.is_assisted_operator(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Gestão Assistida — os três checks inline de papel (0041)
-- ---------------------------------------------------------------------------
-- A mensagem também muda, porque passaria a ser falsa: ela é o que o
-- Coordenador e o Regional continuam recebendo.
select app.admin_superset_patch_0054(
  'public.open_assisted_cycle(uuid, date)'::regprocedure,
  array[
    $n$if not app.has_role('channel_manager') then$n$,
    $n$'apenas o gerente de canal responsavel executa a Gestao Assistida'$n$
  ],
  array[
    $n$if not (app.is_admin() or app.has_role('channel_manager')) then$n$,
    $n$'apenas o gerente de canal responsavel ou um administrador executa a Gestao Assistida'$n$
  ]
);

select app.admin_superset_patch_0054(
  'public.save_assisted_entry(uuid, jsonb)'::regprocedure,
  array[
    $n$if not app.has_role('channel_manager') then$n$,
    $n$'apenas o gerente de canal responsavel executa a Gestao Assistida'$n$
  ],
  array[
    $n$if not (app.is_admin() or app.has_role('channel_manager')) then$n$,
    $n$'apenas o gerente de canal responsavel ou um administrador executa a Gestao Assistida'$n$
  ]
);

select app.admin_superset_patch_0054(
  'public.close_assisted_cycle(uuid)'::regprocedure,
  array[
    $n$if not app.has_role('channel_manager') then$n$,
    $n$'apenas o gerente de canal responsavel executa a Gestao Assistida'$n$
  ],
  array[
    $n$if not (app.is_admin() or app.has_role('channel_manager')) then$n$,
    $n$'apenas o gerente de canal responsavel ou um administrador executa a Gestao Assistida'$n$
  ]
);

-- ---------------------------------------------------------------------------
-- 3. Planos de ação — as duas origens novas em `save_action_plan` (0043)
-- ---------------------------------------------------------------------------
-- Ramo ASSISTIDO: a condição já é `is_assisted_operator`, que agora aceita o
-- admin; só a mensagem precisa deixar de mentir.
-- Ramo MENSAL: a guarda era por AUTORIA da auditoria. O admin passa a registrar
-- plano de não conformidade em auditoria de outro autor.
select app.admin_superset_patch_0054(
  'public.save_action_plan(jsonb)'::regprocedure,
  array[
    $n$'apenas o gerente de canal responsavel registra plano da Gestao Assistida'$n$,
    $n$where e.id = v_eval and e.author_user_id = auth.uid()$n$,
    $n$'apenas o autor da auditoria registra plano de nao conformidade'$n$
  ],
  array[
    $n$'apenas o gerente de canal responsavel ou um administrador registra plano da Gestao Assistida'$n$,
    $n$where e.id = v_eval and (e.author_user_id = auth.uid() or app.is_admin())$n$,
    $n$'apenas o autor da auditoria ou um administrador registra plano de nao conformidade'$n$
  ]
);

-- ---------------------------------------------------------------------------
-- 4. Auditoria Mensal — papel na criação, AUTORIA nas respostas e no envio (0044)
-- ---------------------------------------------------------------------------
select app.admin_superset_patch_0054(
  'public.start_monthly_audit(uuid, text)'::regprocedure,
  array[
    $n$if not app.has_role('channel_manager') then$n$,
    $n$'apenas o gerente de canal responsavel executa a Auditoria Mensal'$n$
  ],
  array[
    $n$if not (app.is_admin() or app.has_role('channel_manager')) then$n$,
    $n$'apenas o gerente de canal responsavel ou um administrador executa a Auditoria Mensal'$n$
  ]
);

select app.admin_superset_patch_0054(
  'public.save_criterion_answer(uuid, jsonb)'::regprocedure,
  array[
    $n$if v_author is distinct from v_uid then$n$,
    $n$'apenas o autor da auditoria responde aos criterios'$n$
  ],
  array[
    $n$if v_author is distinct from v_uid and not app.is_admin() then$n$,
    $n$'apenas o autor da auditoria ou um administrador responde aos criterios'$n$
  ]
);

-- ---------------------------------------------------------------------------
-- 5. Quem ENVIOU fica registrado — e não valida
-- ---------------------------------------------------------------------------
-- Antes da 0054 autor e remetente eram sempre a mesma pessoa, e a segregação
-- podia olhar só `author_user_id`. Com o admin enviando auditoria aberta por
-- outro, as duas pessoas podem diferir; a coluna guarda a segunda.
--
-- Coluna ANULÁVEL, sem default, sem backfill: o histórico enviado antes desta
-- migration fica nulo, e nulo não participa de nenhuma recusa. O DTO dos
-- snapshots (`app.evaluation_dto`) serializa a VIEW `ui_evaluations`, cuja
-- lista de colunas foi congelada na criação — o payload assinado não ganha
-- chave nova e os códigos de integridade históricos não mudam.
alter table public.evaluations
  add column if not exists submitted_by uuid references public.users(id);

comment on column public.evaluations.submitted_by is
  'Quem executou o envio (submit). Pode diferir de author_user_id desde a 0054 (admin envia em nome do autor). Participa da anti-auto-validacao em validate_evaluation.';

select app.admin_superset_patch_0054(
  'public.submit_monthly_audit(uuid)'::regprocedure,
  array[
    $n$if v_author is distinct from v_uid then$n$,
    $n$'apenas o autor da auditoria pode envia-la'$n$,
    $n$status = 'submitted', submitted_at = now(), score = app.monthly_audit_score(p_evaluation_id)$n$
  ],
  array[
    $n$if v_author is distinct from v_uid and not app.is_admin() then$n$,
    $n$'apenas o autor da auditoria ou um administrador pode envia-la'$n$,
    $n$status = 'submitted', submitted_at = now(), submitted_by = v_uid, score = app.monthly_audit_score(p_evaluation_id)$n$
  ]
);

-- `validate_evaluation` (0044 é a definição vigente): a recusa de
-- auto-validação passa a alcançar quem enviou. A mensagem é a mesma — "a
-- propria avaliacao" é a que a pessoa produziu, seja abrindo, seja enviando.
select app.admin_superset_patch_0054(
  'public.validate_evaluation(uuid, text, text)'::regprocedure,
  array[
    $n$if coalesce(v_author = v_uid, false) then$n$
  ],
  array[
    $n$if coalesce(v_author = v_uid, false) or exists (select 1 from public.evaluations x where x.id = p_evaluation_id and x.submitted_by = v_uid) then$n$
  ]
);

-- ---------------------------------------------------------------------------
-- 6. Evidências — os corpos legados movidos pela 0046
-- ---------------------------------------------------------------------------
-- Os wrappers públicos (`reserve_evidence_upload`, `remove_evidence`) ficam
-- como estão: eles decidem ESCOPO (O-18). A AUTORIA mora nos corpos
-- `app.*_legacy`, e é lá que o admin entra.
--
-- Reservar: o admin reserva em nome próprio (a reserva é dele, o upload é dele,
-- a confirmação é dele — `confirm_evidence_upload` e a policy do Storage
-- continuam exigindo o MESMO ator nos três passos).
select app.admin_superset_patch_0054(
  'app.reserve_evidence_upload_legacy(uuid, text, jsonb)'::regprocedure,
  array[
    $n$if v_author <> auth.uid() or not app.has_operation_access(v_op) then$n$
  ],
  array[
    $n$if (v_author <> auth.uid() and not app.is_admin()) or not app.has_operation_access(v_op) then$n$
  ]
);

-- Remover: o admin remove evidência de qualquer autor, na mesma janela de
-- estado (rascunho/devolvida) — a janela não é de papel e não muda.
--
-- Os três trechos são de UMA linha cada, de propósito: os arquivos das
-- migrations anteriores vivem em CRLF no working tree (autocrlf), e os corpos
-- `app.*_legacy` carregam esse fim de linha; um trecho multilinha casaria num
-- ambiente e falharia no outro.
select app.admin_superset_patch_0054(
  'app.remove_evidence_legacy(uuid, uuid)'::regprocedure,
  array[
    $n$       v_autor       = v_uid$n$,
    $n$       and v_autor_ev = v_uid$n$,
    $n$delete from public.evidence_files where id = p_evidence_id and author_user_id = v_uid;$n$
  ],
  array[
    $n$       (app.is_admin() or v_autor = v_uid)$n$,
    $n$       and (app.is_admin() or v_autor_ev = v_uid)$n$,
    $n$delete from public.evidence_files where id = p_evidence_id and (author_user_id = v_uid or app.is_admin());$n$
  ]
);

-- ---------------------------------------------------------------------------
-- 7. `app.can_validate` — coerência com `validate_evaluation`
-- ---------------------------------------------------------------------------
-- A RPC de validação aceita admin desde a 0006/0031; a função de policy da
-- 0002, usada na escrita direta em `validations`, só reconhecia `coordinator`.
-- O admin entra; o REGIONAL fica como estava (fora do escopo desta decisão).
-- A anti-auto-validação (`author_user_id <> auth.uid()`) é preservada e ganha
-- o remetente.
create or replace function app.can_validate(eval_id uuid) returns boolean
  language sql stable security definer set search_path = public, app as $$
  select exists (
    select 1 from public.evaluations e
    where e.id = eval_id
      and e.author_user_id <> auth.uid()
      and (e.submitted_by is null or e.submitted_by <> auth.uid())
      and (app.is_admin() or app.has_role('coordinator'))
      and app.has_operation_access(e.operation_id)
  )
$$;

revoke all on function app.can_validate(uuid) from public, anon;
grant execute on function app.can_validate(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 8. Descarte do utilitário e grants das funções reescritas
-- ---------------------------------------------------------------------------
drop function app.admin_superset_patch_0054(regprocedure, text[], text[]);

-- `create or replace` via `execute` preserva os privilégios existentes; os
-- grants abaixo são REAFIRMADOS para que o arquivo se leia sozinho, no mesmo
-- padrão da 0046.
revoke all on function public.open_assisted_cycle(uuid, date)      from public, anon;
revoke all on function public.save_assisted_entry(uuid, jsonb)     from public, anon;
revoke all on function public.close_assisted_cycle(uuid)           from public, anon;
revoke all on function public.save_action_plan(jsonb)              from public, anon;
revoke all on function public.start_monthly_audit(uuid, text)      from public, anon;
revoke all on function public.save_criterion_answer(uuid, jsonb)   from public, anon;
revoke all on function public.submit_monthly_audit(uuid)           from public, anon;
revoke all on function public.validate_evaluation(uuid, text, text) from public, anon;
revoke all on function app.reserve_evidence_upload_legacy(uuid, text, jsonb)
  from public, anon, authenticated;
revoke all on function app.remove_evidence_legacy(uuid, uuid)
  from public, anon, authenticated;

grant execute on function public.open_assisted_cycle(uuid, date)      to authenticated;
grant execute on function public.save_assisted_entry(uuid, jsonb)     to authenticated;
grant execute on function public.close_assisted_cycle(uuid)           to authenticated;
grant execute on function public.save_action_plan(jsonb)              to authenticated;
grant execute on function public.start_monthly_audit(uuid, text)      to authenticated;
grant execute on function public.save_criterion_answer(uuid, jsonb)   to authenticated;
grant execute on function public.submit_monthly_audit(uuid)           to authenticated;
grant execute on function public.validate_evaluation(uuid, text, text) to authenticated;
