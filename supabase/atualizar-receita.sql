-- Image Clinic: para o banco que JÁ existe. Cole tudo no SQL Editor e clique em Run. Pode rodar mais de uma vez.
begin;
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
commit;
select 'Deu certo! A receita em PDF está liberada.' as resultado;
