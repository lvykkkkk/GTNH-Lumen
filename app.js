// 拖动对比。没有这段脚本时，图停在一半，照样看得出差别
for (const cmp of document.querySelectorAll(".cmp")) {
  const range = cmp.querySelector("input"), off = cmp.querySelector(".off"), on = cmp.querySelector(".on"), tabs = [...cmp.querySelectorAll(".tabs button")];
  const root = off.getAttribute("src").replace(/img\/.*$/, "img/");
  let moving = 0;
  const show = (x) => cmp.style.setProperty("--x", x + "%");
  const stop = () => { cancelAnimationFrame(moving); moving = 0; };
  range.addEventListener("input", () => { stop(); show(range.value); });

  // 换场景：两张都读好了再一起换，不会一半新一半旧
  let turn = 0;
  for (const tab of tabs) tab.addEventListener("click", async () => {
    const mine = ++turn, w = tab.dataset.w;
    for (const t of tabs) t.setAttribute("aria-pressed", String(t === tab));
    const set = (img, name) => { img.sizes = off.sizes; img.srcset = `${root}${name}-800.webp 800w, ${root}${name}.webp ${w}w`; img.src = `${root}${name}.webp`; return img; };
    const next = [set(new Image(), tab.dataset.off), set(new Image(), tab.dataset.on)];
    await Promise.all(next.map((i) => i.decode().catch(() => {})));
    if (mine !== turn) return;
    set(off, tab.dataset.off).alt = tab.dataset.altOff;
    set(on, tab.dataset.on).alt = tab.dataset.altOn;
  });

  // 刚打开时从右往左亮开一次，告诉人这里可以拖
  if ("first" in cmp.dataset && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
    show(100);
    Promise.all([off, on].map((i) => i.decode().catch(() => {}))).then(() => {
      const began = performance.now(), step = (now) => {
        const t = Math.min((now - began) / 1100, 1);
        show(100 - 50 * (1 - (1 - t) ** 3));
        moving = t < 1 ? requestAnimationFrame(step) : 0;
      };
      moving = requestAnimationFrame(step);
    });
  }
}
