// سيرفر دليل الجمات والكباتن (Cloudflare Worker + D1).
//
// عام:
//   GET    /listings?type=gym|coach&gov=بغداد   الموافق عليهم بس
//   POST   /listings                           تسجيل جديد ← pending، يرجّع {id, key}
// لصاحب التسجيل (هيدر X-Edit-Key):
//   GET    /listings/:id                       مع الحالة وسبب الرفض
//   PUT    /listings/:id                       تعديل ← يرجع pending
//   DELETE /listings/:id
// للإدارة (هيدر X-Admin-Key = secret ADMIN_KEY):
//   GET    /admin/listings?status=pending
//   POST   /admin/listings/:id/approve
//   POST   /admin/listings/:id/reject   {note}
//   DELETE /admin/listings/:id

export const TYPES = ['gym', 'coach'];
export const GOVS = [
  'بغداد', 'البصرة', 'نينوى', 'أربيل', 'السليمانية', 'دهوك', 'حلبجة',
  'كركوك', 'الأنبار', 'ديالى', 'صلاح الدين', 'بابل', 'كربلاء', 'النجف',
  'واسط', 'القادسية', 'ذي قار', 'ميسان', 'المثنى',
];

// الحقول الإضافية المسموحة لكل نوع، وأقصى طول.
const EXTRA = {
  gym: { address: 200, gender: 20, hours: 120, price: 120, about: 600 },
  coach: {
    gender: 20, specialty: 200, gyms: 200, online: 5, price: 120, about: 600,
  },
};

const MAX_PER_IP_PER_DAY = 5;
const DAY = 86400000;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type,X-Edit-Key,X-Admin-Key',
};

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS },
  });

const err = (msg, status = 400) => json({ error: msg }, status);

