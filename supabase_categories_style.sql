-- Couleur et icône des catégories d'événements (v0.19). Relançable sans risque.
-- À lancer AVANT d'envoyer la nouvelle version de l'appli (les anciennes versions l'ignorent).

do $$
begin
  if not exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'event_categories'
                   and column_name = 'color') then
    alter table public.event_categories add column color int not null default 0;
    -- Les catégories existantes reçoivent une couleur chacune (modifiable ensuite).
    with r as (
      select id, row_number() over (partition by couple_id order by created_at) as rn
      from public.event_categories
    )
    update public.event_categories c
    set color = (r.rn - 1) % 8
    from r where r.id = c.id;
  end if;
end $$;

alter table public.event_categories add column if not exists icon text not null default 'folder';

alter table public.event_categories drop constraint if exists event_categories_color_range;
alter table public.event_categories
  add constraint event_categories_color_range check (color between 0 and 7);
