import { useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import {
  Camera,
  CheckCircle2,
  Compass,
  Download,
  ScanLine,
  ShieldCheck,
  Users,
} from "lucide-react";
import { cn } from "@/lib/utils";
import type { Lang } from "@/data/rafca-content";
import { COPY, DEMO_BOOKS } from "@/data/rafca-content";

interface FamilyTrayProps {
  lang: Lang;
}

const STEP_ICONS = [Compass, ScanLine, Camera, Users];

export function FamilyTray({ lang }: FamilyTrayProps) {
  const t = COPY[lang].tray;
  const [activeIndex, setActiveIndex] = useState(0);
  const current = t.steps[activeIndex];

  return (
    <div className="mx-auto max-w-4xl">
      {/* Family-style segmented pill bar with shared spring indicator */}
      <div className="mb-6 flex justify-center">
        <div
          role="tablist"
          aria-label={t.heading}
          className="inline-flex flex-wrap justify-center gap-1 rounded-full bg-[#F2F2F7] p-1.5 ring-1 ring-black/6"
        >
          {t.steps.map((step, idx) => {
            const Icon = STEP_ICONS[idx];
            const isSelected = idx === activeIndex;
            return (
              <button
                key={step.id}
                role="tab"
                type="button"
                aria-selected={isSelected}
                onClick={() => setActiveIndex(idx)}
                className={cn(
                  "relative inline-flex items-center gap-2 rounded-full px-4 py-2 text-sm font-medium transition-colors cursor-pointer",
                  isSelected
                    ? "text-[#111113]"
                    : "text-[#6E6E73] hover:text-[#111113]"
                )}
              >
                {isSelected && (
                  <motion.span
                    layoutId="family-tray-pill"
                    transition={{ type: "spring", stiffness: 460, damping: 34 }}
                    className="absolute inset-0 rounded-full bg-white shadow-[0_2px_8px_rgba(0,0,0,0.08)] ring-1 ring-black/6"
                  />
                )}
                <span className="relative z-10 inline-flex items-center gap-1.5">
                  <Icon
                    className={cn(
                      "h-4 w-4 transition-colors",
                      isSelected ? "text-[#0088FF]" : "text-[#8E8E93]"
                    )}
                  />
                  {step.label}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* Family.co-inspired height-morphing tactile tray */}
      <motion.div
        layout
        transition={{ type: "spring", stiffness: 360, damping: 34 }}
        className="family-card overflow-hidden rounded-[32px] p-6 sm:p-9"
      >
        <AnimatePresence mode="wait">
          <motion.div
            key={`${lang}-${current.id}`}
            initial={{ opacity: 0, y: 12, scale: 0.985 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -10, scale: 0.985 }}
            transition={{ type: "spring", stiffness: 420, damping: 32 }}
            className="grid items-center gap-8 md:grid-cols-12"
          >
            {/* Copy column */}
            <div className="md:col-span-6 space-y-4">
              <div className="inline-flex items-center gap-2 rounded-full bg-[#F5F5F7] px-3 py-1 text-xs font-medium text-[#6E6E73]">
                <span className="font-mono-tech text-[#0088FF] font-semibold">
                  0{activeIndex + 1}
                </span>
                <span>{current.label}</span>
              </div>

              <h3 className="text-2xl sm:text-[28px] font-bold tracking-[-0.03em] text-[#111113] leading-[1.18]">
                {current.title}
              </h3>

              <p className="text-[15px] sm:text-base leading-relaxed text-[#6E6E73]">
                {current.body}
              </p>

              <div className="pt-2 flex items-center gap-3">
                <div className="rounded-2xl bg-[#F5F5F7] px-4 py-2.5 ring-1 ring-black/5">
                  <div className="text-[11px] font-medium text-[#8E8E93]">
                    {current.statLabel}
                  </div>
                  <div className="font-mono-tech text-sm font-semibold text-[#111113]">
                    {current.statValue}
                  </div>
                </div>
              </div>
            </div>

            {/* Interactive visual stage column */}
            <div className="md:col-span-6">
              <div className="family-stage rounded-[24px] p-5 sm:p-6 min-h-[240px] flex flex-col justify-center">
                {activeIndex === 0 && <LevelVisual lang={lang} />}
                {activeIndex === 1 && <OcrVisual lang={lang} />}
                {activeIndex === 2 && <TwinVisual />}
                {activeIndex === 3 && <LoanExportVisual lang={lang} />}
              </div>
            </div>
          </motion.div>
        </AnimatePresence>
      </motion.div>
    </div>
  );
}

function LevelVisual({ lang }: { lang: Lang }) {
  const [tilt, setTilt] = useState(0);
  const leveled = Math.abs(tilt) <= 7;

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between">
        <span className="inline-flex items-center gap-2 rounded-full bg-white px-3 py-1 text-xs font-semibold shadow-sm ring-1 ring-black/6">
          <span
            className={cn(
              "h-2 w-2 rounded-full transition-colors",
              leveled ? "bg-[#248A3D]" : "bg-[#C96A00]"
            )}
          />
          <span className={leveled ? "text-[#248A3D]" : "text-[#C96A00]"}>
            {leveled
              ? lang === "tr"
                ? "Kamera Düz · Hazır"
                : "Level · Ready"
              : lang === "tr"
                ? "Rafa Paralel Tutun"
                : "Hold Parallel"}
          </span>
        </span>
        <span className="font-mono-tech text-xs text-[#6E6E73]">
          {tilt > 0 ? `+${tilt.toFixed(1)}°` : `${tilt.toFixed(1)}°`}
        </span>
      </div>

      {/* Tilting visual horizon */}
      <div className="relative h-24 rounded-2xl bg-[#141416] overflow-hidden flex items-center justify-center">
        <div className="absolute inset-x-6 h-[1px] bg-white/20" />
        <motion.div
          animate={{ rotate: tilt }}
          transition={{ type: "spring", stiffness: 300, damping: 24 }}
          className="relative flex items-center gap-1.5"
        >
          <div
            className={cn(
              "h-[2px] w-14 rounded-full transition-colors",
              leveled ? "bg-[#30D158]" : "bg-[#FF9F0A]"
            )}
          />
          <div
            className={cn(
              "h-3 w-3 rounded-full border-2 transition-colors",
              leveled
                ? "border-[#30D158] bg-[#30D158]/30"
                : "border-[#FF9F0A] bg-[#FF9F0A]/30"
            )}
          />
          <div
            className={cn(
              "h-[2px] w-14 rounded-full transition-colors",
              leveled ? "bg-[#30D158]" : "bg-[#FF9F0A]"
            )}
          />
        </motion.div>
      </div>

      <div className="space-y-1.5">
        <div className="flex justify-between text-[11px] font-medium text-[#6E6E73]">
          <span>{lang === "tr" ? "Eğimi test et" : "Test tilt angle"}</span>
          <span className="font-mono-tech">-15° ↔ +15°</span>
        </div>
        <input
          type="range"
          min={-15}
          max={15}
          step={0.5}
          value={tilt}
          onChange={(e) => setTilt(Number(e.target.value))}
          aria-label="Camera tilt simulator"
          className="w-full accent-[#0088FF] cursor-pointer"
        />
      </div>
    </div>
  );
}

function OcrVisual({ lang }: { lang: Lang }) {
  const rows = [
    { raw: "PUSLU KITALAR ATLASI", match: "Puslu Kıtalar Atlası", score: "0.98" },
    { raw: "DUNE · FRANK HERBERT", match: "Dune (İthaki)", score: "0.99" },
    { raw: "SAATLERI AYARLAMA", match: "Saatleri Ayarlama Enstitüsü", score: "0.97" },
  ];

  return (
    <div className="space-y-2.5">
      {rows.map((r, i) => (
        <motion.div
          key={r.raw}
          initial={{ opacity: 0, x: -8 }}
          animate={{ opacity: 1, x: 0 }}
          transition={{ delay: i * 0.08, type: "spring", stiffness: 360, damping: 28 }}
          className="flex items-center justify-between gap-3 rounded-2xl bg-white p-3 shadow-xs ring-1 ring-black/5"
        >
          <div className="min-w-0">
            <div className="font-mono-tech text-[10px] text-[#8E8E93] truncate">
              OCR → {r.raw}
            </div>
            <div className="text-sm font-semibold text-[#111113] truncate">
              {r.match}
            </div>
          </div>
          <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-[#E6F8EB] px-2.5 py-1 font-mono-tech text-[11px] font-semibold text-[#248A3D]">
            <CheckCircle2 className="h-3 w-3" />
            {r.score}
          </span>
        </motion.div>
      ))}
      <div className="pt-1 flex items-center gap-1.5 text-[11px] text-[#6E6E73]">
        <ShieldCheck className="h-3.5 w-3.5 text-[#0088FF]" />
        <span>
          {lang === "tr"
            ? "Görsel değil, yalnızca okunan düz metin eşleştirilir."
            : "Only extracted plain text is matched — never the photo."}
        </span>
      </div>
    </div>
  );
}

function TwinVisual() {
  const sample = DEMO_BOOKS.slice(0, 8);
  const [selected, setSelected] = useState(sample[2]);

  return (
    <div className="space-y-4">
      <div className="flex items-end gap-1.5 h-24 rounded-2xl bg-white p-3 ring-1 ring-black/5">
        {sample.map((book) => {
          const active = book.id === selected.id;
          return (
            <motion.button
              key={book.id}
              type="button"
              onClick={() => setSelected(book)}
              animate={{ y: active ? -8 : 0 }}
              transition={{ type: "spring", stiffness: 460, damping: 26 }}
              style={{
                flexGrow: book.width,
                height: `${Math.round(book.height * 100)}%`,
                backgroundColor: book.color,
              }}
              aria-label={book.title}
              className={cn(
                "rounded-t-[4px] cursor-pointer transition-shadow",
                active && "ring-2 ring-[#0088FF] ring-offset-2"
              )}
            />
          );
        })}
      </div>

      <div className="flex items-center justify-between gap-3 rounded-2xl bg-white px-4 py-3 ring-1 ring-black/5">
        <div className="min-w-0">
          <div className="text-sm font-semibold text-[#111113] truncate">
            {selected.title}
          </div>
          <div className="text-xs text-[#6E6E73] truncate">{selected.author}</div>
        </div>
        <span className="font-mono-tech shrink-0 rounded-full bg-[#F5F5F7] px-2.5 py-1 text-xs font-semibold text-[#111113]">
          #{selected.position}
        </span>
      </div>
    </div>
  );
}

function LoanExportVisual({ lang }: { lang: Lang }) {
  const [returned, setReturned] = useState(false);

  return (
    <div className="space-y-3">
      <div className="rounded-2xl bg-white p-4 ring-1 ring-black/5 space-y-3">
        <div className="flex items-center justify-between gap-2">
          <div>
            <div className="text-sm font-semibold text-[#111113]">
              Kürk Mantolu Madonna
            </div>
            <div className="text-xs text-[#6E6E73]">
              {returned
                ? lang === "tr"
                  ? "Raf #4 · Kütüphanede mevcut"
                  : "Shelf #4 · Back on shelf"
                : lang === "tr"
                  ? "Ödünç alan: Elif K. · 14 gün"
                  : "Borrowed by Elif K. · 14 days"}
            </div>
          </div>
          <span
            className={cn(
              "rounded-full px-2.5 py-1 text-[11px] font-semibold",
              returned
                ? "bg-[#E6F8EB] text-[#248A3D]"
                : "bg-[#FFF1E4] text-[#C96A00]"
            )}
          >
            {returned
              ? lang === "tr"
                ? "Mevcut"
                : "Available"
              : lang === "tr"
                ? "Ödünçte"
                : "On Loan"}
          </span>
        </div>

        <button
          type="button"
          onClick={() => setReturned((v) => !v)}
          className="w-full rounded-xl bg-[#F5F5F7] py-2 text-xs font-semibold text-[#0088FF] hover:bg-[#E5F2FF] active:scale-[0.98] transition cursor-pointer"
        >
          {returned
            ? lang === "tr"
              ? "Tekrar Ödünç Ver"
              : "Mark as Loaned"
            : lang === "tr"
              ? "İade Alındı Olarak İşaretle"
              : "Mark as Returned"}
        </button>
      </div>

      <div className="grid grid-cols-2 gap-2.5">
        <div className="flex items-center gap-2 rounded-xl bg-white px-3 py-2.5 text-xs font-medium text-[#111113] ring-1 ring-black/5">
          <Download className="h-3.5 w-3.5 text-[#0088FF]" />
          <span>rafca_library.csv</span>
        </div>
        <div className="flex items-center gap-2 rounded-xl bg-white px-3 py-2.5 text-xs font-medium text-[#111113] ring-1 ring-black/5">
          <Download className="h-3.5 w-3.5 text-[#0088FF]" />
          <span>backup_v1.json</span>
        </div>
      </div>
    </div>
  );
}
