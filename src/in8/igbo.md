# Ebee ka oke ọkpa nọ?
## Implementation brief for Where Is the Rooster?

Add an Igbo edition of the existing five-page lift-the-flap story for children aged 2–5. The missing bird is a **rooster** (male). Use **oke ọkpa** throughout. Keep the chicks in the final scene. The English title above identifies the story for you. Leave existing languages and recordings unchanged.

## Implementation

1. Inspect the English module, the Story type, the language selector and the playback logic. Add `ig.ts` alongside the English module and register it using the existing pattern. Use UTF-8 and preserve the dots under letters, apostrophes and punctuation.
2. Copy the following story text verbatim. The two lines in each array appear in reading order. Keep all five IDs and all dialogue flags. The code below provides the text. Add audio according to the instructions below and the actual project types.
3. Keep the current art and flap interactions. The rooster stays on the pen, mostly hidden on pages 1–4. Only reveal him fully on page 5, with the chicks below. If the existing art needs a rooster variant, flag it for review.
4. Keep story strings separate from artwork. Allow wrapping on narrow screens, especially the grass and pen questions.

## Igbo script for ig.ts

```typescript
import type { Story } from './types';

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
      showDialogue: true,
    },
    {
      id: 'tree',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’azụ osisi ahụ?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ ewu!'],
      sound: 'Maa! Maa!',
      ask: '“Ewu, ị hụla oke ọkpa?”',
      reply: '“Ahụghị m ya! Lee anya n’ime ahịhịa toro ogologo!”',
      showDialogue: true,
    },
    {
      id: 'grass',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’ime ahịhịa toro ogologo?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ ọbọgwụ!'],
      sound: 'Quack! Quack!',
      ask: '“Ọbọgwụ, ị hụla oke ọkpa?”',
      reply: '“Ahụghị m ya! Lee anya n’azụ nkata ahụ!”',
      showDialogue: true,
    },
    {
      id: 'basket',
      closed: ['Ebee ka oke ọkpa nọ?', 'Ọ nọ n’azụ nkata ahụ?'],
      open: ['Mba! Nke a abụghị oke ọkpa.', 'Ọ bụ nwamba!'],
      sound: 'Meow! Meow!',
      ask: '“Nwamba, ị hụla oke ọkpa?”',
      reply: '“Shhh! Gee ntị… Gịnị bụ ụda ahụ?”',
      showDialogue: true,
    },
    {
      id: 'pen',
      closed: ['Kokorokoo…', 'Ebee ka oke ọkpa nọ? Ọ nọ n’elu ụlọ ọkụkọ?'],
      open: ['Ewoo!', 'Anyị achọtala oke ọkpa!'],
      sound: 'Kokorokoo! Kokorokoo!',
      ask: 'Leekwa ụmụ ọkụkọ ndị ahụ!',
      reply: 'Chii! Chii! Chii!',
      showDialogue: true,
    },
  ],
};

export default igbo;
```

## Narration and sound

Use `../assets/audio/ig/` for Igbo MP3s. Check which files actually exist. For missing clips, use the project’s supported silent or optional audio path. If audio is required, use valid empty queues where supported. Keep the page readable and navigable without recordings. Never play English narration in Igbo mode. Only use browser speech if a matching Igbo voice is available.

| Page | Before the lift | After the lift | Dialogue |
| --- | --- | --- | --- |
| bush | p1-bush-closed | p1-bush-open | p1-bush-talk |
| tree | p2-tree-closed | p2-tree-open | p2-tree-talk |
| grass | p3-grass-closed | p3-grass-open | p3-grass-talk |
| basket | p4-basket-closed | p4-basket-open | p4-basket-talk |
| pen | p5-pen-closed | p5-pen-open | p5-pen-chicks |

Append `.mp3` to each stem. Preserve the English module’s queue order. Read both closed lines, then wait for the child. After the lift, play the open clip, then the animal effect via `sound`, then the dialogue clip. On pages 1–4 the dialogue clip contains both speakers. Pause after the cat says “Gee ntị…” to build anticipation.

On page 5, begin with a soft crow. Use a rooster crow for the reveal’s `sound`. If the shared scene uses a hen cluck, scope the override to this edition. The chicks clip reads only “Leekwa ụmụ ọkụkọ ndị ahụ!” Play `sound2` for the chicks, then `the-end.mp3` for “Ọgwụgwụ.” Display the ending once. Avoid doubling sounds in narration and effects.

## Checks before handoff

- Run the existing type check and build. Test language switching, page order, flap states, replay, restart and the final ending. Verify no missing audio requests or clipped Igbo letters.
- Report changed files, tests run and missing recordings. Do not generate paid narration or publish.
- The translation is a draft for native-speaker review. Keep the first four animal sound spellings from the English script for now. Confirm the sound spellings, the local term for the pictured bush and the celebratory exclamation before recording.
- Vocabulary reference for the editor only — [Kay Williamson’s Igbo Dictionary, entry ọkpà](https://nairametrics.com/wp-content/uploads/2013/01/IGBO-Dictionary.pdf#page=317).
