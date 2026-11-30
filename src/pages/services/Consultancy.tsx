import { usePageMeta } from '../../hooks/usePageMeta';
import { usePageContent } from '../../lib/pageContent';
import { useSiteSettings } from '../../lib/siteSettings';
import { consultancyPage } from '../../content/pages/consultancy';
import { responsive } from '../../lib/responsiveImage';

export default function Consultancy() {
  const c = usePageContent(consultancyPage);
  const settings = useSiteSettings();
  usePageMeta(c.text('seo.title'), c.text('seo.description'), c.image('hero.image'));

  const roles = c.list('roles.items');
  const receive = c.list('receive.items');
  const process = c.list('process.items');
  const questions = c.list('questions.items');
  const faqs = c.list('faq.items');
  const whatsapp = `https://wa.me/${settings.whatsapp.replace(/\D/g, '')}`;
  const tel = `tel:${settings.phone.replace(/\s/g, '')}`;

  return (
    <div className="bg-[#fbfbfb] dark:bg-[#060F1A] w-full">
      {/* Hero */}
      <section className="relative w-full min-h-[70vh] overflow-hidden flex items-center bg-black">
        <div className="absolute inset-0">
          <img src={c.image('hero.image')} {...responsive(c.image('hero.image'))} alt={c.text('hero.alt')} className="w-full h-full object-cover opacity-80" />
          <div className="absolute inset-0 bg-linear-to-r from-black/85 via-black/50 to-transparent" />
        </div>
        <div className="relative z-10 px-8 sm:px-16 md:px-24 lg:px-32 max-w-3xl py-32">
          <p className="font-serif italic text-[#f9c80e] text-lg md:text-xl mb-3">{c.text('hero.eyebrow')}</p>
          <div className="w-12 h-0.5 bg-[#f9c80e] mb-6" />
          <h1 className="text-5xl sm:text-6xl md:text-7xl font-display font-light text-white leading-tight mb-6">
            {c.text('hero.title')} <span className="text-[#f9c80e]">{c.text('hero.highlight')}</span>
          </h1>
          <p className="text-white/85 text-lg mb-10">{c.text('hero.subtitle')}</p>
          <div className="flex flex-wrap gap-4">
            <a href={whatsapp} target="_blank" rel="noopener noreferrer" className="px-8 py-4 bg-[#f9c80e] text-[#0a2540] font-bold tracking-wide rounded-md">{c.text('cta.button')}</a>
            <a href={tel} className="px-8 py-4 border border-white text-white font-bold tracking-wide rounded-md">{c.text('cta.call')}</a>
          </div>
        </div>
      </section>

      {/* What a pool consultant does */}
      <section className="py-24 md:py-32 px-6 lg:px-12 bg-white dark:bg-[#060F1A]">
        <div className="max-w-4xl mx-auto">
          <h2 className="text-4xl md:text-5xl font-display font-bold text-[#0a5c86] dark:text-white mb-8">{c.text('intro.heading')}</h2>
          <p className="text-lg leading-relaxed text-slate-700 dark:text-slate-300">{c.text('intro.text')}</p>
        </div>
      </section>

      {/* Who does what */}
      <section className="py-24 px-6 lg:px-12 bg-[#fbfbfb] dark:bg-[#060F1A]">
        <div className="max-w-4xl mx-auto overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b-2 border-[#0a5c86]">
                <th className="py-3 pr-6 font-bold text-[#0a5c86] dark:text-white">Who</th>
                <th className="py-3 font-bold text-[#0a5c86] dark:text-white">What they do</th>
              </tr>
            </thead>
            <tbody>
              {roles.map((r, i) => (
                <tr key={i} className="border-b border-slate-200 dark:border-slate-700 align-top">
                  <td className="py-4 pr-6 font-semibold text-slate-900 dark:text-white">{r.role}</td>
                  <td className="py-4 text-slate-700 dark:text-slate-300">{r.duty}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {/* Who we consult for, what you receive */}
      <section className="py-24 px-6 lg:px-12 bg-white dark:bg-[#060F1A]">
        <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-16">
          <div>
            <h2 className="text-3xl font-display font-bold text-[#0a5c86] dark:text-white mb-6">Who we consult for</h2>
            <p className="text-lg leading-relaxed text-slate-700 dark:text-slate-300">{c.text('clients.text')}</p>
          </div>
          <div>
            <h2 className="text-3xl font-display font-bold text-[#0a5c86] dark:text-white mb-6">What you receive</h2>
            <ul className="space-y-3">
              {receive.map((r, i) => <li key={i} className="text-lg text-slate-700 dark:text-slate-300">• {r.text}</li>)}
            </ul>
          </div>
        </div>
      </section>

      {/* Process and questions */}
      <section className="py-24 px-6 lg:px-12 bg-[#fbfbfb] dark:bg-[#060F1A]">
        <div className="max-w-6xl mx-auto grid md:grid-cols-2 gap-16">
          <div>
            <h2 className="text-3xl font-display font-bold text-[#0a5c86] dark:text-white mb-6">Process</h2>
            <ol className="space-y-3 list-decimal list-inside">
              {process.map((p, i) => <li key={i} className="text-lg text-slate-700 dark:text-slate-300">{p.step}</li>)}
            </ol>
          </div>
          <div>
            <h2 className="text-3xl font-display font-bold text-[#0a5c86] dark:text-white mb-6">Questions to ask</h2>
            <ul className="space-y-3">
              {questions.map((q, i) => <li key={i} className="text-lg text-slate-700 dark:text-slate-300">• {q.text}</li>)}
            </ul>
          </div>
        </div>
      </section>

      {/* FAQs */}
      <section className="py-24 px-6 lg:px-12 bg-white dark:bg-[#060F1A]">
        <div className="max-w-4xl mx-auto">
          <h2 className="text-3xl font-display font-bold text-[#0a5c86] dark:text-white mb-8">Frequently asked questions</h2>
          <div className="space-y-8">
            {faqs.map((f, i) => (
              <div key={i}>
                <h3 className="text-xl font-semibold text-slate-900 dark:text-white mb-2">{f.question}</h3>
                <p className="text-lg text-slate-700 dark:text-slate-300">{f.answer}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="py-32 px-6 text-center bg-[#EEF5FF] dark:bg-[#060F1A]">
        <h2 className="text-4xl md:text-5xl font-display font-bold text-[#0a5c86] dark:text-white mb-10">{c.text('cta.heading')}</h2>
        <div className="flex flex-wrap justify-center gap-4">
          <a href={whatsapp} target="_blank" rel="noopener noreferrer" className="px-8 py-4 bg-[#0a5c86] text-white font-bold tracking-wide rounded-md">{c.text('cta.button')}</a>
          <a href={tel} className="px-8 py-4 border border-[#0a5c86] text-[#0a5c86] dark:text-white font-bold tracking-wide rounded-md">{c.text('cta.call')}</a>
        </div>
      </section>
    </div>
  );
}
