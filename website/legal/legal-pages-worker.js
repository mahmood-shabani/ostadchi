const SUPABASE_URL = "https://lvadrcplahdvfwrunkce.supabase.co";
const SUPABASE_PUBLIC_KEY = "sb_publishable_q14BdoqW6BBRrfGoGoyoUw_ig9AIHoc";
async function latestRelease() {
  const response = await fetch(SUPABASE_URL + "/rest/v1/app_releases?select=version,build_number,release_notes,object_path,file_size,published_at&is_current=eq.true&limit=1", {
    headers: { "apikey": SUPABASE_PUBLIC_KEY, "authorization": "Bearer " + SUPABASE_PUBLIC_KEY }
  });
  if (!response.ok) throw new Error("release lookup failed");
  const rows = await response.json();
  return rows[0] || null;
}

const PAGES = {
  "/privacy": "https://raw.githubusercontent.com/mahmood-shabani/ostadchi/main/website/legal/privacy.html",
  "/terms": "https://raw.githubusercontent.com/mahmood-shabani/ostadchi/main/website/legal/terms.html"
};

const HOME = `<!doctype html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#102a43">
<meta name="description" content="مهارت و نیاز (MAHARAT O NIAZ)؛ سامانه معرفی استادکاران و جست‌وجوی متخصصان خدمات فنی، خودرو، ساختمانی، تراشکاری و لوازم یدکی در ایران.">
<meta name="keywords" content="مهارت و نیاز, استاد چی, MAHARAT O NIAZ, استادکار, استادکاران, جستجوی استادکار, خدمات فنی, تعمیرکار, متخصص خدمات, خدمات ساختمانی">
<meta name="robots" content="index,follow,max-image-preview:large">
<link rel="canonical" href="https://maharatoniaz.ir/">
<meta property="og:type" content="website">
<meta property="og:locale" content="fa_IR">
<meta property="og:site_name" content="مهارت و نیاز | MAHARAT O NIAZ">
<meta property="og:title" content="مهارت و نیاز | جست‌وجو و معرفی استادکاران">
<meta property="og:description" content="مهارت و نیاز؛ بستری برای معرفی مهارت‌ها و ارتباط کاربران با استادکاران و متخصصان خدمات.">
<meta property="og:url" content="https://maharatoniaz.ir/">
<meta name="twitter:card" content="summary">
<title>مهارت و نیاز (MAHARAT O NIAZ) | جست‌وجو و معرفی استادکاران</title>
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"Organization","name":"مهارت و نیاز","alternateName":["MAHARAT O NIAZ","استاد چی"],"url":"https://maharatoniaz.ir/","email":"maharatoniaz@gmail.com","description":"بستری برای معرفی استادکاران و ارتباط کاربران با متخصصان خدمات مختلف در ایران.","inLanguage":"fa-IR"}
</script>
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"WebSite","name":"مهارت و نیاز","alternateName":"MAHARAT O NIAZ","url":"https://maharatoniaz.ir/","inLanguage":"fa-IR"}
</script>
<style>
:root{--navy:#102a43;--blue:#176b87;--teal:#20a38a;--ink:#243b53;--muted:#627d98;--paper:#f5f8fb;--line:#e3ebf2}
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;font-family:Tahoma,Arial,sans-serif;color:var(--ink);line-height:2;background:#fff}
a{color:inherit;text-decoration:none}.wrap{width:min(1120px,calc(100% - 40px));margin:auto}
header{background:rgba(255,255,255,.96);border-bottom:1px solid var(--line);position:sticky;top:0;z-index:5;backdrop-filter:blur(10px)}
nav{height:76px;display:flex;align-items:center;justify-content:space-between;gap:24px}
.brand{display:flex;align-items:center;gap:11px;font-size:22px;font-weight:900;color:var(--navy)}
.logo{width:42px;height:42px;border-radius:14px;background:linear-gradient(145deg,var(--teal),var(--blue));display:grid;place-items:center;color:white;font-size:22px;box-shadow:0 7px 18px #176b8733}
.links{display:flex;align-items:center;gap:26px;color:#486581;font-size:14px}.links a:hover{color:var(--teal)}
.nav-cta{background:var(--navy);color:white;padding:9px 18px;border-radius:11px;font-size:13px}
.hero{background:radial-gradient(circle at 12% 20%,#1a789033,transparent 30%),linear-gradient(125deg,#102a43,#174d65 65%,#176b72);color:white;padding:82px 0 76px;overflow:hidden}
.hero-grid{display:grid;grid-template-columns:1.2fr .8fr;align-items:center;gap:54px}
.eyebrow{display:inline-flex;padding:5px 13px;border:1px solid #ffffff55;border-radius:30px;color:#c8f7eb;font-size:13px}
h1{font-size:clamp(32px,5vw,54px);line-height:1.55;margin:18px 0 14px;letter-spacing:-1px}
.hero p{font-size:17px;color:#d7e8f0;max-width:640px;margin:0 0 27px}
.hero-actions{display:flex;gap:12px;flex-wrap:wrap}.btn{display:inline-block;padding:12px 21px;border-radius:12px;font-weight:bold;font-size:14px}
.btn-light{background:#fff;color:var(--navy)}.btn-outline{border:1px solid #ffffff77;color:white}
.visual{position:relative;min-height:300px;display:grid;place-items:center}
.orbit{width:280px;height:280px;border-radius:50%;border:1px solid #ffffff3b;display:grid;place-items:center;box-shadow:0 0 0 28px #ffffff08,0 0 0 58px #ffffff05}
.orbit-core{width:170px;height:170px;border-radius:40px;transform:rotate(-8deg);background:linear-gradient(145deg,#ffffff,#d9f4ed);display:grid;place-items:center;color:var(--navy);font-size:60px;box-shadow:0 25px 65px #061c2b66}
.float{position:absolute;background:white;color:var(--navy);padding:10px 15px;border-radius:13px;box-shadow:0 12px 35px #061c2b44;font-size:13px;font-weight:bold}
.f1{top:25px;right:0}.f2{bottom:35px;left:0}.f3{bottom:0;right:35px}
section{padding:72px 0}.section-head{text-align:center;max-width:700px;margin:0 auto 34px}
.kicker{color:var(--teal);font-size:13px;font-weight:bold}.section-head h2{font-size:29px;color:var(--navy);margin:7px 0}.section-head p{color:var(--muted);margin:0}
.categories{background:var(--paper)}
.cards{display:grid;grid-template-columns:repeat(3,1fr);gap:16px}
.card{background:#fff;border:1px solid var(--line);border-radius:18px;padding:22px;display:flex;gap:15px;align-items:center;min-height:104px;box-shadow:0 5px 18px #102a4308}
.card-icon{width:48px;height:48px;flex:0 0 48px;border-radius:15px;background:#e8f6f3;display:grid;place-items:center;font-size:23px}
.card h3{margin:0;color:var(--navy);font-size:16px}.card p{margin:3px 0 0;color:var(--muted);font-size:12px}
.steps{display:grid;grid-template-columns:repeat(3,1fr);gap:22px}
.step{text-align:center;padding:24px 18px}.num{margin:auto;width:48px;height:48px;border-radius:16px;background:#e5f5f1;color:#087e70;font-size:20px;font-weight:bold;display:grid;place-items:center}
.step h3{color:var(--navy);font-size:17px;margin:12px 0 4px}.step p{font-size:13px;color:var(--muted);margin:0}
.callout{background:linear-gradient(120deg,#e9f7f4,#edf4fa);border:1px solid #dceeea;border-radius:24px;padding:34px;display:flex;justify-content:space-between;align-items:center;gap:20px}
.callout h2{color:var(--navy);margin:0 0 6px;font-size:24px}.callout p{color:var(--muted);margin:0;font-size:14px}.callout a{background:var(--teal);color:white;border-radius:12px;padding:11px 18px;white-space:nowrap;font-size:13px;font-weight:bold}
footer{background:#0d2336;color:#d4e1ea;padding:42px 0 22px}
.foot-grid{display:grid;grid-template-columns:1.3fr .7fr 1fr;gap:30px}.foot-brand{color:white;font-size:20px;font-weight:bold}.foot-grid p,.foot-grid a{font-size:13px;color:#a9bdcc}.foot-grid h3{font-size:14px;color:white;margin:0 0 10px}.foot-links{display:grid;gap:5px}.copyright{border-top:1px solid #ffffff1c;margin-top:28px;padding-top:15px;color:#8ca4b5;font-size:11px}
@media(max-width:760px){.links{display:none}.hero{padding:55px 0}.hero-grid{grid-template-columns:1fr;gap:15px}.visual{min-height:230px}.orbit{width:210px;height:210px}.orbit-core{width:130px;height:130px;font-size:46px}.cards{grid-template-columns:repeat(2,1fr)}.steps{grid-template-columns:1fr;gap:0}.callout{display:block}.callout a{display:inline-block;margin-top:18px}.foot-grid{grid-template-columns:1fr;gap:18px}section{padding:55px 0}}
@media(max-width:460px){.cards{grid-template-columns:1fr}.wrap{width:min(100% - 30px,1120px)}h1{font-size:31px}.hero p{font-size:15px}}
.download-section{padding:58px 0;background:#f5f8fb}.download-card{display:flex;align-items:center;gap:22px;padding:27px;border:1px solid #dfe9f0;border-radius:22px;background:#fff;box-shadow:0 12px 35px #102a4309}.download-icon{width:66px;height:66px;flex:0 0 66px;border-radius:20px;background:#e8f6f2;color:#13856f;display:grid;place-items:center;font-size:31px}.download-copy{flex:1;min-width:0}.download-copy h2{margin:4px 0;color:var(--navy);font-size:23px}.download-copy p{margin:0;color:var(--muted);font-size:13px}.release-meta{margin-top:10px;color:#365b77;font-size:12px;font-weight:bold}.release-notes{margin-top:5px;color:#718096;font-size:12px;white-space:pre-line}.download-button{display:inline-flex;align-items:center;justify-content:center;background:var(--teal);color:white;padding:13px 20px;border-radius:12px;white-space:nowrap;font-size:14px;font-weight:bold}.download-button.disabled{background:#aab7c4;pointer-events:none}.download-help{margin:12px 4px 0;color:#7a8a9b;font-size:11px}@media(max-width:600px){.download-card{display:grid;grid-template-columns:58px 1fr;gap:13px;padding:18px}.download-icon{width:58px;height:58px;flex-basis:58px}.download-copy h2{font-size:19px}.download-button{grid-column:1/-1;width:100%}}
</style>
</head>
<body>
<header><div class="wrap"><nav>
<a class="brand" href="/"><span class="logo">ا</span><span>مهارت و نیاز</span></a>
<div class="links"><a href="#about">درباره مهارت و نیاز</a><a href="#categories">حوزه‌های فعالیت</a><a href="#how">نحوه استفاده</a><a href="/terms">قوانین</a></div>
<a class="nav-cta" href="mailto:maharatoniaz@gmail.com">ارتباط با ما</a>
</nav></div></header>
<main>
<section class="hero" id="about"><div class="wrap hero-grid">
<div><span class="eyebrow">مهارت، تخصص، ارتباط</span><h1>برای هر کار،<br>یک استادکار ماهر پیدا کن.</h1>
<p>مهارت و نیاز بستری برای معرفی مهارت‌ها و خدمات متخصصان و ایجاد ارتباط میان کاربران و استادکاران است؛ ساده‌تر جست‌وجو کنید، بهتر انتخاب کنید و مستقیم درباره انجام کار گفت‌وگو کنید.</p>
<div class="hero-actions"><a class="btn btn-light" href="#categories">آشنایی با حوزه‌های فعالیت</a><a class="btn btn-outline" href="mailto:maharatoniaz@gmail.com">تماس با مهارت و نیاز</a></div></div>
<div class="visual" aria-hidden="true"><div class="orbit"><div class="orbit-core">⚒</div></div><div class="float f1">🛠 مهارت و تخصص</div><div class="float f2">📍 جست‌وجوی استادکار</div><div class="float f3">🤝 ارتباط آسان</div></div>
</div></section>
<section class="download-section" id="download"><div class="wrap"><div class="download-card">
<div class="download-icon">⬇</div><div class="download-copy"><span class="kicker">دریافت اپلیکیشن</span><h2>دانلود مستقیم مهارت و نیاز</h2><p>آخرین نسخه رسمی برنامه اندروید را مستقیماً از وب‌سایت مهارت و نیاز دریافت و نصب کنید.</p>
<div id="release-meta" class="release-meta">در حال بررسی آخرین نسخه…</div><div id="release-notes" class="release-notes"></div></div>
<a id="download-button" class="download-button disabled" href="#" aria-disabled="true">در حال دریافت اطلاعات…</a>
</div><p class="download-help">پس از دانلود فایل APK، آن را باز کنید و مراحل نصب را انجام دهید. برای به‌روزرسانی، فایل را با امضای رسمی مهارت و نیاز نصب کنید.</p></div></section>
<section class="categories" id="categories"><div class="wrap">
<div class="section-head"><span class="kicker">حوزه‌های خدمات</span><h2>مهارت و نیاز برای چه کارهایی است؟</h2><p>از خدمات فنی و تعمیراتی تا کارهای ساختمانی؛ حوزه‌های متنوع مهارتی در یک بستر.</p></div>
<div class="cards">
<div class="card"><span class="card-icon">🚗</span><div><h3>خودرو</h3><p>تعمیر و خدمات تخصصی خودرو</p></div></div>
<div class="card"><span class="card-icon">🚜</span><div><h3>ماشین‌آلات سنگین</h3><p>خدمات و مهارت‌های ماشین‌آلات</p></div></div>
<div class="card"><span class="card-icon">⚙️</span><div><h3>تراشکاری</h3><p>خدمات تراش و قطعه‌سازی</p></div></div>
<div class="card"><span class="card-icon">🔩</span><div><h3>لوازم یدکی</h3><p>قطعات و خدمات مرتبط</p></div></div>
<div class="card"><span class="card-icon">🧰</span><div><h3>خدمات فنی</h3><p>تعمیرات و مهارت‌های کاربردی</p></div></div>
<div class="card"><span class="card-icon">🏗️</span><div><h3>ساختمانی</h3><p>خدمات اجرایی و مصالح ساختمانی</p></div></div>
</div></div></section>
<section id="how"><div class="wrap"><div class="section-head"><span class="kicker">شروع ساده</span><h2>مسیر ارتباط در مهارت و نیاز</h2><p>هدف مهارت و نیاز کوتاه‌تر کردن مسیر پیدا کردن متخصص و ارتباط با اوست.</p></div>
<div class="steps"><div class="step"><div class="num">۱</div><h3>جست‌وجو و بررسی</h3><p>استادکاران و حوزه‌های مهارتی موردنیاز را بررسی کنید.</p></div><div class="step"><div class="num">۲</div><h3>انتخاب متخصص</h3><p>اطلاعات حرفه‌ای و نمونه‌کارهای ارائه‌شده را با دقت ببینید.</p></div><div class="step"><div class="num">۳</div><h3>ارتباط و توافق</h3><p>برای جزئیات، هزینه و زمان انجام کار مستقیماً با طرف مقابل به توافق برسید.</p></div></div></div></section>
<section style="padding-top:0"><div class="wrap"><div class="callout"><div><h2>مهارتت را معرفی کن؛ فرصت‌های تازه بساز.</h2><p>مهارت و نیاز برای دیده‌شدن تخصص‌ها و آسان‌تر شدن ارتباط کاربران و استادکاران شکل گرفته است.</p></div><a href="mailto:maharatoniaz@gmail.com">ارتباط با پشتیبانی</a></div></div></section>
</main>
<footer><div class="wrap"><div class="foot-grid">
<div><div class="foot-brand">مهارت و نیاز</div><p>بستری برای ارتباط کاربران با استادکاران و متخصصان خدمات مختلف. انتخاب آگاهانه و توافق روشن، پایه یک همکاری خوب است.</p></div>
<div><h3>دسترسی سریع</h3><div class="foot-links"><a href="#about">درباره مهارت و نیاز</a><a href="#categories">حوزه‌های فعالیت</a><a href="/terms">شرایط و قوانین استفاده</a><a href="/privacy">سیاست حفظ حریم خصوصی</a></div></div>
<div><h3>ارتباط با ما</h3><div class="foot-links"><a href="mailto:maharatoniaz@gmail.com">maharatoniaz@gmail.com</a><span>پشتیبانی و پیگیری درخواست‌ها</span></div></div>
</div><div class="copyright">© کلیه حقوق این وب‌سایت متعلق به مهارت و نیاز است.</div></div></footer>
<script>
(async function(){
 const meta=document.getElementById('release-meta');
 const notes=document.getElementById('release-notes');
 const button=document.getElementById('download-button');
 try{
  const response=await fetch('/api/latest-release',{cache:'no-store'});
  if(!response.ok)throw new Error('not available');
  const release=await response.json();
  if(!release){meta.textContent='هنوز نسخه‌ای برای دانلود منتشر نشده است.';button.textContent='به‌زودی';return;}
  meta.textContent='نسخه '+release.version+' · ساخت '+release.build_number+' · '+(Number(release.file_size)/1024/1024).toFixed(1)+' مگابایت';
  notes.textContent=release.release_notes||'آخرین نسخه رسمی مهارت و نیاز';
  button.href='/download';button.textContent='دانلود فایل APK';button.classList.remove('disabled');button.removeAttribute('aria-disabled');
 }catch(e){meta.textContent='اطلاعات نسخه فعلاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.';button.textContent='دانلود موقتاً در دسترس نیست';}
})();
</script>
</body></html>`;

