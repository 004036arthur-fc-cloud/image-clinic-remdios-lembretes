-- Só para testar: produtos e pacientes INVENTADOS.
insert into public.produtos (marca, nome, foto, pode_parar) values
('Neutrogena','Deep Clean Gel de Limpeza','img/neutrogena-gel.webp',true),('La Roche-Posay','Anthelios UVMune 400 FPS 50+','img/anthelios.webp',true),('CeraVe','Loção Hidratante','img/cerave-locao.webp',true),('La Roche-Posay','Effaclar Duo (+)','img/effaclar-duo.webp',true),('La Roche-Posay','Toleriane Ultra','img/toleriane.webp',true),('Genérico','Prednisona 20 mg','img/prednisona.webp',false),('Vichy','Minéral 89','img/vichy-89.webp',true);
insert into public.pacientes (nome) values ('Ana Lopes'),('Carlos Menezes'),('Júlia Prado');
insert into public.rotina (paciente_id, produto_id, periodo, quantidade, onde, ate_quando, atencao, ordem)
select p.id, g.id, x.per, x.q, x.onde, x.ate, x.nota, x.o from (values
('Ana Lopes','Deep Clean Gel de Limpeza','m','ponta','Rosto','Uso contínuo','Enxágue com água fria.',0),('Ana Lopes','Loção Hidratante','m','pump','Rosto e pescoço','Uso contínuo','Espere secar antes do protetor.',1),('Ana Lopes','Anthelios UVMune 400 FPS 50+','m','dois','Rosto e pescoço','Uso contínuo','Reaplique se ficar no sol.',2),('Ana Lopes','Effaclar Duo (+)','n','ervilha','Rosto todo, longe dos olhos e da boca','Até a próxima consulta','Só à noite, com a pele seca.',0),
('Carlos Menezes','Prednisona 20 mg','m','comp','Pela boca, depois do café','Até a próxima consulta','Não pare por conta própria.',0),('Carlos Menezes','Toleriane Ultra','n','pump','Rosto','Uso contínuo','Camada fina.',0),
('Júlia Prado','Minéral 89','m','pump','Rosto','Uso contínuo','',0)) x(pac,prod,per,q,onde,ate,nota,o) join public.pacientes p on p.nome=x.pac join public.produtos g on g.nome=x.prod;