async function sha256(s) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s));
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function randomId(bytes) {
  const a = crypto.getRandomValues(new Uint8Array(bytes));
  return [...a].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function eqConst(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

const clean = (v, max) =>
  typeof v === 'string' ? v.replace(/[\u0000-\u001f]/g, ' ').trim().slice(0, max) : '';

/// رقم عراقي: يقبل 07xxxxxxxxx أو 9647xxxxxxxxx أو +964…، ويرجّع 07xxxxxxxxx.
export function normPhone(v) {
  if (typeof v !== 'string') return null;
  const ar = '٠١٢٣٤٥٦٧٨٩';
  let d = v.replace(/[٠-٩]/g, (c) => String(ar.indexOf(c))).replace(/\D/g, '');
  if (d.startsWith('00964')) d = d.slice(5);
  else if (d.startsWith('964')) d = d.slice(3);
  if (d.startsWith('7')) d = '0' + d;
  return /^07\d{9}$/.test(d) ? d : null;
}

/// يتحقق من التسجيل ويرجّع {row} أو {error}.
export function validate(body) {
  if (!body || typeof body !== 'object') return { error: 'بيانات غلط' };
  const type = body.type;
  if (!TYPES.includes(type)) return { error: 'النوع غلط' };
  const name = clean(body.name, 80);
  if (name.length < 2) return { error: 'الاسم قصير' };
  const gov = clean(body.gov, 30);
  if (!GOVS.includes(gov)) return { error: 'اختار المحافظة' };
  const area = clean(body.area, 80);
  const phone = normPhone(body.phone);
  if (!phone) return { error: 'رقم الهاتف لازم يكون عراقي مثل 07xxxxxxxxx' };
  let whatsapp = '';
  if (body.whatsapp) {
    whatsapp = normPhone(body.whatsapp);
    if (!whatsapp) return { error: 'رقم الواتساب غلط' };
  }
  const data = {};
  for (const [k, max] of Object.entries(EXTRA[type])) {
    const v = clean(body[k], max);
    if (v) data[k] = v;
  }
  return { row: { type, name, gov, area, phone, whatsapp, data: JSON.stringify(data) } };
}

const publicView = (r) => ({
  id: r.id,
  type: r.type,
  name: r.name,
  gov: r.gov,
  area: r.area,
  phone: r.phone,
  whatsapp: r.whatsapp || r.phone,
  ...JSON.parse(r.data || '{}'),
  updated: r.updated,
});

const ownerView = (r) => ({ ...publicView(r), status: r.status, note: r.note });

async function readBody(req) {
  try {
    const t = await req.text();
    if (t.length > 8000) return null;
    return JSON.parse(t);
  } catch {
    return null;
  }
}

async function owned(env, req, id) {
  const key = req.headers.get('X-Edit-Key') || '';
  const r = await env.DB.prepare('SELECT * FROM listings WHERE id = ?').bind(id).first();
  if (!r || !key || !eqConst(await sha256(key), r.key_hash)) return null;
  return r;
}

export default {
  async fetch(req, env) {
    if (req.method === 'OPTIONS') return new Response(null, { headers: CORS });
    const url = new URL(req.url);
    const parts = url.pathname.split('/').filter(Boolean);
    const now = Date.now();

    try {
      // ---------------- عام ----------------
      if (parts[0] === 'listings' && parts.length === 1) {
        if (req.method === 'GET') {
          const type = url.searchParams.get('type');
          const gov = url.searchParams.get('gov');
          if (!TYPES.includes(type)) return err('النوع غلط');
          let sql = "SELECT * FROM listings WHERE status = 'approved' AND type = ?";
          const args = [type];
          if (gov) {
            sql += ' AND gov = ?';
            args.push(gov);
          }
          sql += ' ORDER BY updated DESC LIMIT 500';
          const { results } = await env.DB.prepare(sql).bind(...args).all();
          return json({ items: results.map(publicView) });
        }
        if (req.method === 'POST') {
          const v = validate(await readBody(req));
          if (v.error) return err(v.error);
          const ip = req.headers.get('CF-Connecting-IP') || '';
          const ipHash = ip ? (await sha256('ip:' + ip)).slice(0, 32) : '';
          if (ipHash) {
            const c = await env.DB.prepare(
              'SELECT COUNT(*) AS n FROM listings WHERE ip_hash = ? AND created > ?',
            ).bind(ipHash, now - DAY).first();
            if ((c?.n ?? 0) >= MAX_PER_IP_PER_DAY) return err('سجلت هواية اليوم، حاول باجر', 429);
          }
          const id = randomId(8);
          const key = randomId(16);
          const r = v.row;
          await env.DB.prepare(
            `INSERT INTO listings (id, type, status, name, gov, area, data, phone, whatsapp, key_hash, ip_hash, created, updated)
             VALUES (?, ?, 'pending', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          ).bind(id, r.type, r.name, r.gov, r.area, r.data, r.phone, r.whatsapp,
            await sha256(key), ipHash, now, now).run();
          return json({ id, key, status: 'pending' }, 201);
        }
      }

      if (parts[0] === 'listings' && parts.length === 2) {
        const r = await owned(env, req, parts[1]);
        if (!r) return err('ما لكيناه أو المفتاح غلط', 404);
        if (req.method === 'GET') return json(ownerView(r));
        if (req.method === 'DELETE') {
          await env.DB.prepare('DELETE FROM listings WHERE id = ?').bind(r.id).run();
          return json({ ok: true });
        }
        if (req.method === 'PUT') {
          const body = await readBody(req);
          const v = validate({ ...(body || {}), type: r.type });
          if (v.error) return err(v.error);
          const n = v.row;
          await env.DB.prepare(
            `UPDATE listings SET name = ?, gov = ?, area = ?, data = ?, phone = ?, whatsapp = ?,
             status = 'pending', note = '', updated = ? WHERE id = ?`,
          ).bind(n.name, n.gov, n.area, n.data, n.phone, n.whatsapp, now, r.id).run();
          return json({ ok: true, status: 'pending' });
        }
      }

      // ---------------- الإدارة ----------------
      if (parts[0] === 'admin') {
        if (!env.ADMIN_KEY || !eqConst(req.headers.get('X-Admin-Key') || '', env.ADMIN_KEY)) {
          return err('مو مسموح', 403);
        }
        if (parts[1] === 'listings' && parts.length === 2 && req.method === 'GET') {
          const status = url.searchParams.get('status') || 'pending';
          const { results } = await env.DB.prepare(
            'SELECT * FROM listings WHERE status = ? ORDER BY created ASC LIMIT 500',
          ).bind(status).all();
          return json({ items: results.map(ownerView) });
        }
        if (parts[1] === 'listings' && parts.length >= 3) {
          const id = parts[2];
          if (req.method === 'DELETE' && parts.length === 3) {
            await env.DB.prepare('DELETE FROM listings WHERE id = ?').bind(id).run();
            return json({ ok: true });
          }
          if (req.method === 'POST' && (parts[3] === 'approve' || parts[3] === 'reject')) {
            const body = (await readBody(req)) || {};
            const status = parts[3] === 'approve' ? 'approved' : 'rejected';
            const note = status === 'rejected' ? clean(body.note, 200) : '';
            const res = await env.DB.prepare(
              'UPDATE listings SET status = ?, note = ? WHERE id = ?',
            ).bind(status, note, id).run();
            if (!res.meta?.changes) return err('ما لكيناه', 404);
            return json({ ok: true, status });
          }
        }
      }

      if (parts.length === 0) return json({ ok: true, name: 'gym-assistant-api' });
      return err('مو موجود', 404);
    } catch (e) {
      return err('صار خطأ بالسيرفر', 500);
    }
  },
};
