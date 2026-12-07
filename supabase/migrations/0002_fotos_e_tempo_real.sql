-- Fotos: produtos e perfil são públicas; fotos de paciente são privadas.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('publicas','publicas',true,3145728,array['image/jpeg','image/png','image/webp']),
  ('pacientes','pacientes',false,3145728,array['image/jpeg']) on conflict (id) do nothing;
create policy "publicas: doutora envia" on storage.objects for insert to authenticated with check (bucket_id = 'publicas' and (select interno.eh_doutora()));
create policy "pacientes: envia a sua" on storage.objects for insert to authenticated with check (bucket_id = 'pacientes' and (storage.foldername(name))[1] = (select interno.meu_paciente())::text);
create policy "pacientes: ver" on storage.objects for select to authenticated using (bucket_id = 'pacientes' and ((select interno.eh_equipe()) or (storage.foldername(name))[1] = (select interno.meu_paciente())::text));
-- Aviso na hora quando algo muda (as regras de acesso valem aqui também)
alter publication supabase_realtime add table public.conversas, public.mensagens, public.rotina, public.usos;
