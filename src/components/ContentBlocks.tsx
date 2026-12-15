import type { ReactNode } from 'react';
import { pageImage, usePageContent } from '../lib/pageContent';
import type { PageSchema } from '../content/types';

// Body text: each line is a paragraph; lines starting with - • or * become bullet points.
function Body({ text }: { text: string }) {
  const blocks: ReactNode[] = [];
  let bullets: string[] = [];
  const flush = (key: number) => {
    if (bullets.length) {
      blocks.push(
        <ul key={`ul-${key}`} className="list-disc pl-6 my-4 space-y-2 text-slate-600 dark:text-slate-300">
          {bullets.map((item, i) => <li key={i}>{item}</li>)}
        </ul>,
      );
      bullets = [];
    }
  };
  text.split('\n').forEach((line, index) => {
    const bullet = line.match(/^\s*[-•*]\s+(.*)$/);
    if (bullet) { bullets.push(bullet[1]); return; }
    flush(index);
    if (line.trim()) blocks.push(<p key={`p-${index}`} className="my-3 leading-relaxed text-slate-600 dark:text-slate-300">{line}</p>);
  });
  flush(text.split('\n').length);
  return <>{blocks}</>;
}

/** The FAQ and content section blocks shown below a service or pool type page's content. */
export default function ContentBlocks({ schema }: { schema: PageSchema }) {
  const c = usePageContent(schema);
  const sections = c.list('content.sections').filter(s => (s.heading ?? '').trim() || (s.body ?? '').trim());
  const faq = c.list('faq.items').filter(f => (f.question ?? '').trim());
  if (sections.length === 0 && faq.length === 0) return null;

  return (
    <div className="max-w-4xl mx-auto px-6 lg:px-12 py-16 space-y-16">
      {sections.map((s, i) => (
        <section key={i}>
          {s.heading && <h2 className="text-3xl md:text-4xl font-display font-medium text-[#0a5c86] dark:text-white mb-2">{s.heading}</h2>}
          {s.photo && (
            <figure className="my-6">
              <img src={pageImage(s.photo)} alt={s.alt ?? ''} loading="lazy" className="w-full rounded-2xl object-cover" />
            </figure>
          )}
          <Body text={s.body ?? ''} />
        </section>
      ))}

      {faq.length > 0 && (
        <section>
          <h2 className="text-3xl md:text-4xl font-display font-medium text-[#0a5c86] dark:text-white mb-6">Frequently asked questions</h2>
          <div className="divide-y divide-slate-200 dark:divide-slate-800">
            {faq.map((item, i) => (
              <div key={i} className="py-6">
                <h3 className="text-lg font-bold text-slate-900 dark:text-white">{item.question}</h3>
                {item.answer && <p className="mt-3 whitespace-pre-line leading-relaxed text-slate-600 dark:text-slate-300">{item.answer}</p>}
              </div>
            ))}
          </div>
        </section>
      )}
    </div>
  );
}
