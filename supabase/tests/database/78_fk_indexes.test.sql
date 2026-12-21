-- У каждого внешнего ключа в public и private есть индекс, который начинается с его колонок
-- (миграция …_fk_indexes.sql; то же проверяет Supabase advisor, lint unindexed_foreign_keys).
-- Новая таблица со ссылкой без индекса уронит этот тест.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(1);

select is(
  (select coalesce(array_agg(c.conrelid::regclass::text || '.' || c.conname order by c.conrelid::regclass::text, c.conname), '{}')
     from pg_constraint c
    where c.contype = 'f'
      and c.connamespace in ('public'::regnamespace, 'private'::regnamespace)
      and not exists (
        select 1 from pg_index i
         where i.indrelid = c.conrelid
           and (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] @> c.conkey
           and (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] <@ c.conkey
      )),
  '{}'::text[],
  'у всех внешних ключей есть индекс'
);

select * from finish();
rollback;
