-- راستین گروپ: ساخت جدول و سیاست‌های امنیتی
-- این کد را در Supabase > SQL Editor اجرا کنید.
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('estate','car')),
  title text not null,
  description text default '',
  details text default '',
  price text default '',
  image_url text,
  image_path text,
  is_published boolean not null default true,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.listings enable row level security;

-- بازدیدکنندگان فقط آگهی‌های منتشرشده را می‌خوانند.
drop policy if exists "public can read published listings" on public.listings;
create policy "public can read published listings"
on public.listings for select
to anon, authenticated
using (is_published = true);

-- مدیر واردشده می‌تواند همه آگهی‌ها را بخواند.
drop policy if exists "admin can read all listings" on public.listings;
create policy "admin can read all listings"
on public.listings for select
to authenticated
using (auth.uid() = created_by);

-- مدیر فقط آگهی‌هایی را که خودش ایجاد کرده درج/ویرایش/حذف می‌کند.
drop policy if exists "admin can insert own listings" on public.listings;
create policy "admin can insert own listings"
on public.listings for insert
to authenticated
with check (auth.uid() = created_by);

drop policy if exists "admin can update own listings" on public.listings;
create policy "admin can update own listings"
on public.listings for update
to authenticated
using (auth.uid() = created_by)
with check (auth.uid() = created_by);

drop policy if exists "admin can delete own listings" on public.listings;
create policy "admin can delete own listings"
on public.listings for delete
to authenticated
using (auth.uid() = created_by);

-- مخزن عکس‌های عمومی آگهی‌ها
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('listing-images','listing-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "public can view listing images" on storage.objects;
create policy "public can view listing images"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'listing-images');

drop policy if exists "admin can upload listing images" on storage.objects;
create policy "admin can upload listing images"
on storage.objects for insert
to authenticated
with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "admin can update own listing images" on storage.objects;
create policy "admin can update own listing images"
on storage.objects for update
to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "admin can delete own listing images" on storage.objects;
create policy "admin can delete own listing images"
on storage.objects for delete
to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);
