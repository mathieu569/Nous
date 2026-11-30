-- Partage : commentaire sur un dessin ou une photo, et type d'envoi. Relançable sans risque.
-- À lancer dans Supabase > SQL Editor AVANT de mettre à jour l'appli.

alter table public.stories add column if not exists caption text;
alter table public.stories add column if not exists kind text not null default 'drawing';

do $$ begin
  alter table public.stories
    add constraint stories_kind_check check (kind in ('drawing', 'photo'));
exception when duplicate_object then null; end $$;

do $$ begin
  alter table public.stories
    add constraint stories_caption_len check (caption is null or char_length(caption) <= 150);
exception when duplicate_object then null; end $$;
