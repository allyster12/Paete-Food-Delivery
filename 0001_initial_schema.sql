-- Paete Food Delivery MVP schema.
-- Run in Supabase SQL Editor. Never put the service_role key in the mobile app.

create extension if not exists pgcrypto;

create type public.app_role as enum ('customer', 'seller', 'rider', 'admin');
create type public.order_status as enum
  ('pending', 'accepted', 'preparing', 'ready_for_pickup', 'picked_up', 'delivered', 'cancelled');
create type public.payment_method as enum ('cod', 'gcash');
create type public.payment_status as enum ('unpaid', 'proof_submitted', 'verified', 'rejected', 'paid');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  role public.app_role not null default 'customer',
  created_at timestamptz not null default now()
);

create table public.stores (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id),
  name text not null,
  description text,
  address text not null,
  municipality text not null default 'Paete',
  is_approved boolean not null default false,
  is_open boolean not null default false,
  gcash_account_name text,
  gcash_number text,
  gcash_qr_path text,
  created_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  name text not null,
  description text,
  price numeric(10,2) not null check (price >= 0),
  image_path text,
  is_available boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  label text,
  recipient_name text not null,
  phone text not null,
  address_line text not null,
  barangay text,
  municipality text not null,
  landmark text,
  latitude double precision,
  longitude double precision,
  created_at timestamptz not null default now()
);

create table public.riders (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade,
  is_approved boolean not null default false,
  is_online boolean not null default false,
  vehicle_type text,
  plate_number text,
  created_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id),
  store_id uuid not null references public.stores(id),
  address_id uuid not null references public.addresses(id),
  status public.order_status not null default 'pending',
  payment_method public.payment_method not null,
  payment_status public.payment_status not null default 'unpaid',
  subtotal numeric(10,2) not null check (subtotal >= 0),
  delivery_fee numeric(10,2) not null default 0 check (delivery_fee >= 0),
  total numeric(10,2) not null check (total >= 0),
  gcash_reference text,
  gcash_proof_path text,
  assigned_rider_id uuid references public.riders(id),
  delivery_assignment text not null default 'platform'
    check (delivery_assignment in ('platform','seller')),
  notes text,
  created_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id),
  product_name text not null,
  unit_price numeric(10,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(10,2) not null check (line_total >= 0)
);

create table public.deliveries (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  rider_id uuid references public.riders(id),
  assignment_source text not null check (assignment_source in ('platform','seller')),
  pickup_at timestamptz,
  delivered_at timestamptz,
  customer_confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id),
  customer_id uuid not null references public.profiles(id),
  store_id uuid not null references public.stores(id),
  rating integer not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz not null default now()
);

create index products_store_id_idx on public.products(store_id);
create index orders_customer_id_idx on public.orders(customer_id);
create index orders_store_id_idx on public.orders(store_id);
create index orders_status_idx on public.orders(status);
create index orders_rider_id_idx on public.orders(assigned_rider_id);

-- Create a customer profile automatically. Role elevation must be handled
-- by a trusted admin process; never accept role='admin' from client input.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''), 'customer');
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.stores enable row level security;
alter table public.products enable row level security;
alter table public.addresses enable row level security;
alter table public.riders enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.deliveries enable row level security;
alter table public.reviews enable row level security;

-- Basic self-access policies. Production workflows need additional carefully
-- scoped policies and server-side RPCs for order creation, payment review,
-- seller/rider approval, dispatch and status transitions.
create policy "profiles read self" on public.profiles
for select to authenticated using (id = auth.uid());
-- Profile updates are intentionally disabled in this starter. Add a secure
-- RPC for editable profile fields; never allow clients to change their role.

create policy "approved stores public read" on public.stores
for select to anon, authenticated using (is_approved = true or owner_id = auth.uid());
create policy "seller creates own store" on public.stores
for insert to authenticated with check (owner_id = auth.uid());
create policy "seller updates own store" on public.stores
for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());

create policy "available products public read" on public.products
for select to anon, authenticated using (
  is_available = true or exists (
    select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()
  )
);
create policy "seller manages own products" on public.products
for all to authenticated using (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
) with check (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);

create policy "customer manages own addresses" on public.addresses
for all to authenticated using (customer_id = auth.uid())
with check (customer_id = auth.uid());

create policy "rider reads own rider record" on public.riders
for select to authenticated using (profile_id = auth.uid());
create policy "rider updates own availability" on public.riders
for update to authenticated using (profile_id = auth.uid())
with check (profile_id = auth.uid());

create policy "customer reads own orders" on public.orders
for select to authenticated using (customer_id = auth.uid());
create policy "seller reads store orders" on public.orders
for select to authenticated using (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);
create policy "assigned rider reads order" on public.orders
for select to authenticated using (
  exists (select 1 from public.riders r where r.id = assigned_rider_id and r.profile_id = auth.uid())
);

create policy "order participants read items" on public.order_items
for select to authenticated using (
  exists (
    select 1 from public.orders o
    left join public.stores s on s.id = o.store_id
    left join public.riders r on r.id = o.assigned_rider_id
    where o.id = order_id and (
      o.customer_id = auth.uid() or s.owner_id = auth.uid() or r.profile_id = auth.uid()
    )
  )
);

create policy "delivery participants read" on public.deliveries
for select to authenticated using (
  exists (
    select 1 from public.orders o
    left join public.riders r on r.id = deliveries.rider_id
    where o.id = order_id and (
      o.customer_id = auth.uid() or r.profile_id = auth.uid() or
      exists (select 1 from public.stores s where s.id = o.store_id and s.owner_id = auth.uid())
    )
  )
);

create policy "reviews public read" on public.reviews
for select to anon, authenticated using (true);
create policy "customer creates own review" on public.reviews
for insert to authenticated with check (customer_id = auth.uid());
