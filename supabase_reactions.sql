-- Réactions aux partages (v0.21). Relançable sans risque.
-- À lancer AVANT d'envoyer la nouvelle version de l'appli (les anciennes versions l'ignorent).

create table if not exists public.story_reactions (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories (id) on delete cascade,
  couple_id uuid not null references public.couples (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  reaction text not null check (reaction in ('heart', 'laugh', 'wow', 'tender', 'fire')),
  created_at timestamptz not null default now(),
  unique (story_id, user_id)
);

alter table public.story_reactions enable row level security;

drop policy if exists "reactions: lire celles du couple" on public.story_reactions;
create policy "reactions: lire celles du couple" on public.story_reactions
  for select to authenticated
  using (couple_id = public.my_couple_id());

-- On ne réagit qu'aux partages de l'autre, avec sa propre réaction.
drop policy if exists "reactions: poser la mienne" on public.story_reactions;
create policy "reactions: poser la mienne" on public.story_reactions
  for insert to authenticated
  with check (
    couple_id = public.my_couple_id()
    and user_id = auth.uid()
    and exists (select 1 from public.stories s
                where s.id = story_id and s.couple_id = couple_id and s.author_id <> auth.uid())
  );

drop policy if exists "reactions: changer la mienne" on public.story_reactions;
create policy "reactions: changer la mienne" on public.story_reactions
  for update to authenticated
  using (couple_id = public.my_couple_id() and user_id = auth.uid())
  with check (couple_id = public.my_couple_id() and user_id = auth.uid());

drop policy if exists "reactions: retirer la mienne" on public.story_reactions;
create policy "reactions: retirer la mienne" on public.story_reactions
  for delete to authenticated
  using (couple_id = public.my_couple_id() and user_id = auth.uid());

do $$ begin alter publication supabase_realtime add table public.story_reactions;
exception when duplicate_object then null; end $$;
