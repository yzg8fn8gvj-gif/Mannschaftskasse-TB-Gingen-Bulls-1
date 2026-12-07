-- Public read / code-protected admin writes for TB Gingen Bulls I
create extension if not exists pgcrypto;
create table if not exists public.admin_config (id boolean primary key default true check(id), code_hash text not null);
create table if not exists public.admin_sessions (token_hash text primary key, expires_at timestamptz not null);
create table if not exists public.teams (id uuid primary key default gen_random_uuid(), name text not null default 'TB Gingen Bulls I', created_at timestamptz not null default now());
create table if not exists public.members (id uuid primary key default gen_random_uuid(), name text not null, created_at timestamptz not null default now());
create table if not exists public.penalties (id uuid primary key default gen_random_uuid(), name text not null, kind text not null check(kind in ('money','goods')), amount numeric(10,2), goods_label text, created_at timestamptz not null default now(), check ((kind='money' and amount is not null and amount>=0) or (kind='goods' and goods_label is not null)));
create table if not exists public.assignments (id uuid primary key default gen_random_uuid(), member_id uuid not null references public.members(id), penalty_id uuid references public.penalties(id), description text not null, penalty_type text not null check(penalty_type in ('money','goods')), amount numeric(10,2), goods_label text, status text not null default 'open' check(status in ('open','done')), created_at timestamptz not null default now());
create table if not exists public.ledger (id uuid primary key default gen_random_uuid(), description text not null, amount numeric(10,2) not null, created_at timestamptz not null default now());
insert into public.teams(name) select 'TB Gingen Bulls I' where not exists(select 1 from public.teams);
alter table public.admin_config enable row level security;
alter table public.admin_sessions enable row level security;
revoke all on public.admin_config, public.admin_sessions from anon, authenticated;
alter table public.teams enable row level security;
alter table public.members enable row level security;
alter table public.penalties enable row level security;
alter table public.assignments enable row level security;
alter table public.ledger enable row level security;
grant select on public.teams, public.members, public.penalties, public.assignments, public.ledger to anon, authenticated;
revoke insert, update, delete on public.teams, public.members, public.penalties, public.assignments, public.ledger from anon, authenticated;
do $policies$ declare t text; p record; begin
 foreach t in array array['teams','members','penalties','assignments','ledger'] loop
  for p in select policyname from pg_policies where schemaname='public' and tablename=t loop
   execute format('drop policy %I on public.%I',p.policyname,t);
  end loop;
  execute format('drop policy if exists "public read %1$s" on public.%1$I',t);
  execute format('create policy "public read %1$s" on public.%1$I for select to anon, authenticated using (true)',t);
  execute format('drop policy if exists "no direct writes %1$s" on public.%1$I',t);
  execute format('create policy "no direct writes %1$s" on public.%1$I for all to anon, authenticated using (false) with check (false)',t);
 end loop;
end $policies$;
create or replace function public.admin_login(p_code text) returns text
language plpgsql security definer set search_path=public, extensions as $$
declare h text; tok text;
begin
 select code_hash into h from public.admin_config where id=true;
 if h is null or crypt(p_code,h)<>h then raise exception 'Ungültiger Admin-Code'; end if;
 tok:=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','');
 insert into public.admin_sessions(token_hash,expires_at) values (encode(digest(tok,'sha256'),'hex'),now()+interval '8 hours');
 return tok;
