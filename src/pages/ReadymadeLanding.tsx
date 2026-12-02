import { useEffect, useState, type FormEvent } from 'react';
import { usePageMeta } from '../hooks/usePageMeta';
import { supabase } from '../lib/supabase';
import { getAttribution } from '../lib/attribution';
import { useSiteSettings } from '../lib/siteSettings';
import { IMAGES } from '../config/images';
import { responsive } from '../lib/responsiveImage';

// Readymade FRP swimming pools page (/readymade-swimming-pool). Copy from the landing page brief
// (Dec 2026). Confirm the warranty, pricing bands and technical claims before launch.

type Track = (event: string, params: Record<string, string>) => void;
const track: Track = (event, params) => {
  const w = window as unknown as { gtag?: (...args: unknown[]) => void };
  w.gtag?.('event', event, params);
};

const PROPERTY_TYPES = ['Villa / Bungalow', 'Farmhouse', 'Hotel / Resort', 'Architectural / Development project', 'Other'];
const TIMELINES = ['Within 1 month', 'Within 3 months', 'Within 6 months', 'Currently exploring'];
const BUDGETS = ['Below ₹5 lakh', '₹5–10 lakh', '₹10–20 lakh', '₹20 lakh+', 'Not finalised'];

const PERSONAS = [
  { title: 'Villa & Farmhouse Owners', text: 'Create a private luxury retreat without prolonged construction.', image: IMAGES.services.readymadeAdvantages[0] },
  { title: 'Hotels & Resorts', text: 'Enhance guest experience with a pool ready in a short timeline.', image: IMAGES.services.readymadeAdvantages[1] },
  { title: 'Architects & Developers', text: 'Integrate a pre-engineered pool with predictable timelines and technical support.', image: IMAGES.services.readymadeAdvantages[2] },
];

const BENEFITS = [
  ['Faster installation', 'Approximately 5 days of installation once the site is ready and the shell is unloaded.'],
  ['Factory manufactured', 'A one-piece FRP shell made in a factory, with no shuttering or curing on site.'],
  ['Custom designs & finishes', 'Choose the size, depth, steps, benches, lighting and colour, including tile-print finishes.'],
  ['Lower maintenance', 'A smooth, non-porous surface that can reduce cleaning and chemical needs.'],
  ['Owner training', 'We train your staff on routine care and filter servicing.'],
  ['After-sales service', 'An optional Annual Servicing Contract (ASC) for ongoing care.'],
];

const COMPARE = [
  ['Construction', 'Factory-made one-piece shell', 'Constructed on site'],
  ['On-site installation', 'Approx. 5 days*', 'Project-dependent'],
  ['Shuttering / curing', 'Not required for the shell on site', 'Typically required'],
  ['Surface', 'Smooth, non-porous FRP', 'Dependent on finish'],
  ['Size', 'Up to 12 × 40 ft', 'Greater size flexibility'],
  ['Customisation', 'Within the manufacturing range', 'Greater structural flexibility'],
];

const PROCESS = [
  ['Consultation', 'Understand property type, location, space, requirements and budget.'],
  ['Site feasibility', 'Review access, site, soil, water table and structural requirements.'],
  ['Design & quote', 'Confirm dimensions, depth, finish, filtration and an itemised scope.'],
  ['Manufacturing', '28 working days for the shell; site preparation runs in parallel.'],
  ['Installation', 'Approx. 5 days after site readiness and unloading; filtration commissioning.'],
  ['Handover & support', 'Owner-operator training, routine upkeep guidance and optional ASC.'],
];

const SCOPE_US = ['FRP shell manufacturing', 'Shell installation', 'Filtration supply and commissioning', 'Owner-operator training', 'Optional Annual Servicing Contract'];
const SCOPE_CLIENT = ['Excavation and civil work', 'Transport to site', 'Unloading / lifting arrangements', 'Structural consultant where required', 'Other site work specified in the quote'];

