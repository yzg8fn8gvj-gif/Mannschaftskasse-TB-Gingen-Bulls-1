-- Mannschaftskasse TB Gingen Bulls I
-- In Supabase SQL Editor ausführen. Auth users zuerst im Dashboard anlegen, Rollen danach zuweisen.

create extension if not exists pgcrypto;
create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('team','admin'))
);
create table if not exists public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'TB Gingen Bulls I',
  created_at timestamptz not null default now()
);
create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.penalties (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kind text not null check (kind in ('money','goods')),
  amount numeric(10,2),
  goods_label text,
  created_at timestamptz not null default now(),
  check ((kind='money' and amount is not null and amount >= 0) or (kind='goods' and goods_label is not null))
);
create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id),
  penalty_id uuid references public.penalties(id),
  description text not null,
  penalty_type text not null check (penalty_type in ('money','goods')),
  amount numeric(10,2),
  goods_label text,
  status text not null default 'open' check (status in ('open','done')),
  created_at timestamptz not null default now()
);
create table if not exists public.ledger (
  id uuid primary key default gen_random_uuid(),
  description text not null,
  amount numeric(10,2) not null,
  created_at timestamptz not null default now()
);

insert into public.teams(name) select 'TB Gingen Bulls I'
where not exists (select 1 from public.teams);

alter table public.user_roles enable row level security;
alter table public.teams enable row level security;
alter table public.members enable row level security;
alter table public.penalties enable row level security;
alter table public.assignments enable row level security;
alter table public.ledger enable row level security;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.user_roles where user_id=auth.uid() and role='admin'); $$;

-- Alle angemeldeten Team-Mitglieder dürfen lesen, nur Admins schreiben.
drop policy if exists "roles own read" on public.user_roles;
create policy "roles own read" on public.user_roles for select to authenticated using (user_id=auth.uid());
do $$ declare t text; begin
 foreach t in array array['teams','members','penalties','assignments','ledger'] loop
  execute format('drop policy if exists "authenticated read %1$s" on public.%1$I',t);
  execute format('create policy "authenticated read %1$s" on public.%1$I for select to authenticated using (exists(select 1 from public.user_roles where user_id=auth.uid()))',t);
  execute format('drop policy if exists "admins insert %1$s" on public.%1$I',t);
  execute format('create policy "admins insert %1$s" on public.%1$I for insert to authenticated with check (public.is_admin())',t);
  execute format('drop policy if exists "admins update %1$s" on public.%1$I',t);
  execute format('create policy "admins update %1$s" on public.%1$I for update to authenticated using (public.is_admin()) with check (public.is_admin())',t);
  execute format('drop policy if exists "admins delete %1$s" on public.%1$I',t);
  execute format('create policy "admins delete %1$s" on public.%1$I for delete to authenticated using (public.is_admin())',t);
 end loop;
end $$;

-- Beispiel-Strafenkatalog (einmalig)
insert into public.penalties(name,kind,amount) values
 ('Bogey gestellt','money',1.00),
 ('Trikot vergessen','money',2.00),
 ('Darts vergessen','money',2.00),
 ('Fluchen am Board','money',1.00),
 ('D1 nicht mit dem ersten Dart gecheckt','money',0.50)
on conflict do nothing;
insert into public.penalties(name,kind,goods_label) values ('Mäxle','goods','1 Kasten Bier')
on conflict do nothing;
