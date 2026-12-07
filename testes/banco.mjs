import { PGlite } from '@electric-sql/pglite'; import { pgcrypto } from '@electric-sql/pglite/contrib/pgcrypto'; import fs from 'fs';
export async function abrir(){ const db=new PGlite({extensions:{pgcrypto}});
 await db.exec(`create schema extensions; create schema auth; create role anon; create role authenticated;
  create table auth.users(id uuid primary key default gen_random_uuid(), email text);
  create function auth.jwt() returns jsonb language sql stable as $$ select coalesce(nullif(current_setting('request.jwt.claims',true),''),'{}')::jsonb $$;
  create function auth.uid() returns uuid language sql stable as $$ select (auth.jwt()->>'sub')::uuid $$;
  grant usage on schema auth, public to anon, authenticated; grant execute on all functions in schema auth to anon, authenticated;
  alter default privileges in schema public grant all on tables to anon, authenticated; alter default privileges in schema public grant all on functions to anon, authenticated;
  create schema storage; create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]); create table storage.objects(id uuid default gen_random_uuid(),bucket_id text,name text); alter table storage.objects enable row level security; grant usage on schema storage to authenticated; grant all on storage.objects to authenticated;
  create function storage.foldername(name text) returns text[] language sql immutable as $$ select (string_to_array(name,'/'))[1:array_length(string_to_array(name,'/'),1)-1] $$; create publication supabase_realtime;`);
 for(const f of fs.readdirSync(new URL('../supabase/migrations/',import.meta.url)).sort()) await db.exec(fs.readFileSync(new URL('../supabase/migrations/'+f,import.meta.url),'utf8'));
 const como=async(u,sql,par=[],aal='aal1')=>db.transaction(async t=>{await t.query(`select set_config('request.jwt.claims',$1,true)`,[u?JSON.stringify({sub:u,aal}):'']);await t.exec(`set local role ${u?'authenticated':'anon'}`);return t.query(sql,par)});
 const novo=async e=>(await db.query('insert into auth.users(email) values($1) returning id',[e])).rows[0].id; return{db,como,novo}; }
