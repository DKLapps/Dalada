-- Индексы для внешних ключей, у которых их не было (Supabase advisor, lint unindexed_foreign_keys, 17 штук).
-- Без индекса удаление профиля, места, вида рыбы или поста проверяет ссылки полным проходом по таблице,
-- а выборки «кто мне написал заявку», «кого я заблокировал» и т. п. идут тем же проходом.
-- Таблицы пока маленькие, поэтому обычный create index (в транзакции миграции concurrently нельзя).
-- Ничего не удаляем: неиспользуемые индексы (lint unused_index) не трогаем, нагрузка пока мала.

-- Друзья и блокировки
create index if not exists friend_requests_from_user_idx on public.friend_requests (from_user);
create index if not exists friend_requests_to_user_idx on public.friend_requests (to_user);
create index if not exists friendships_friend_idx on public.friendships (friend_id);
create index if not exists blocks_blocked_idx on public.blocks (blocked_id);
create index if not exists friend_suggestion_dismissals_user_idx on public.friend_suggestion_dismissals (user_id);

-- Уловы, фото, посты, жалобы
create index if not exists catches_species_idx on public.catches (species_id);
create index if not exists media_place_idx on public.media (place_id);
create index if not exists thread_posts_quote_post_idx on public.thread_posts (quote_post_id);
create index if not exists reports_target_owner_idx on public.reports (target_owner_id);

-- Общие сборы и приглашения в поездку
create index if not exists shared_packings_owner_idx on public.shared_packings (owner_id);
create index if not exists shared_packing_items_assignee_idx on public.shared_packing_items (assignee_id);
create index if not exists shared_packing_items_created_by_idx on public.shared_packing_items (created_by);
create index if not exists trip_invite_links_owner_idx on public.trip_invite_links (owner_id);

-- Служебные таблицы
create index if not exists place_steward_notified_user_idx on private.place_steward_notified (user_id);
create index if not exists push_outbox_user_idx on private.push_outbox (user_id);
create index if not exists review_revisions_review_idx on private.review_revisions (review_id);
create index if not exists suggestion_reviews_reviewer_idx on private.suggestion_reviews (reviewer_id);