end $$;
create or replace function public.admin_action(p_token text,p_action text,p_payload jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path=public, extensions as $$
declare rid uuid; r jsonb; mid uuid; pid uuid;
begin
 if not exists(select 1 from public.admin_sessions where token_hash=encode(digest(p_token,'sha256'),'hex') and expires_at>now()) then raise exception 'Admin-Sitzung abgelaufen'; end if;
 case p_action
 when 'member_add' then insert into public.members(name) values (trim(p_payload->>'name')) returning id into rid;
 when 'member_update' then update public.members set name=trim(p_payload->>'name') where id=(p_payload->>'id')::uuid returning id into rid;
 when 'member_delete' then delete from public.members where id=(p_payload->>'id')::uuid returning id into rid;
 when 'penalty_add' then insert into public.penalties(name,kind,amount,goods_label) values (p_payload->>'name',p_payload->>'kind',nullif(p_payload->>'amount','')::numeric,nullif(p_payload->>'goods_label','')) returning id into rid;
 when 'penalty_update' then update public.penalties set name=p_payload->>'name',kind=p_payload->>'kind',amount=nullif(p_payload->>'amount','')::numeric,goods_label=nullif(p_payload->>'goods_label','') where id=(p_payload->>'id')::uuid returning id into rid;
 when 'penalty_delete' then delete from public.penalties where id=(p_payload->>'id')::uuid returning id into rid;
 when 'assignment_add' then insert into public.assignments(member_id,penalty_id,description,penalty_type,amount,goods_label,status)
 values ((p_payload->>'member_id')::uuid,(p_payload->>'penalty_id')::uuid,p_payload->>'description',p_payload->>'penalty_type',nullif(p_payload->>'amount','')::numeric,nullif(p_payload->>'goods_label',''),'open') returning id into rid;
 when 'assignment_update' then update public.assignments set status=p_payload->>'status',description=p_payload->>'description' where id=(p_payload->>'id')::uuid returning id into rid;
 when 'assignment_delete' then delete from public.assignments where id=(p_payload->>'id')::uuid returning id into rid;
 when 'ledger_add' then insert into public.ledger(description,amount) values (p_payload->>'description',(p_payload->>'amount')::numeric) returning id into rid;
 when 'ledger_update' then update public.ledger set description=p_payload->>'description',amount=(p_payload->>'amount')::numeric where id=(p_payload->>'id')::uuid returning id into rid;
 when 'ledger_delete' then delete from public.ledger where id=(p_payload->>'id')::uuid returning id into rid;
 else raise exception 'Unbekannte Aktion';
 end case;
 if rid is null then raise exception 'Eintrag nicht gefunden oder Änderung fehlgeschlagen'; end if;
 return jsonb_build_object('id',rid);
end $$;
revoke all on function public.admin_login(text) from public;
revoke all on function public.admin_action(text,text,jsonb) from public;
grant execute on function public.admin_login(text) to anon, authenticated;
grant execute on function public.admin_action(text,text,jsonb) to anon, authenticated;
-- Standard-Strafenkatalog beim ersten Einrichten ergänzen.
insert into public.penalties(name,kind,amount)
select v.name,'money',v.amount from (values
 ('Bogey gestellt',1.00::numeric),
 ('Trikot vergessen',2.00::numeric),
 ('Darts vergessen',2.00::numeric),
 ('Fluchen am Board',1.00::numeric),
 ('D1 nicht mit dem ersten Dart gecheckt',0.50::numeric)
) as v(name,amount)
where not exists(select 1 from public.penalties p where p.name=v.name);
insert into public.penalties(name,kind,goods_label)
select 'Mäxle','goods','1 Kasten Bier'
where not exists(select 1 from public.penalties where name='Mäxle');

-- Admin-Code setzen: unten DEINEN EIGENEN LANGEN CODE einsetzen und das SQL einmal ausführen.
-- insert into public.admin_config(id,code_hash) values(true,crypt('HIER-EINEN-LANGEN-ZUFAELLIGEN-CODE-EINSETZEN',gen_salt('bf'))) on conflict(id) do update set code_hash=excluded.code_hash;


-- Erweiterung: Menge und separates Strafdatum pro Zuweisung
alter table public.assignments add column if not exists quantity integer not null default 1 check(quantity >= 1);
alter table public.assignments add column if not exists unit_amount numeric(10,2);
alter table public.assignments add column if not exists occurred_on date not null default current_date;
update public.assignments set unit_amount=amount where unit_amount is null and penalty_type='money';
create or replace function public.admin_action(p_token text,p_action text,p_payload jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path=public, extensions as $$
declare rid uuid; r jsonb; mid uuid; pid uuid; q integer; ua numeric(10,2);
begin
 if not exists(select 1 from public.admin_sessions where token_hash=encode(digest(p_token,'sha256'),'hex') and expires_at>now()) then raise exception 'Admin-Sitzung abgelaufen'; end if;
 case p_action
 when 'member_add' then insert into public.members(name) values (trim(p_payload->>'name')) returning id into rid;
 when 'member_update' then update public.members set name=trim(p_payload->>'name') where id=(p_payload->>'id')::uuid returning id into rid;
 when 'member_delete' then delete from public.members where id=(p_payload->>'id')::uuid returning id into rid;
 when 'penalty_add' then insert into public.penalties(name,kind,amount,goods_label) values (p_payload->>'name',p_payload->>'kind',nullif(p_payload->>'amount','')::numeric,nullif(p_payload->>'goods_label','')) returning id into rid;
 when 'penalty_update' then update public.penalties set name=p_payload->>'name',kind=p_payload->>'kind',amount=nullif(p_payload->>'amount','')::numeric,goods_label=nullif(p_payload->>'goods_label','') where id=(p_payload->>'id')::uuid returning id into rid;
 when 'penalty_delete' then delete from public.penalties where id=(p_payload->>'id')::uuid returning id into rid;
 when 'assignment_add' then
   q:=greatest(1,coalesce(nullif(p_payload->>'quantity','')::integer,1));
   ua:=nullif(p_payload->>'unit_amount','')::numeric;
   insert into public.assignments(member_id,penalty_id,description,penalty_type,amount,unit_amount,goods_label,status,quantity,occurred_on)
   values ((p_payload->>'member_id')::uuid,(p_payload->>'penalty_id')::uuid,p_payload->>'description',p_payload->>'penalty_type',case when p_payload->>'penalty_type'='money' then ua*q else null end,ua,nullif(p_payload->>'goods_label',''),'open',q,coalesce(nullif(p_payload->>'occurred_on','')::date,current_date)) returning id into rid;
 when 'assignment_update' then
   q:=greatest(1,coalesce(nullif(p_payload->>'quantity','')::integer,1));
   update public.assignments set status=p_payload->>'status',description=p_payload->>'description',quantity=q,occurred_on=coalesce(nullif(p_payload->>'occurred_on','')::date,occurred_on),amount=case when penalty_type='money' then coalesce(unit_amount,amount/nullif(quantity,0))*q else amount end where id=(p_payload->>'id')::uuid returning id into rid;
 when 'assignment_delete' then delete from public.assignments where id=(p_payload->>'id')::uuid returning id into rid;
 when 'ledger_add' then insert into public.ledger(description,amount) values (p_payload->>'description',(p_payload->>'amount')::numeric) returning id into rid;
 when 'ledger_update' then update public.ledger set description=p_payload->>'description',amount=(p_payload->>'amount')::numeric where id=(p_payload->>'id')::uuid returning id into rid;
 when 'ledger_delete' then delete from public.ledger where id=(p_payload->>'id')::uuid returning id into rid;
 else raise exception 'Unbekannte Aktion';
 end case;
 if rid is null then raise exception 'Eintrag nicht gefunden oder Änderung fehlgeschlagen'; end if;
 return jsonb_build_object('id',rid);
end $$;
