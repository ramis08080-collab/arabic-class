// Собирает папку www из файлов сайта (корень репозитория) для приложений iOS и Android.
// Запуск: node build-www.mjs && npx cap sync
import { cpSync, mkdirSync, rmSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
const ROOT = new URL('..', import.meta.url).pathname, WWW = new URL('www/', import.meta.url).pathname;
rmSync(WWW, { recursive: true, force: true }); mkdirSync(WWW, { recursive: true });
for (const f of ['manifest.webmanifest', 'privacy.html']) cpSync(ROOT + f, WWW + f);
for (const d of ['icons', 'img']) if (existsSync(ROOT + d)) cpSync(ROOT + d, WWW + d, { recursive: true });
// библиотека Supabase кладётся внутрь приложения, чтобы оно запускалось без обращения к CDN
cpSync(new URL('node_modules/@supabase/supabase-js/dist/umd/supabase.js', import.meta.url).pathname, WWW + 'supabase.js');
let html = readFileSync(ROOT + 'index.html', 'utf8');
const cdn = /<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/@supabase\/supabase-js@[^"]+"><\/script>/;
if (!cdn.test(html)) throw new Error('Не найден тег supabase-js в index.html');
html = html.replace(cdn, '<script src="supabase.js"></script>');
writeFileSync(WWW + 'index.html', html);
console.log('www готова');
