// Rafça V3 — Apple iOS 26 Fluid Micro-Interactions
(function () {
  function init() {
    const file = (window.location.pathname || "").split("/").pop() || "";

    // 1. Staggered critically-damped entrance for cards & feature blocks
    const blocks = Array.from(
      document.querySelectorAll("section, main > div, article")
    ).filter((el) => el.offsetHeight > 44 && el.offsetHeight < 520).slice(0, 10);
    blocks.forEach((b, idx) => {
      b.classList.add("apple-reveal");
      b.style.animationDelay = (idx * 55) + "ms";
    });

    // 2. Enhance floating nav / glass pills
    document.querySelectorAll("nav, footer, [class*='backdrop-blur']").forEach((el) => {
      if (el.offsetHeight > 30 && el.offsetHeight < 100) {
        el.classList.add("apple-glass");
      }
    });

    // 3. Interactive book spines in Shelf Strip
    if (file.includes("02_library")) {
      const titles = [
        "Suç ve Ceza · Raf #02",
        "Kürk Mantolu Madonna · Raf #03",
        "Saatleri Ayarlama Enstitüsü · Raf #04",
        "Beyaz Kale · Raf #05",
        "Dune · Raf #06",
        "Tutunamayanlar · Raf #07",
      ];
      const spines = [];
      document.querySelectorAll("div, button").forEach((el) => {
        const w = el.offsetWidth;
        const h = el.offsetHeight;
        if (w >= 18 && w <= 56 && h >= 70 && h <= 190) {
          const st = window.getComputedStyle(el);
          if (st.backgroundColor !== "rgba(0, 0, 0, 0)" && st.backgroundColor !== "rgb(255, 255, 255)") {
            spines.push(el);
          }
        }
      });
      const captionEl = Array.from(document.querySelectorAll("span, p, div")).find(
        (el) => el.children.length === 0 && (el.textContent || "").includes("Saatleri Ayarlama")
      );
      spines.forEach((sp, i) => {
        sp.classList.add("apple-spine");
        sp.addEventListener("click", () => {
          spines.forEach((s) => s.classList.remove("is-selected"));
          sp.classList.add("is-selected");
          if (captionEl) {
            captionEl.textContent = titles[i % titles.length];
          }
        });
      });
    }

    // 4. Filter pills & iOS Segmented controls live active state
    document.querySelectorAll("button").forEach((btn) => {
      const txt = (btn.textContent || "").trim();
      const isPill =
        ["Tümü", "Okunuyor", "Okunacak", "Okundu", "Ödünçte", "RAF SIRTI", "BARKOD", "CANLI AR"].includes(txt) ||
        txt.startsWith("Eşleşenler") ||
        txt.startsWith("İncele") ||
        txt.startsWith("Tanınamadı");
      if (isPill) {
        btn.addEventListener("click", () => {
          const parent = btn.parentElement;
          if (!parent) return;
          Array.from(parent.children).forEach((sib) => {
            if (sib.tagName === "BUTTON") {
              const active = sib === btn;
              sib.style.opacity = active ? "1" : "0.65";
              sib.style.fontWeight = active ? "600" : "500";
            }
          });
        });
      }
    });

    // 5. Visual Intelligence AR pills subtle floating motion
    if (file.includes("03_camera")) {
      document.querySelectorAll("div, button").forEach((el, idx) => {
        const txt = (el.textContent || "").trim();
        if (
          (txt.includes("Okundu") || txt.includes("Okunacak") || txt.includes("Ekle")) &&
          el.offsetHeight < 46 &&
          el.offsetWidth < 250 &&
          el.offsetWidth > 80
        ) {
          el.classList.add("apple-ar-pill");
          el.style.animationDelay = ((idx % 3) * 0.5) + "s";
        }
      });
    }

    // 6. Subtle physical 3D tilt on Book Detail cover
    if (file.includes("05_book_detail")) {
      const cover = document.querySelector("img");
      const wrap = cover ? (cover.closest("div") || cover) : null;
      if (wrap) {
        wrap.classList.add("apple-cover-tilt");
        document.addEventListener("mousemove", (e) => {
          const r = wrap.getBoundingClientRect();
          const dx = Math.max(-1, Math.min(1, (e.clientX - (r.left + r.width / 2)) / 240));
          const dy = Math.max(-1, Math.min(1, (e.clientY - (r.top + r.height / 2)) / 240));
          wrap.style.transform = `perspective(800px) rotateY(${(dx * 7).toFixed(1)}deg) rotateX(${(-dy * 5).toFixed(1)}deg)`;
        });
        document.addEventListener("mouseleave", () => {
          wrap.style.transform = "perspective(800px) rotateY(0deg) rotateX(0deg)";
        });
      }
    }

    // 7. Interactive navigation between screens inside the gallery phone
    document.addEventListener("click", (e) => {
      const btn = e.target.closest("button, a");
      if (!btn || !window.parent || window.parent === window) return;
      const txt = (btn.textContent || "").trim();
      const cls = btn.className || "";
      if (txt === "Devam Et" || txt.includes("Kütüphaneye Ekle") || txt.startsWith("Ekle (")) {
        window.parent.postMessage({ type: "rafca-v3-nav", screen: "02_library" }, "*");
      } else if (file.includes("02_library") && (btn.querySelector("svg") || cls.includes("rounded-full")) && btn.offsetWidth >= 48 && btn.offsetWidth <= 72 && btn.getBoundingClientRect().top > 500) {
        window.parent.postMessage({ type: "rafca-v3-nav", screen: "03_camera_ar" }, "*");
      } else if (file.includes("03_camera") && btn.offsetWidth >= 60 && btn.offsetWidth <= 90 && btn.getBoundingClientRect().top > 580) {
        window.parent.postMessage({ type: "rafca-v3-nav", screen: "04_scan_results" }, "*");
      }
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
