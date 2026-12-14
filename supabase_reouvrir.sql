-- Remettre un titre fini en cours (v0.25.0). Relançable sans risque.
-- À lancer dans Supabase > SQL Editor AVANT de mettre à jour l'appli.
-- Celui qui appuie reprend le titre "du moment". L'autre garde sa date de fin
-- et le titre reste dans ses Finis.

create or replace function public.reopen_media(p_media uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  m public.media;
begin
  select * into m from public.media
  where id = p_media and couple_id = public.my_couple_id();
  if not found then
    raise exception 'Action non autorisée.' using errcode = 'P0001';
  end if;
  if m.status <> 'done' then
    raise exception 'Ce titre n''est pas fini.' using errcode = 'P0001';
  end if;

  -- L'autre garde sa date de fin (même si elle n'était pas enregistrée à son nom).
  insert into public.media_ratings (media_id, user_id, finished_at)
  select m.id, p.user_id, m.finished_at
  from public.profiles p
  where p.couple_id = m.couple_id
    and p.user_id <> auth.uid()
    and m.finished_at is not null
    and (m.owner_id is null or m.finished_by = p.user_id)
  on conflict (media_id, user_id) do update
    set finished_at = coalesce(public.media_ratings.finished_at, excluded.finished_at);

  -- Ma date de fin est effacée, mes notes sont gardées.
  update public.media_ratings
  set finished_at = null
  where media_id = m.id and user_id = auth.uid();

  update public.media
  set status = 'current', owner_id = auth.uid(), finished_by = null, finished_at = null
  where id = m.id;
end;
$$;
grant execute on function public.reopen_media(uuid) to authenticated;
