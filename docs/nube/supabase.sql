-- Base de datos de Dos lados del frente (Supabase).
-- Se pega una sola vez en Supabase > SQL Editor > New query > Run.
-- Cada cuenta de Google ve, crea, cambia y borra solo sus propios perfiles.

create table if not exists public.perfiles (
  id uuid primary key default gen_random_uuid(),
  usuario uuid not null default auth.uid() references auth.users (id) on delete cascade,
  nombre text not null check (char_length(nombre) between 1 and 20),
  partida jsonb not null default '{}'::jsonb,
  creado timestamptz not null default now(),
  actualizado timestamptz not null default now(),
  constraint partida_no_muy_grande check (pg_column_size(partida) < 200000)
);

create index if not exists perfiles_usuario on public.perfiles (usuario);

alter table public.perfiles enable row level security;

create policy "ver mis perfiles" on public.perfiles
  for select to authenticated using ((select auth.uid()) = usuario);
create policy "crear mis perfiles" on public.perfiles
  for insert to authenticated with check ((select auth.uid()) = usuario);
create policy "cambiar mis perfiles" on public.perfiles
  for update to authenticated using ((select auth.uid()) = usuario) with check ((select auth.uid()) = usuario);
create policy "borrar mis perfiles" on public.perfiles
  for delete to authenticated using ((select auth.uid()) = usuario);

grant select, insert, update, delete on public.perfiles to authenticated;

-- La fecha de «actualizado» la pone la base de datos (el juego la usa para saber si hay algo nuevo).
create or replace function public.perfiles_actualizado() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.actualizado := now();
  return new;
end;
$$;

create trigger perfiles_actualizado before update on public.perfiles
  for each row execute function public.perfiles_actualizado();

-- Máximo 8 perfiles por cuenta (lo mismo que dice el juego).
create or replace function public.perfiles_maximo() returns trigger
language plpgsql set search_path = '' as $$
begin
  if (select count(*) from public.perfiles where usuario = new.usuario) >= 8 then
    raise exception 'Máximo 8 perfiles por cuenta';
  end if;
  return new;
end;
$$;

create trigger perfiles_maximo before insert on public.perfiles
  for each row execute function public.perfiles_maximo();
