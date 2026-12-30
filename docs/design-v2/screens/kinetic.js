// Rafça V2 — Kinetic Micro-Interactions for Live Stitch Mockups
(function () {
  function init() {
    const file = (window.location.pathname || "").split("/").pop() || "";

    // 1. Animate blurred ambient background orbs
    document.querySelectorAll('[class*="blur-"]').forEach((el, idx) => {
      if (el.offsetWidth > 100 && el.offsetHeight > 100) {
        el.classList.add("rafca-aura");
        el.style.animationDelay = (idx * 1.4) + "s";
      }
    });

    // 2. Shimmer on amber gradient primary CTAs
    document.querySelectorAll("button").forEach((btn) => {
      const cls = btn.className || "";
      const txt = (btn.textContent || "").trim();
      if (
        cls.includes("from-amber") ||
        cls.includes("bg-amber") ||
        cls.includes("bg-[#F59E0B]") ||
        cls.includes("bg-gradient") ||
        txt.includes("Başla") ||
        txt.includes("Kitabı Ekle") ||
        txt.includes("AI ile Netleştir")
      ) {
        btn.classList.add("rafca-shimmer");
      }
      if (
        btn.offsetWidth >= 52 &&
        btn.offsetWidth <= 92 &&
        Math.abs(btn.offsetWidth - btn.offsetHeight) < 8 &&
        cls.includes("rounded-full")
      ) {
        btn.classList.add("rafca-orb-pulse");
      }
    });

    // 3. Optical laser beam detection
    document.querySelectorAll("div").forEach((el) => {
      const cls = el.className || "";
      const h = el.offsetHeight;
      const w = el.offsetWidth;
      if (
        h >= 1 &&
        h <= 8 &&
        w >= 180 &&
        (cls.includes("teal") || cls.includes("2DD4BF") || cls.includes("laser") || cls.includes("beam") || cls.includes("from-transparent"))
      ) {
        el.classList.add(file.includes("03_camera") ? "rafca-laser-wide" : "rafca-laser");
      }
    });

    // 4. Staggered reveal on main cards & sections
    const cards = Array.from(
      document.querySelectorAll("article, section > div[class*='rounded-'], main > div[class*='rounded-']")
    ).slice(0, 12);
    cards.forEach((card, i) => {
      card.classList.add("rafca-reveal");
      card.style.animationDelay = (i * 75) + "ms";
      if (card.offsetHeight > 60 && card.offsetHeight < 220) {
        card.classList.add("rafca-card-interactive");
      }
    });

    // 5. Interactive 3D spines (Onboarding & Library Home)
    document.querySelectorAll("div, button").forEach((el) => {
      const w = el.offsetWidth;
      const h = el.offsetHeight;
      if (w >= 20 && w <= 56 && h >= 72 && h <= 220) {
        const style = window.getComputedStyle(el);
        if (style.borderRadius !== "0px" && style.backgroundColor !== "rgba(0, 0, 0, 0)") {
          el.classList.add("rafca-spine");
          el.addEventListener("click", () => {
            document.querySelectorAll(".rafca-spine.is-active").forEach((s) => s.classList.remove("is-active"));
            el.classList.add("is-active");
          });
        }
      }
    });

    // 6. Confidence progress bars
    document.querySelectorAll("div").forEach((el) => {
      const cls = el.className || "";
      if (el.offsetHeight >= 2 && el.offsetHeight <= 8 && el.offsetWidth > 60 && el.offsetWidth < 340) {
        if (cls.includes("bg-teal") || cls.includes("bg-[#2DD4BF]") || cls.includes("bg-amber") || cls.includes("bg-emerald")) {
          el.classList.add("rafca-bar-fill");
        }
      }
    });

    // 7. Interactive pill toggles (filters, camera modes, reading status, scan tabs)
    document.querySelectorAll("button").forEach((btn) => {
      const txt = (btn.textContent || "").trim();
      if (
        ["Tümü", "Okunuyor", "Okunacak", "Okundu", "Ödünçtekiler", "RAF SIRTI", "BARKOD", "CANLI AR"].includes(txt) ||
        txt.startsWith("Eşleşenler") ||
        txt.startsWith("İncele") ||
        txt.startsWith("Tanınamadı")
      ) {
        btn.addEventListener("click", () => {
          const parent = btn.parentElement;
          if (!parent) return;
          Array.from(parent.children).forEach((sib) => {
            if (sib.tagName === "BUTTON") {
              sib.style.opacity = sib === btn ? "1" : "0.68";
              sib.style.transform = sib === btn ? "scale(1.03)" : "scale(1)";
              sib.style.transition = "all 0.22s ease";
            }
          });
        });
      }
    });

    // 8. AR floating pills on Camera AR screen
    if (file.includes("03_camera")) {
      document.querySelectorAll("div, button").forEach((el, idx) => {
        const txt = (el.textContent || "").trim();
        if (txt.includes("OKUNDU") || txt.includes("OKUNACAK") || txt.includes("LİSTEYE EKLE")) {
          if (el.offsetHeight < 48 && el.offsetWidth < 260) {
            el.classList.add("rafca-ar-badge");
            el.style.animationDelay = ((idx % 3) * 0.55) + "s";
          }
        }
      });
    }

    // 9. 3D tilt on Book Detail cover
    if (file.includes("05_book_detail")) {
      const coverImg = document.querySelector("img");
      const target = coverImg ? (coverImg.closest("div[class*='rounded']") || coverImg) : null;
      if (target) {
        target.classList.add("rafca-tilt-3d");
        document.addEventListener("mousemove", (e) => {
          const rect = target.getBoundingClientRect();
          const cx = rect.left + rect.width / 2;
          const cy = rect.top + rect.height / 2;
          const dx = Math.max(-1, Math.min(1, (e.clientX - cx) / 220));
          const dy = Math.max(-1, Math.min(1, (e.clientY - cy) / 220));
          target.style.transform = `perspective(700px) rotateY(${(dx * 10).toFixed(1)}deg) rotateX(${(-dy * 8).toFixed(1)}deg) scale(1.02)`;
        });
        document.addEventListener("mouseleave", () => {
          target.style.transform = "perspective(700px) rotateY(0deg) rotateX(0deg) scale(1)";
        });
      }
    }

    // 10. Notify parent gallery when user clicks main navigation links inside iframe
    document.addEventListener("click", (e) => {
      const btn = e.target.closest("button");
      if (!btn || !window.parent || window.parent === window) return;
      const txt = (btn.textContent || "").trim();
      if (txt.includes("Başla") || txt.includes("Atla") || txt.includes("Kitabı Ekle")) {
        window.parent.postMessage({ type: "rafca-nav", screen: "02_library_home" }, "*");
      } else if (btn.classList.contains("rafca-orb-pulse") && file.includes("02_library")) {
        window.parent.postMessage({ type: "rafca-nav", screen: "03_camera_ar" }, "*");
      } else if (btn.classList.contains("rafca-orb-pulse") && file.includes("03_camera")) {
        window.parent.postMessage({ type: "rafca-nav", screen: "04_scan_results" }, "*");
      }
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
