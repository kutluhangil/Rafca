import { useMemo, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { Bookmark, CheckCircle2, ScanLine, UserCheck } from "lucide-react";
import { cn } from "@/lib/utils";
import type { DemoBook, Lang, ReadingStatus } from "@/data/rafca-content";
import { COPY, DEMO_BOOKS } from "@/data/rafca-content";

type FilterKey = "all" | ReadingStatus | "loan";

interface ShelfPlaygroundProps {
  lang: Lang;
}

export function ShelfPlayground({ lang }: ShelfPlaygroundProps) {
  const t = COPY[lang].playground;
  const [filter, setFilter] = useState<FilterKey>("all");
  const [selected, setSelected] = useState<DemoBook>(DEMO_BOOKS[2]);
  const [isScanning, setIsScanning] = useState(false);

  const visibleIds = useMemo(() => {
    return new Set(
      DEMO_BOOKS.filter((b) => {
        if (filter === "all") return true;
        if (filter === "loan") return Boolean(b.onLoanTo);
        return b.status === filter;
      }).map((b) => b.id)
    );
  }, [filter]);

  const triggerScanWave = () => {
    if (isScanning) return;
    setIsScanning(true);
    window.setTimeout(() => setIsScanning(false), 1400);
  };

  const filters: { key: FilterKey; label: string }[] = [
    { key: "all", label: t.filters.all },
    { key: "read", label: t.filters.read },
    { key: "reading", label: t.filters.reading },
    { key: "unread", label: t.filters.unread },
    { key: "loan", label: t.filters.loan },
  ];

  return (
    <div className="family-card rounded-[32px] p-6 sm:p-8 lg:p-10 space-y-6">
      {/* Controls row */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-1.5">
          {filters.map((item) => {
            const active = filter === item.key;
            return (
              <button
                key={item.key}
                type="button"
                onClick={() => setFilter(item.key)}
                className={cn(
                  "relative rounded-full px-3.5 py-1.5 text-xs sm:text-[13px] font-semibold transition-colors cursor-pointer",
                  active
                    ? "text-white"
                    : "bg-[#F5F5F7] text-[#6E6E73] hover:text-[#111113]"
                )}
              >
                {active && (
                  <motion.span
                    layoutId="shelf-filter-pill"
                    transition={{ type: "spring", stiffness: 480, damping: 34 }}
                    className="absolute inset-0 rounded-full bg-[#111113]"
                  />
                )}
                <span className="relative z-10">{item.label}</span>
              </button>
            );
          })}
        </div>

        <button
          type="button"
          onClick={triggerScanWave}
          className="inline-flex items-center gap-2 rounded-full bg-[#E5F2FF] px-4 py-2 text-xs sm:text-[13px] font-semibold text-[#0066CC] hover:bg-[#D5EAFF] active:scale-[0.97] transition cursor-pointer"
        >
          <ScanLine className={cn("h-3.5 w-3.5", isScanning && "animate-pulse")} />
          <span>{isScanning ? t.scanning : t.scanAction}</span>
        </button>
      </div>

      {/* Living Shelf Strip */}
      <div className="relative overflow-hidden rounded-[24px] bg-[#F5F5F7] px-4 pt-10 pb-4 sm:px-7 ring-1 ring-black/5">
        {isScanning && (
          <motion.div
            initial={{ x: "-12%" }}
            animate={{ x: "112%" }}
            transition={{ duration: 1.35, ease: [0.22, 1, 0.36, 1] }}
            className="pointer-events-none absolute inset-y-0 left-0 z-20 w-24 bg-gradient-to-r from-transparent via-[#0088FF]/30 to-transparent border-r-2 border-[#0088FF]"
          />
        )}

        <div className="flex h-40 sm:h-48 items-end gap-1 sm:gap-1.5">
          {DEMO_BOOKS.map((book) => {
            const matchedFilter = visibleIds.has(book.id);
            const isSelected = selected.id === book.id;

            return (
              <motion.button
                key={book.id}
                type="button"
                onClick={() => setSelected(book)}
                onMouseEnter={() => setSelected(book)}
                animate={{
                  y: isSelected ? -16 : matchedFilter ? 0 : 8,
                  opacity: matchedFilter ? 1 : 0.2,
                  scale: isSelected ? 1.03 : 1,
                }}
                transition={{ type: "spring", stiffness: 460, damping: 28 }}
                style={{
                  flexGrow: book.width,
                  height: `${Math.round(book.height * 100)}%`,
                  background: `linear-gradient(90deg, rgba(255,255,255,0.22) 0%, ${book.color} 28%, rgba(0,0,0,0.16) 100%)`,
                  backgroundColor: book.color,
                }}
                aria-label={`${book.title} — ${book.author}`}
                className={cn(
                  "relative flex items-center justify-center rounded-t-[6px] shadow-[0_6px_14px_-4px_rgba(0,0,0,0.2)] cursor-pointer focus:outline-none",
                  isSelected && "z-10 ring-2 ring-[#0088FF] ring-offset-2 ring-offset-[#F5F5F7]"
                )}
              >
                <span className="hidden md:block [writing-mode:vertical-rl] rotate-180 truncate px-0.5 py-2 text-[10px] font-semibold tracking-wide text-white/85">
                  {book.title}
                </span>
              </motion.button>
            );
          })}
        </div>

        {/* Physical wooden/stone shelf ledge */}
        <div className="mt-1 h-2 rounded-full bg-black/10" />
      </div>

      {/* Selected Spine Inspector */}
      <AnimatePresence mode="wait">
        <motion.div
          key={`${lang}-${selected.id}`}
          initial={{ opacity: 0, y: 6 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: -6 }}
          transition={{ duration: 0.16 }}
          className="grid gap-4 rounded-[22px] bg-[#F5F5F7] p-5 sm:grid-cols-12 sm:items-center ring-1 ring-black/5"
        >
          <div className="sm:col-span-7 flex items-center gap-4">
            <div
              style={{
                backgroundColor: selected.color,
                boxShadow: `0 12px 24px -8px ${selected.color}90`,
              }}
              className="h-16 w-12 shrink-0 rounded-xl ring-1 ring-white/30"
            />
            <div className="min-w-0">
              <div className="text-xs font-medium text-[#6E6E73]">
                {t.proofLabel} ·{" "}
                <span className="font-mono-tech text-[#111113]">
                  {selected.color}
                </span>
              </div>
              <h4 className="truncate text-lg font-bold tracking-[-0.02em] text-[#111113]">
                {selected.title}
              </h4>
              <p className="truncate text-sm text-[#6E6E73]">
                {selected.author} · {selected.publisher}, {selected.year}
              </p>
            </div>
          </div>

          <div className="sm:col-span-5 flex flex-wrap items-center gap-2 sm:justify-end">
            <span className="inline-flex items-center gap-1.5 rounded-full bg-white px-3 py-1.5 font-mono-tech text-xs font-semibold text-[#111113] ring-1 ring-black/6">
              {t.shelfPosition} #{selected.position}
            </span>
            <span className="inline-flex items-center gap-1.5 rounded-full bg-[#E6F8EB] px-3 py-1.5 font-mono-tech text-xs font-semibold text-[#248A3D]">
              <CheckCircle2 className="h-3.5 w-3.5" />
              {t.confidence} {(selected.confidence * 100).toFixed(0)}%
            </span>
            {selected.onLoanTo ? (
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#FFF1E4] px-3 py-1.5 text-xs font-semibold text-[#C96A00]">
                <UserCheck className="h-3.5 w-3.5" />
                {t.loanedTo}: {selected.onLoanTo}
              </span>
            ) : (
              <span className="inline-flex items-center gap-1.5 rounded-full bg-white px-3 py-1.5 text-xs font-medium text-[#6E6E73] ring-1 ring-black/6">
                <Bookmark className="h-3.5 w-3.5 text-[#0088FF]" />
                {t.available}
              </span>
            )}
          </div>
        </motion.div>
      </AnimatePresence>
    </div>
  );
}
