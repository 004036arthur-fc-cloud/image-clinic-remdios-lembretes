-- Image Clinic: para um projeto NOVO. Cole TUDO isto no SQL Editor do Supabase e clique em Run. Rode uma vez só.
begin;
-- Image Clinic: banco de dados e regras de acesso.
-- Regra de ouro: ninguém lê nem grava nada que não esteja liberado aqui embaixo.

create extension if not exists pgcrypto with schema extensions;
create schema if not exists interno;               -- nunca exposto na API
revoke all on schema interno from public, anon, authenticated;

-- ---------- Tabelas ----------
create table public.equipe (
  user_id uuid primary key references auth.users on delete cascade,
  papel text not null check (papel in ('doutora','atendente')),
  nome text not null check (length(nome) between 1 and 80),
  ativo boolean not null default true
);
create table public.pacientes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references auth.users on delete set null,
  nome text not null check (length(btrim(nome)) between 1 and 80),
  ultima_consulta date not null default current_date,
  ativo boolean not null default true,
  pediu_exclusao_em timestamptz,
  criado_em timestamptz not null default now()
);
create table public.produtos (
  id uuid primary key default gen_random_uuid(),
  marca text not null default '' check (length(marca) <= 40),
  nome text not null check (length(btrim(nome)) between 1 and 60),
  foto text check (length(foto) <= 300),
  pode_parar boolean not null,                     -- falso: "não parar sozinho"
  ativo boolean not null default true
);
create table public.rotina (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes on delete cascade,
  produto_id uuid not null references public.produtos on delete restrict,
  periodo text not null check (periodo in ('m','n')),
  quantidade text not null check (quantidade in ('ervilha','ponta','dois','pump','comp')),
  onde text not null check (length(onde) between 1 and 80),
  ate_quando text not null check (length(ate_quando) between 1 and 60),
  atencao text not null default '' check (length(atencao) <= 120),
  pausado boolean not null default false,
  ordem integer not null default 0
);
create index on public.rotina (paciente_id);
create table public.usos (
  rotina_id uuid not null references public.rotina on delete cascade,
  paciente_id uuid not null references public.pacientes on delete cascade,
  dia date not null,
  primary key (rotina_id, dia)
);
create index on public.usos (paciente_id, dia);
create table public.conversas (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes on delete cascade,
  rotina_id uuid references public.rotina on delete set null,
  produto text not null default '',                -- nome no momento da mensagem
  assunto text not null check (assunto in ('reacao','renovacao','duvida','consulta')),
  urgente boolean not null default false,
  motivo text not null default '',
  situacao text not null check (situacao in ('nova','doutora','respondida')),
  criada_em timestamptz not null default now()
);
create index on public.conversas (paciente_id);
create table public.mensagens (
  id uuid primary key default gen_random_uuid(),
  conversa_id uuid not null references public.conversas on delete cascade,
  paciente_id uuid not null references public.pacientes on delete cascade,
  autor text not null check (autor in ('paciente','doutora','atendente')),
  autor_id uuid,
  texto text not null check (length(texto) between 1 and 1200),
  foto text check (length(foto) <= 300),
  criada_em timestamptz not null default now()
);
create index on public.mensagens (conversa_id);
create table public.perfil (
  id integer primary key default 1 check (id = 1),
  nome text not null, registro text not null, bio text not null, formacao text not null,
  endereco text not null, telefone text not null default '', prazo text not null, foto text
);
create table public.aceites (
  user_id uuid not null references auth.users on delete cascade,
  versao text not null, aceito_em timestamptz not null default now(),
  primary key (user_id, versao)
);
create table interno.config (exigir_2fa boolean not null default true);
insert into interno.config default values;
create table interno.convites (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes on delete cascade,
  hash bytea not null unique,                      -- o código em si nunca é guardado
  expira_em timestamptz not null, usado_em timestamptz
);
create table interno.tentativas (user_id uuid not null, quando timestamptz not null default now());
create table interno.registro (                    -- quem mexeu no quê
  id bigint generated always as identity primary key,
  quando timestamptz not null default now(), quem uuid, tabela text, acao text, linha text
);

