-- Commentaire court sur les titres terminés (v0.18). Relançable sans risque.
-- Peut être lancé à n'importe quel moment : les anciennes versions l'ignorent.

alter table public.media_ratings add column if not exists comment text;

alter table public.media_ratings drop constraint if exists media_ratings_comment_len;
alter table public.media_ratings
  add constraint media_ratings_comment_len
  check (comment is null or char_length(comment) <= 80);
