-- Otlob Min Al-Mahal: multi-store foundation
-- Run in Supabase SQL Editor. No product price columns are defined.
create extension if not exists pgcrypto;

create table if not exists public.stores (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9-]{2,50}$'),
  name text not null check (char_length(name) between 2 and 120),
  description text not null default '',
  logo_url text,
  whatsapp text not null default '',
  address text not null default '',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  platform_role text not null default 'user' check (platform_role in ('user','platform_admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.store_members (
  store_id uuid not null references public.stores(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'owner' check (role in ('owner','editor')),
  created_at timestamptz not null default now(),
  primary key (store_id,user_id)
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(store_id,name)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null check (char_length(name) between 1 and 140),
  description text not null default '',
  unit text not null default 'حبة',
  units text[] not null default array['حبة']::text[],
  image_url text,
  icon text not null default '▦',
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists stores_slug_active_idx on public.stores(slug) where is_active;
create index if not exists categories_store_order_idx on public.categories(store_id,sort_order);
create index if not exists products_store_category_idx on public.products(store_id,category_id,sort_order);
create index if not exists store_members_user_idx on public.store_members(user_id,store_id);

alter table public.stores enable row level security;
alter table public.profiles enable row level security;
alter table public.store_members enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;

-- Remove broad defaults before granting only the required access.
revoke all on public.stores,public.profiles,public.store_members,public.categories,public.products from anon,authenticated;
grant select on public.stores,public.categories,public.products to anon,authenticated;
grant select,insert,delete on public.profiles,public.store_members to authenticated;
grant update (display_name) on public.profiles to authenticated;
grant insert,update,delete on public.stores,public.categories,public.products to authenticated;

create policy "Public can read active stores" on public.stores
for select to anon,authenticated using (is_active);
create policy "Owners can read their stores" on public.stores
for select to authenticated using (owner_user_id=(select auth.uid()));

create policy "Owners can create their stores" on public.stores
for insert to authenticated with check (owner_user_id=(select auth.uid()));

create policy "Owners can update their stores" on public.stores
for update to authenticated using (owner_user_id=(select auth.uid()))
with check (owner_user_id=(select auth.uid()));

create policy "Users read own profile" on public.profiles
for select to authenticated using (id=(select auth.uid()));
create policy "Users create own profile" on public.profiles
for insert to authenticated with check (id=(select auth.uid()) and platform_role='user');
create policy "Users update own display profile" on public.profiles
for update to authenticated using (id=(select auth.uid())) with check (id=(select auth.uid()));

create policy "Members read their membership" on public.store_members
for select to authenticated using (user_id=(select auth.uid()) or exists(
  select 1 from public.stores s where s.id=store_id and s.owner_user_id=(select auth.uid())
));
create policy "Store creator adds self as owner" on public.store_members
for insert to authenticated with check (
  user_id=(select auth.uid()) and role='owner' and exists(
    select 1 from public.stores s where s.id=store_id and s.owner_user_id=(select auth.uid())
  )
);
create policy "Owners remove members" on public.store_members
for delete to authenticated using (exists(
  select 1 from public.stores s where s.id=store_id and s.owner_user_id=(select auth.uid())
));

create policy "Anyone reads active categories" on public.categories
for select to anon,authenticated using (is_active and exists(
  select 1 from public.stores s where s.id=store_id and s.is_active
));
create policy "Store owners manage categories" on public.categories
for insert to authenticated with check (exists(
  select 1 from public.store_members m where m.store_id=categories.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
));
create policy "Store owners update categories" on public.categories
for update to authenticated using (exists(
  select 1 from public.store_members m where m.store_id=categories.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
)) with check (exists(
  select 1 from public.store_members m where m.store_id=categories.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
));
create policy "Store owners delete categories" on public.categories
for delete to authenticated using (exists(
  select 1 from public.store_members m where m.store_id=categories.store_id and m.user_id=(select auth.uid()) and m.role='owner'
));

create policy "Anyone reads active products" on public.products
for select to anon,authenticated using (is_active and exists(
  select 1 from public.stores s where s.id=store_id and s.is_active
));
create policy "Store members read all products" on public.products
for select to authenticated using (exists(select 1 from public.store_members m where m.store_id=products.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')));
create policy "Store owners insert products" on public.products
for insert to authenticated with check (exists(
  select 1 from public.store_members m where m.store_id=products.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
));
create policy "Store owners update products" on public.products
for update to authenticated using (exists(
  select 1 from public.store_members m where m.store_id=products.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
)) with check (exists(
  select 1 from public.store_members m where m.store_id=products.store_id and m.user_id=(select auth.uid()) and m.role in ('owner','editor')
));
create policy "Store owners delete products" on public.products
for delete to authenticated using (exists(
  select 1 from public.store_members m where m.store_id=products.store_id and m.user_id=(select auth.uid()) and m.role='owner'
));

-- The first store membership is inserted after its store row is created.
-- Do not expose service_role keys in browser code.