-- ---------- Quem é quem ----------
create function interno.papel() returns text language sql stable security definer set search_path = '' as $$
  select e.papel from public.equipe e, interno.config c
  where e.user_id = (select auth.uid()) and e.ativo
    and (not c.exigir_2fa or coalesce((select auth.jwt())->>'aal','') = 'aal2')
$$;
create function interno.eh_doutora() returns boolean language sql stable security definer set search_path = '' as $$ select coalesce(interno.papel() = 'doutora', false) $$;
create function interno.eh_equipe() returns boolean language sql stable security definer set search_path = '' as $$ select interno.papel() is not null $$;
create function interno.meu_paciente() returns uuid language sql stable security definer set search_path = '' as $$
  select id from public.pacientes where user_id = (select auth.uid()) and ativo
$$;
-- As regras de acesso chamam estas funções; a API não chega nelas.
grant usage on schema interno to authenticated;
revoke all on all functions in schema interno from public, anon;
grant execute on function interno.papel(), interno.eh_doutora(), interno.eh_equipe(), interno.meu_paciente() to authenticated;

-- O site pergunta quem entrou (sem exigir a segunda etapa, só para saber que tela mostrar)
create function public.quem_sou() returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('equipe', (select e.papel from public.equipe e where e.user_id = auth.uid() and e.ativo),
    'liberado', interno.papel(), 'paciente', interno.meu_paciente(), 'exige_2fa', (select exigir_2fa from interno.config))
$$;

-- ---------- Permissões por tabela ----------
revoke all on all tables in schema public from anon, authenticated;
alter table public.equipe enable row level security;    alter table public.pacientes enable row level security;
alter table public.produtos enable row level security;  alter table public.rotina enable row level security;
alter table public.usos enable row level security;      alter table public.conversas enable row level security;
alter table public.mensagens enable row level security; alter table public.perfil enable row level security;
alter table public.aceites enable row level security;

grant select on public.equipe, public.pacientes, public.produtos, public.rotina, public.usos, public.conversas, public.mensagens, public.perfil, public.aceites to authenticated;
grant select on public.perfil to anon;                  -- a página de entrada é pública
grant insert (nome), update (nome, ultima_consulta, ativo) on public.pacientes to authenticated;
grant insert (marca, nome, foto, pode_parar), update (marca, nome, foto, pode_parar, ativo) on public.produtos to authenticated;
grant insert (paciente_id, produto_id, periodo, quantidade, onde, ate_quando, atencao, ordem), update (quantidade, onde, ate_quando, atencao, pausado, ordem), delete on public.rotina to authenticated;
grant insert, delete on public.usos to authenticated;
grant update on public.perfil to authenticated;
grant insert (user_id, versao) on public.aceites to authenticated;

create policy "equipe: cada um vê o seu" on public.equipe for select to authenticated using (user_id = (select auth.uid()) or (select interno.eh_doutora()));
create policy "pacientes: ver" on public.pacientes for select to authenticated using ((select interno.eh_equipe()) or user_id = (select auth.uid()));
create policy "pacientes: equipe cria" on public.pacientes for insert to authenticated with check ((select interno.eh_equipe()));
create policy "pacientes: doutora muda" on public.pacientes for update to authenticated using ((select interno.eh_doutora())) with check ((select interno.eh_doutora()));
create policy "produtos: ver" on public.produtos for select to authenticated using ((select interno.eh_equipe()) or exists (select 1 from public.rotina r where r.produto_id = produtos.id and r.paciente_id = (select interno.meu_paciente())));
create policy "produtos: doutora cria" on public.produtos for insert to authenticated with check ((select interno.eh_doutora()));
create policy "produtos: doutora muda" on public.produtos for update to authenticated using ((select interno.eh_doutora())) with check ((select interno.eh_doutora()));
create policy "rotina: ver" on public.rotina for select to authenticated using ((select interno.eh_doutora()) or paciente_id = (select interno.meu_paciente()));
create policy "rotina: doutora cria" on public.rotina for insert to authenticated with check ((select interno.eh_doutora()));
create policy "rotina: doutora muda" on public.rotina for update to authenticated using ((select interno.eh_doutora())) with check ((select interno.eh_doutora()));
create policy "rotina: doutora tira" on public.rotina for delete to authenticated using ((select interno.eh_doutora()));
create policy "usos: ver" on public.usos for select to authenticated using ((select interno.eh_doutora()) or paciente_id = (select interno.meu_paciente()));
create policy "usos: paciente marca" on public.usos for insert to authenticated with check (paciente_id = (select interno.meu_paciente()) and dia between current_date - 1 and current_date + 1
  and exists (select 1 from public.rotina r where r.id = rotina_id and r.paciente_id = (select interno.meu_paciente())));
