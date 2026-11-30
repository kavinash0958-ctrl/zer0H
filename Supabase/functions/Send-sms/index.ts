import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return new Response('Method not allowed', { status: 405, headers: cors });

  try {
    const authHeader = req.headers.get('Authorization') ?? '';
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const supabase = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: authHeader } } });
    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } });

    const { to, message } = await req.json();
    if (typeof to !== 'string' || typeof message !== 'string' || !message.trim() || message.length > 1200) {
      return new Response(JSON.stringify({ error: 'Valid phone number and message are required' }), { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } });
    }

    const accountSid = Deno.env.get('TWILIO_ACCOUNT_SID');
    const authToken = Deno.env.get('TWILIO_AUTH_TOKEN');
    const from = Deno.env.get('TWILIO_PHONE_NUMBER');
    if (!accountSid || !authToken || !from) throw new Error('SMS provider is not configured. Set TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN and TWILIO_PHONE_NUMBER.');

    // Resolve the admin destination on the server; never expose it in browser code.
    const recipient = to === 'admin' ? Deno.env.get('ADMIN_PHONE_NUMBER') : to;
    if (!recipient) throw new Error('Admin SMS destination is not configured. Set ADMIN_PHONE_NUMBER in Supabase Edge Function secrets.');
    let phone = recipient.replace(/[\s()-]/g, '');
    if (/^\d{10}$/.test(phone)) phone = `+91${phone}`;
    if (!/^\+[1-9]\d{7,14}$/.test(phone)) throw new Error('Phone number must be a valid international number (or a 10-digit Indian mobile).');

    const body = new URLSearchParams({ To: phone, From: from, Body: message });
    const response = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${accountSid}/Messages.json`, {
      method: 'POST',
      headers: { Authorization: `Basic ${btoa(`${accountSid}:${authToken}`)}`, 'Content-Type': 'application/x-www-form-urlencoded' },
      body,
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.message ?? 'SMS provider rejected the message');
    return new Response(JSON.stringify({ ok: true, sid: result.sid }), { headers: { ...cors, 'Content-Type': 'application/json' } });
  } catch (error) {
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : 'SMS failed' }), { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } });
  }
});
