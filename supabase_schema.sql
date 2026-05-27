-- ==========================================
-- PresenceLink SQL Schema Setup
-- Run this in the Supabase SQL Editor
-- ==========================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- Clean up any existing triggers and functions (for re-runs)
drop trigger if exists on_auth_user_created on auth.users;
drop function if exists public.handle_new_user() cascade;
drop function if exists public.handle_accepted_connection_request() cascade;
drop function if exists public.are_connected(uuid, uuid) cascade;

-- Drop tables if they exist
drop table if exists public.notifications cascade;
drop table if exists public.activity_logs cascade;
drop table if exists public.connections cascade;
drop table if exists public.connection_requests cascade;
drop table if exists public.profiles cascade;

-- 1. CREATE PROFILES TABLE
-- Store core user identity, realtime activity status, and detailed privacy settings.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text not null,
  username text unique not null,
  email text not null,
  avatar_url text,
  bio text,
  phone text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null,
  
  -- Realtime Presence & Activity details
  is_online boolean default false,
  last_seen timestamp with time zone default timezone('utc'::text, now()) not null,
  battery_percentage integer default 100,
  is_charging boolean default false,
  activity_status text default 'offline', -- 'using_phone', 'idle', 'sleeping', 'charging', 'low_battery', 'offline'
  
  -- Granular Privacy controls (consent-based)
  privacy_mode boolean default false, -- Full stealth mode
  hide_online_status boolean default false,
  hide_battery_percentage boolean default false,
  hide_last_seen boolean default false,
  hide_activity_state boolean default false
);

-- Enable Row Level Security
alter table public.profiles enable row level security;

-- 2. CREATE CONNECTION REQUESTS TABLE
-- Manages invitations sent between users.
create table public.connection_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references public.profiles(id) on delete cascade not null,
  receiver_id uuid references public.profiles(id) on delete cascade not null,
  status text check (status in ('pending', 'accepted', 'rejected')) default 'pending' not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  unique (sender_id, receiver_id),
  constraint sender_receiver_different check (sender_id <> receiver_id)
);

alter table public.connection_requests enable row level security;

-- 3. CREATE CONNECTIONS TABLE
-- Active connections between approved friends.
create table public.connections (
  id uuid primary key default gen_random_uuid(),
  user_one uuid references public.profiles(id) on delete cascade not null,
  user_two uuid references public.profiles(id) on delete cascade not null,
  connected_at timestamp with time zone default timezone('utc'::text, now()) not null,
  is_active boolean default true not null,
  unique (user_one, user_two),
  constraint check_user_order check (user_one < user_two) -- Enforces a single ordered unique entry
);

alter table public.connections enable row level security;

-- 4. CREATE ACTIVITY LOGS TABLE
-- Tracks historical presence and battery updates for active connection timelines.
create table public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade not null,
  activity_type text check (activity_type in ('screen_on', 'screen_off', 'unlock', 'app_open', 'idle', 'charging', 'battery_update', 'offline', 'emergency')) not null,
  timestamp timestamp with time zone default timezone('utc'::text, now()) not null,
  metadata jsonb default '{}'::jsonb not null
);

alter table public.activity_logs enable row level security;

-- 5. CREATE NOTIFICATIONS TABLE
-- Stores in-app warnings, low battery reports, and connection request changes.
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  receiver_id uuid references public.profiles(id) on delete cascade not null,
  sender_id uuid references public.profiles(id) on delete cascade not null,
  type text not null, -- 'connection_request', 'connection_accepted', 'low_battery', 'online_alert', 'emergency'
  title text not null,
  body text not null,
  read boolean default false not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

alter table public.notifications enable row level security;


-- ==========================================
-- HELPER FUNCTIONS & TRIGGERS
-- ==========================================

-- Helper to verify if an active connection exists between two users
create or replace function public.are_connected(uid1 uuid, uid2 uuid)
returns boolean as $$
begin
  return exists (
    select 1 from public.connections
    where ((user_one = uid1 and user_two = uid2) or (user_one = uid2 and user_two = uid1))
    and is_active = true
  );
end;
$$ language plpgsql security definer;

