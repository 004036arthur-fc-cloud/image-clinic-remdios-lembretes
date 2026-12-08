# Image Clinic

> Versão de teste. **Nunca coloque neste repositório** dados de pacientes, senhas ou a chave secreta do servidor.

| Pasta | O que é |
|---|---|
| `paciente` | Site do paciente |
| `doutora` | Site da doutora e da atendente |
| `supabase` | Banco de dados e regras de quem vê o quê |
| `testes` | Testes automáticos |

# Como colocar no ar

Dois sites separados (`paciente` e `doutora`) ligados ao mesmo servidor (Supabase).
**Até o passo 7, use só pacientes inventados.**

## 1. Criar as contas (a Dra. Michelle, com o e-mail da clínica)
- Supabase (o servidor): https://supabase.com
- Um lugar para os sites, por exemplo Netlify: https://www.netlify.com

As contas precisam ser da clínica, porque é ela quem responde pelos dados.

## 2. Criar o servidor
No Supabase: **New project**, região **South America (São Paulo)**.

## 3. Montar o banco
No **SQL Editor**, cole tudo o que está em `supabase/montar-banco.sql` e clique em **Run**, uma vez só.

Se o banco já foi montado antes de 8/12/2026, rode também `supabase/atualizar-receita.sql`.

## 4. Configurar o login (menu Authentication)
- **URL Configuration**: em Site URL, o endereço do site do paciente. Em Redirect URLs, o endereço do site da doutora.
- **Email**: deixe ligado, com senha mínima de 12.
- **Enquanto `email:false` em `paciente/config.js`** (só para testes): em Authentication > Sign In / Providers, desligue **Confirm email**. Ligue de novo antes de receber pacientes de verdade.
- **Multi-Factor**: TOTP ligado.
- **Email Templates**: em "Magic Link" e em "Confirm signup", troque o link por `Seu código é {{ .Token }}`. Sem isso o paciente não recebe o código.
- **SMTP**: ligue um serviço de envio de e-mail. O envio que vem de fábrica serve só para teste e não chega a pacientes.

## 5. Dar acesso à doutora
Authentication > Users > **Add user** (ela digita a própria senha). Depois rode `supabase/1_dar_acesso_a_doutora.sql` com o e-mail dela. No primeiro acesso o site mostra um QR para o Google Authenticator.

## 6. Publicar os sites
1. Em `paciente/config.js` e `doutora/config.js`, preencha `url` e `chave` (Project Settings > API Keys, a chave **publishable**). **Nunca** use a chave secreta.
2. No Netlify: **Add new site > Import from GitHub**, escolha este repositório e coloque `paciente` em **Publish directory**. Repita para um segundo site, com `doutora`. São dois sites, com dois endereços. Toda mudança no GitHub atualiza os dois sozinha.

## 7. Antes do primeiro paciente de verdade
- [ ] Um programador revisar a segurança
- [ ] Um advogado revisar `paciente/privacidade.html` e a adequação à LGPD
- [ ] Plano pago do Supabase (o grátis pausa sozinho e não faz cópia de segurança)
- [ ] Testar a leitura com receitas do programa que a clínica usa, sempre com nomes inventados
- [ ] A Dra. Michelle aprovar todos os textos de saúde do app
- [ ] Combinar quem olha as mensagens urgentes, e em que horário. O app ainda **não** manda aviso para o celular da doutora
- [ ] Ligar **Confirm email** no Supabase e trocar `email:false` por `email:true` no `paciente/config.js`. Antes, apagar os cadastros de teste
- [ ] Trocar `teste:true` por `teste:false` nos dois `config.js`

## Testes
`npm install`, depois `node testes/seguranca.mjs` (banco) e `python3 testes/sites.py` (sites, precisa do Playwright).
