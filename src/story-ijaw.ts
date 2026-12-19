// Ijaw story text. Same shape and page `id`s as story-en.ts.
// Any page or line left empty here falls back to English, marked so you can see what is missing.
//
// Page 1 is copied from Sam's original Ijaw pig page (an earlier wording of the script).
// Please check the spelling and tone marks, and add the rest of the pages.
// Browsers have no Ijaw voice, so read-aloud needs recorded audio: add file paths in `audio`.

import type { Story } from './types';

const ijaw: Story = {
  lang: 'ijaw',
  name: 'Ịjọ',
  speechLang: null, // no built-in Ijaw voice; use recorded audio instead
  ui: {
    lift: '',
    tap: '',
    read: '',
    again: '',
    next: '',
    back: '',
    restart: '',
    theEnd: '',
  },
  title: '',
  pages: [
    {
      id: 'bush',
      closed: ['Íde-ọjú ọbọkọ ọmị?', 'Ọ́bẹ̀kẹ́bẹ̀kẹ̀ ọbọkọ pịrị bie ọmị!'],
      open: ['Báà! Mị ọbọkọ ká.', 'Mị oporopo!'],
      sound: 'Oink! Oink!',
      ask: '',
      reply: '',
      audio: { closed: [], open: ['sound'] }, // add recorded Ijaw clips here
    },
    { id: 'tree', closed: [], open: [], sound: '', ask: '', reply: '' },
    { id: 'grass', closed: [], open: [], sound: '', ask: '', reply: '' },
    { id: 'basket', closed: [], open: [], sound: '', ask: '', reply: '' },
    { id: 'pen', closed: [], open: [], sound: '', ask: '', reply: '' },
  ],
};

export default ijaw;
