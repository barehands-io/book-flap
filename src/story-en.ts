// English story text. One entry per page, in reading order.
// Edit the words here and every page updates. Keep the same `id`s in every language file.
//
// closed  – lines shown before the flap is lifted
// open    – lines on the back of the flap (the reveal)
// sound   – the animal sound (shown in italics, read aloud)
// ask     – the child's question to the animal
// reply   – the animal's answer
// (On the last page, `ask` and `reply` hold the chicks lines, then "The End." is added.)
// audio   – optional recorded voice files for later (closed / open), e.g. 'assets/audio/en/p1-open.mp3'

import type { Story } from './types';

const english: Story = {
  lang: 'en',
  name: 'English',
  speechLang: 'en-GB', // the browser can read English aloud
  ui: {
    lift: 'Lift the flap!',
    tap: 'Tap to look',
    read: 'Read to me',
    again: 'Again',
    next: 'Next',
    back: 'Back',
    restart: 'Read it again',
    theEnd: 'The End.',
  },
  title: 'Where Is the Hen?',
  pages: [
    {
      id: 'bush',
      closed: ['Where is the hen?', 'Is she in the bush?'],
      open: ["Oh no! That's not the hen.", "It's a pig!"],
      sound: 'Oink! Oink!',
      ask: '“Pig, have you seen the hen?”',
      reply: '“Not me! Look behind the tree!”',
    },
    {
      id: 'tree',
      closed: ['Where is the hen?', 'Is she behind the tree?'],
      open: ["Oh no! That's not the hen.", "It's a goat!"],
      sound: 'Maa! Maa!',
      ask: '“Goat, have you seen the hen?”',
      reply: '“Not me! Look in the tall grass!”',
    },
    {
      id: 'grass',
      closed: ['Where is the hen?', 'Is she in the tall grass?'],
      open: ["Oh no! That's not the hen.", "It's a duck!"],
      sound: 'Quack! Quack!',
      ask: '“Duck, have you seen the hen?”',
      reply: '“Not me! Look behind the basket!”',
    },
    {
      id: 'basket',
      closed: ['Where is the hen?', 'Is she behind the basket?'],
      open: ["Oh no! That's not the hen.", "It's a cat!"],
      sound: 'Meow! Meow!',
      ask: '“Cat, have you seen the hen?”',
      reply: '“Shh! Listen… what’s that sound?”',
    },
    {
      id: 'pen',
      closed: ['Cluck… cluck…', 'Where is the hen? Is she on the pen?'],
      open: ['Hooray!', 'We found the hen!'],
      sound: 'Cluck! Cluck!',
      ask: 'And look… her little chicks!',
      reply: 'Cheep! Cheep! Cheep!',
    },
  ],
};

export default english;
