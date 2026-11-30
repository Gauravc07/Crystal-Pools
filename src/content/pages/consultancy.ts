import { IMAGES } from '../../config/images';
import { seoSection } from '../types';
import type { PageSchema } from '../types';

// DRAFT COPY: the final copy is in the "Service Page Brief: Swimming Pool Consultant" doc, which has
// not been received yet. Replace these texts in Admin > Pages > Swimming pool consultant once it arrives.
export const consultancyPage = {
  id: 'service-consultancy',
  label: 'Swimming Pool Consultant',
  path: '/swimming-pool-consultant',
  group: 'Services',
  sections: [
    seoSection(
      'Swimming Pool Consultant in India',
      'Swimming pool consultant for architects, hotels, resorts and villas. Design, sizing, filtration, MEP drawings and BOQ, with your architect. 100+ projects.',
    ),
    {
      title: 'Hero',
      fields: {
        'hero.image': { type: 'image', label: 'Background image', default: IMAGES.services.swimmingPool },
        'hero.alt': { type: 'text', label: 'Image description (alt text)', default: 'Swimming pool designed by a Crystal Pools consultant' },
        'hero.eyebrow': { type: 'text', label: 'Small label', default: 'Services' },
        'hero.title': { type: 'text', label: 'Headline', default: 'Swimming Pool Consultant' },
        'hero.highlight': { type: 'text', label: 'Headline ending (gold)', default: 'in India' },
        'hero.subtitle': { type: 'text', label: 'Subtitle', multiline: true, default: 'Pool design, sizing, filtration, MEP drawings and BOQ, coordinated with your architect. 100+ projects.' },
      },
    },
    {
      title: 'What a pool consultant does',
      fields: {
        'intro.heading': { type: 'text', label: 'Heading', default: 'What a pool consultant does' },
        'intro.text': { type: 'text', label: 'Text', multiline: true, default: 'A pool consultant plans the pool before construction starts. We size the pool and its filtration, prepare the MEP (mechanical, electrical and plumbing) drawings and the bill of quantities (BOQ), and coordinate all of it with your architect, so the pool is designed right the first time.' },
      },
    },
    {
      title: 'Who does what',
      fields: {
        'roles.items': {
          type: 'list', resizable: true, label: 'Who does what',
          item: {
            role: { type: 'text', label: 'Role' },
            duty: { type: 'text', label: 'What they do', multiline: true },
          },
          default: [
            { role: 'Architect', duty: 'Prepares the architectural drawings and the building layout.' },
            { role: 'Crystal Pools consultant', duty: 'Provides the MEP drawings, sizes the pool and its filtration, and prepares the BOQ. Helps the architect prepare the architectural drawings.' },
            { role: 'Builder', duty: 'Builds the pool to the approved drawings.' },
          ],
        },
      },
    },
    {
      title: 'Who we consult for',
      fields: {
        'clients.text': { type: 'text', label: 'Text', multiline: true, default: 'Architects, hotels, resorts and villa owners who want a pool designed properly from the start.' },
      },
    },
    {
      title: 'What you receive',
      fields: {
        'receive.items': {
          type: 'list', resizable: true, label: 'What you receive',
          item: { text: { type: 'text', label: 'Item' } },
          default: [
            { text: 'MEP drawings for the pool' },
            { text: 'Pool sizing and filtration design' },
            { text: 'Bill of quantities (BOQ)' },
            { text: 'Coordination with your architect and builder' },
          ],
        },
      },
    },
    {
      title: 'Process',
      fields: {
        'process.items': {
          type: 'list', resizable: true, label: 'Process steps',
          item: { step: { type: 'text', label: 'Step' } },
          default: [
            { step: 'Site visit and brief' },
            { step: 'Pool sizing and filtration design' },
            { step: 'MEP drawings and BOQ' },
            { step: 'Coordination with the architect and builder' },
          ],
        },
      },
    },
    {
      title: 'Questions to ask',
      fields: {
        'questions.items': {
          type: 'list', resizable: true, label: 'Questions',
          item: { text: { type: 'text', label: 'Question' } },
          default: [
            { text: 'Is the pool size and depth right for how it will be used?' },
            { text: 'Is the filtration sized for the pool and its turnover?' },
            { text: 'Who prepares the MEP drawings and the BOQ?' },
            { text: 'Who checks the drawings before construction starts?' },
          ],
        },
      },
    },
    {
      title: 'FAQs',
      fields: {
        'faq.items': {
          type: 'list', resizable: true, label: 'FAQs',
          item: { question: { type: 'text', label: 'Question' }, answer: { type: 'text', label: 'Answer', multiline: true } },
          default: [
            { question: 'Do you prepare architectural drawings?', answer: 'No. We provide the MEP drawings and help architects prepare the architectural drawings.' },
            { question: 'Do you work with our architect?', answer: 'Yes. The consultant coordinates with your architect on every drawing.' },
          ],
        },
      },
    },
    {
      title: 'Call to action',
      fields: {
        'cta.heading': { type: 'text', label: 'Heading', default: 'Plan your pool with a consultant' },
        'cta.button': { type: 'text', label: 'WhatsApp button', default: 'Book a Consultation' },
        'cta.call': { type: 'text', label: 'Call button', default: 'Call Us' },
      },
    },
  ],
} satisfies PageSchema;