const FAQS = [
  ['Will a pool fit my plot or terrace?', 'One-piece FRP shells are available up to 12 × 40 ft. For a terrace, your structural engineer must assess the loading; we supply the shell weight data.'],
  ['Will it take too long or complicate construction?', 'The shell is manufactured in 28 working days while site work goes on. Installation takes approximately 5 days after unloading and site readiness. There is no on-site shell shuttering, curing or waterproofing work.'],
  ['Can the design and finish suit my property?', 'Choose available sizes, depths, finishes and colours, including tile-print finishes. Surrounds and decking can be coordinated with your architect.'],
  ['Who handles delivery, installation and filtration?', 'We manufacture and install the shell, and supply and commission the filtration. Transport and unloading are in your scope, and we give you the shell size and weight to plan them.'],
  ['What about maintenance and running costs?', 'FRP has a smooth, non-porous surface that can reduce cleaning and chemical needs compared with tiled pools. Actual use depends on use, water quality and operation. Owner training covers routine care; an ASC is available.'],
  ['How do I know the final cost before committing?', 'An itemised quotation sets out the scope and price. Excavation, civil work, transport and unloading are identified as your responsibilities from the start.'],
  ['What is the largest size?', 'Up to 12 × 40 ft. For larger pools we recommend RCC.'],
  ['Can a readymade pool go on a terrace?', 'Yes, once your structural engineer approves the load. We give them the weight data.'],
];

const AREAS = ['Pune', 'Kolhapur', 'Nashik', 'Sindhudurg', 'Goa', 'Karnataka', 'Udaipur'];

type Form = { propertyType: string; location: string; timeline: string; budget: string; name: string; email: string; phone: string; requirements: string; consent: boolean };
const EMPTY: Form = { propertyType: '', location: '', timeline: '', budget: '', name: '', email: '', phone: '', requirements: '', consent: false };

const GOLD_BTN = 'inline-flex items-center justify-center rounded-md bg-[#f9c80e] px-7 py-4 font-bold tracking-wide text-[#0a2540] hover:brightness-95 transition';
const BLUE_BTN = 'inline-flex items-center justify-center rounded-md bg-[#0a5c86] px-7 py-4 font-bold tracking-wide text-white hover:bg-[#084b6e] transition';