create policy "usos: paciente desmarca" on public.usos for delete to authenticated using (paciente_id = (select interno.meu_paciente()) and dia between current_date - 1 and current_date + 1);
create policy "conversas: ver" on public.conversas for select to authenticated using ((select interno.eh_equipe()) or paciente_id = (select interno.meu_paciente()));
create policy "mensagens: ver" on public.mensagens for select to authenticated using ((select interno.eh_equipe()) or paciente_id = (select interno.meu_paciente()));
create policy "perfil: todos veem" on public.perfil for select to anon, authenticated using (true);
create policy "perfil: doutora muda" on public.perfil for update to authenticated using ((select interno.eh_doutora())) with check ((select interno.eh_doutora()));
create policy "aceites: cada um" on public.aceites for select to authenticated using (user_id = (select auth.uid()));
create policy "aceites: aceitar" on public.aceites for insert to authenticated with check (user_id = (select auth.uid()));

-- ---------- Ações (a única forma de escrever mensagens) ----------
create function interno.sem_acento(t text) returns text language sql immutable set search_path = '' as $$
  select translate(lower(t), 'áàâãäéèêëíìîïóòôõöúùûüç', 'aaaaaeeeeiiiiooooouuuuc')
$$;
-- O servidor confere os sinais de perigo outra vez, mesmo que o site falhe
create function interno.sinal_de_perigo(t text) returns boolean language sql immutable set search_path = '' as $$
  select interno.sem_acento(t) ~ '(falta de ar|respira|chiado|garganta|\minch(ou|ado|ada|aco|ando)|\mbolhas?\M|pele solt|febre|desmai|ferida na boca|lingua|espalhando)'
$$;

