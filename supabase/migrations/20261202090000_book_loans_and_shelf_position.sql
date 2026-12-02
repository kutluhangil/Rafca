-- Faz 11 schema parity: physical shelf position & book loan tracking.
--
-- Mirrors Drift schemaVersion 3 (`app/lib/core/database/tables.dart`):
--   - `user_books.shelf_position` (1-based left-to-right physical order)
--   - `book_loans` (borrower name, contact, loan/due/return timestamps, notes)
--
-- Privacy invariant unchanged: no photo or image columns exist anywhere here.

alter table public.user_books
  add column if not exists shelf_position int;

create table if not exists public.book_loans (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  user_book_id     uuid not null references public.user_books (id) on delete cascade,
  borrower_name    text not null,
  borrower_contact text,
  loaned_at        timestamptz not null default now(),
  due_date         timestamptz,
  returned_at      timestamptz,
  notes            text
);

create index if not exists book_loans_user on public.book_loans (user_id, loaned_at desc);
create index if not exists book_loans_book on public.book_loans (user_book_id);

alter table public.book_loans enable row level security;

create policy "book_loans owner select" on public.book_loans
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "book_loans owner insert" on public.book_loans
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "book_loans owner update" on public.book_loans
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "book_loans owner delete" on public.book_loans
  for delete to authenticated using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.book_loans to authenticated;
revoke all on public.book_loans from anon;
