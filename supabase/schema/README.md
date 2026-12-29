# Banco do PointBot Admin

`pointbot-schema.sql` é a estrutura completa do banco que está no ar no Supabase (projeto `pointbot-admin`),
exportada em 29/12/2026 só com leitura. Até então ela só existia no Supabase: as migrations B02 a B06 tinham sido
coladas no SQL Editor e não estavam no repositório.

## O que tem e o que não tem
- Tem: tipos, 20 tabelas, chaves, índices, a view `events_display`, 57 funções, 29 gatilhos, RLS, 64 políticas,
  permissões das funções e das tabelas, o bucket `event-artworks` e o gatilho que liga o RLS em tabela nova.
- Não tem: os dados (eventos, preços, publicações, histórico), os usuários do Auth, os arquivos das artes e os segredos
  (`BOT_API_KEY`). Para levar os dados junto é preciso um backup à parte (Supabase > Database > Backups, ou `pg_dump`).

## Recriar em um projeto novo
1. Crie um projeto Supabase novo e vazio.
2. SQL Editor: cole e rode `pointbot-schema.sql` inteiro.
3. Publique as Edge Functions `admin-users` (com Verify JWT) e `bot-api` (sem Verify JWT) e crie o segredo `BOT_API_KEY`.
4. Crie o usuário Master em Authentication > Users e o perfil dele em `profiles` com `role = 'ADMIN_MASTER'`.

Não rode este arquivo no projeto atual: tudo já existe lá e ele vai dar erro.

## Atenção ao workflow `supabase.yml`
Ele roda em todo push que mexe em `supabase/**` e faz `supabase db push` e `supabase functions deploy`.
Por isso este arquivo fica em `supabase/schema/` e não em `supabase/migrations/`. Se um dia os segredos do workflow
forem cadastrados, o `functions deploy` publica a `bot-api` com Verify JWT ligado (não existe `supabase/config.toml`
dizendo o contrário), e o bot para de receber os dados. Antes de cadastrar os segredos, crie o `config.toml` com
`[functions.bot-api] verify_jwt = false`.
