import { useEffect, useRef, useState, type FormEvent } from 'react';
import { usePageMeta } from '../hooks/usePageMeta';
import { supabase } from '../lib/supabase';
import { getAttribution } from '../lib/attribution';
import { useSiteSettings } from '../lib/siteSettings';
import { usePageContent } from '../lib/pageContent';
import { readymadeLandingPage } from '../content/pages/readymadeLanding';
import { responsive } from '../lib/responsiveImage';
import { IMAGES } from '../config/images';
import { useLenis } from '../components/SmoothScroll';

// Readymade FRP swimming pools page (/readymade-swimming-pool). Its copy is edited in
// Admin > Pages > Readymade FRP Pools. The lead form labels are fixed in code.

type Track = (event: string, params: Record<string, string>) => void;
const track: Track = (event, params) => {
  const w = window as unknown as { gtag?: (...args: unknown[]) => void };
  w.gtag?.('event', event, params);
};

const PROPERTY_TYPES = ['Villa / Bungalow', 'Farmhouse', 'Hotel / Resort', 'Architectural / Development project', 'Other'];
const TIMELINES = ['Within 1 month', 'Within 3 months', 'Within 6 months', 'Currently exploring'];
const BUDGETS = ['Below ₹5 lakh', '₹5–10 lakh', '₹10–20 lakh', '₹20 lakh+', 'Not finalised'];

type Form = { propertyType: string; location: string; timeline: string; budget: string; name: string; email: string; phone: string; requirements: string; consent: boolean };
const EMPTY: Form = { propertyType: '', location: '', timeline: '', budget: '', name: '', email: '', phone: '', requirements: '', consent: false };

const GOLD_BTN = 'inline-flex items-center justify-center rounded-md bg-[#f9c80e] px-7 py-4 font-bold tracking-wide text-[#0a2540] hover:brightness-95 transition';
const BLUE_BTN = 'inline-flex items-center justify-center rounded-md bg-[#0a5c86] px-7 py-4 font-bold tracking-wide text-white hover:bg-[#084b6e] transition';

