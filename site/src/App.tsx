import { useState } from "react";
import { motion } from "framer-motion";
import {
  ArrowRight,
  BookMarked,
  Check,
  Github,
  Globe,
  HardDrive,
  Lock,
  ShieldCheck,
  Smartphone,
} from "lucide-react";
import { WordPopCaptions } from "@/components/ui/mg-cap-word-pop";
import { IPhoneShowcase } from "@/components/ui/iphone-showcase";
import { FamilyTray } from "@/components/ui/family-tray";
import { ShelfPlayground } from "@/components/ui/shelf-playground";
import { COPY, type Lang } from "@/data/rafca-content";

export function App() {
  const [lang, setLang] = useState<Lang>("tr");
  const t = COPY[lang];

  return (
    <div className="min-h-screen bg-white text-[#111113]">
      {/* Floating Apple iOS 26 Liquid Glass Navbar */}
      <header className="sticky top-0 z-40 px-4 pt-4">
        <div className="mx-auto max-w-5xl">
          <nav className="liquid-glass flex items-center justify-between rounded-full px-4 py-2.5 sm:px-5">
            <a
              href="#"
              className="inline-flex items-center gap-2.5 text-[15px] font-bold tracking-[-0.02em] text-[#111113]"
            >
              <span className="flex h-8 w-8 items-center justify-center rounded-full bg-[#0088FF] text-white shadow-[0_4px_12px_rgba(0,136,255,0.35)]">
                <BookMarked className="h-4 w-4" />
              </span>
              <span>Rafça</span>
            </a>

            <div className="hidden md:flex items-center gap-6 text-[13px] font-medium text-[#6E6E73]">
              <a href="#workflow" className="hover:text-[#111113] transition-colors">
                {t.nav.workflow}
              </a>
              <a href="#shelf" className="hover:text-[#111113] transition-colors">
                {t.nav.shelf}
              </a>
              <a href="#privacy" className="hover:text-[#111113] transition-colors">
                {t.nav.privacy}
              </a>
            </div>

            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={() => setLang(lang === "tr" ? "en" : "tr")}
                className="inline-flex items-center gap-1.5 rounded-full bg-[#F2F2F7] px-3 py-1.5 text-xs font-semibold text-[#111113] hover:bg-[#E5E5EA] transition cursor-pointer"
                aria-label="Switch language"
              >
                <Globe className="h-3.5 w-3.5 text-[#6E6E73]" />
                <span>{lang === "tr" ? "EN" : "TR"}</span>
              </button>

              <a
                href="https://github.com/kutluhangil/Rafca"
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 rounded-full bg-[#111113] px-3.5 py-1.5 text-xs font-semibold text-white hover:bg-[#2C2C2E] active:scale-[0.97] transition"
              >
                <Github className="h-3.5 w-3.5" />
                <span>{t.nav.cta}</span>
              </a>
            </div>
          </nav>
        </div>
      </header>

      <main>
        {/* HERO: Editorial Family.co composition + Word Pop Captions + Interactive iPhone */}
        <section className="mx-auto max-w-6xl px-5 pt-14 pb-20 sm:pt-20 sm:pb-28">
          <div className="grid items-center gap-14 lg:grid-cols-12 lg:gap-12">
            {/* Left narrative column */}
            <motion.div
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
              className="lg:col-span-6 space-y-7"
            >
              <h1 className="text-[40px] sm:text-[54px] font-bold tracking-[-0.04em] leading-[1.04] text-[#111113]">
                {t.hero.title}
              </h1>

              <p className="max-w-xl text-base sm:text-[18px] leading-[1.55] text-[#6E6E73]">
                {t.hero.subtitle}
              </p>

              {/* 21st.dev Word Pop Captions integrated component */}
              <WordPopCaptions scenes={t.hero.wordPopScenes} />

              {/* Primary CTAs */}
              <div className="flex flex-wrap items-center gap-3 pt-1">
                <a
                  href="#shelf"
                  className="inline-flex items-center gap-2 rounded-full bg-[#0088FF] px-6 py-3.5 text-sm font-semibold text-white shadow-[0_12px_28px_-8px_rgba(0,136,255,0.55)] hover:bg-[#0074DC] active:scale-[0.97] transition"
                >
                  <span>{t.hero.primaryCta}</span>
                  <ArrowRight className="h-4 w-4" />
                </a>
                <a
                  href="/privacy/"
                  className="inline-flex items-center gap-2 rounded-full bg-[#F5F5F7] px-6 py-3.5 text-sm font-semibold text-[#111113] ring-1 ring-black/6 hover:bg-[#EBEBF0] active:scale-[0.97] transition"
                >
                  <ShieldCheck className="h-4 w-4 text-[#0088FF]" />
                  <span>{t.hero.secondaryCta}</span>
                </a>
              </div>
            </motion.div>

            {/* Right interactive iPhone 16 Pro showcase */}
            <motion.div
              initial={{ opacity: 0, y: 18 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.55, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
              className="lg:col-span-6 flex justify-center"
            >
              <IPhoneShowcase lang={lang} />
            </motion.div>
          </div>
        </section>

        {/* WORKFLOW: Family.co-style height-morphing interactive tray */}
        <section
          id="workflow"
          className="scroll-mt-24 border-t border-black/6 bg-[#FAFAFC] py-20 sm:py-28 px-5"
        >
          <div className="mx-auto max-w-5xl">
            <div className="mx-auto mb-12 max-w-2xl text-center space-y-3">
              <h2 className="text-3xl sm:text-[42px] font-bold tracking-[-0.035em] leading-[1.1] text-[#111113]">
                {t.tray.heading}
              </h2>
              <p className="text-base sm:text-[17px] text-[#6E6E73]">
                {t.tray.subheading}
              </p>
            </div>

            <FamilyTray lang={lang} />
          </div>
        </section>

        {/* SHELF STRIP PLAYGROUND */}
        <section id="shelf" className="scroll-mt-24 py-20 sm:py-28 px-5">
          <div className="mx-auto max-w-5xl">
            <div className="mx-auto mb-12 max-w-2xl text-center space-y-3">
              <h2 className="text-3xl sm:text-[42px] font-bold tracking-[-0.035em] leading-[1.1] text-[#111113]">
                {t.playground.heading}
              </h2>
              <p className="text-base sm:text-[17px] text-[#6E6E73]">
                {t.playground.subheading}
              </p>
            </div>

            <ShelfPlayground lang={lang} />
          </div>
        </section>

        {/* LOCAL-FIRST PRIVACY ARCHITECTURE */}
        <section
          id="privacy"
          className="scroll-mt-24 border-t border-black/6 bg-[#FAFAFC] py-20 sm:py-28 px-5"
        >
          <div className="mx-auto max-w-5xl">
            <div className="mx-auto mb-12 max-w-2xl text-center space-y-3">
              <h2 className="text-3xl sm:text-[42px] font-bold tracking-[-0.035em] leading-[1.1] text-[#111113]">
                {t.privacy.heading}
              </h2>
              <p className="text-base sm:text-[17px] text-[#6E6E73]">
                {t.privacy.subheading}
              </p>
            </div>

            <div className="grid gap-6 md:grid-cols-2">
              <div className="family-card rounded-[28px] p-7 sm:p-8 space-y-5">
                <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-[#E6F8EB] text-[#248A3D]">
                  <Smartphone className="h-5 w-5" />
                </div>
                <h3 className="text-xl font-bold tracking-[-0.02em] text-[#111113]">
                  {t.privacy.onDeviceTitle}
                </h3>
                <ul className="space-y-3">
                  {t.privacy.onDeviceItems.map((item) => (
                    <li
                      key={item}
                      className="flex items-start gap-2.5 text-[15px] text-[#6E6E73]"
                    >
                      <Check className="mt-1 h-4 w-4 shrink-0 text-[#248A3D]" />
                      <span>{item}</span>
                    </li>
                  ))}
                </ul>
              </div>

              <div className="family-card rounded-[28px] p-7 sm:p-8 space-y-5">
                <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-[#E5F2FF] text-[#0088FF]">
                  <HardDrive className="h-5 w-5" />
                </div>
                <h3 className="text-xl font-bold tracking-[-0.02em] text-[#111113]">
                  {t.privacy.networkTitle}
                </h3>
                <ul className="space-y-3">
                  {t.privacy.networkItems.map((item) => (
                    <li
                      key={item}
                      className="flex items-start gap-2.5 text-[15px] text-[#6E6E73]"
                    >
                      <Lock className="mt-1 h-4 w-4 shrink-0 text-[#0088FF]" />
                      <span>{item}</span>
                    </li>
                  ))}
                </ul>
              </div>
            </div>

            <div className="mt-8 text-center">
              <a
                href="/privacy/"
                className="inline-flex items-center gap-2 rounded-full bg-white px-5 py-2.5 text-sm font-semibold text-[#111113] shadow-xs ring-1 ring-black/8 hover:bg-[#F5F5F7] transition"
              >
                <ShieldCheck className="h-4 w-4 text-[#0088FF]" />
                <span>{t.privacy.readPolicy}</span>
              </a>
            </div>
          </div>
        </section>

        {/* FINAL CTA */}
        <section className="py-20 sm:py-28 px-5">
          <div className="mx-auto max-w-3xl rounded-[36px] bg-[#111113] px-7 py-14 sm:px-14 sm:py-16 text-center text-white shadow-[0_32px_70px_-24px_rgba(0,0,0,0.35)]">
            <h2 className="text-3xl sm:text-[42px] font-bold tracking-[-0.035em] leading-[1.1]">
              {t.cta.heading}
            </h2>
            <p className="mx-auto mt-4 max-w-xl text-base text-white/70">
              {t.cta.subheading}
            </p>
            <div className="mt-8 flex flex-wrap justify-center gap-3">
              <a
                href="https://github.com/kutluhangil/Rafca"
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-2 rounded-full bg-[#0088FF] px-6 py-3.5 text-sm font-semibold text-white hover:bg-[#1994FF] active:scale-[0.97] transition"
              >
                <Github className="h-4 w-4" />
                <span>{t.cta.primary}</span>
              </a>
              <a
                href="/privacy/"
                className="inline-flex items-center gap-2 rounded-full bg-white/12 px-6 py-3.5 text-sm font-semibold text-white hover:bg-white/18 active:scale-[0.97] transition"
              >
                <span>{t.cta.secondary}</span>
              </a>
            </div>
          </div>
        </section>
      </main>

      {/* FOOTER */}
      <footer className="border-t border-black/6 py-10 px-5">
        <div className="mx-auto flex max-w-5xl flex-col items-center justify-between gap-4 text-sm text-[#6E6E73] sm:flex-row">
          <span>{t.footer.copyright}</span>
          <div className="flex flex-wrap items-center gap-5">
            <a href="/privacy/" className="hover:text-[#111113] transition-colors">
              {t.footer.privacy}
            </a>
            <a
              href="mailto:destek@kutluhangil.dev"
              className="hover:text-[#111113] transition-colors"
            >
              {t.footer.contact}
            </a>
            <a
              href="https://github.com/kutluhangil/Rafca"
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-[#111113] transition-colors"
            >
              GitHub
            </a>
          </div>
        </div>
      </footer>
    </div>
  );
}

export default App;
