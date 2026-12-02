/* Ujian SMPN4: worker minimal untuk mode aplikasi. Tidak menyimpan halaman, soal,
   token, jawaban, atau respons API ke cache perangkat. Ujian tetap online. */
self.addEventListener("install", () => {
  self.skipWaiting();
});

self.addEventListener("activate", (event) => {
  event.waitUntil(self.clients.claim());
});

/* Sengaja tidak memasang fetch handler/cache agar data ujian selalu diminta
   langsung dari server dan tidak disajikan dari cache lama. */
