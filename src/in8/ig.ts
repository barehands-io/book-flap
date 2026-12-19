import type { AudioStep, Story } from '../types';

const recordings = import.meta.glob<string>('../../assets/audio/ig/*.mp3', {
  eager: true, query: '?url', import: 'default',
});

function recording(name: string) {
  return recordings[`../../assets/audio/ig/${name}.mp3`];
}

const igbo: Story = {
  lang: 'ig',
  name: 'Igbo',
  speechLang: 'ig-NG',
  ui: {
    lift: 'Welie mkpuchi ahụ!',
    tap: 'Pịa ka ị hụ',
    read: 'Gụọ m akụkọ a',
    again: 'Ọzọ',
    next: 'Gaa n’ihu',
    back: 'Laghachi azụ',
    restart: 'Gụọ ya ọzọ',
    theEnd: 'Ọgwụgwụ.',
  },
  title: 'Ebee ka oke ọkpa nọ?',
  pages: [
    {
      id: 'bush',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’ime ọhịa ahụ?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ ezi!'],
      sound: 'Oink! Oink!',
      ask: '“Ezi, ị hụla oke ọkpa?”',
      reply: '“Ahụghị m ya! Lee anya n’azụ osisi ahụ!”',
      showDialogue: false,
    },
    {
      id: 'tree',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’azụ osisi ahụ?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ ewu!'],
      sound: 'Maa! Maa!',
      ask: '“Ewu, ị hụla oke ọkpa?”',
      reply: '“Ahụghị m ya! Lee anya n’ime ahịhịa toro ogologo!”',
      showDialogue: false,
    },
    {
      id: 'grass',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’ime ahịhịa toro ogologo?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ ọbọgwụ!'],
      sound: 'Quack! Quack!',
      ask: '“Ọbọgwụ, ị hụla oke ọkpa?”',
      reply: '“Ahụghị m ya! Lee anya n’azụ nkata ahụ!”',
      showDialogue: false,
    },
    {
      id: 'basket',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’azụ nkata ahụ?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ nwamba!'],
      sound: 'Meow! Meow!',
      ask: '“Nwamba, ị hụla oke ọkpa?”',
      reply: '“Shhh! Gee ntị… Gịnị bụ ụda ahụ?”',
      showDialogue: false,
    },
    {
      id: 'pen',
      closed: ['Kokorokoo…', 'Ebee ka oke ọkpa nọ? Ọ nọ n’ime ụlọ ọkụkọ?'],
      open: ['Ewoo!', 'Anyị achọtala oke ọkpa!'],
      sound: 'Kokorokoo! Kokorokoo!',
      ask: 'Leekwa ụmụ ọkụkọ ndị ahụ!',
      reply: 'Chii! Chii! Chii!',
      showDialogue: true,
    },
  ],
};

igbo.pages.forEach((page, index) => {
  const stem = `p${index + 1}-${page.id}`;
  const narrate = (name: string, ...lines: string[]): AudioStep =>
    recording(name) ?? { say: lines.join(' ') };
  const final = page.id === 'pen';
  page.audio = {
    closed: [narrate(`${stem}-closed`, ...page.closed)],
    open: [
      narrate(`${stem}-open`, ...page.open),
      final ? narrate('crow', page.sound) : 'sound',
    ],
    dialogue: final
      ? [narrate(`${stem}-chicks`, page.ask), 'sound2']
      : [narrate(`${stem}-talk`, page.ask, page.reply)],
    ending: final ? [narrate('the-end', igbo.ui.theEnd)] : [],
  };
});

export default igbo;