create function public.enviar_mensagem(p_texto text, p_assunto text, p_motivo text default '', p_rotina uuid default null, p_sinais text[] default '{}', p_foto text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare pac uuid := interno.meu_paciente(); v_prod uuid; v_nome text := ''; v_parar boolean; conv uuid; urg boolean; ass text := p_assunto;
begin
  if pac is null then raise exception 'sem_acesso'; end if;
  if p_assunto not in ('reacao','renovacao','duvida','consulta') then raise exception 'assunto_invalido'; end if;
  if length(btrim(coalesce(p_texto,''))) = 0 or length(p_texto) > 800 then raise exception 'texto_invalido'; end if;
  if coalesce(array_length(p_sinais,1),0) > 6 then raise exception 'sinais_invalidos'; end if;
  if p_foto is not null and p_foto not like pac::text || '/%' then raise exception 'foto_invalida'; end if;
  if (select count(*) from public.mensagens where paciente_id = pac and autor = 'paciente' and criada_em > now() - interval '1 hour') >= 30 then raise exception 'muitas_mensagens'; end if;
  if p_rotina is not null then
    select ro.produto_id, btrim(pr.marca || ' ' || pr.nome), pr.pode_parar into v_prod, v_nome, v_parar from public.rotina ro join public.produtos pr on pr.id = ro.produto_id where ro.id = p_rotina and ro.paciente_id = pac;
    if not found then raise exception 'produto_invalido'; end if;
  end if;
  urg := coalesce(array_length(p_sinais,1),0) > 0 or interno.sinal_de_perigo(p_texto);
  if urg then ass := 'reacao'; end if;
  insert into public.conversas (paciente_id, rotina_id, produto, assunto, urgente, motivo, situacao)
    values (pac, p_rotina, v_nome, ass, urg, left(coalesce(p_motivo,''),200), case when ass in ('reacao','duvida') then 'doutora' else 'nova' end) returning id into conv;
  insert into public.mensagens (conversa_id, paciente_id, autor, autor_id, texto, foto)
    values (conv, pac, 'paciente', auth.uid(), left(p_texto || coalesce((select string_agg(' | Sinal marcado: ' || left(s,80), '') from unnest(p_sinais) s),''), 1200), p_foto);
  if ass = 'reacao' and p_rotina is not null then
    if v_parar then update public.rotina set pausado = true where paciente_id = pac and produto_id = v_prod; end if;
    return jsonb_build_object('conversa', conv, 'urgente', urg, 'assunto', ass, 'pode_parar', v_parar);
  end if;
  return jsonb_build_object('conversa', conv, 'urgente', urg, 'assunto', ass);
end $$;

create function public.responder(p_conversa uuid, p_texto text, p_efeito text default null) returns void language plpgsql security definer set search_path = '' as $$
declare pap text := interno.papel(); c public.conversas;
begin
  if pap is null then raise exception 'sem_acesso'; end if;
  select * into c from public.conversas where id = p_conversa for update;
  if not found then raise exception 'conversa_invalida'; end if;
  if pap = 'atendente' and (c.assunto <> 'consulta' or c.urgente) then raise exception 'so_a_doutora'; end if;
  if length(btrim(coalesce(p_texto,''))) = 0 or length(p_texto) > 800 then raise exception 'texto_invalido'; end if;
  insert into public.mensagens (conversa_id, paciente_id, autor, autor_id, texto) values (c.id, c.paciente_id, pap, auth.uid(), p_texto);
  update public.conversas set situacao = 'respondida' where id = c.id;
  if pap = 'doutora' and p_efeito in ('liberar','pausar') and c.rotina_id is not null then
    update public.rotina set pausado = (p_efeito = 'pausar') where paciente_id = c.paciente_id and produto_id = (select produto_id from public.rotina where id = c.rotina_id);
  end if;
end $$;

create function public.organizar(p_conversa uuid, p_assunto text default null, p_situacao text default null) returns void language plpgsql security definer set search_path = '' as $$
declare pap text := interno.papel(); c public.conversas;
begin
  if pap is null then raise exception 'sem_acesso'; end if;
  select * into c from public.conversas where id = p_conversa for update;
  if not found then raise exception 'conversa_invalida'; end if;
  -- A atendente não rebaixa reação nem urgência, e só a doutora encerra assunto de saúde
  if pap = 'atendente' and p_assunto is not null and p_assunto <> c.assunto and (c.urgente or c.assunto = 'reacao') then raise exception 'so_a_doutora'; end if;
  if pap = 'atendente' and p_situacao is not null and p_situacao <> 'doutora' and (c.urgente or coalesce(p_assunto,c.assunto) <> 'consulta' or c.assunto <> 'consulta') then raise exception 'so_a_doutora'; end if;
  -- Trocar o assunto para "consulta" não dá à atendente o direito de responder no lugar da doutora
  if pap = 'atendente' and p_assunto = 'consulta' and c.assunto <> 'consulta' then raise exception 'so_a_doutora'; end if;
  update public.conversas set assunto = coalesce(p_assunto, assunto), situacao = coalesce(p_situacao, situacao),
    motivo = case when p_assunto is not null and p_assunto <> c.assunto then 'a ' || pap || ' escolheu esse assunto' else motivo end where id = c.id;
end $$;

create function public.criar_convite(p_paciente uuid) returns text language plpgsql security definer set search_path = '' as $$
declare abc constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; b bytea := extensions.gen_random_bytes(10); cod text := ''; i int;
begin
  if not interno.eh_equipe() then raise exception 'sem_acesso'; end if;
  if not exists (select 1 from public.pacientes where id = p_paciente and ativo and user_id is null) then raise exception 'paciente_ja_entrou'; end if;
  for i in 0..9 loop cod := cod || substr(abc, 1 + get_byte(b,i) % length(abc), 1); end loop;
  delete from interno.convites where paciente_id = p_paciente and usado_em is null;
  insert into interno.convites (paciente_id, hash, expira_em) values (p_paciente, extensions.digest(cod,'sha256'), now() + interval '7 days');
  return substr(cod,1,5) || '-' || substr(cod,6);
end $$;

create function public.usar_convite(p_codigo text, p_versao_termo text) returns boolean language plpgsql security definer set search_path = '' as $$
declare eu uuid := auth.uid(); conv interno.convites; limpo text := upper(regexp_replace(coalesce(p_codigo,''), '[^A-Za-z0-9]', '', 'g'));
begin
  if eu is null then raise exception 'sem_acesso'; end if;
  if exists (select 1 from public.equipe where user_id = eu) or interno.meu_paciente() is not null then raise exception 'conta_ja_usada'; end if;
  if (select count(*) from interno.tentativas where user_id = eu and quando > now() - interval '1 hour') >= 5 then raise exception 'muitas_tentativas'; end if;
  insert into interno.tentativas (user_id) values (eu);
  select * into conv from interno.convites where hash = extensions.digest(limpo,'sha256') and usado_em is null and expira_em > now() for update;
  if not found then return false; end if;         -- devolve falso (e não erro) para a tentativa ficar contada
  update public.pacientes set user_id = eu where id = conv.paciente_id and user_id is null and ativo;
  if not found then return false; end if;
  update interno.convites set usado_em = now() where id = conv.id;
  insert into public.aceites (user_id, versao) values (eu, p_versao_termo) on conflict do nothing;
  return true;
end $$;

-- Direitos do paciente (LGPD): baixar os dados e pedir exclusão
create function public.meus_dados() returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('paciente', (select to_jsonb(p) - 'user_id' from public.pacientes p where p.id = interno.meu_paciente()),
    'rotina', (select jsonb_agg(to_jsonb(r) || jsonb_build_object('produto', btrim(x.marca||' '||x.nome))) from public.rotina r join public.produtos x on x.id = r.produto_id where r.paciente_id = interno.meu_paciente()),
    'usos', (select jsonb_agg(to_jsonb(u)) from public.usos u where u.paciente_id = interno.meu_paciente()),
    'mensagens', (select jsonb_agg(jsonb_build_object('quando', m.criada_em, 'autor', m.autor, 'texto', m.texto) order by m.criada_em) from public.mensagens m where m.paciente_id = interno.meu_paciente()),
    'termos', (select jsonb_agg(to_jsonb(a) - 'user_id') from public.aceites a where a.user_id = auth.uid()))
$$;
create function public.pedir_exclusao() returns void language plpgsql security definer set search_path = '' as $$
begin
  if interno.meu_paciente() is null then raise exception 'sem_acesso'; end if;
  update public.pacientes set pediu_exclusao_em = now() where id = interno.meu_paciente();
end $$;

-- ---------- Registro de tudo que muda ----------
create function interno.anotar() returns trigger language plpgsql security definer set search_path = '' as $$
declare j jsonb := to_jsonb(coalesce(new, old));
begin
  insert into interno.registro (quem, tabela, acao, linha) values (auth.uid(), tg_table_name, tg_op, coalesce(j->>'id', j->>'rotina_id', j->>'user_id'));
  return coalesce(new, old);
end $$;
do $$ declare t text; begin
  foreach t in array array['equipe','pacientes','produtos','rotina','conversas','mensagens','perfil','aceites'] loop
    execute format('create trigger anotar after insert or update or delete on public.%I for each row execute function interno.anotar()', t);
  end loop; end $$;

-- Funções públicas: só para quem entrou
revoke all on all functions in schema public from public, anon;
grant execute on function public.quem_sou(), public.enviar_mensagem(text,text,text,uuid,text[],text), public.responder(uuid,text,text), public.organizar(uuid,text,text), public.criar_convite(uuid), public.usar_convite(text,text), public.meus_dados(), public.pedir_exclusao() to authenticated;
revoke all on all functions in schema interno from public, anon, authenticated;
grant execute on function interno.papel(), interno.eh_doutora(), interno.eh_equipe(), interno.meu_paciente() to authenticated;

insert into public.perfil (nome, registro, bio, formacao, endereco, prazo) values ('Dra. Michelle Diniz','CRM-MG 42308 | RQE 24395','Dermatologista, com foco em saúde e beleza da pele e referência em doenças imunomediadas.',
E'Medicina pela UFMG (2005)\nResidência médica na Santa Casa de Belo Horizonte\nMestrado em Saúde Pública pela UFMG\nDoutorado em Saúde do Adulto pela UFMG\nPreceptora da Residência de Dermatologia da Santa Casa de BH\nPresidente da SBD Regional Minas Gerais (gestão 2025/2026)','Rua dos Otoni, 735, sala 505, Santa Efigênia, Belo Horizonte','até 1 dia útil');
-- Fotos: produtos e perfil são públicas; fotos de paciente são privadas.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('publicas','publicas',true,3145728,array['image/jpeg','image/png','image/webp']),
  ('pacientes','pacientes',false,3145728,array['image/jpeg']) on conflict (id) do nothing;
create policy "publicas: doutora envia" on storage.objects for insert to authenticated with check (bucket_id = 'publicas' and (select interno.eh_doutora()));
create policy "pacientes: envia a sua" on storage.objects for insert to authenticated with check (bucket_id = 'pacientes' and (storage.foldername(name))[1] = (select interno.meu_paciente())::text);
create policy "pacientes: ver" on storage.objects for select to authenticated using (bucket_id = 'pacientes' and ((select interno.eh_equipe()) or (storage.foldername(name))[1] = (select interno.meu_paciente())::text));
-- Aviso na hora quando algo muda (as regras de acesso valem aqui também)
alter publication supabase_realtime add table public.conversas, public.mensagens, public.rotina, public.usos;
-- Receita em PDF: a doutora aprova e tudo entra de uma vez na rotina (ou nada entra, se der erro).
alter table public.rotina drop constraint if exists rotina_quantidade_check;
alter table public.rotina add constraint rotina_quantidade_check check (length(btrim(quantidade)) between 1 and 80);
alter table public.rotina drop constraint if exists rotina_atencao_check;
alter table public.rotina add constraint rotina_atencao_check check (length(atencao) <= 300);

create or replace function public.aprovar_receita(p_paciente uuid, p_itens jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare it jsonb; per text; prod uuid; n integer := 0;
begin
  if not interno.eh_doutora() then raise exception 'sem_acesso'; end if;
  perform 1 from public.pacientes where id = p_paciente and ativo for update;
  if not found then raise exception 'paciente_invalido'; end if;
  if p_itens is null or jsonb_typeof(p_itens) <> 'array' or jsonb_array_length(p_itens) not between 1 and 30 then raise exception 'receita_invalida'; end if;
  for it in select * from jsonb_array_elements(p_itens) loop
    prod := nullif(it->>'produto','')::uuid;
    if prod is not null then
      perform 1 from public.produtos where id = prod and ativo;
      if not found then raise exception 'produto_invalido'; end if;
    else
      -- produto novo: a doutora precisa ter dito se o paciente pode parar sozinho
      if coalesce(jsonb_typeof(it->'pode_parar'),'') <> 'boolean' then raise exception 'falta_dado'; end if;
      select id into prod from public.produtos where ativo and marca = '' and lower(nome) = lower(btrim(it->>'nome')) limit 1;
      if prod is null then
        insert into public.produtos (marca, nome, pode_parar) values ('', btrim(it->>'nome'), (it->>'pode_parar')::boolean) returning id into prod;
      elsif (select pode_parar from public.produtos where id = prod) <> (it->>'pode_parar')::boolean then raise exception 'falta_dado';
      end if;
    end if;
    if coalesce(jsonb_typeof(it->'periodos'),'') <> 'array' or jsonb_array_length(it->'periodos') = 0 then raise exception 'falta_dado'; end if;
    for per in select distinct x from jsonb_array_elements_text(it->'periodos') x loop
      -- o que estava pausado por reação continua pausado até a doutora liberar
      update public.rotina set quantidade = it->>'quantidade', onde = it->>'onde', ate_quando = it->>'ate_quando', atencao = coalesce(it->>'atencao','')
        where paciente_id = p_paciente and produto_id = prod and periodo = per;
      if not found then
        insert into public.rotina (paciente_id, produto_id, periodo, quantidade, onde, ate_quando, atencao, ordem)
        values (p_paciente, prod, per, it->>'quantidade', it->>'onde', it->>'ate_quando', coalesce(it->>'atencao',''),
          (select coalesce(max(ordem) + 1, 0) from public.rotina where paciente_id = p_paciente and periodo = per));
      end if;
      n := n + 1;
    end loop;
  end loop;
  return n;
end $$;
revoke all on function public.aprovar_receita(uuid, jsonb) from public, anon;
grant execute on function public.aprovar_receita(uuid, jsonb) to authenticated;
notify pgrst, 'reload schema';
-- Só para testar: produtos e pacientes INVENTADOS.
insert into public.produtos (marca, nome, foto, pode_parar) values
('Neutrogena','Deep Clean Gel de Limpeza','img/neutrogena-gel.webp',true),('La Roche-Posay','Anthelios UVMune 400 FPS 50+','img/anthelios.webp',true),('CeraVe','Loção Hidratante','img/cerave-locao.webp',true),('La Roche-Posay','Effaclar Duo (+)','img/effaclar-duo.webp',true),('La Roche-Posay','Toleriane Ultra','img/toleriane.webp',true),('Genérico','Prednisona 20 mg','img/prednisona.webp',false),('Vichy','Minéral 89','img/vichy-89.webp',true);
insert into public.pacientes (nome) values ('Ana Lopes'),('Carlos Menezes'),('Júlia Prado');
insert into public.rotina (paciente_id, produto_id, periodo, quantidade, onde, ate_quando, atencao, ordem)
select p.id, g.id, x.per, x.q, x.onde, x.ate, x.nota, x.o from (values
('Ana Lopes','Deep Clean Gel de Limpeza','m','ponta','Rosto','Uso contínuo','Enxágue com água fria.',0),('Ana Lopes','Loção Hidratante','m','pump','Rosto e pescoço','Uso contínuo','Espere secar antes do protetor.',1),('Ana Lopes','Anthelios UVMune 400 FPS 50+','m','dois','Rosto e pescoço','Uso contínuo','Reaplique se ficar no sol.',2),('Ana Lopes','Effaclar Duo (+)','n','ervilha','Rosto todo, longe dos olhos e da boca','Até a próxima consulta','Só à noite, com a pele seca.',0),
('Carlos Menezes','Prednisona 20 mg','m','comp','Pela boca, depois do café','Até a próxima consulta','Não pare por conta própria.',0),('Carlos Menezes','Toleriane Ultra','n','pump','Rosto','Uso contínuo','Camada fina.',0),
('Júlia Prado','Minéral 89','m','pump','Rosto','Uso contínuo','',0)) x(pac,prod,per,q,onde,ate,nota,o) join public.pacientes p on p.nome=x.pac join public.produtos g on g.nome=x.prod;
commit;
select 'Deu certo! Banco montado.' as resultado;
