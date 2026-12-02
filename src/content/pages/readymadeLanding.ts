import { IMAGES } from '../../config/images';
import { seoSection } from '../types';
import type { PageSchema } from '../types';

// The readymade FRP page (/readymade-swimming-pool). Same id as before, so the SEO title and
// description saved in the admin keep applying. Copy from the landing page brief (Dec 2026).
export const readymadeLandingPage = {
  id: 'readymade-pools',
  label: 'Readymade FRP Pools',
  path: '/readymade-swimming-pool',
  group: 'Pool types',
  sections: [
    seoSection(
      'Readymade FRP Swimming Pools in Pune & India',
      'Readymade FRP pools up to 12 x 40 ft, installed in about 5 days. 10+ year leakage warranty, filtration and installation included. 5000+ pools since 2000.',
    ),
    {
      title: 'Hero',
      fields: {
        'hero.image': { type: 'image', label: 'Background image', default: IMAGES.services.readymadeHero },
        'hero.alt': { type: 'text', label: 'Image description (alt text)', default: 'A premium readymade FRP swimming pool at a property' },
        'hero.eyebrow': { type: 'text', label: 'Small label', default: 'For Villa, Farmhouse & Hospitality Property Owners' },
        'hero.title': { type: 'text', label: 'Headline', multiline: true, default: 'Your Dream Swimming Pool.' },
        'hero.highlight': { type: 'text', label: 'Headline ending (gold)', default: 'Without Months of On-Site Construction.' },
        'hero.subtitle': { type: 'text', label: 'Subtitle', multiline: true, default: 'Customised, factory-manufactured FRP swimming pools with approximately 5 days of on-site installation after site readiness and unloading.' },
        'hero.cta': { type: 'text', label: 'Main button', default: 'Get a Custom Pool Quote' },
        'hero.stats': {
          type: 'list', label: 'Stat boxes', resizable: false,
          item: { value: { type: 'text', label: 'Value' }, label: { type: 'text', label: 'Label' } },
          default: [
            { value: '28 working days', label: 'shell manufacturing' },
            { value: 'Approx. 5 days', label: 'installation*' },
            { value: 'Up to 12 × 40 ft', label: 'custom sizes' },
          ],
        },
        'hero.note': { type: 'text', label: 'Footnote', default: '*After site readiness and unloading. Manufacturing, transport and civil works are separate stages.' },
      },
    },
    {
      title: 'Audience',
      fields: {
        'audience.heading': { type: 'text', label: 'Heading', default: 'Designed for Your Project' },
        'audience.items': {
          type: 'list', label: 'Audience cards', resizable: true,
          item: { title: { type: 'text', label: 'Title' }, text: { type: 'text', label: 'Text', multiline: true }, image: { type: 'image', label: 'Image' }, cta: { type: 'text', label: 'Link text' } },
          default: [
            { title: 'Villa & Farmhouse Owners', text: 'Create a private luxury retreat without prolonged construction.', image: IMAGES.services.readymadeAdvantages[0], cta: 'Find the Right Pool for Your Property →' },
            { title: 'Hotels & Resorts', text: 'Enhance guest experience with a pool ready in a short timeline.', image: IMAGES.services.readymadeAdvantages[1], cta: 'Find the Right Pool for Your Property →' },
            { title: 'Architects & Developers', text: 'Integrate a pre-engineered pool with predictable timelines and technical support.', image: IMAGES.services.readymadeAdvantages[2], cta: 'Find the Right Pool for Your Property →' },
          ],
        },
      },
    },
    {
      title: 'Benefits',
      fields: {
        'benefits.heading': { type: 'text', label: 'Heading', default: 'Why building a swimming pool does not have to be complicated' },
        'benefits.cta': { type: 'text', label: 'Button', default: 'Explore Your Pool Options' },
        'benefits.items': {
          type: 'list', label: 'Benefit cards', resizable: true,
          item: { title: { type: 'text', label: 'Title' }, text: { type: 'text', label: 'Text', multiline: true } },
          default: [
            { title: 'Faster installation', text: 'Approximately 5 days of installation once the site is ready and the shell is unloaded.' },
            { title: 'Factory manufactured', text: 'A one-piece FRP shell made in a factory, with no shuttering or curing on site.' },
            { title: 'Custom designs & finishes', text: 'Choose the size, depth, steps, benches, lighting and colour, including tile-print finishes.' },
            { title: 'Lower maintenance', text: 'A smooth, non-porous surface that can reduce cleaning and chemical needs.' },
            { title: 'Owner training', text: 'We train your staff on routine care and filter servicing.' },
            { title: 'After-sales service', text: 'An optional Annual Servicing Contract (ASC) for ongoing care.' },
          ],
        },
      },
    },
    {
      title: 'FRP vs RCC',
      fields: {
        'compare.heading': { type: 'text', label: 'Heading', default: 'Readymade FRP vs conventional RCC' },
        'compare.items': {
          type: 'list', label: 'Comparison rows', resizable: true,
          item: { parameter: { type: 'text', label: 'Parameter' }, frp: { type: 'text', label: 'Readymade FRP' }, rcc: { type: 'text', label: 'Conventional RCC' } },
          default: [
            { parameter: 'Construction', frp: 'Factory-made one-piece shell', rcc: 'Constructed on site' },
            { parameter: 'On-site installation', frp: 'Approx. 5 days*', rcc: 'Project-dependent' },
            { parameter: 'Shuttering / curing', frp: 'Not required for the shell on site', rcc: 'Typically required' },
            { parameter: 'Surface', frp: 'Smooth, non-porous FRP', rcc: 'Dependent on finish' },
            { parameter: 'Size', frp: 'Up to 12 × 40 ft', rcc: 'Greater size flexibility' },
            { parameter: 'Customisation', frp: 'Within the manufacturing range', rcc: 'Greater structural flexibility' },
          ],
        },
        'compare.note': { type: 'text', label: 'Note under the table', multiline: true, default: '*After site readiness and unloading. Civil work, transport and manufacturing are additional stages. FRP is not suitable for every project: larger or technically unsuitable sites may need RCC.' },
        'compare.cta': { type: 'text', label: 'Button', default: 'Find Out Which Pool Suits Your Property' },
      },
    },
    {
      title: 'Designs',
      fields: {
        'designs.heading': { type: 'text', label: 'Heading', default: 'Explore pool designs and finishes' },
        'designs.text': { type: 'text', label: 'Text', multiline: true, default: 'Rectangular and full-size pools, depth profiles, built-in steps and benches, colours, tile-print finishes and lighting.' },
        'designs.cta': { type: 'text', label: 'Button', default: 'Get a Quote for Your Preferred Design' },
      },
    },
    {
      title: 'Case studies',
      fields: {
        'projects.heading': { type: 'text', label: 'Heading', default: 'Featured case studies' },
        'projects.text': { type: 'text', label: 'Text (shown until case studies are added)', multiline: true, default: 'Verified project case studies will appear here, with the property type, the site, the installation timeline and the completed photos.' },
        'projects.cta': { type: 'text', label: 'Button', default: 'Plan a Similar Pool' },
      },
    },
    {
      title: 'Process',
      fields: {
        'process.heading': { type: 'text', label: 'Heading', default: 'From enquiry to a finished pool' },
        'process.cta': { type: 'text', label: 'Button', default: 'Start Planning Your Pool' },
        'process.items': {
          type: 'list', label: 'Steps', resizable: true,
          item: { title: { type: 'text', label: 'Step' }, text: { type: 'text', label: 'Description', multiline: true } },
          default: [
            { title: 'Consultation', text: 'Understand property type, location, space, requirements and budget.' },
            { title: 'Site feasibility', text: 'Review access, site, soil, water table and structural requirements.' },
            { title: 'Design & quote', text: 'Confirm dimensions, depth, finish, filtration and an itemised scope.' },
            { title: 'Manufacturing', text: '28 working days for the shell; site preparation runs in parallel.' },
            { title: 'Installation', text: 'Approx. 5 days after site readiness and unloading; filtration commissioning.' },
            { title: 'Handover & support', text: 'Owner-operator training, routine upkeep guidance and optional ASC.' },
          ],
        },
      },
    },
    {
      title: 'Scope of work',
      fields: {
        'scope.heading': { type: 'text', label: 'Heading', default: 'Scope of work: clearly defined' },
        'scope.us': {
          type: 'list', label: "Crystal Pools' scope", resizable: true,
          item: { text: { type: 'text', label: 'Item' } },
          default: [
            { text: 'FRP shell manufacturing' }, { text: 'Shell installation' }, { text: 'Filtration supply and commissioning' },
            { text: 'Owner-operator training' }, { text: 'Optional Annual Servicing Contract' },
          ],
        },
        'scope.client': {
          type: 'list', label: 'Your scope', resizable: true,
          item: { text: { type: 'text', label: 'Item' } },
          default: [
            { text: 'Excavation and civil work' }, { text: 'Transport to site' }, { text: 'Unloading / lifting arrangements' },
            { text: 'Structural consultant where required' }, { text: 'Other site work specified in the quote' },
          ],
        },
        'scope.note': { type: 'text', label: 'Note', multiline: true, default: 'We provide shell dimensions and weights for transport, unloading and structural planning, and confirm plumbing and electrical requirements early. Exact responsibilities are stated in the quotation.' },
      },
    },
    {
      title: 'FAQs',
      fields: {
        'faq.heading': { type: 'text', label: 'Heading', default: 'Frequently asked questions' },
        'faq.cta': { type: 'text', label: 'Button', default: 'Discuss Your Requirements' },
        'faq.items': {
          type: 'list', label: 'Questions', resizable: true,
          item: { question: { type: 'text', label: 'Question' }, answer: { type: 'text', label: 'Answer', multiline: true } },
          default: [
            { question: 'Will a pool fit my plot or terrace?', answer: 'One-piece FRP shells are available up to 12 × 40 ft. For a terrace, your structural engineer must assess the loading; we supply the shell weight data.' },
            { question: 'Will it take too long or complicate construction?', answer: 'The shell is manufactured in 28 working days while site work goes on. Installation takes approximately 5 days after unloading and site readiness. There is no on-site shell shuttering, curing or waterproofing work.' },
            { question: 'Can the design and finish suit my property?', answer: 'Choose available sizes, depths, finishes and colours, including tile-print finishes. Surrounds and decking can be coordinated with your architect.' },
            { question: 'Who handles delivery, installation and filtration?', answer: 'We manufacture and install the shell, and supply and commission the filtration. Transport and unloading are in your scope, and we give you the shell size and weight to plan them.' },
            { question: 'What about maintenance and running costs?', answer: 'FRP has a smooth, non-porous surface that can reduce cleaning and chemical needs compared with tiled pools. Actual use depends on use, water quality and operation. Owner training covers routine care; an ASC is available.' },
            { question: 'How do I know the final cost before committing?', answer: 'An itemised quotation sets out the scope and price. Excavation, civil work, transport and unloading are identified as your responsibilities from the start.' },
            { question: 'What is the largest size?', answer: 'Up to 12 × 40 ft. For larger pools we recommend RCC.' },
            { question: 'Can a readymade pool go on a terrace?', answer: 'Yes, once your structural engineer approves the load. We give them the weight data.' },
          ],
        },
      },
    },
    {
      title: 'Branches and final call to action',
      fields: {
        'areas.text': { type: 'text', label: 'Service areas', default: 'Pune  ·  Kolhapur  ·  Nashik  ·  Sindhudurg  ·  Goa  ·  Karnataka  ·  Udaipur' },
        'areas.heading': { type: 'text', label: 'Heading', default: 'Our branches and service areas' },
        'final.heading': { type: 'text', label: 'Heading', default: 'Ready to Plan Your Swimming Pool?' },
        'final.text': { type: 'text', label: 'Text', default: 'Tell us about your property, requirements and project timeline.' },
        'final.cta': { type: 'text', label: 'Main button', default: 'Get Your Custom Pool Quote' },
      },
    },
  ],
} satisfies PageSchema;
