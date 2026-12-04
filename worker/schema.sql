-- دليل الجمات والكباتن. يتنفذ كل نشر (IF NOT EXISTS) فآمن.
CREATE TABLE IF NOT EXISTS listings (
  id        TEXT PRIMARY KEY,
  type      TEXT NOT NULL,            -- gym | coach
  status    TEXT NOT NULL,            -- pending | approved | rejected
  name      TEXT NOT NULL,
  gov       TEXT NOT NULL,            -- المحافظة
  area      TEXT NOT NULL DEFAULT '',
  data      TEXT NOT NULL DEFAULT '{}', -- باقي الحقول JSON
  phone     TEXT NOT NULL,
  whatsapp  TEXT NOT NULL DEFAULT '',
  key_hash  TEXT NOT NULL,            -- sha256 لمفتاح التعديل
  ip_hash   TEXT NOT NULL DEFAULT '',
  note      TEXT NOT NULL DEFAULT '', -- سبب الرفض
  created   INTEGER NOT NULL,
  updated   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_listings_browse ON listings (status, type, gov);
CREATE INDEX IF NOT EXISTS idx_listings_ip ON listings (ip_hash, created);
