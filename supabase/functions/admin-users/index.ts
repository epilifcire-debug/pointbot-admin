// Edge Function: o Master cria/edita administradores. A service_role fica só aqui (env do Supabase).
import { createClient } from 'npm:@supabase/supabase-js@2'

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } })

const emailRe = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
const uuidRe = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return json({ error: 'Método não permitido.' }, 405)

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } })

  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '')
  const { data: u, error: ue } = await admin.auth.getUser(token)
  if (ue || !u.user) return json({ error: 'Sessão inválida. Entre novamente.' }, 401)

  const { data: me } = await admin.from('profiles').select('role, active').eq('user_id', u.user.id).maybeSingle()
  if (!me || !me.active || me.role !== 'ADMIN_MASTER')
    return json({ error: 'Somente o administrador Master pode fazer isso.' }, 403)

  let b: Record<string, unknown>
  try { b = await req.json() } catch { return json({ error: 'Pedido inválido.' }, 400) }
  const log = (action: string, entity_id: string, details: object) =>
    admin.from('audit_log').insert({ user_id: u.user.id, action, entity: 'profile', entity_id, details })

  if (b.action === 'create') {
    const name = String(b.name ?? '').trim()
    const email = String(b.email ?? '').trim().toLowerCase()
    const password = String(b.password ?? '')
    if (name.length < 2 || name.length > 80) return json({ error: 'Informe o nome (2 a 80 caracteres).' }, 400)
    if (!emailRe.test(email)) return json({ error: 'E-mail inválido.' }, 400)
    if (password.length < 10) return json({ error: 'A senha inicial deve ter pelo menos 10 caracteres.' }, 400)
    const can_publish = b.can_publish === true
    const active = b.active !== false

    const { data: created, error: ce } = await admin.auth.admin.createUser({ email, password, email_confirm: true })
    if (ce || !created.user) return json({ error: 'Não foi possível criar o usuário. O e-mail já pode estar cadastrado.' }, 400)

    // role é sempre ADMIN: este endpoint nunca cria Master
    const { error: pe } = await admin.from('profiles').insert({
      user_id: created.user.id, name, email, role: 'ADMIN', active, can_publish, created_by: u.user.id,
    })
    if (pe) {
      await admin.auth.admin.deleteUser(created.user.id)
      return json({ error: 'Não foi possível salvar o perfil.' }, 500)
    }
    if (!active) await admin.auth.admin.updateUserById(created.user.id, { ban_duration: '876000h' })
    await log('admin_created', created.user.id, { email, can_publish, active })
    return json({ ok: true, user_id: created.user.id })
  }

  // demais ações exigem um administrador (nunca o Master) como alvo
  const target = String(b.user_id ?? '')
  if (!uuidRe.test(target)) return json({ error: 'Usuário inválido.' }, 400)
  const { data: tp } = await admin.from('profiles').select('role').eq('user_id', target).maybeSingle()
  if (!tp) return json({ error: 'Usuário não encontrado.' }, 404)
  if (tp.role === 'ADMIN_MASTER') return json({ error: 'A conta Master não pode ser alterada por aqui.' }, 403)

  if (b.action === 'update') {
    const patch: Record<string, unknown> = {}
    if (typeof b.name === 'string') {
      const n = b.name.trim()
      if (n.length < 2 || n.length > 80) return json({ error: 'Nome inválido.' }, 400)
      patch.name = n
    }
    if (typeof b.active === 'boolean') patch.active = b.active
    if (typeof b.can_publish === 'boolean') patch.can_publish = b.can_publish
    if (!Object.keys(patch).length) return json({ error: 'Nada para alterar.' }, 400)
    const { error } = await admin.from('profiles').update(patch).eq('user_id', target)
    if (error) return json({ error: 'Não foi possível salvar.' }, 500)
    if (typeof patch.active === 'boolean')
      await admin.auth.admin.updateUserById(target, { ban_duration: patch.active ? 'none' : '876000h' })
    await log('admin_updated', target, patch)
    return json({ ok: true })
  }

  if (b.action === 'reset_password') {
    const password = String(b.password ?? '')
    if (password.length < 10) return json({ error: 'A senha deve ter pelo menos 10 caracteres.' }, 400)
    const { error } = await admin.auth.admin.updateUserById(target, { password })
    if (error) return json({ error: 'Não foi possível alterar a senha.' }, 500)
    await log('admin_password_reset', target, {})
    return json({ ok: true })
  }

  return json({ error: 'Ação desconhecida.' }, 400)
})
