/* PWA worker for UJIAN SMPN 4 PRAYA.
 * Exam pages, API calls, authentication, questions and answers are NEVER cached.
 * All requests go to the live server to protect exam integrity and answer sync.
 */
const SW_VERSION = "ujian-smpn4-pwa-v1";

self.addEventListener("install", (event) => {
  self.skipWaiting();
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) => key.startsWith("ujian-smpn4-") && key !== SW_VERSION).map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== "GET" || url.origin !== self.location.origin) return;

  // No offline caching of the exam UI or any same-origin response.
  // Network-only ensures sessions, schedules, questions and submissions stay fresh.
  event.respondWith(fetch(request).catch(() => {
    if (request.mode === "navigate") {
      return new Response(
        "<!doctype html><html lang=\"id\"><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>Koneksi terputus</title><body style=\"font-family:system-ui;padding:2rem;text-align:center\"><h2>Koneksi internet terputus</h2><p>Aplikasi ujian membutuhkan koneksi internet. Periksa jaringan lalu muat ulang halaman.</p><button onclick=\"location.reload()\">Coba lagi</button></body></html>",
        { headers: { "Content-Type": "text/html; charset=utf-8" }, status: 503 }
      );
    }
    return Response.error();
  }));
});