async function handle(request, event) {
  const url = new URL(request.url);
  const key = url.pathname.endsWith("/") ? url.pathname.slice(0, -1) : url.pathname;
  if (key === "/api/latest-release") {
    try {
      const release = await latestRelease();
      return new Response(JSON.stringify(release), {headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store","x-content-type-options":"nosniff"}});
    } catch (_) {
      return new Response(JSON.stringify({error:"release_unavailable"}), {status:503,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store"}});
    }
  }
  if (key === "/download") {
    try {
      const release = await latestRelease();
      if (!release) return new Response("هنوز نسخه‌ای برای دانلود منتشر نشده است.", {status:404,headers:{"content-type":"text/plain; charset=utf-8"}});
      const objectPath = release.object_path.split("/").map(encodeURIComponent).join("/");
      return Response.redirect(SUPABASE_URL + "/storage/v1/object/public/app-releases/" + objectPath, 302);
    } catch (_) {
      return new Response("دریافت فایل در حال حاضر ممکن نیست.", {status:503,headers:{"content-type":"text/plain; charset=utf-8"}});
    }
  }
  if (key === "/robots.txt") {
    return new Response("User-agent: *\\nAllow: /\\nSitemap: https://maharatoniaz.ir/sitemap.xml\\n", {headers:{"content-type":"text/plain; charset=utf-8","cache-control":"public, max-age=3600"}});
  }
  if (key === "/sitemap.xml") {
    const xml = '<?xml version="1.0" encoding="UTF-8"?>' +
      '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' +
      '<url><loc>https://maharatoniaz.ir/</loc></url>' +
      '<url><loc>https://maharatoniaz.ir/terms</loc></url>' +
      '<url><loc>https://maharatoniaz.ir/privacy</loc></url>' +
      '</urlset>';
    return new Response(xml, {headers:{"content-type":"application/xml; charset=utf-8","cache-control":"public, max-age=3600"}});
  }
  if (key === "" || key === "/") {
    return new Response(HOME, {headers:{"content-type":"text/html; charset=utf-8","cache-control":"public, max-age=300","x-content-type-options":"nosniff","referrer-policy":"strict-origin-when-cross-origin"}});
  }
  const source = PAGES[key];
  if (!source) return new Response("Not found", {status:404});
  const cache = caches.default;
  let response = await cache.match(request);
  if (!response) {
    const upstream = await fetch(source, {cf:{cacheTtl:300,cacheEverything:true}});
    if (!upstream.ok) return new Response("صفحه موقتاً در دسترس نیست.", {status:503});
    const headers = new Headers(upstream.headers);
    headers.set("content-type","text/html; charset=utf-8");
    headers.set("cache-control","public, max-age=300");
    headers.set("x-content-type-options","nosniff");
    headers.set("referrer-policy","strict-origin-when-cross-origin");
    response = new Response(await upstream.text(), {status:200,headers});
    event.waitUntil(cache.put(request,response.clone()));
  }
  return response;
}
addEventListener("fetch", event => {event.respondWith(handle(event.request,event));});
