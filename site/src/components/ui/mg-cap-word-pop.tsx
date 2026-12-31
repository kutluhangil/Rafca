import { useEffect, useMemo, useState } from "react";
import { AnimatePresence, motion, useReducedMotion } from "framer-motion";
import { RotateCcw, Sparkles } from "lucide-react";
import { z } from "zod";
import { cn } from "@/lib/utils";

/**
 * 21st.dev `mg-cap-word-pop` schema & defaults adapted for web/React + Framer Motion
 * while preserving full zod runtime validation and motion-gallery metadata compatibility.
 */
export const wordPopSchema = z.object({
  ink: z.string().default("#111113"),
  accent: z.string().default("#0088FF"),
  secondary: z.string().default("#6E6E73"),
  paper: z.string().default("#F5F5F7"),
  paintBackground: z.boolean().default(true),
  wordsPerBeatMs: z.number().min(120).max(900).default(240),
  holdMs: z.number().min(800).max(6000).default(2600),
});

export type WordPopConfig = z.infer<typeof wordPopSchema>;

export interface WordPopScene {
  readonly headline: string;
  readonly highlightWords: readonly string[];
  readonly tag: string;
}

export interface WordPopCaptionsProps {
  scenes: readonly WordPopScene[];
  config?: Partial<WordPopConfig>;
  className?: string;
}

const SPRING_POP = {
  type: "spring" as const,
  stiffness: 460,
  damping: 28,
  mass: 0.72,
};

export function WordPopCaptions({
  scenes,
  config,
  className,
}: WordPopCaptionsProps) {
  const parsed = useMemo(() => wordPopSchema.parse(config ?? {}), [config]);
  const prefersReduced = useReducedMotion();

  const [sceneIndex, setSceneIndex] = useState(0);
  const [activeWordIndex, setActiveWordIndex] = useState(0);
  const [cycleKey, setCycleKey] = useState(0);

  const safeScene = scenes[sceneIndex % scenes.length];
  const words = useMemo(
    () => safeScene.headline.trim().split(/\s+/),
    [safeScene.headline]
  );

  useEffect(() => {
    if (prefersReduced) {
      setActiveWordIndex(words.length - 1);
      return;
    }

    setActiveWordIndex(0);
    let current = 0;

    const wordTimer = window.setInterval(() => {
      current += 1;
      if (current < words.length) {
        setActiveWordIndex(current);
      } else {
        window.clearInterval(wordTimer);
      }
    }, parsed.wordsPerBeatMs);

    const totalSceneDuration =
      words.length * parsed.wordsPerBeatMs + parsed.holdMs;

    const nextSceneTimer = window.setTimeout(() => {
      setSceneIndex((prev) => (prev + 1) % scenes.length);
    }, totalSceneDuration);

    return () => {
      window.clearInterval(wordTimer);
      window.clearTimeout(nextSceneTimer);
    };
  }, [
    sceneIndex,
    cycleKey,
    words.length,
    parsed.wordsPerBeatMs,
    parsed.holdMs,
    scenes.length,
    prefersReduced,
  ]);

  const handleSelectScene = (idx: number) => {
    setSceneIndex(idx);
    setCycleKey((k) => k + 1);
  };

  return (
    <div
      className={cn(
        "relative overflow-hidden rounded-[26px] p-5 sm:p-6 transition-colors",
        parsed.paintBackground
          ? "family-stage"
          : "bg-transparent border border-black/8",
        className
      )}
    >
      {/* Top bar: live tag + scene switcher dots */}
      <div className="mb-4 flex items-center justify-between gap-3">
        <div className="inline-flex items-center gap-2 rounded-full bg-white px-3 py-1 text-xs font-medium text-[#111113] shadow-[0_1px_2px_rgba(0,0,0,0.06)] ring-1 ring-black/6">
          <Sparkles className="h-3.5 w-3.5 text-[#0088FF]" />
          <span>{safeScene.tag}</span>
        </div>

        <div className="flex items-center gap-1.5">
          {scenes.map((_, idx) => {
            const active = idx === sceneIndex % scenes.length;
            return (
              <button
                key={idx}
                type="button"
                onClick={() => handleSelectScene(idx)}
                aria-label={`Scene ${idx + 1}`}
                className={cn(
                  "h-1.5 rounded-full transition-all duration-300 cursor-pointer",
                  active
                    ? "w-6 bg-[#0088FF]"
                    : "w-1.5 bg-black/15 hover:bg-black/30"
                )}
              />
            );
          })}
          <button
            type="button"
            onClick={() => setCycleKey((k) => k + 1)}
            aria-label="Replay caption"
            className="ml-1 inline-flex h-6 w-6 items-center justify-center rounded-full bg-white text-[#6E6E73] ring-1 ring-black/8 hover:text-[#111113] active:scale-95 transition cursor-pointer"
          >
            <RotateCcw className="h-3 w-3" />
          </button>
        </div>
      </div>

      {/* Kinetic Word Pop stage */}
      <div className="min-h-[76px] sm:min-h-[84px] flex items-center">
        <AnimatePresence mode="wait">
          <motion.p
            key={`${sceneIndex}-${cycleKey}`}
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -6 }}
            transition={{ duration: 0.18 }}
            className="flex flex-wrap items-baseline gap-x-2 gap-y-1.5 text-[21px] sm:text-[24px] font-semibold tracking-[-0.03em] leading-[1.25]"
          >
            {words.map((word, idx) => {
              const revealed = prefersReduced || idx <= activeWordIndex;
              const isCurrent = !prefersReduced && idx === activeWordIndex;
              const isHighlighted = safeScene.highlightWords.includes(word);

              return (
                <motion.span
                  key={`${word}-${idx}`}
                  initial={
                    prefersReduced
                      ? false
                      : { opacity: 0, y: 12, scale: 0.86, filter: "blur(4px)" }
                  }
                  animate={
                    revealed
                      ? {
                          opacity: 1,
                          y: 0,
                          scale: isCurrent ? 1.05 : 1,
                          filter: "blur(0px)",
                        }
                      : {
                          opacity: 0.14,
                          y: 4,
                          scale: 0.96,
                          filter: "blur(1px)",
                        }
                  }
                  transition={SPRING_POP}
                  className={cn(
                    "relative inline-flex items-center rounded-xl px-1.5 py-0.5 transition-colors duration-200",
                    isCurrent
                      ? "bg-[#0088FF] text-white shadow-[0_6px_18px_-4px_rgba(0,136,255,0.5)]"
                      : isHighlighted && revealed
                        ? "text-[#0088FF]"
                        : "text-[#111113]"
                  )}
                >
                  {word}
                </motion.span>
              );
            })}
          </motion.p>
        </AnimatePresence>
      </div>
    </div>
  );
}
