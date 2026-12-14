-- Kanban TXM — esquema do banco no Supabase
-- Rode este arquivo inteiro uma vez em: Supabase → SQL Editor → New query → Run.
-- ANTES de rodar, troque o e-mail na última seção ("Dono do quadro") pelo e-mail do dono.

-- ---------------------------------------------------------------------------
-- Tabelas
-- ---------------------------------------------------------------------------

-- Todos os dados do quadro ficam numa tabela só, separados por coleção:
-- cards (tarefas), members (cadastros de quem tem acesso), guests (participantes
-- cadastrados por administradores), roles (dono e administradores),
-- project (informações do projeto) e log (atividades).
create table if not exists public.docs (
  col text not null,
  id text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (col, id)
);

-- Configurações fixas do quadro (e-mail do dono).
create table if not exists public.settings (
  key text primary key,
  value text not null
);

-- ---------------------------------------------------------------------------
-- Funções de permissão (executam com privilégio do banco para poder consultar as tabelas)
-- ---------------------------------------------------------------------------

create or replace function public.my_email() returns text
language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email', ''))
$$;

create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.settings
    where key = 'owner_email' and lower(value) = public.my_email() and public.my_email() <> ''
  )
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_owner() or exists (
    select 1 from public.docs
    where col = 'roles' and id = 'main'
      and (data -> 'admins') ? (auth.uid())::text
  )
$$;

-- Participante = dono, quem já tem cadastro próprio, ou quem foi cadastrado
-- por um administrador com o mesmo e-mail da conta.
create or replace function public.is_participant() returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (
    public.is_owner()
    or exists (select 1 from public.docs where col = 'members' and id = (auth.uid())::text)
    or exists (select 1 from public.docs where col = 'guests' and lower(data ->> 'email') = public.my_email())
  )
$$;

-- Usada pela página para saber se a conta logada tem acesso.
create or replace function public.whoami() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'participant', public.is_participant(),
    'owner', public.is_owner(),
    'admin', public.is_admin()
  )
$$;

grant execute on function public.my_email, public.is_owner, public.is_admin, public.is_participant, public.whoami to authenticated;

-- ---------------------------------------------------------------------------
-- Regras de acesso (Row Level Security)
-- ---------------------------------------------------------------------------

grant select, insert, update, delete on public.docs to authenticated;
grant select on public.settings to authenticated;

alter table public.docs enable row level security;
alter table public.settings enable row level security;

drop policy if exists "ler quadro" on public.docs;
create policy "ler quadro" on public.docs for select to authenticated
  using (public.is_participant());

drop policy if exists "ler settings" on public.settings;
create policy "ler settings" on public.settings for select to authenticated
  using (true);

-- Gravar (inserir e alterar) por coleção
drop policy if exists "inserir" on public.docs;
create policy "inserir" on public.docs for insert to authenticated
  with check (
    case col
      when 'roles'   then public.is_owner()
      when 'members' then id = (auth.uid())::text
                          and lower(data ->> 'email') = public.my_email()
                          and public.is_participant()
      when 'guests'  then public.is_admin()
      when 'project' then public.is_admin()
      when 'cards'   then public.is_participant()
      when 'log'     then public.is_participant() and data ->> 'by' = (auth.uid())::text
      else false
    end
  );

drop policy if exists "alterar" on public.docs;
create policy "alterar" on public.docs for update to authenticated
  using (
    case col
      when 'roles'   then public.is_owner()
      when 'members' then id = (auth.uid())::text
      when 'guests'  then public.is_admin()
      when 'project' then public.is_admin()
      when 'cards'   then public.is_participant()
      else false
    end
  )
  with check (
    case col
      when 'members' then lower(data ->> 'email') = public.my_email()
      else true
    end
  );

-- Apagar: dono remove cadastros; administradores removem participantes cadastrados;
-- tarefas só por administradores ou por quem criou; quem se cadastra pode apagar o
-- cadastro provisório feito com o próprio e-mail (unificação).
drop policy if exists "apagar" on public.docs;
create policy "apagar" on public.docs for delete to authenticated
  using (
    case col
      when 'members' then public.is_owner() or id = (auth.uid())::text
      when 'guests'  then public.is_admin() or lower(data ->> 'email') = public.my_email()
      when 'cards'   then public.is_admin() or data ->> 'createdBy' = (auth.uid())::text
      when 'project' then public.is_admin()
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
-- Anexos (bucket privado; os arquivos só abrem para participantes)
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit)
values ('anexos', 'anexos', false, 52428800)
on conflict (id) do nothing;

drop policy if exists "anexos ler" on storage.objects;
create policy "anexos ler" on storage.objects for select to authenticated
  using (bucket_id = 'anexos' and public.is_participant());

drop policy if exists "anexos enviar" on storage.objects;
create policy "anexos enviar" on storage.objects for insert to authenticated
  with check (bucket_id = 'anexos' and public.is_participant());

drop policy if exists "anexos apagar" on storage.objects;
create policy "anexos apagar" on storage.objects for delete to authenticated
  using (bucket_id = 'anexos' and (public.is_admin() or owner_id = (auth.uid())::text));

-- ---------------------------------------------------------------------------
-- Dono do quadro — TROQUE o e-mail abaixo antes de rodar
-- ---------------------------------------------------------------------------

insert into public.settings (key, value) values ('owner_email', 'seu-email@exemplo.com')
on conflict (key) do update set value = excluded.value;