-- Trigger: Auto-populate user profile when a new user registers through Supabase Auth
create or replace function public.handle_new_user()
returns trigger as $$
declare
  default_username text;
  raw_username text;
begin
  raw_username := new.raw_user_meta_data->>'username';
  if raw_username is null then
    default_username := 'user_' || lower(substr(new.id::text, 1, 8));
  else
    default_username := raw_username;
  end if;

  insert into public.profiles (id, full_name, username, email, avatar_url, bio)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    default_username,
    new.email,
    new.raw_user_meta_data->>'avatar_url',
    ''
  );
  return new;
exception when others then
  -- In case username conflicts, append a random suffix to make it unique
  insert into public.profiles (id, full_name, username, email, avatar_url, bio)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    'user_' || lower(substr(new.id::text, 1, 8)) || '_' || floor(random() * 1000)::text,
    new.email,
    new.raw_user_meta_data->>'avatar_url',
    ''
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Trigger: Auto-insert active connection when a request changes to "accepted"
create or replace function public.handle_accepted_connection_request()
returns trigger as $$
begin
  if new.status = 'accepted' and old.status = 'pending' then
    insert into public.connections (user_one, user_two)
    values (
      least(new.sender_id, new.receiver_id),
      greatest(new.sender_id, new.receiver_id)
    )
    on conflict do nothing;

    -- Also generate a mutual notification to receiver and sender
    insert into public.notifications (receiver_id, sender_id, type, title, body)
    values (
      new.sender_id,
      new.receiver_id,
      'connection_accepted',
      'Connection Approved',
      (select full_name from public.profiles where id = new.receiver_id) || ' accepted your connection request.'
    );
  end if;
  return new;
end;
$$ language plpgsql security definer;

create trigger on_connection_request_accepted
  after update on public.connection_requests
  for each row execute procedure public.handle_accepted_connection_request();


-- ==========================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==========================================

-- 1. PROFILES POLICIES
-- Allow all authenticated users to select profiles so they can run username/email searches.
create policy "Allow profile select for all authenticated users"
  on public.profiles for select
  to authenticated
  using (true);

create policy "Users can update their own profile"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id);

-- 2. CONNECTION REQUESTS POLICIES
create policy "Users can view requests they sent or received"
  on public.connection_requests for select
  to authenticated
  using (auth.uid() = sender_id or auth.uid() = receiver_id);

create policy "Users can create requests"
  on public.connection_requests for insert
  to authenticated
  with check (auth.uid() = sender_id);

create policy "Receivers can update request status"
  on public.connection_requests for update
  to authenticated
  using (auth.uid() = receiver_id);

create policy "Users can delete connection requests"
  on public.connection_requests for delete
  to authenticated
  using (auth.uid() = sender_id or auth.uid() = receiver_id);

-- 3. CONNECTIONS POLICIES
create policy "Users can view their connections"
  on public.connections for select
  to authenticated
  using (auth.uid() = user_one or auth.uid() = user_two);

create policy "Users can sever connections"
  on public.connections for delete
  to authenticated
  using (auth.uid() = user_one or auth.uid() = user_two);

-- 4. ACTIVITY LOGS POLICIES
create policy "Users can view active connection's logs or own"
  on public.activity_logs for select
  to authenticated
  using (auth.uid() = user_id or public.are_connected(auth.uid(), user_id));

create policy "Users can insert their own logs"
  on public.activity_logs for insert
  to authenticated
  with check (auth.uid() = user_id);

-- 5. NOTIFICATIONS POLICIES
create policy "Users can view their notifications"
  on public.notifications for select
  to authenticated
  using (auth.uid() = receiver_id);

create policy "Users can update their own notifications"
  on public.notifications for update
  to authenticated
  using (auth.uid() = receiver_id);

create policy "Users can delete their notifications"
  on public.notifications for delete
  to authenticated
  using (auth.uid() = receiver_id);

create policy "Users can insert notifications"
  on public.notifications for insert
  to authenticated
  with check (auth.uid() = sender_id);

-- Enable Realtime for necessary tables
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.profiles;
alter publication supabase_realtime add table public.connection_requests;
alter publication supabase_realtime add table public.connections;
