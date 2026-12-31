import { useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import {
  BookOpen,
  Camera,
  Check,
  CheckCircle2,
  Eye,
  Layers,
  Plus,
  Search,
  Sparkles,
  UserCheck,
  Wifi,
  BatteryFull,
} from "lucide-react";
import { cn } from "@/lib/utils";
import type { Lang } from "@/data/rafca-content";
import { COPY, DEMO_BOOKS } from "@/data/rafca-content";

type ScreenMode = "library" | "ar" | "results" | "detail";

interface IPhoneShowcaseProps {
  lang: Lang;
}

export function IPhoneShowcase({ lang }: IPhoneShowcaseProps) {
  const t = COPY[lang].showcase;
  const [mode, setMode] = useState<ScreenMode>("library");
  const [selectedBookId, setSelectedBookId] = useState(DEMO_BOOKS[0].id);
  const [addedWishlist, setAddedWishlist] = useState(false);
  const [enhanced, setEnhanced] = useState(false);
  const [loanActive, setLoanActive] = useState(true);

  const selectedBook =
    DEMO_BOOKS.find((b) => b.id === selectedBookId) ?? DEMO_BOOKS[0];

  return (
    <div className="flex flex-col items-center">
      {/* External Family-style screen mode pills */}
      <div
        role="tablist"
        aria-label="App preview screens"
        className="mb-5 inline-flex flex-wrap justify-center gap-1 rounded-full bg-[#F2F2F7] p-1.5 ring-1 ring-black/6"
      >
        {t.tabs.map((tab) => {
          const active = mode === tab.id;
          return (
            <button
              key={tab.id}
              role="tab"
              type="button"
              aria-selected={active}
              onClick={() => setMode(tab.id as ScreenMode)}
              className={cn(
                "relative rounded-full px-3.5 py-1.5 text-xs sm:text-[13px] font-semibold transition-colors cursor-pointer",
                active ? "text-[#111113]" : "text-[#6E6E73] hover:text-[#111113]"
              )}
            >
              {active && (
                <motion.span
                  layoutId="iphone-mode-pill"
                  transition={{ type: "spring", stiffness: 460, damping: 34 }}
                  className="absolute inset-0 rounded-full bg-white shadow-[0_2px_8px_rgba(0,0,0,0.08)] ring-1 ring-black/6"
                />
              )}
              <span className="relative z-10">{tab.label}</span>
            </button>
          );
        })}
      </div>

      {/* Hardware Frame: Titanium iPhone 16 Pro */}
      <motion.div
        layout
        className="relative w-[312px] sm:w-[336px] rounded-[50px] bg-[#1D1D1F] p-[11px] shadow-[0_32px_70px_-20px_rgba(0,0,0,0.28),0_0_0_1px_rgba(0,0,0,0.12)]"
      >
        {/* Subtle metallic outer highlight */}
        <div className="pointer-events-none absolute inset-[1px] rounded-[49px] ring-1 ring-inset ring-white/25" />

        {/* Screen viewport */}
        <div
          className={cn(
            "relative h-[610px] sm:h-[640px] w-full overflow-hidden rounded-[40px] transition-colors duration-300",
            mode === "ar" ? "bg-[#111113]" : "bg-[#F2F2F7]"
          )}
        >
          {/* Status bar + Dynamic Island */}
          <div
            className={cn(
              "relative z-30 flex items-center justify-between px-6 pt-3.5 pb-2 text-[11px] font-semibold",
              mode === "ar" ? "text-white" : "text-[#111113]"
            )}
          >
            <span>09:41</span>
            <div className="h-[22px] w-[84px] rounded-full bg-black" />
            <div className="flex items-center gap-1.5">
              <Wifi className="h-3.5 w-3.5" />
              <BatteryFull className="h-4 w-4" />
            </div>
          </div>

          {/* Interactive Screen Content */}
          <div className="relative h-[calc(100%-46px)] overflow-hidden">
            <AnimatePresence mode="wait">
              {mode === "library" && (
                <motion.div
                  key="library"
                  initial={{ opacity: 0, scale: 0.98 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.98 }}
                  transition={{ duration: 0.22 }}
                  className="flex h-full flex-col px-4 pt-1 pb-24"
                >
                  {/* App header */}
                  <div className="flex items-center justify-between pb-3">
                    <span className="text-[22px] font-bold tracking-[-0.03em] text-[#111113]">
                      Rafça
                    </span>
                    <div className="flex items-center gap-1.5">
                      <span className="inline-flex h-8 w-8 items-center justify-center rounded-full bg-white text-[#111113] shadow-xs ring-1 ring-black/6">
                        <Search className="h-3.5 w-3.5" />
                      </span>
                    </div>
                  </div>

                  {/* Hero Shelf Strip white card */}
                  <div className="rounded-[20px] bg-white p-3.5 shadow-[0_3px_14px_rgba(0,0,0,0.05)] ring-1 ring-black/5">
                    <div className="mb-2.5 flex items-center justify-between">
                      <span className="text-[10px] font-semibold tracking-wider text-[#6E6E73]">
                        {lang === "tr" ? "RAF ŞERİDİ" : "SHELF STRIP"}
                      </span>
                      <span className="font-mono-tech text-[10px] font-semibold text-[#0088FF]">
                        16 · 0.5m
                      </span>
                    </div>

                    <div className="flex h-16 items-end gap-[2px]">
                      {DEMO_BOOKS.slice(0, 12).map((book) => {
                        const isSel = book.id === selectedBook.id;
                        return (
                          <motion.button
                            key={book.id}
                            type="button"
                            onClick={() => setSelectedBookId(book.id)}
                            animate={{ y: isSel ? -5 : 0 }}
                            transition={{ type: "spring", stiffness: 500, damping: 26 }}
                            style={{
                              flexGrow: book.width,
                              height: `${Math.round(book.height * 100)}%`,
                              backgroundColor: book.color,
                            }}
                            aria-label={book.title}
                            className={cn(
                              "rounded-t-[3px] cursor-pointer",
                              isSel && "ring-2 ring-[#0088FF] ring-offset-1"
                            )}
                          />
                        );
                      })}
                    </div>
                    <div className="h-[3px] rounded-full bg-black/10" />
                    <div className="mt-2 flex items-center justify-between text-[11px]">
                      <span className="font-semibold text-[#111113] truncate pr-2">
                        {selectedBook.title}
                      </span>
                      <span className="font-mono-tech text-[10px] text-[#6E6E73] shrink-0">
                        #{selectedBook.position}
                      </span>
                    </div>
                  </div>

                  {/* Mini Book Cards */}
                  <div className="mt-3 space-y-2.5 overflow-hidden">
                    {DEMO_BOOKS.slice(0, 3).map((book) => (
                      <motion.button
                        key={book.id}
                        type="button"
                        whileTap={{ scale: 0.97 }}
                        onClick={() => {
                          setSelectedBookId(book.id);
                          setMode("detail");
                        }}
                        className="flex w-full items-center gap-3 rounded-[18px] bg-white p-2.5 text-left shadow-[0_2px_10px_rgba(0,0,0,0.04)] ring-1 ring-black/5 cursor-pointer"
                      >
                        <div
                          className="h-14 w-9 shrink-0 rounded-lg shadow-xs"
                          style={{
                            background: `linear-gradient(90deg, rgba(255,255,255,0.22) 0%, ${book.color} 28%, rgba(0,0,0,0.18) 100%)`,
                            backgroundColor: book.color,
                          }}
                        />
                        <div className="min-w-0 flex-1">
                          <div className="flex items-center gap-1.5 text-[10px] font-semibold text-[#248A3D]">
                            <span className="h-2 w-[3px] rounded-full bg-[#248A3D]" />
                            {lang === "tr" ? "EŞLEŞTİ" : "MATCHED"}
                          </div>
                          <div className="truncate text-[13px] font-semibold text-[#111113]">
                            {book.title}
                          </div>
                          <div className="truncate text-[11px] text-[#6E6E73]">
                            {book.author}
                          </div>
                        </div>
                        <span className="font-mono-tech text-[10px] text-[#8E8E93]">
                          {book.year}
                        </span>
                      </motion.button>
                    ))}
                  </div>
                </motion.div>
              )}

              {mode === "ar" && (
                <motion.div
                  key="ar"
                  initial={{ opacity: 0, scale: 0.98 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.98 }}
                  transition={{ duration: 0.22 }}
                  className="relative flex h-full flex-col justify-between p-4"
                >
                  {/* Simulated bookshelf background */}
                  <div className="absolute inset-0 flex items-end justify-center gap-1.5 px-5 pb-28 pt-16 opacity-90">
                    {[
                      { c: "#7E3529", h: "82%", w: 46, title: "Puslu Kıtalar" },
                      { c: "#294666", h: "90%", w: 54, title: "Saatleri Ayarlama" },
                      { c: "#C28435", h: "96%", w: 62, title: "Dune" },
                      { c: "#3B5E48", h: "78%", w: 42, title: "Madonna" },
                      { c: "#583A4E", h: "88%", w: 52, title: "Tutunamayanlar" },
                    ].map((s, idx) => (
                      <div
                        key={s.title}
                        style={{ height: s.h, width: s.w, backgroundColor: s.c }}
                        className="relative rounded-t-md border border-white/70 shadow-lg flex items-center justify-center"
                      >
                        <span className="[writing-mode:vertical-rl] rotate-180 text-[9px] font-semibold tracking-wider text-white/80">
                          {s.title}
                        </span>
                        {/* Floating Frosted Glass AR badges */}
                        {idx === 0 && (
                          <span className="absolute -top-7 left-0 whitespace-nowrap rounded-full bg-white/95 px-2 py-0.5 text-[9px] font-bold text-[#111113] shadow-md flex items-center gap-1">
                            <CheckCircle2 className="h-2.5 w-2.5 text-[#248A3D]" />
                            {lang === "tr" ? "OKUNDU" : "OWNED"}
                          </span>
                        )}
                        {idx === 2 && (
                          <motion.button
                            type="button"
                            whileTap={{ scale: 0.92 }}
                            onClick={() => setAddedWishlist((v) => !v)}
                            className="absolute -top-8 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-full bg-white px-2.5 py-1 text-[9px] font-bold text-[#111113] shadow-lg ring-2 ring-[#0088FF]/40 flex items-center gap-1 cursor-pointer"
                          >
                            {addedWishlist ? (
                              <>
                                <Check className="h-2.5 w-2.5 text-[#248A3D]" />
                                <span className="text-[#248A3D]">
                                  {lang === "tr" ? "LİSTEDE" : "ADDED"}
                                </span>
                              </>
                            ) : (
                              <>
                                <Plus className="h-2.5 w-2.5 text-[#0088FF]" />
                                <span>
                                  {lang === "tr" ? "LİSTEYE EKLE" : "ADD BOOK"}
                                </span>
                              </>
                            )}
                          </motion.button>
                        )}
                      </div>
                    ))}
                  </div>

                  {/* Animated optical scan beam */}
                  <div className="pointer-events-none absolute inset-x-6 top-20 h-10 bg-gradient-to-b from-[#0088FF]/0 via-[#0088FF]/30 to-[#0088FF]/0 animate-scan-beam" />

                  {/* Top AR HUD */}
                  <div className="relative z-10 flex items-center justify-between">
                    <span className="liquid-glass-dark inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-[10px] font-semibold text-white">
                      <span className="h-2 w-2 rounded-full bg-[#30D158]" />
                      {lang === "tr" ? "KAMERA DÜZ" : "LEVEL"}
                    </span>
                    <span className="liquid-glass-dark inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-[10px] font-semibold text-white">
                      <Eye className="h-3 w-3 text-[#66B8FF]" />
                      {lang === "tr" ? "CANLI AR LENSİ" : "LIVE AR LENS"}
                    </span>
                  </div>

                  {/* Bottom iPhone shutter chrome */}
                  <div className="relative z-10 flex flex-col items-center gap-3 pb-2">
                    <div className="liquid-glass-dark inline-flex items-center gap-1 rounded-full p-1 text-[9px] font-semibold">
                      <span className="px-2.5 py-1 text-white/70">
                        {lang === "tr" ? "RAF SIRTI" : "SPINE"}
                      </span>
                      <span className="px-2.5 py-1 text-white/70">ISBN</span>
                      <span className="rounded-full bg-white px-2.5 py-1 text-[#111113]">
                        {lang === "tr" ? "CANLI AR" : "LIVE AR"}
                      </span>
                    </div>
                    <motion.button
                      type="button"
                      whileTap={{ scale: 0.9 }}
                      onClick={() => setMode("results")}
                      aria-label="Capture shelf"
                      className="flex h-14 w-14 items-center justify-center rounded-full border-[3px] border-white p-1 cursor-pointer"
                    >
                      <span className="h-full w-full rounded-full bg-white" />
                    </motion.button>
                  </div>
                </motion.div>
              )}

              {mode === "results" && (
                <motion.div
                  key="results"
                  initial={{ opacity: 0, scale: 0.98 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.98 }}
                  transition={{ duration: 0.22 }}
                  className="flex h-full flex-col justify-between px-4 pt-2 pb-5"
                >
                  <div className="space-y-3">
                    <div className="flex items-center justify-between">
                      <span className="text-lg font-bold tracking-[-0.02em] text-[#111113]">
                        {lang === "tr" ? "Tarama Sonuçları" : "Scan Results"}
                      </span>
                      <span className="rounded-full bg-[#E6F8EB] px-2.5 py-0.5 font-mono-tech text-[10px] font-semibold text-[#248A3D]">
                        {enhanced ? "4 / 4" : "3 / 4"}
                      </span>
                    </div>

                    {/* Mini color strip */}
                    <div className="flex h-7 gap-[2px] overflow-hidden rounded-xl bg-white p-1 ring-1 ring-black/5">
                      {DEMO_BOOKS.slice(0, 6).map((b) => (
                        <div
                          key={b.id}
                          style={{ flexGrow: b.width, backgroundColor: b.color }}
                          className="rounded-sm"
                        />
                      ))}
                    </div>

                    {/* Matched items */}
                    {DEMO_BOOKS.slice(0, 2).map((b) => (
                      <div
                        key={b.id}
                        className="flex items-center justify-between rounded-2xl bg-white p-3 ring-1 ring-black/5 shadow-xs"
                      >
                        <div className="min-w-0 pr-2">
                          <div className="truncate text-xs font-semibold text-[#111113]">
                            {b.title}
                          </div>
                          <div className="truncate text-[11px] text-[#6E6E73]">
                            {b.author}
                          </div>
                        </div>
                        <span className="font-mono-tech shrink-0 rounded-full bg-[#E6F8EB] px-2 py-0.5 text-[10px] font-semibold text-[#248A3D]">
                          {b.confidence.toFixed(2)}
                        </span>
                      </div>
                    ))}

                    {/* Interactive AI Enhance item */}
                    <div className="rounded-2xl bg-white p-3 ring-1 ring-black/6 shadow-xs space-y-2">
                      <div className="flex items-center justify-between">
                        <div>
                          <div className="text-xs font-semibold text-[#111113]">
                            {enhanced
                              ? "Tutunamayanlar"
                              : lang === "tr"
                                ? "Yıpranmış Sırt #4"
                                : "Worn Spine #4"}
                          </div>
                          <div className="text-[11px] text-[#6E6E73]">
                            {enhanced
                              ? "Oğuz Atay · İletişim"
                              : "OCR: TUTUNAM..."}
                          </div>
                        </div>
                        <span
                          className={cn(
                            "rounded-full px-2 py-0.5 text-[10px] font-semibold",
                            enhanced
                              ? "bg-[#E6F8EB] text-[#248A3D]"
                              : "bg-[#FFF1E4] text-[#C96A00]"
                          )}
                        >
                          {enhanced
                            ? lang === "tr"
                              ? "Eşleşti"
                              : "Matched"
                            : lang === "tr"
                              ? "İncele"
                              : "Review"}
                        </span>
                      </div>
                      {!enhanced && (
                        <button
                          type="button"
                          onClick={() => setEnhanced(true)}
                          className="inline-flex w-full items-center justify-center gap-1.5 rounded-xl bg-[#E5F2FF] py-1.5 text-[11px] font-semibold text-[#0066CC] hover:bg-[#D5EAFF] transition cursor-pointer"
                        >
                          <Sparkles className="h-3 w-3" />
                          {lang === "tr" ? "AI ile Netleştir" : "Enhance with AI"}
                        </button>
                      )}
                    </div>
                  </div>

                  {/* Floating Liquid Glass bottom action */}
                  <div className="liquid-glass rounded-[20px] p-2">
                    <button
                      type="button"
                      onClick={() => setMode("library")}
                      className="w-full rounded-[14px] bg-[#0088FF] py-2.5 text-xs font-semibold text-white shadow-xs active:scale-[0.98] transition cursor-pointer"
                    >
                      {lang === "tr"
                        ? `${enhanced ? 4 : 3} KİTABI KÜTÜPHANEYE EKLE`
                        : `ADD ${enhanced ? 4 : 3} MATCHED BOOKS`}
                    </button>
                  </div>
                </motion.div>
              )}

              {mode === "detail" && (
                <motion.div
                  key="detail"
                  initial={{ opacity: 0, scale: 0.98 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.98 }}
                  transition={{ duration: 0.22 }}
                  className="flex h-full flex-col px-4 pt-3 pb-6 overflow-y-auto"
                >
                  {/* Physical Cover with soft ambient shadow */}
                  <div className="flex flex-col items-center text-center">
                    <div
                      style={{
                        backgroundColor: selectedBook.color,
                        boxShadow: `0 18px 34px -10px ${selectedBook.color}88`,
                      }}
                      className="flex h-36 w-24 flex-col items-center justify-center rounded-xl p-3 text-white ring-1 ring-white/20"
                    >
                      <BookOpen className="mb-1.5 h-5 w-5 opacity-90" />
                      <span className="line-clamp-3 text-[11px] font-bold leading-tight">
                        {selectedBook.title}
                      </span>
                    </div>

                    <h4 className="mt-4 text-base font-bold tracking-[-0.02em] text-[#111113]">
                      {selectedBook.title}
                    </h4>
                    <p className="text-xs text-[#6E6E73]">
                      {selectedBook.author} · {selectedBook.year}
                    </p>
                  </div>

                  {/* Proof of Capture card */}
                  <div className="mt-4 rounded-2xl bg-white p-3.5 ring-1 ring-black/5">
                    <div className="mb-2 flex items-center justify-between text-[10px] font-semibold text-[#6E6E73]">
                      <span>PROOF OF CAPTURE</span>
                      <span className="font-mono-tech text-[#0088FF]">
                        #{selectedBook.position}
                      </span>
                    </div>
                    <div
                      style={{ backgroundColor: selectedBook.color }}
                      className="flex h-10 items-center justify-between rounded-xl px-3 text-[11px] font-semibold text-white"
                    >
                      <span className="truncate">{selectedBook.title}</span>
                      <span className="font-mono-tech text-[10px] opacity-85">
                        {selectedBook.color}
                      </span>
                    </div>
                  </div>

                  {/* Interactive Loan Tracker */}
                  <div className="mt-3 rounded-2xl bg-white p-3.5 ring-1 ring-black/5 space-y-2.5">
                    <div className="flex items-center justify-between">
                      <span className="inline-flex items-center gap-1.5 text-[10px] font-semibold text-[#6E6E73]">
                        <UserCheck className="h-3.5 w-3.5 text-[#0088FF]" />
                        {lang === "tr" ? "ÖDÜNÇ TAKİPÇİSİ" : "LENDING TRACKER"}
                      </span>
                      <span
                        className={cn(
                          "rounded-full px-2 py-0.5 text-[10px] font-semibold",
                          loanActive
                            ? "bg-[#FFF1E4] text-[#C96A00]"
                            : "bg-[#E6F8EB] text-[#248A3D]"
                        )}
                      >
                        {loanActive
                          ? lang === "tr"
                            ? "Ödünçte"
                            : "On Loan"
                          : lang === "tr"
                            ? "Mevcut"
                            : "On Shelf"}
                      </span>
                    </div>
                    <button
                      type="button"
                      onClick={() => setLoanActive((v) => !v)}
                      className="w-full rounded-xl bg-[#F5F5F7] py-2 text-[11px] font-semibold text-[#0088FF] hover:bg-[#E5F2FF] transition cursor-pointer"
                    >
                      {loanActive
                        ? lang === "tr"
                          ? "Elif K.'den İade Al"
                          : "Return from Elif K."
                        : lang === "tr"
                          ? "Arkadaşına Ödünç Ver"
                          : "Loan to a Friend"}
                    </button>
                  </div>
                </motion.div>
              )}
            </AnimatePresence>

            {/* Detached iOS 26 Liquid Glass Floating Dock (on Library mode) */}
            {mode === "library" && (
              <div className="pointer-events-auto absolute inset-x-4 bottom-4 z-20 flex items-center justify-center gap-2.5">
                <div className="liquid-glass flex items-center gap-1 rounded-full p-1">
                  <button
                    type="button"
                    onClick={() => setMode("library")}
                    className="flex flex-col items-center rounded-full bg-[#0088FF]/12 px-4 py-1.5 text-[#0088FF] cursor-pointer"
                  >
                    <BookOpen className="h-4 w-4" />
                    <span className="mt-0.5 text-[9px] font-semibold">
                      {lang === "tr" ? "Kütüphane" : "Library"}
                    </span>
                  </button>
                  <button
                    type="button"
                    onClick={() => setMode("results")}
                    className="flex flex-col items-center rounded-full px-4 py-1.5 text-[#111113] hover:bg-black/5 transition cursor-pointer"
                  >
                    <Layers className="h-4 w-4" />
                    <span className="mt-0.5 text-[9px] font-medium">
                      {lang === "tr" ? "Raflar" : "Shelves"}
                    </span>
                  </button>
                </div>

                <motion.button
                  type="button"
                  whileTap={{ scale: 0.9 }}
                  onClick={() => setMode("ar")}
                  aria-label="Open scanner"
                  className="flex h-12 w-12 items-center justify-center rounded-full bg-[#0088FF] text-white shadow-[0_10px_24px_-4px_rgba(0,136,255,0.55)] cursor-pointer"
                >
                  <Camera className="h-5 w-5" />
                </motion.button>
              </div>
            )}
          </div>
        </div>
      </motion.div>

      <p className="mt-4 max-w-xs text-center text-xs text-[#6E6E73]">
        {t.hint}
      </p>
    </div>
  );
}
