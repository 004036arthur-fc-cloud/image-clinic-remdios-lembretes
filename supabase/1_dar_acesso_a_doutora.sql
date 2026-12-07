-- Rode DEPOIS de criar a conta da doutora em Authentication > Users.
-- Troque o e-mail abaixo pelo e-mail dela.
insert into public.equipe (user_id, papel, nome)
select id, 'doutora', 'Dra. Michelle Diniz' from auth.users where email = 'TROQUE@PELO-EMAIL.COM';

-- Para a atendente, repita trocando o e-mail, o nome e usando 'atendente':
-- insert into public.equipe (user_id, papel, nome) select id, 'atendente', 'Nome' from auth.users where email = '...';
