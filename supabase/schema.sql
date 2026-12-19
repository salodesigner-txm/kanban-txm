-- Kanban TXM — esquema do banco no Supabase (vários projetos)
-- Rode este arquivo inteiro uma vez em: Supabase → SQL Editor → New query → Run.
-- ANTES de rodar, troque o e-mail na última seção ("Dono do quadro") pelo e-mail do dono.
--
-- Papéis:
--   Dono         — definido pelo e-mail abaixo. Tudo, inclusive nomear gestores.
--   Gestor       — vê todos os projetos, cria projetos e administra qualquer projeto.
--   Admin        — por projeto: edita o projeto e cadastra/retira pessoas dele.
--   Participante — por projeto: vê e edita as tarefas do projeto.

-- ---------------------------------------------------------------------------
-- Tabelas
-- ---------------------------------------------------------------------------

-- Dados do quadro, separados por coleção (col) e por projeto (pid):
--   projects  (pid = '')        informações de cada projeto; id = id do projeto
--   access    (pid = projeto)   quem participa de cada projeto; id = <projeto>:<e-mail>
--   gestores  (pid = '')        e-mails com papel de gestor; id = e-mail
--   members   (pid = '')        cadastro de cada conta (nome, e-mail, WhatsApp); id = id da conta
--   cards     (pid = projeto)   tarefas
--   log       (pid = projeto)   atividades
create table if not exists public.docs (
  col text not null,
  id text not null,
  pid text not null default '',
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (col, id)
);
create index if not exists docs_pid on public.docs (col, pid);

create table if not exists public.settings (
  key text primary key,
  value text not null
);

-- ---------------------------------------------------------------------------
-- Funções de permissão
-- ---------------------------------------------------------------------------

create or replace function public.my_email() returns text
language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email', ''))
$$;

create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select public.my_email() <> '' and exists (
    select 1 from public.settings where key = 'owner_email' and lower(value) = public.my_email()
  )
$$;

create or replace function public.is_gestor() returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_owner() or (public.my_email() <> '' and exists (
    select 1 from public.docs where col = 'gestores' and id = public.my_email()
  ))
$$;

-- Papel da conta logada num projeto: 'admin', 'member' ou null.
create or replace function public.proj_role(p text) returns text
language sql stable security definer set search_path = public as $$
  select data ->> 'role' from public.docs
  where col = 'access' and pid = p and id = p || ':' || public.my_email()
  limit 1
$$;

create or replace function public.can_view(p text) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_gestor() or public.proj_role(p) is not null
$$;

create or replace function public.can_admin(p text) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_gestor() or public.proj_role(p) = 'admin'
$$;

-- Participa de pelo menos um projeto (ou é gestor).
create or replace function public.has_any_access() returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_gestor() or (public.my_email() <> '' and exists (
    select 1 from public.docs where col = 'access' and split_part(id, ':', 2) = public.my_email()
  ))
$$;

-- Pode ver os dados de contato de uma pessoa: ela mesma; gestores veem todos;
-- os demais veem quem divide algum projeto com eles.
create or replace function public.shares_project(em text) returns boolean
language sql stable security definer set search_path = public as $$
  select lower(coalesce(em, '')) = public.my_email() or public.is_gestor() or exists (
    select 1 from public.docs a join public.docs b on a.pid = b.pid
    where a.col = 'access' and b.col = 'access'
      and split_part(a.id, ':', 2) = public.my_email()
      and split_part(b.id, ':', 2) = lower(em)
  )
$$;

-- Convite: só e-mails convidados (dono, gestores ou pessoas incluídas num projeto)
-- recebem código de acesso. Pode ser chamada antes do login.
create or replace function public.is_invited(em text) returns boolean
language sql stable security definer set search_path = public as $$
  select lower(coalesce(em, '')) <> '' and (
    exists (select 1 from public.settings where key = 'owner_email' and lower(value) = lower(em))
    or exists (select 1 from public.docs where col = 'gestores' and id = lower(em))
    or exists (select 1 from public.docs where col = 'access' and split_part(id, ':', 2) = lower(em))
  )
$$;
grant execute on function public.is_invited(text) to anon, authenticated;

create or replace function public.whoami() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'email', public.my_email(),
    'owner', public.is_owner(),
    'gestor', public.is_gestor(),
    'access', public.has_any_access()
  )
$$;

grant execute on function public.my_email(), public.is_owner(), public.is_gestor(), public.proj_role(text),
  public.can_view(text), public.can_admin(text), public.has_any_access(), public.shares_project(text),
  public.whoami() to authenticated;