export default function ReadymadeLanding() {
  usePageMeta(
    'Readymade FRP Swimming Pools in Pune & India | Crystal Pools',
    'Readymade FRP pools up to 12 x 40 ft, installed in about 5 days. 10+ year leakage warranty, filtration and installation included. 5000+ pools since 2000.',
    IMAGES.services.readymadeHero,
  );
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

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    window.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => { window.removeEventListener('keydown', onKey); document.body.style.overflow = ''; };
  }, [open]);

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
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(form.email.trim())) e.email = 'Enter a valid email address.';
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
      'WhatsApp and email follow-up agreed: yes',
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

  const inputCls = 'w-full rounded-md border border-slate-300 bg-white px-3 py-3 text-[#1a202c] focus:outline-none focus:ring-2 focus:ring-[#0a5c86]';

  return (
    <div className="bg-[#fbfbfb] dark:bg-[#060F1A] w-full text-slate-800 dark:text-slate-200">
      {/* Hero */}
      <section className="relative w-full min-h-[80vh] overflow-hidden flex items-center bg-black">
        <div className="absolute inset-0">
          <img src={IMAGES.services.readymadeHero} {...responsive(IMAGES.services.readymadeHero)} alt="A premium readymade FRP swimming pool" className="w-full h-full object-cover opacity-80" />
          <div className="absolute inset-0 bg-linear-to-r from-black/85 via-black/50 to-transparent" />
        </div>
        <div className="relative z-10 px-6 sm:px-12 md:px-24 lg:px-32 max-w-3xl py-32">
          <p className="font-serif italic text-[#f9c80e] text-lg md:text-xl mb-3">For Villa, Farmhouse & Hospitality Property Owners</p>
          <div className="w-12 h-0.5 bg-[#f9c80e] mb-6" />
          <h1 className="font-display text-5xl sm:text-6xl md:text-7xl font-light text-white leading-tight mb-6">
            Your Dream Swimming Pool. <span className="text-[#f9c80e]">Without Months of On-Site Construction.</span>
          </h1>
          <p className="text-lg text-white/90 mb-10">Customised, factory-manufactured FRP swimming pools with approximately 5 days of on-site installation after site readiness and unloading.</p>
          <button id="cta-hero" onClick={() => openForm('hero')} className={GOLD_BTN}>Get a Custom Pool Quote</button>
          <ul className="mt-10 grid gap-3 text-sm sm:grid-cols-3">
            <li className="rounded-md bg-white/10 px-4 py-3 text-white"><strong className="block text-xl">28 working days</strong> shell manufacturing</li>
            <li className="rounded-md bg-white/10 px-4 py-3 text-white"><strong className="block text-xl">Approx. 5 days</strong> installation*</li>
            <li className="rounded-md bg-white/10 px-4 py-3 text-white"><strong className="block text-xl">Up to 12 × 40 ft</strong> custom sizes</li>
          </ul>
          <p className="mt-4 text-xs text-white/70">*After site readiness and unloading. Manufacturing, transport and civil works are separate stages.</p>
        </div>
      </section>

      {/* Audience */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">Designed for Your Project</h2>
        <div className="mt-12 grid gap-8 md:grid-cols-3">
          {PERSONAS.map(p => (
            <div key={p.title} className="overflow-hidden rounded-lg bg-white dark:bg-[#0b1c2c] shadow-sm">
              <img src={p.image} {...responsive(p.image)} alt={p.title} loading="lazy" className="h-52 w-full object-cover" />
              <div className="p-6">
                <h3 className="font-display text-xl font-semibold text-[#0a5c86] dark:text-white">{p.title}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{p.text}</p>
                <button onClick={() => openForm('persona')} className="mt-4 font-semibold text-[#0a5c86] dark:text-[#f9c80e] hover:underline">Find the Right Pool for Your Property →</button>
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* Benefits */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">Why building a swimming pool does not have to be complicated</h2>
          <div className="mt-12 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
            {BENEFITS.map(([t, d]) => (
              <div key={t} className="rounded-lg border border-slate-200 dark:border-slate-700 p-6">
                <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-[#f9c80e]">{t}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{d}</p>
              </div>
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('benefits')} className={BLUE_BTN}>Explore Your Pool Options</button></div>
        </div>
      </section>

      {/* FRP vs RCC */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">Readymade FRP vs conventional RCC</h2>
        <div className="mt-10 overflow-x-auto rounded-lg bg-white dark:bg-[#0b1c2c] shadow-sm">
          <table className="w-full min-w-[560px] text-left text-sm md:text-base">
            <thead className="bg-[#0a5c86] text-white">
              <tr><th className="px-4 py-3">Parameter</th><th className="px-4 py-3">Readymade FRP</th><th className="px-4 py-3">Conventional RCC</th></tr>
            </thead>
            <tbody>
              {COMPARE.map((row, i) => (
                <tr key={row[0]} className={i % 2 ? 'bg-slate-50 dark:bg-[#0f2436]' : ''}>
                  <th className="px-4 py-3 font-semibold text-[#0a5c86] dark:text-white">{row[0]}</th>
                  <td className="px-4 py-3">{row[1]}</td>
                  <td className="px-4 py-3">{row[2]}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-400">*After site readiness and unloading. Civil work, transport and manufacturing are additional stages. FRP is not suitable for every project: larger or technically unsuitable sites may need RCC.</p>
        <div className="mt-10 text-center"><button onClick={() => openForm('comparison')} className={BLUE_BTN}>Find Out Which Pool Suits Your Property</button></div>
      </section>

      {/* Designs */}
      <section className="bg-[#0a5c86] py-24 text-white">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl">Explore pool designs and finishes</h2>
          <p className="mx-auto mt-4 max-w-2xl text-center text-white/85">Rectangular and full-size pools, depth profiles, built-in steps and benches, colours, tile-print finishes and lighting.</p>
          <div className="mt-12 grid grid-cols-2 gap-4 md:grid-cols-4">
            {[IMAGES.services.readymadeHero, ...IMAGES.services.readymadeAdvantages].slice(0, 4).map((src, i) => (
              <img key={src} src={src} {...responsive(src)} alt={`Readymade FRP pool design ${i + 1}`} loading="lazy" className="h-44 w-full rounded-md object-cover md:h-56" />
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('gallery')} className={GOLD_BTN}>Get a Quote for Your Preferred Design</button></div>
        </div>
      </section>

      {/* Projects: shown once verified case studies are supplied */}
      <section className="mx-auto max-w-[1200px] px-6 py-24 text-center">
        <h2 className="font-display text-4xl text-[#0a5c86] dark:text-white">Featured case studies</h2>
        <p className="mx-auto mt-4 max-w-2xl text-slate-600 dark:text-slate-400">Verified project case studies will appear here, with the property type, the site, the installation timeline and the completed photos.</p>
        <div className="mt-8"><button onClick={() => openForm('case_studies')} className={BLUE_BTN}>Plan a Similar Pool</button></div>
      </section>

      {/* Process */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[1200px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">From enquiry to a finished pool</h2>
          <ol className="mt-12 grid gap-6 md:grid-cols-3">
            {PROCESS.map(([t, d], i) => (
              <li key={t} className="rounded-lg border border-slate-200 dark:border-slate-700 p-6">
                <span className="font-serif italic text-[#f9c80e] text-lg">{String(i + 1).padStart(2, '0')}</span>
                <h3 className="mt-1 font-display text-lg font-semibold text-[#0a5c86] dark:text-white">{t}</h3>
                <p className="mt-2 text-slate-600 dark:text-slate-400">{d}</p>
              </li>
            ))}
          </ol>
          <div className="mt-12 text-center"><button onClick={() => openForm('process')} className={BLUE_BTN}>Start Planning Your Pool</button></div>
        </div>
      </section>

      {/* Scope */}
      <section className="mx-auto max-w-[1200px] px-6 py-24">
        <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">Scope of work: clearly defined</h2>
        <div className="mt-12 grid gap-6 md:grid-cols-2">
          <div className="rounded-lg bg-white dark:bg-[#0b1c2c] p-6 shadow-sm">
            <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-[#f9c80e]">Crystal Pools' scope</h3>
            <ul className="mt-4 space-y-2">{SCOPE_US.map(s => <li key={s}>✓ {s}</li>)}</ul>
          </div>
          <div className="rounded-lg bg-white dark:bg-[#0b1c2c] p-6 shadow-sm">
            <h3 className="font-display text-lg font-semibold text-[#0a5c86] dark:text-white">Your scope</h3>
            <ul className="mt-4 space-y-2">{SCOPE_CLIENT.map(s => <li key={s}>• {s}</li>)}</ul>
          </div>
        </div>
        <p className="mt-6 text-sm text-slate-600 dark:text-slate-400">We provide shell dimensions and weights for transport, unloading and structural planning, and confirm plumbing and electrical requirements early. Exact responsibilities are stated in the quotation.</p>
      </section>

      {/* FAQs */}
      <section className="bg-white dark:bg-[#0b1c2c] py-24">
        <div className="mx-auto max-w-[900px] px-6">
          <h2 className="text-center font-display text-4xl text-[#0a5c86] dark:text-white">Frequently asked questions</h2>
          <div className="mt-10 divide-y divide-slate-200 dark:divide-slate-700 rounded-lg border border-slate-200 dark:border-slate-700">
            {FAQS.map(([q, a]) => (
              <details key={q} className="group p-5">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold text-[#0a5c86] dark:text-white">
                  {q}<span className="text-[#f9c80e] transition-transform group-open:rotate-45">+</span>
                </summary>
                <p className="mt-3 text-slate-600 dark:text-slate-400">{a}</p>
              </details>
            ))}
          </div>
          <div className="mt-12 text-center"><button onClick={() => openForm('faq_scope')} className={BLUE_BTN}>Discuss Your Requirements</button></div>
        </div>
      </section>

      {/* Branches */}
      <section className="mx-auto max-w-[1200px] px-6 py-16 text-center">
        <h2 className="font-display text-2xl text-[#0a5c86] dark:text-white">Our branches and service areas</h2>
        <p className="mt-4 text-lg text-slate-700 dark:text-slate-300">{AREAS.join('  ·  ')}</p>
      </section>

      {/* Final CTA */}
      <section className="bg-[#0a5c86] py-24 text-center text-white">
        <h2 className="font-display text-4xl md:text-5xl">Ready to Plan Your Swimming Pool?</h2>
        <p className="mx-auto mt-4 max-w-xl text-white/85">Tell us about your property, requirements and project timeline.</p>
        <div className="mt-8 flex flex-wrap justify-center gap-4">
          <button id="cta-final" onClick={() => openForm('final')} className={GOLD_BTN}>Get Your Custom Pool Quote</button>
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

      {/* Two-step quote form */}
      {open && (
        <div role="dialog" aria-modal="true" aria-label="Get your custom quote" className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 sm:items-center sm:p-4" onClick={e => { if (e.target === e.currentTarget) setOpen(false); }}>
          <div className="max-h-[92vh] w-full overflow-y-auto rounded-t-2xl bg-white p-6 text-[#1a202c] sm:max-w-lg sm:rounded-2xl">
            <div className="mb-4 flex items-center justify-between">
              <span className="text-sm font-semibold text-[#0a5c86]">{sent ? 'Thank you' : `Step ${step} of 2`}</span>
              <button aria-label="Close" onClick={() => setOpen(false)} className="text-2xl leading-none text-slate-500">×</button>
            </div>
            {!sent && <div className="mb-6 h-1.5 w-full rounded bg-slate-200"><div className="h-1.5 rounded bg-[#f9c80e] transition-all" style={{ width: step === 1 ? '50%' : '100%' }} /></div>}

            {sent ? (
              <div className="py-6 text-center">
                <h3 className="font-display text-2xl text-[#0a5c86]">Your enquiry has been received.</h3>
                <p className="mt-3 text-slate-600">Our pool specialist will be in touch to discuss your project.</p>
                <button onClick={() => { setSent(false); setStep(1); setOpen(false); }} className={`${GOLD_BTN} mt-6`}>Close</button>
              </div>
            ) : step === 1 ? (
              <div className="space-y-4">
                <h3 className="font-display text-2xl text-[#0a5c86]">Tell us about your project</h3>
                <fieldset>
                  <legend className="mb-2 text-sm font-semibold">Property type</legend>
                  <div className="grid gap-2">
                    {PROPERTY_TYPES.map(p => (
                      <label key={p} className="flex items-center gap-3 rounded-md border border-slate-300 px-3 py-2">
                        <input type="radio" name="propertyType" checked={form.propertyType === p} onChange={() => set('propertyType', p)} /> {p}
                      </label>
                    ))}
                  </div>
                  {errors.propertyType && <p role="alert" className="mt-1 text-sm text-red-600">{errors.propertyType}</p>}
                </fieldset>
                <label className="block text-sm font-semibold">Project location (city / district)
                  <input className={`${inputCls} mt-1`} value={form.location} onChange={e => set('location', e.target.value)} />
                  {errors.location && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.location}</p>}
                </label>
                <label className="block text-sm font-semibold">Installation timeline
                  <select className={`${inputCls} mt-1`} value={form.timeline} onChange={e => set('timeline', e.target.value)}>
                    <option value="">Choose…</option>
                    {TIMELINES.map(t => <option key={t}>{t}</option>)}
                  </select>
                  {errors.timeline && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.timeline}</p>}
                </label>
                <button onClick={() => { if (validateStep1()) setStep(2); }} className={`${GOLD_BTN} w-full`}>Continue →</button>
              </div>
            ) : (
              <form onSubmit={submit} className="space-y-4" noValidate>
                <button type="button" onClick={() => setStep(1)} className="text-sm text-[#0a5c86] underline">← Back</button>
                <h3 className="font-display text-2xl text-[#0a5c86]">Get your custom quote</h3>
                <label className="block text-sm font-semibold">Estimated pool budget
                  <select className={`${inputCls} mt-1`} value={form.budget} onChange={e => set('budget', e.target.value)}>
                    <option value="">Choose…</option>
                    {BUDGETS.map(b => <option key={b}>{b}</option>)}
                  </select>
                  {errors.budget && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.budget}</p>}
                </label>
                <label className="block text-sm font-semibold">Full name
                  <input className={`${inputCls} mt-1`} value={form.name} onChange={e => set('name', e.target.value)} autoComplete="name" />
                  {errors.name && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.name}</p>}
                </label>
                <label className="block text-sm font-semibold">Email
                  <input type="email" className={`${inputCls} mt-1`} value={form.email} onChange={e => set('email', e.target.value)} autoComplete="email" />
                  {errors.email && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.email}</p>}
                </label>
                <label className="block text-sm font-semibold">WhatsApp / mobile number
                  <input type="tel" className={`${inputCls} mt-1`} value={form.phone} onChange={e => set('phone', e.target.value)} autoComplete="tel" placeholder="+91" />
                  {errors.phone && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.phone}</p>}
                </label>
                <label className="block text-sm font-semibold">Additional requirements (optional)
                  <textarea rows={3} className={`${inputCls} mt-1`} value={form.requirements} onChange={e => set('requirements', e.target.value)} placeholder="Pool size, available space, finish or special requirements" />
                </label>
                <label className="flex items-start gap-3 text-sm">
                  <input type="checkbox" className="mt-1" checked={form.consent} onChange={e => set('consent', e.target.checked)} />
                  <span>I agree that Crystal Pools may contact me by WhatsApp and email about my enquiry. Your details are used only to respond to this enquiry.</span>
                </label>
                {errors.consent && <p role="alert" className="text-sm text-red-600">{errors.consent}</p>}
                {status === 'error' && <p role="alert" className="text-sm text-red-600">We could not send your enquiry. Please try again, or call us on {settings.phone}.</p>}
                <button type="submit" disabled={status === 'saving'} className={`${GOLD_BTN} w-full disabled:opacity-60`}>{status === 'saving' ? 'Sending…' : 'Request My Custom Quote'}</button>
              </form>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
