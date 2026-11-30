-- Demi-notes (v0.17). Relançable sans risque.
-- À LANCER SEULEMENT QUAND VOUS ÊTES TOUS LES DEUX À JOUR (v0.17.0 ou plus).
-- Les notes actuelles (1 à 5) restent valides : un 4 devient 4,0.

alter table public.media_ratings drop constraint if exists media_ratings_rating_check;

alter table public.media_ratings
  alter column rating type numeric(2,1) using rating::numeric(2,1);

alter table public.media_ratings
  add constraint media_ratings_rating_check
  check (rating is null or (rating between 0.5 and 5 and rating * 2 = round(rating * 2)));
