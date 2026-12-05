create policy "worker portfolio images are publicly readable"
on storage.objects
for select
to anon, authenticated
using (bucket_id = 'worker-portfolio');
