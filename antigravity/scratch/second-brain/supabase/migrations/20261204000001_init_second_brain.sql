-- Second Brain pgvector + Hybrid Full-Text Search Schema
-- Run this in Supabase SQL Editor:
-- https://supabase.com/dashboard/project/montcrhzhosanoxzcnjp/sql/new

create extension if not exists vector with schema extensions;

create table if not exists public.memories (
  id bigint primary key generated always as identity,
  title text,
  content text not null,
  category text not null default 'note',
  tags text[] not null default '{}',
  source_device text,
  metadata jsonb not null default '{}'::jsonb,
  embedding extensions.vector(384),
  fts tsvector generated always as (
    to_tsvector('english', coalesce(title, '') || ' ' || content)
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.memories enable row level security;

create index if not exists memories_embedding_hnsw_idx
  on public.memories using hnsw (embedding extensions.vector_ip_ops);

create index if not exists memories_fts_gin_idx
  on public.memories using gin (fts);

create index if not exists memories_category_idx
  on public.memories (category);

create index if not exists memories_tags_gin_idx
  on public.memories using gin (tags);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists memories_set_updated_at on public.memories;
create trigger memories_set_updated_at
  before update on public.memories
  for each row
  execute function public.set_updated_at();

create or replace function public.match_memories(
  query_embedding extensions.vector(384),
  match_threshold float default 0.5,
  match_count int default 10,
  filter_category text default null,
  filter_tags text[] default null
)
returns table (
  id bigint,
  title text,
  content text,
  category text,
  tags text[],
  source_device text,
  metadata jsonb,
  similarity float,
  created_at timestamptz,
  updated_at timestamptz
)
language sql
stable
set search_path = ''
as $$
  select
    m.id,
    m.title,
    m.content,
    m.category,
    m.tags,
    m.source_device,
    m.metadata,
    -(m.embedding operator(extensions.<#>) query_embedding)::float as similarity,
    m.created_at,
    m.updated_at
  from public.memories m
  where m.embedding is not null
    and (filter_category is null or m.category = filter_category)
    and (filter_tags is null or m.tags && filter_tags)
    and -(m.embedding operator(extensions.<#>) query_embedding) > match_threshold
  order by m.embedding operator(extensions.<#>) query_embedding asc
  limit least(match_count, 100);
$$;
