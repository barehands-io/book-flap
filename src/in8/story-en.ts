// English story text. One entry per page, in reading order.
// Edit the words here and every page updates. Keep the same `id`s in every language file.
//
// closed  – lines shown before the flap is lifted
// open    – lines on the back of the flap (the reveal)
// sound   – the animal sound (shown in italics, read aloud)
// ask     – the child's question to the animal
// reply   – the animal's answer
// showDialogue – set to false to skip both ask and reply, including their audio.
// (On the last page, `ask` and `reply` hold the chicks lines, then "The End." is added.)
// audio   – recorded narration (ElevenLabs, "Cozy Storyteller" voice), played in order.
//           'sound' / 'sound2' play the animal sound set for that page in scenes.ts.

import type { Story } from '../types';

const clip = (name: string) => new URL(`../../assets/audio/en/${name}.mp3`, import.meta.url).href;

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
      showDialogue: false,
      audio: { closed: [clip('p1-bush-closed')], open: [clip('p1-bush-open'), 'sound'], dialogue: [clip('p1-bush-talk')] },
    },
    {
      id: 'tree',
      closed: ['Where is the hen?', 'Is she behind the tree?'],
      open: ["Oh no! That's not the hen.", "It's a goat!"],
      sound: 'Maa! Maa!',
      ask: '“Goat, have you seen the hen?”',
      reply: '“Not me! Look in the tall grass!”',
      showDialogue: false,
      audio: { closed: [clip('p2-tree-closed')], open: [clip('p2-tree-open'), 'sound'], dialogue: [clip('p2-tree-talk')] },
    },
    {
      id: 'grass',
      closed: ['Where is the hen?', 'Is she in the tall grass?'],
      open: ["Oh no! That's not the hen.", "It's a duck!"],
      sound: 'Quack! Quack!',
      ask: '“Duck, have you seen the hen?”',
      reply: '“Not me! Look behind the basket!”',
      showDialogue: false,
      audio: { closed: [clip('p3-grass-closed')], open: [clip('p3-grass-open'), 'sound'], dialogue: [clip('p3-grass-talk')] },
    },
    {
      id: 'basket',
      closed: ['Where is the hen?', 'Is she behind the basket?'],
      open: ["Oh no! That's not the hen.", "It's a cat!"],
      sound: 'Meow! Meow!',
      ask: '“Cat, have you seen the hen?”',
      reply: '“Shh! Listen… what’s that sound?”',
      showDialogue: false,
      audio: { closed: [clip('p4-basket-closed')], open: [clip('p4-basket-open'), 'sound'], dialogue: [clip('p4-basket-talk')] },
    },
    {
      id: 'pen',
      closed: ['Cluck… cluck…', 'Where is the hen? Is she inside the coop?'],
      open: ['Hooray!', 'We found the hen!'],
      sound: 'Cluck! Cluck!',
      ask: 'And look… her little chicks!',
      reply: 'Cheep! Cheep! Cheep!',
      showDialogue: true,
      audio: {
        closed: [{ say: 'Cluck… cluck… Where is the hen? Is she inside the coop?' }],
        open: [clip('p5-pen-open'), 'sound'],
        dialogue: [clip('p5-pen-chicks'), 'sound2'],
        ending: [clip('the-end')],
      },
    },
  ],
};

export default english;
