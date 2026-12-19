// Goat page: tap the cloud flap to reveal the goat.
const stage = document.getElementById('stage');
const flap = document.getElementById('flap');
const goat = document.getElementById('goat');
const again = document.getElementById('again');
const read = document.getElementById('read');

const QUESTION = 'Where is the hen? The hen must be behind the hut!';
const ANSWER = "Oh no! That's not the hen. It's a goat! Maa! Maa!";

// Read text aloud with the browser's built-in voice.
function say(text) {
  const synth = window.speechSynthesis;
  if (!synth) return;
  synth.cancel();
  const u = new SpeechSynthesisUtterance(text);
  u.rate = 0.85;
  u.pitch = 1.15;
  synth.speak(u);
}

const isOpen = () => stage.classList.contains('open');
let bobTimer;

function open() {
  if (isOpen()) return;
  stage.classList.add('open');
  flap.setAttribute('aria-label', ANSWER);
  again.hidden = false;
  bobTimer = setTimeout(() => goat.classList.add('bob'), 1300);
  say(ANSWER);
}

function reset() {
  clearTimeout(bobTimer);
  goat.classList.remove('bob');
  stage.classList.remove('open');
  flap.setAttribute('aria-label', 'Lift the flap');
  again.hidden = true;
}

flap.addEventListener('click', () => (isOpen() ? reset() : open()));
again.addEventListener('click', reset);
read.addEventListener('click', () => say(isOpen() ? ANSWER : QUESTION));
