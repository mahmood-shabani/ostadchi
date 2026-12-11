const PAGES = {
  "/privacy": "https://raw.githubusercontent.com/mahmood-shabani/ostadchi/main/website/legal/privacy.html",
  "/terms": "https://raw.githubusercontent.com/mahmood-shabani/ostadchi/main/website/legal/terms.html"
};

async function handle(request, event) {
  const url = new URL(request.url);
  const key = url.pathname.endsWith("/") ? url.pathname.slice(0, -1) : url.pathname;
  const source = PAGES[key];
  if (!source) return new Response("Not found", { status: 404 });

  const cache = caches.default;
  let response = await cache.match(request);
  if (!response) {
    const upstream = await fetch(source, { cf: { cacheTtl: 300, cacheEverything: true } });
    if (!upstream.ok) return new Response("صفحه موقتاً در دسترس نیست.", { status: 503 });
    const headers = new Headers(upstream.headers);
    headers.set("content-type", "text/html; charset=utf-8");
    headers.set("cache-control", "public, max-age=300");
    headers.set("x-content-type-options", "nosniff");
    headers.set("referrer-policy", "strict-origin-when-cross-origin");
    response = new Response(await upstream.text(), { status: 200, headers });
    event.waitUntil(cache.put(request, response.clone()));
  }
  return response;
}

addEventListener("fetch", event => {
  event.respondWith(handle(event.request, event));
});
