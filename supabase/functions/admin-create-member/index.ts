import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': Deno.env.get('APP_ORIGIN') ?? '',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Vary': 'Origin',
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }
  if (request.method !== 'POST') {
    return Response.json({ error: 'Method not allowed' }, { status: 405, headers: corsHeaders })
  }

  const authorization = request.headers.get('Authorization')
  if (!authorization) {
    return Response.json({ error: 'Authentication required' }, { status: 401, headers: corsHeaders })
  }

  const url = Deno.env.get('SUPABASE_URL')
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
  if (!url || !anonKey || !serviceKey) {
    return Response.json({ error: 'Member invitation service is not configured' }, { status: 500, headers: corsHeaders })
  }

  const callerClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  })
  const { data: { user }, error: authError } = await callerClient.auth.getUser()
  if (authError || !user) {
    return Response.json({ error: 'Invalid authentication' }, { status: 401, headers: corsHeaders })
  }

  const { data: caller, error: roleError } = await callerClient
    .from('profiles')
    .select('role,status')
    .eq('id', user.id)
    .single()
  if (roleError || caller?.role !== 'admin' || caller.status !== 'active') {
    return Response.json({ error: 'Administrator access required' }, { status: 403, headers: corsHeaders })
  }

  let input: { email?: string; full_name?: string; phone?: string }
  try {
    input = await request.json()
  } catch {
    return Response.json({ error: 'Invalid request body' }, { status: 400, headers: corsHeaders })
  }
  const email = input.email?.trim().toLowerCase()
  const fullName = input.full_name?.trim()
  const phone = input.phone?.trim() ?? ''
  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !fullName || fullName.length > 120 || phone.length > 32) {
    return Response.json({ error: 'Enter a valid email, name, and phone number' }, { status: 400, headers: corsHeaders })
  }

  const adminClient = createClient(url, serviceKey, { auth: { persistSession: false } })
  const { data, error } = await adminClient.auth.admin.inviteUserByEmail(email, {
    data: { full_name: fullName, phone },
  })
  if (error) {
    return Response.json({ error: error.message }, { status: 400, headers: corsHeaders })
  }

  await adminClient.from('audit_logs').insert({
    actor_id: user.id,
    member_id: data.user.id,
    action: 'member_invited',
    entity_type: 'profile',
    entity_id: data.user.id,
    details: { email },
  })
  return Response.json({ member_id: data.user.id }, { status: 201, headers: corsHeaders })
})