export default function ReadymadeLanding() {
  const c = usePageContent(readymadeLandingPage);
  usePageMeta(c.text('seo.title'), c.text('seo.description'), c.image('hero.image'));
  const settings = useSiteSettings();
  const whatsapp = `https://wa.me/${settings.whatsapp.replace(/\D/g, '')}`;
  const tel = `tel:${settings.phone.replace(/\s/g, '')}`;

  const [open, setOpen] = useState(false);
  const [source, setSource] = useState('hero');
  const [step, setStep] = useState<1 | 2>(1);
  const [form, setForm] = useState<Form>(EMPTY);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [status, setStatus] = useState<'idle' | 'saving' | 'error'>('idle');
  const [sent, setSent] = useState(false);
  const bodyRef = useRef<HTMLDivElement>(null);
  const lenis = useLenis();

  // Each step starts at the top of the form; a failed check scrolls to the first message
  useEffect(() => { bodyRef.current?.scrollTo({ top: 0 }); }, [step, sent]);
  useEffect(() => {
    if (Object.keys(errors).length) bodyRef.current?.querySelector('[role=alert]')?.scrollIntoView({ block: 'center', behavior: 'smooth' });
  }, [errors]);

  // While the form is open the page behind it must not move: pause the smooth scroll (Lenis takes over
  // wheel and touch scrolling for the whole page) and lock the page itself.
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    window.addEventListener('keydown', onKey);
    const html = document.documentElement, body = document.body;
    const before = { html: html.style.overflow, body: body.style.overflow, overscroll: body.style.overscrollBehavior };
    html.style.overflow = 'hidden'; body.style.overflow = 'hidden'; body.style.overscrollBehavior = 'none';
    lenis?.stop();
    return () => {
      window.removeEventListener('keydown', onKey);
      html.style.overflow = before.html; body.style.overflow = before.body; body.style.overscrollBehavior = before.overscroll;
      lenis?.start();
    };
  }, [open, lenis]);

  const openForm = (cta: string) => {
    setSource(cta);
    track('cta_click', { cta_id: cta, page_path: window.location.pathname });
    if (!sent) track('form_start', { cta_id: cta });
    setOpen(true);
  };

  const set = <K extends keyof Form>(k: K, v: Form[K]) => setForm(f => ({ ...f, [k]: v }));

  const validateStep1 = () => {
    const e: Record<string, string> = {};
    if (!form.propertyType) e.propertyType = 'Choose your property type.';
    if (form.location.trim().length < 2) e.location = 'Enter your city or district.';
    if (!form.timeline) e.timeline = 'Choose an installation timeline.';
    setErrors(e);
    return Object.keys(e).length === 0;
  };

  const validateStep2 = () => {
    const e: Record<string, string> = {};
    if (!form.budget) e.budget = 'Choose an estimated budget.';
    if (form.name.trim().length < 2) e.name = 'Enter your full name.';
    if (form.email.trim() && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(form.email.trim())) e.email = 'Enter a valid email address, or leave it blank.';
    if (form.phone.replace(/\D/g, '').length < 10) e.phone = 'Enter a 10-digit mobile number.';
    if (!form.consent) e.consent = 'Tick to agree to WhatsApp and email follow-up, or call us instead.';
    setErrors(e);
    return Object.keys(e).length === 0;
  };

  async function submit(ev: FormEvent) {
    ev.preventDefault();
    if (!validateStep2() || status === 'saving') return;
    setStatus('saving');
    const message = [
      `Project location: ${form.location.trim()}`,
      `Installation timeline: ${form.timeline}`,
      `Estimated budget: ${form.budget}`,
      form.email.trim() ? 'WhatsApp and email follow-up agreed: yes' : 'WhatsApp follow-up agreed: yes',
      `Source: ${source}`,
      form.requirements.trim() ? `Requirements: ${form.requirements.trim()}` : '',
    ].filter(Boolean).join('\n');
    const lead = {
      name: form.name.trim(),
      email: form.email.trim(),
      phone: form.phone.trim(),
      project_type: form.propertyType,
      message,
      source_page: window.location.pathname,
    };
    try {
      let { error } = await supabase.from('leads').insert({ ...lead, ...getAttribution() });
      if (error) ({ error } = await supabase.from('leads').insert(lead));   // never lose an enquiry over tracking
      if (error) throw error;
      track('generate_lead', { cta_id: source, project_type: form.propertyType });
      setSent(true);
      setForm(EMPTY);
      setStatus('idle');
    } catch {
      setStatus('error');
    }
  }

  // 16px text so phones do not zoom into the field
  const inputCls = 'w-full rounded-md border border-slate-300 bg-white px-3 py-3 text-base text-[#1a202c] focus:outline-none focus:ring-2 focus:ring-[#0a5c86]';
  const next = (ev: FormEvent) => { ev.preventDefault(); if (validateStep1()) { setErrors({}); setStep(2); } };
  const stats = c.list('hero.stats');
  const audience = c.list('audience.items');
  const benefits = c.list('benefits.items');
  const compare = c.list('compare.items');
  const process = c.list('process.items');
  const scopeUs = c.list('scope.us');
  const scopeClient = c.list('scope.client');
  const faqs = c.list('faq.items');
  const heroImage = c.image('hero.image');
  const designImages = [heroImage, ...IMAGES.services.readymadeAdvantages.slice(0, 3)];

  return (
    <div className="bg-[#fbfbfb] dark:bg-[#060F1A] w-full text-slate-800 dark:text-slate-200">
      {/* Hero */}
      <section className="relative w-full min-h-[80vh] overflow-hidden flex items-center bg-black">
        <div className="absolute inset-0">
          <img src={heroImage} {...responsive(heroImage)} alt={c.text('hero.alt')} className="w-full h-full object-cover opacity-80" />
          <div className="absolute inset-0 bg-linear-to-r from-black/85 via-black/50 to-transparent" />
        </div>
        <div className="relative z-10 px-6 sm:px-12 md:px-24 lg:px-32 max-w-3xl py-32">
          <p className="font-serif italic text-[#f9c80e] text-lg md:text-xl mb-3">{c.text('hero.eyebrow')}</p>
          <div className="w-12 h-0.5 bg-[#f9c80e] mb-6" />
          <h1 className="font-display text-5xl sm:text-6xl md:text-7xl font-light text-white leading-tight mb-6">
            {c.text('hero.title')} <span className="text-[#f9c80e]">{c.text('hero.highlight')}</span>
          </h1>
          <p className="text-lg text-white/90 mb-10">{c.text('hero.subtitle')}</p>
          <button id="cta-hero" onClick={() => openForm('hero')} className={GOLD_BTN}>{c.text('hero.cta')}</button>
          <ul className="mt-10 grid gap-3 text-sm sm:grid-cols-3">
            {stats.map((s, i) => <li key={i} className="rounded-md bg-white/10 px-4 py-3 text-white"><strong className="block text-xl">{s.value}</strong> {s.label}</li>)}
          </ul>
          <p className="mt-4 text-xs text-white/70">{c.text('hero.note')}</p>
        </div>
      </section>

      {/* Audience */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('audience.heading')}</h2>
        <div className="mt-12 grid gap-8 md:grid-cols-3">
          {audience.map((p, i) => (
            <div key={i} className="overflow-hidden rounded-lg bg-white dark:bg-[#0b1c2c] shadow-sm">
              {p.image && <img src={p.image} {...responsive(p.image)} alt={p.title} loading="lazy" className="h-52 w-full object-cover" />}
              <div className="p-6">
                <h3 className="font-display text-xl font-semibold text-[#0a5c86] dark:text-white">{p.title}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{p.text}</p>
                <button onClick={() => openForm('persona')} className="mt-4 font-semibold text-[#0a5c86] dark:text-[#f9c80e] hover:underline">{p.cta}</button>
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* Benefits */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('benefits.heading')}</h2>
          <div className="mt-12 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
            {benefits.map((b, i) => (
              <div key={i} className="rounded-lg border border-slate-200 dark:border-slate-700 p-6">
                <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-[#f9c80e]">{b.title}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{b.text}</p>
              </div>
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('benefits')} className={BLUE_BTN}>{c.text('benefits.cta')}</button></div>
        </div>
      </section>

      {/* FRP vs RCC */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('compare.heading')}</h2>
        <div className="mt-10 overflow-x-auto rounded-lg bg-white dark:bg-[#0b1c2c] shadow-sm">
          <table className="w-full min-w-[560px] text-left text-sm md:text-base">
            <thead className="bg-[#0a5c86] text-white">
              <tr><th className="px-4 py-3">Parameter</th><th className="px-4 py-3">Readymade FRP</th><th className="px-4 py-3">Conventional RCC</th></tr>
            </thead>
            <tbody>
              {compare.map((row, i) => (
                <tr key={i} className={i % 2 ? 'bg-slate-50 dark:bg-[#0f2436]' : ''}>
                  <th className="px-4 py-3 font-semibold text-[#0a5c86] dark:text-white">{row.parameter}</th>
                  <td className="px-4 py-3">{row.frp}</td>
                  <td className="px-4 py-3">{row.rcc}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-400">{c.text('compare.note')}</p>
        <div className="mt-10 text-center"><button onClick={() => openForm('comparison')} className={BLUE_BTN}>{c.text('compare.cta')}</button></div>
      </section>

      {/* Designs */}
      <section className="bg-[#0a5c86] py-24 text-white">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl">{c.text('designs.heading')}</h2>
          <p className="mx-auto mt-4 max-w-2xl text-center text-white/85">{c.text('designs.text')}</p>
          <div className="mt-12 grid grid-cols-2 gap-4 md:grid-cols-4">
            {designImages.map((src, i) => (
              <img key={i} src={src} {...responsive(src)} alt={`${c.text('hero.title')} design ${i + 1}`} loading="lazy" className="h-44 w-full rounded-md object-cover md:h-56" />
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('gallery')} className={GOLD_BTN}>{c.text('designs.cta')}</button></div>
        </div>
      </section>

      {/* Case studies: shown until verified case studies are added */}
      <section className="mx-auto max-w-[1200px] px-6 py-24 text-center">
        <h2 className="font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('projects.heading')}</h2>
        <p className="mx-auto mt-4 max-w-2xl text-slate-600 dark:text-slate-400">{c.text('projects.text')}</p>
        <div className="mt-8"><button onClick={() => openForm('case_studies')} className={BLUE_BTN}>{c.text('projects.cta')}</button></div>
      </section>

      {/* Process */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('process.heading')}</h2>
          <ol className="mt-12 grid gap-6 md:grid-cols-3">
            {process.map((p, i) => (
              <li key={i} className="rounded-lg border border-slate-200 dark:border-slate-700 p-6">
                <span className="font-serif italic text-[#f9c80e] text-lg">{String(i + 1).padStart(2, '0')}</span>
                <h3 className="mt-1 font-display text-lg font-semibold text-[#0a5c86] dark:text-white">{p.title}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{p.text}</p>
              </li>
            ))}
          </ol>
          <div className="mt-12 text-center"><button onClick={() => openForm('process')} className={BLUE_BTN}>{c.text('process.cta')}</button></div>
        </div>
      </section>

      {/* Scope */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('scope.heading')}</h2>
        <div className="mt-12 grid gap-6 md:grid-cols-2">
          <div className="rounded-lg bg-white dark:bg-[#0b1c2c] p-6 shadow-sm">
            <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-[#f9c80e]">Crystal Pools' scope</h3>
            <ul className="mt-4 space-y-2">{scopeUs.map((s, i) => <li key={i}>✓ {s.text}</li>)}</ul>
          </div>
          <div className="rounded-lg bg-white dark:bg-[#0b1c2c] p-6 shadow-sm">
            <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-white">Your scope</h3>
            <ul className="mt-4 space-y-2">{scopeClient.map((s, i) => <li key={i}>• {s.text}</li>)}</ul>
          </div>
        </div>
        <p className="mt-6 text-sm text-slate-600 dark:text-slate-400">{c.text('scope.note')}</p>
      </section>

      {/* FAQs */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[900px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">{c.text('faq.heading')}</h2>
          <div className="mt-10 divide-y divide-slate-200 dark:divide-slate-700 rounded-lg border border-slate-200 dark:border-slate-700">
            {faqs.map((f, i) => (
              <details key={i} className="group p-5">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold text-[#0a5c86] dark:text-white">
                  {f.question}<span className="text-[#f9c80e] transition-transform group-open:rotate-45">+</span>
                </summary>
                <p className="mt-3 text-slate-600 dark:text-slate-400">{f.answer}</p>
              </details>
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('faq_scope')} className={BLUE_BTN}>{c.text('faq.cta')}</button></div>
        </div>
      </section>

      {/* Branches */}
      <section className="mx-auto max-w-[1200px] px-6 py-16 text-center">
        <h2 className="font-display text-2xl text-[#0a5c86] dark:text-white">{c.text('areas.heading')}</h2>
        <p className="mt-4 text-lg text-slate-700 dark:text-slate-300">{c.text('areas.text')}</p>
      </section>

      {/* Final CTA */}
      <section className="bg-[#0a5c86] py-24 text-center text-white">
        <h2 className="font-display text-4xl md:text-5xl">{c.text('final.heading')}</h2>
        <p className="mx-auto mt-4 max-w-xl text-white/85">{c.text('final.text')}</p>
        <div className="mt-8 flex flex-wrap justify-center gap-4">
          <button id="cta-final" onClick={() => openForm('final')} className={GOLD_BTN}>{c.text('final.cta')}</button>
          <a href={whatsapp} target="_blank" rel="noopener noreferrer" onClick={() => track('cta_click', { cta_id: 'final_whatsapp', page_path: window.location.pathname })} className="rounded-md border border-white px-7 py-4 font-bold">WhatsApp us</a>
          <a href={tel} className="rounded-md border border-white px-7 py-4 font-bold">Call us</a>
        </div>
      </section>

      {/* Sticky mobile CTA */}
      {!open && (
        <div className="fixed inset-x-0 bottom-0 z-40 p-3 md:hidden">
          <button onClick={() => openForm('mobile_sticky')} className="w-full rounded-md bg-[#f9c80e] py-4 font-bold text-[#0a2540] shadow-lg">Get a Quote</button>
        </div>
      )}

      {/* Two-step quote form. The header (step, progress, close) and the footer (Back / Continue / Submit)
          stay on screen; only the questions scroll. Above the site menu and the WhatsApp button. */}
      {open && (
        <div role="dialog" aria-modal="true" aria-label="Get your custom quote" data-lenis-prevent className="fixed inset-0 z-[120] flex items-end justify-center overscroll-none bg-black/60 sm:items-center sm:p-4" onClick={e => { if (e.target === e.currentTarget) setOpen(false); }}>
          <div className="flex max-h-[94dvh] w-full flex-col overflow-hidden rounded-t-2xl bg-white text-[#1a202c] shadow-2xl sm:max-h-[90dvh] sm:max-w-lg sm:rounded-2xl">
            <div className="shrink-0 px-5 pt-3 sm:px-6 sm:pt-4">
              <div className="flex items-center justify-between">
                <span className="text-sm font-semibold text-[#0a5c86]">{sent ? 'Thank you' : `Step ${step} of 2`}</span>
                <button type="button" aria-label="Close" onClick={() => setOpen(false)} className="-mr-2 flex h-11 w-11 items-center justify-center rounded-full text-3xl leading-none text-slate-500 hover:bg-slate-100">×</button>
              </div>
              {!sent && <div className="mb-1 h-1.5 w-full rounded bg-slate-200"><div className="h-1.5 rounded bg-[#f9c80e] transition-all" style={{ width: step === 1 ? '50%' : '100%' }} /></div>}
            </div>

            {sent ? (
              <div className="overflow-y-auto px-5 py-8 text-center sm:px-6">
                <h3 className="font-display text-2xl text-[#0a5c86]">Your enquiry has been received.</h3>
                <p className="mt-3 text-slate-600">Our pool specialist will be in touch to discuss your project.</p>
                <button type="button" onClick={() => { setSent(false); setStep(1); setOpen(false); }} className={`${GOLD_BTN} mt-6 w-full sm:w-auto`}>Close</button>
              </div>
            ) : (
              <form onSubmit={step === 1 ? next : submit} noValidate className="flex min-h-0 flex-1 flex-col">
                <div ref={bodyRef} data-lenis-prevent className="min-h-0 flex-1 space-y-4 overflow-y-auto overscroll-contain px-5 pb-5 pt-3 sm:px-6">
                  {step === 1 ? <>
                    <h3 className="font-display text-xl text-[#0a5c86] sm:text-2xl">Tell us about your project</h3>
                    <fieldset>
                      <legend className="mb-2 text-sm font-semibold">Property type</legend>
                      <div className="grid grid-flow-row-dense grid-cols-1 gap-2 min-[340px]:grid-cols-2">
                        {PROPERTY_TYPES.map(p => (
                          <label key={p} className={`flex min-h-[48px] cursor-pointer items-center gap-2.5 rounded-md border px-2.5 py-2 text-sm ${form.propertyType === p ? 'border-[#0a5c86] bg-[#0a5c86]/5 font-semibold' : 'border-slate-300'} ${p.length > 20 ? 'min-[340px]:col-span-2' : ''}`}>
                            <input type="radio" name="propertyType" className="h-4 w-4 shrink-0 accent-[#0a5c86]" checked={form.propertyType === p} onChange={() => set('propertyType', p)} /> {p}
                          </label>
                        ))}
                      </div>
                      {errors.propertyType && <p role="alert" className="mt-1 text-sm text-red-600">{errors.propertyType}</p>}
                    </fieldset>
                    <label className="block text-sm font-semibold">Project location (city / district)
                      <input className={`${inputCls} mt-1`} value={form.location} onChange={e => set('location', e.target.value)} autoComplete="address-level2" enterKeyHint="next" />
                      {errors.location && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.location}</p>}
                    </label>
                    <label className="block text-sm font-semibold">Installation timeline
                      <select className={`${inputCls} mt-1`} value={form.timeline} onChange={e => set('timeline', e.target.value)}>
                        <option value="">Choose…</option>
                        {TIMELINES.map(t => <option key={t}>{t}</option>)}
                      </select>
                      {errors.timeline && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.timeline}</p>}
                    </label>
                  </> : <>
                    <h3 className="font-display text-xl text-[#0a5c86] sm:text-2xl">Get your custom quote</h3>
                    <label className="block text-sm font-semibold">Estimated pool budget
                      <select className={`${inputCls} mt-1`} value={form.budget} onChange={e => set('budget', e.target.value)}>
                        <option value="">Choose…</option>
                        {BUDGETS.map(b => <option key={b}>{b}</option>)}
                      </select>
                      {errors.budget && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.budget}</p>}
                    </label>
                    <label className="block text-sm font-semibold">Full name
                      <input className={`${inputCls} mt-1`} value={form.name} onChange={e => set('name', e.target.value)} autoComplete="name" enterKeyHint="next" />
                      {errors.name && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.name}</p>}
                    </label>
                    <div className="grid gap-4 sm:grid-cols-2">
                      <label className="block text-sm font-semibold">WhatsApp / mobile number
                        <input type="tel" inputMode="tel" className={`${inputCls} mt-1`} value={form.phone} onChange={e => set('phone', e.target.value)} autoComplete="tel" placeholder="+91" enterKeyHint="next" />
                        {errors.phone && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.phone}</p>}
                      </label>
                      <label className="block text-sm font-semibold">Email <span className="font-normal text-slate-500">(optional)</span>
                        <input type="email" inputMode="email" className={`${inputCls} mt-1`} value={form.email} onChange={e => set('email', e.target.value)} autoComplete="email" enterKeyHint="next" />
                        {errors.email && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.email}</p>}
                      </label>
                    </div>
                    <label className="block text-sm font-semibold">Additional requirements (optional)
                      <textarea rows={2} className={`${inputCls} mt-1`} value={form.requirements} onChange={e => set('requirements', e.target.value)} placeholder="Pool size, available space, finish or special requirements" />
                    </label>
                    <label className="flex cursor-pointer items-start gap-3 text-sm">
                      <input type="checkbox" className="mt-0.5 h-5 w-5 shrink-0 accent-[#0a5c86]" checked={form.consent} onChange={e => set('consent', e.target.checked)} />
                      <span>I agree that Crystal Pools may contact me by WhatsApp and email about my enquiry. Your details are used only to respond to this enquiry.</span>
                    </label>
                    {errors.consent && <p role="alert" className="text-sm text-red-600">{errors.consent}</p>}
                    {status === 'error' && <p role="alert" className="text-sm text-red-600">We could not send your enquiry. Please try again, or call us on {settings.phone}.</p>}
                  </>}
                </div>
                <div className="flex shrink-0 gap-3 border-t border-slate-200 bg-white px-5 pt-3 pb-[max(0.75rem,env(safe-area-inset-bottom))] sm:px-6 sm:pb-4">
                  {step === 2 && <button type="button" onClick={() => { setErrors({}); setStep(1); }} className="inline-flex shrink-0 items-center justify-center rounded-md border-2 border-[#0a5c86] px-5 py-3.5 font-bold text-[#0a5c86] transition hover:bg-[#0a5c86]/5">← Back</button>}
                  <button type="submit" disabled={status === 'saving'} className={`${GOLD_BTN} min-w-0 flex-1 px-4 py-3.5 disabled:opacity-60`}>{step === 1 ? 'Continue →' : status === 'saving' ? 'Sending…' : <><span className="sm:hidden">Request My Quote</span><span className="hidden sm:inline">Request My Custom Quote</span></>}</button>
                </div>
              </form>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
