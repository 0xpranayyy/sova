// Shared by every page: the store link, the theme button, the owls' eyes, and
// things rising from behind their edge as you reach them.
(() => {
  // Paste the App Store link here once Sova is live, for example
  // "https://apps.apple.com/app/id1234567890". Until then, buttons go to the download section.
  const APP_STORE_URL = "";
  if (APP_STORE_URL) document.querySelectorAll(".js-store").forEach(a => { a.href = APP_STORE_URL; });
  document.querySelectorAll(".js-year").forEach(e => { e.textContent = new Date().getFullYear(); });

  const root = document.documentElement, calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  document.getElementById("theme").addEventListener("click", () => {
    const now = root.dataset.theme || (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
    root.dataset.theme = now === "dark" ? "light" : "dark";
    try { localStorage.setItem("sova-theme", root.dataset.theme); } catch (e) {}
  });

  // The edge that hides a thing also hides it from the observer, so watch its poster.
  const rising = [...document.querySelectorAll(".rise")];
  const seen = new IntersectionObserver(entries => entries.forEach(e => {
    if (!e.isIntersecting) return;
    seen.unobserve(e.target);
    rising.filter(r => r.closest("[data-stage]") === e.target).forEach((r, i) => setTimeout(() => r.classList.add("up"), i * 90));
  }), { threshold: .3 });
  document.querySelectorAll("[data-stage]").forEach(s => seen.observe(s));

  if (calm || !matchMedia("(hover: hover)").matches) return;
  const owls = [...document.querySelectorAll(".owl")].filter(o => o.querySelector(".pupil"));
  let queued = false;
  addEventListener("pointermove", e => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(() => {
      queued = false;
      for (const o of owls) {
        const b = o.getBoundingClientRect();
        if (b.bottom < 0 || b.top > innerHeight) continue;
        const x = e.clientX - (b.left + b.width / 2), y = e.clientY - (b.top + b.height * .4), d = Math.hypot(x, y) || 1, k = Math.min(1, d / 160) * 5;
        o.querySelectorAll(".pupil").forEach(p => p.setAttribute("transform", `translate(${(x / d * k).toFixed(2)} ${(y / d * k).toFixed(2)})`));
      }
    });
  }, { passive: true });
})();