-- ---------------------------------------------------------------------------
-- Regras de acesso (Row Level Security)
-- ---------------------------------------------------------------------------

grant select, insert, update, delete on public.docs to authenticated;
grant select on public.settings to authenticated;

alter table public.docs enable row level security;
alter table public.settings enable row level security;

drop policy if exists "ler settings" on public.settings;
create policy "ler settings" on public.settings for select to authenticated using (true);

drop policy if exists "ler" on public.docs;
create policy "ler" on public.docs for select to authenticated using (
  case col
    when 'projects' then public.can_view(id)
    when 'access'   then public.can_view(pid) or split_part(id, ':', 2) = public.my_email()
    when 'gestores' then public.has_any_access()
    when 'members'  then id = (auth.uid())::text or public.shares_project(data ->> 'email')
    when 'cards'    then public.can_view(pid)
    when 'log'      then public.can_view(pid)
    else false
  end
);

drop policy if exists "inserir" on public.docs;
create policy "inserir" on public.docs for insert to authenticated with check (
  case col
    when 'projects' then pid = '' and public.is_gestor()
    when 'access'   then pid <> '' and id = pid || ':' || lower(data ->> 'email')
                         and data ->> 'role' in ('admin', 'member') and public.can_admin(pid)
    when 'gestores' then pid = '' and public.is_owner() and id = lower(data ->> 'email')
    when 'members'  then pid = '' and id = (auth.uid())::text
                         and lower(data ->> 'email') = public.my_email() and public.has_any_access()
    when 'cards'    then pid <> '' and public.can_view(pid)
    when 'log'      then pid <> '' and public.can_view(pid) and data ->> 'by' = (auth.uid())::text
    else false
  end
);

drop policy if exists "alterar" on public.docs;
create policy "alterar" on public.docs for update to authenticated
using (
  case col
    when 'projects' then public.can_admin(id)
    when 'access'   then public.can_admin(pid)
    when 'gestores' then public.is_owner()
    when 'members'  then id = (auth.uid())::text
    when 'cards'    then public.can_view(pid)
    else false
  end
)
with check (
  case col
    when 'projects' then pid = '' and public.can_admin(id)
    when 'access'   then id = pid || ':' || lower(data ->> 'email')
                         and data ->> 'role' in ('admin', 'member') and public.can_admin(pid)
    when 'gestores' then id = lower(data ->> 'email')
    when 'members'  then lower(data ->> 'email') = public.my_email()
    when 'cards'    then public.can_view(pid)
    else false
  end
);

drop policy if exists "apagar" on public.docs;
create policy "apagar" on public.docs for delete to authenticated using (
  case col
    when 'projects' then public.is_gestor()
    when 'access'   then public.can_admin(pid)
    when 'gestores' then public.is_owner()
    when 'members'  then id = (auth.uid())::text or public.is_owner()
    when 'cards'    then public.can_admin(pid) or data ->> 'createdBy' = (auth.uid())::text
    when 'log'      then public.is_gestor()
    else false
  end
);

-- ---------------------------------------------------------------------------
-- Tempo real
-- ---------------------------------------------------------------------------

alter table public.docs replica identity full;
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'docs') then
    alter publication supabase_realtime add table public.docs;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Anexos: bucket privado, arquivos em <projeto>/<conta>/<arquivo>
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit)
values ('anexos', 'anexos', false, 52428800)
on conflict (id) do nothing;

drop policy if exists "anexos ler" on storage.objects;
create policy "anexos ler" on storage.objects for select to authenticated
  using (bucket_id = 'anexos' and public.can_view(split_part(name, '/', 1)));

drop policy if exists "anexos enviar" on storage.objects;
create policy "anexos enviar" on storage.objects for insert to authenticated
  with check (bucket_id = 'anexos' and public.can_view(split_part(name, '/', 1))
              and split_part(name, '/', 2) = (auth.uid())::text);

drop policy if exists "anexos apagar" on storage.objects;
create policy "anexos apagar" on storage.objects for delete to authenticated
  using (bucket_id = 'anexos' and (public.can_admin(split_part(name, '/', 1)) or split_part(name, '/', 2) = (auth.uid())::text));

-- ---------------------------------------------------------------------------
-- Dono do quadro — TROQUE o e-mail abaixo antes de rodar
-- ---------------------------------------------------------------------------

insert into public.settings (key, value) values ('owner_email', 'seu-email@exemplo.com')
on conflict (key) do update set value = excluded.value;
