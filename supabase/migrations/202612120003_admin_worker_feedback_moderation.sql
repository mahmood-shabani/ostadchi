alter table public.reviews
  add column if not exists is_visible boolean not null default true,
  add column if not exists moderated_by uuid,
  add column if not exists moderated_at timestamptz,
  add column if not exists moderation_reason text;

drop policy if exists "public directory reviews readable" on public.reviews;
drop policy if exists "reviews readable" on public.reviews;
drop policy if exists "visible reviews are public" on public.reviews;
drop policy if exists "moderators can read all reviews" on public.reviews;
create policy "visible reviews are public" on public.reviews
for select to anon,authenticated using (is_visible=true);
create policy "moderators can read all reviews" on public.reviews
for select to authenticated using (public.admin_has_permission('reviews.moderate'));

create or replace function public.admin_list_worker_reports(p_status text default 'pending',p_search text default null,p_limit integer default 50,p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_total integer; v_items jsonb;
begin
 if auth.uid() is null or not public.admin_has_permission('reviews.moderate') then raise exception 'permission denied' using errcode='42501'; end if;
 select count(*) into v_total from public.worker_reports wr
 join public.worker_profiles wp on wp.id=wr.worker_id
 join public.profiles worker on worker.id=wp.user_id
 left join public.profiles reporter on reporter.id=wr.reporter_id
 where (p_status='all' or wr.status=p_status)
 and (nullif(trim(p_search),'') is null or coalesce(worker.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(worker.phone,'') ilike '%'||trim(p_search)||'%' or coalesce(reporter.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(reporter.phone,'') ilike '%'||trim(p_search)||'%');
 select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_items from (
 select wr.id,wr.reason,wr.details,wr.status,wr.admin_note,wr.created_at,wr.updated_at,wp.id as worker_profile_id,wp.user_id as worker_user_id,
 worker.display_name as worker_name,worker.phone as worker_phone,reporter.display_name as reporter_name,reporter.phone as reporter_phone
 from public.worker_reports wr join public.worker_profiles wp on wp.id=wr.worker_id
 join public.profiles worker on worker.id=wp.user_id left join public.profiles reporter on reporter.id=wr.reporter_id
 where (p_status='all' or wr.status=p_status)
 and (nullif(trim(p_search),'') is null or coalesce(worker.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(worker.phone,'') ilike '%'||trim(p_search)||'%' or coalesce(reporter.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(reporter.phone,'') ilike '%'||trim(p_search)||'%')
 order by wr.created_at desc limit greatest(1,least(coalesce(p_limit,50),100)) offset greatest(coalesce(p_offset,0),0)
 ) x;
 return jsonb_build_object('total',v_total,'items',v_items);
end; $$;

create or replace function public.admin_review_worker_report(p_report_id uuid,p_status text,p_admin_note text default null)
returns boolean language plpgsql security definer set search_path=''
as $$
begin
 if auth.uid() is null or not public.admin_has_permission('reviews.moderate') then raise exception 'permission denied' using errcode='42501'; end if;
 if p_status not in ('reviewing','resolved','dismissed') then raise exception 'invalid report status'; end if;
 update public.worker_reports set status=p_status,admin_note=nullif(left(trim(coalesce(p_admin_note,'')),2000),''),updated_at=now() where id=p_report_id;
 if not found then raise exception 'report not found'; end if;
 insert into public.admin_activity_logs(actor_user_id,action,target_type,target_id,details)
 values(auth.uid(),'worker_report_'||p_status,'worker_report',p_report_id::text,jsonb_build_object('status',p_status,'admin_note',left(coalesce(p_admin_note,''),500)));
 return true;
end; $$;

create or replace function public.admin_list_worker_reviews(p_search text default null,p_limit integer default 50,p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path=''
as $$
declare v_total integer; v_items jsonb;
begin
 if auth.uid() is null or not public.admin_has_permission('reviews.moderate') then raise exception 'permission denied' using errcode='42501'; end if;
 select count(*) into v_total from public.reviews r join public.worker_profiles wp on wp.id=r.worker_id
 join public.profiles worker on worker.id=wp.user_id left join public.profiles customer on customer.id=r.customer_id
 where nullif(trim(p_search),'') is null or coalesce(worker.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(customer.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(worker.phone,'') ilike '%'||trim(p_search)||'%';
 select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_items from (
 select r.id,r.rating,r.comment,r.created_at,r.is_visible,r.moderation_reason,worker.display_name as worker_name,worker.phone as worker_phone,customer.display_name as customer_name
 from public.reviews r join public.worker_profiles wp on wp.id=r.worker_id join public.profiles worker on worker.id=wp.user_id
 left join public.profiles customer on customer.id=r.customer_id
 where nullif(trim(p_search),'') is null or coalesce(worker.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(customer.display_name,'') ilike '%'||trim(p_search)||'%' or coalesce(worker.phone,'') ilike '%'||trim(p_search)||'%'
 order by r.created_at desc limit greatest(1,least(coalesce(p_limit,50),100)) offset greatest(coalesce(p_offset,0),0)
 ) x;
 return jsonb_build_object('total',v_total,'items',v_items);
end; $$;

create or replace function public.admin_set_review_visibility(p_review_id uuid,p_is_visible boolean,p_reason text default null)
returns boolean language plpgsql security definer set search_path=''
as $$
begin
 if auth.uid() is null or not public.admin_has_permission('reviews.moderate') then raise exception 'permission denied' using errcode='42501'; end if;
 update public.reviews set is_visible=p_is_visible,moderated_by=auth.uid(),moderated_at=now(),moderation_reason=nullif(left(trim(coalesce(p_reason,'')),1000),'') where id=p_review_id;
 if not found then raise exception 'review not found'; end if;
 insert into public.admin_activity_logs(actor_user_id,action,target_type,target_id,details)
 values(auth.uid(),case when p_is_visible then 'review_restored' else 'review_hidden' end,'review',p_review_id::text,jsonb_build_object('is_visible',p_is_visible,'reason',left(coalesce(p_reason,''),500)));
 return true;
end; $$;

revoke all on function public.admin_list_worker_reports(text,text,integer,integer) from public,anon;
revoke all on function public.admin_review_worker_report(uuid,text,text) from public,anon;
revoke all on function public.admin_list_worker_reviews(text,integer,integer) from public,anon;
revoke all on function public.admin_set_review_visibility(uuid,boolean,text) from public,anon;
grant execute on function public.admin_list_worker_reports(text,text,integer,integer) to authenticated;
grant execute on function public.admin_review_worker_report(uuid,text,text) to authenticated;
grant execute on function public.admin_list_worker_reviews(text,integer,integer) to authenticated;
grant execute on function public.admin_set_review_visibility(uuid,boolean,text) to authenticated;
