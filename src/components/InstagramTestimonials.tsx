import { pageImage, usePageContent } from '../lib/pageContent';
import { homePage } from '../content/pages/home';

// Only real Instagram reel or post links are used
const INSTAGRAM = /^https:\/\/(www\.)?instagram\.com\/(reel|reels|p|tv)\/[A-Za-z0-9_-]+/;

function InstagramMark() {
  return (
    <svg viewBox="0 0 24 24" width="40" height="40" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.8">
      <rect x="3" y="3" width="18" height="18" rx="5" />
      <circle cx="12" cy="12" r="4" />
      <circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none" />
    </svg>
  );
}

function TestimonialCard({ name, project, link, cover }: { name: string; project: string; link: string; cover?: string }) {
  return (
    <a
      href={link}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={`Watch ${name} on Instagram`}
      className="group block w-72 shrink-0 mx-3 overflow-hidden rounded-2xl bg-white dark:bg-[#0B1A2A] shadow-lg border border-slate-200 dark:border-white/10 hover:-translate-y-1 transition-transform duration-300"
    >
      <div className="relative aspect-[4/5] overflow-hidden bg-gradient-to-br from-[#f9ce34] via-[#ee2a7b] to-[#6228d7]">
        {cover ? (
          <img src={cover} alt={`${name}, ${project}`} loading="lazy" className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105" />
        ) : (
          <div className="flex h-full w-full items-center justify-center text-white">
            <InstagramMark />
          </div>
        )}
        <span className="absolute right-3 top-3 flex h-9 w-9 items-center justify-center rounded-full bg-white/90 text-[#ee2a7b]">
          <InstagramMark />
        </span>
      </div>
      <div className="p-5">
        <p className="text-lg font-bold text-[#0a5c86] dark:text-white">{name}</p>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">{project}</p>
      </div>
    </a>
  );
}

export default function InstagramTestimonials() {
  const c = usePageContent(homePage);
  const cards = c.list('igTestimonials.items')
    .map(item => ({
      name: (item.name ?? '').trim(),
      project: (item.project ?? '').trim(),
      link: (item.link ?? '').trim(),
      cover: item.cover ? pageImage(item.cover) : undefined,
    }))
    .filter(card => card.name && INSTAGRAM.test(card.link));

  // Nothing to show until a card with a valid Instagram link is added in the admin panel
  if (cards.length === 0) return null;

  const track = [...cards, ...cards];
  return (
    <section className="py-24 bg-white dark:bg-[#071321] transition-colors duration-500 overflow-hidden">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 mb-14 text-center">
        <h2 className="text-sm font-bold text-[#f9c80e] uppercase tracking-[0.3em] mb-4">{c.text('igTestimonials.eyebrow')}</h2>
        <h3 className="text-4xl md:text-5xl font-bold text-[#0a5c86] dark:text-white font-display">{c.text('igTestimonials.heading')}</h3>
      </div>
      <div className="flex w-max animate-marquee hover:[animation-play-state:paused] py-4">
        {track.map((card, i) => <TestimonialCard key={`${card.link}-${i}`} {...card} />)}
      </div>
    </section>
  );
}
