// Isolamento de origem para o jogo no GitHub Pages (escrito para o projeto).
// O Godot com linhas de execução precisa de SharedArrayBuffer, que o navegador só libera com os cabeçalhos
// Cross-Origin-Opener-Policy e Cross-Origin-Embedder-Policy. O Pages não os manda; este service worker
// os acrescenta em cada resposta. Na página, o mesmo arquivo registra o worker e recarrega uma vez.
if (typeof window === "undefined") {
  self.addEventListener("install", () => self.skipWaiting());
  self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));
  self.addEventListener("fetch", (e) => {
    const r = e.request;
    if (r.cache === "only-if-cached" && r.mode !== "same-origin") return;
    e.respondWith(fetch(r).then((res) => {
      if (res.status === 0) return res;
      const h = new Headers(res.headers);
      h.set("Cross-Origin-Embedder-Policy", "require-corp");
      h.set("Cross-Origin-Opener-Policy", "same-origin");
      h.set("Cross-Origin-Resource-Policy", "cross-origin");
      return new Response(res.body, { status: res.status, statusText: res.statusText, headers: h });
    }));
  });
} else if (!window.crossOriginIsolated && window.isSecureContext && "serviceWorker" in navigator) {
  navigator.serviceWorker.register(document.currentScript.src).then((reg) => {
    if (!navigator.serviceWorker.controller && !sessionStorage.getItem("coi-recarregou")) {
      sessionStorage.setItem("coi-recarregou", "1");
      const vai = () => window.location.reload();
      if (reg.active) vai(); else (reg.installing || reg.waiting).addEventListener("statechange", (ev) => { if (ev.target.state === "activated") vai(); });
    }
  });
}
