// اختبار السيرفر محلياً بـ D1 وهمي فوق node:sqlite:  node worker/test.mjs
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import worker, { normPhone } from './src/index.js';

const db = new DatabaseSync(':memory:');
db.exec(readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));
const D1 = {
  prepare(sql) {
    let args = [];
    const st = {
      bind: (...a) => ((args = a), st),
      first: async () => db.prepare(sql).get(...args) ?? null,
      all: async () => ({ results: db.prepare(sql).all(...args) }),
      run: async () => ({ meta: { changes: Number(db.prepare(sql).run(...args).changes) } }),
    };
    return st;
  },
};
const env = { DB: D1, ADMIN_KEY: 'admin-secret' };
const call = async (method, path, body, headers = {}) => {
  const res = await worker.fetch(new Request('https://x' + path, {
    method, headers: { 'CF-Connecting-IP': '1.2.3.4', ...headers },
    body: body ? JSON.stringify(body) : undefined,
  }), env);
  return { status: res.status, data: await res.json() };
};

assert.equal(normPhone('07701234567'), '07701234567');
assert.equal(normPhone('+964 770 123 4567'), '07701234567');
assert.equal(normPhone('٠٧٧٠١٢٣٤٥٦٧'), '07701234567');
assert.equal(normPhone('12345'), null);

let r = await call('POST', '/listings', { type: 'gym', name: 'جم الأبطال', gov: 'بغداد', area: 'الكرادة', phone: '07701234567', gender: 'رجال', hack: 'x' });
assert.equal(r.status, 201); const { id, key } = r.data;
r = await call('POST', '/listings', { type: 'gym', name: 'x', gov: 'بغداد', phone: '0770' });
assert.equal(r.status, 400);
r = await call('POST', '/listings', { type: 'coach', name: 'كابتن علي', gov: 'لندن', phone: '07701234567' });
assert.equal(r.status, 400);

// قبل الموافقة ما يطلع
r = await call('GET', '/listings?type=gym'); assert.equal(r.data.items.length, 0);
// صاحبه يشوفه pending
r = await call('GET', `/listings/${id}`, null, { 'X-Edit-Key': key });
assert.equal(r.data.status, 'pending'); assert.equal(r.data.hack, undefined);
r = await call('GET', `/listings/${id}`, null, { 'X-Edit-Key': 'wrong' }); assert.equal(r.status, 404);
// الإدارة
r = await call('GET', '/admin/listings', null, { 'X-Admin-Key': 'nope' }); assert.equal(r.status, 403);
r = await call('GET', '/admin/listings', null, { 'X-Admin-Key': 'admin-secret' }); assert.equal(r.data.items.length, 1);
r = await call('POST', `/admin/listings/${id}/approve`, null, { 'X-Admin-Key': 'admin-secret' }); assert.equal(r.data.status, 'approved');
r = await call('GET', '/listings?type=gym&gov=' + encodeURIComponent('بغداد'));
assert.equal(r.data.items.length, 1); assert.equal(r.data.items[0].whatsapp, '07701234567'); assert.equal(r.data.items[0].gender, 'رجال');
assert.equal(r.data.items[0].key_hash, undefined);
r = await call('GET', '/listings?type=gym&gov=' + encodeURIComponent('البصرة')); assert.equal(r.data.items.length, 0);
// تعديل يرجّعه pending
r = await call('PUT', `/listings/${id}`, { name: 'جم الأبطال الجديد', gov: 'بغداد', phone: '07701234567' }, { 'X-Edit-Key': key });
assert.equal(r.data.status, 'pending');
r = await call('GET', '/listings?type=gym'); assert.equal(r.data.items.length, 0);
// رفض بسبب
r = await call('POST', `/admin/listings/${id}/reject`, { note: 'الرقم ما يرد' }, { 'X-Admin-Key': 'admin-secret' });
r = await call('GET', `/listings/${id}`, null, { 'X-Edit-Key': key }); assert.equal(r.data.note, 'الرقم ما يرد');
// حد التسجيل اليومي
for (let i = 0; i < 4; i++) await call('POST', '/listings', { type: 'coach', name: 'كابتن ' + i, gov: 'أربيل', phone: '07501234567' });
r = await call('POST', '/listings', { type: 'coach', name: 'كابتن 9', gov: 'أربيل', phone: '07501234567' }); assert.equal(r.status, 429);
// حذف
r = await call('DELETE', `/listings/${id}`, null, { 'X-Edit-Key': key }); assert.equal(r.data.ok, true);
r = await call('GET', `/listings/${id}`, null, { 'X-Edit-Key': key }); assert.equal(r.status, 404);
console.log('✓ كل اختبارات السيرفر نجحت');
