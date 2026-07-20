let context = null;
let master = null;

function ensureGraph() {
  if (context) return;
  context = new AudioContext();
  master = context.createGain();
  master.gain.value = 0.0001;
  master.connect(context.destination);

  const buffer = context.createBuffer(1, context.sampleRate * 4, context.sampleRate);
  const data = buffer.getChannelData(0);
  for (let i = 0; i < data.length; i += 1) data[i] = Math.random() * 2 - 1;
  const noise = context.createBufferSource();
  noise.buffer = buffer;
  noise.loop = true;
  const lowpass = context.createBiquadFilter();
  lowpass.type = 'lowpass';
  lowpass.frequency.value = 420;
  lowpass.Q.value = 0.7;
  const noiseGain = context.createGain();
  noiseGain.gain.value = 0.11;
  noise.connect(lowpass).connect(noiseGain).connect(master);
  noise.start();

  [48, 72, 109].forEach((frequency, index) => {
    const oscillator = context.createOscillator();
    const gain = context.createGain();
    oscillator.type = index === 0 ? 'sine' : 'triangle';
    oscillator.frequency.value = frequency;
    gain.gain.value = 0.018 / (index + 1);
    oscillator.connect(gain).connect(master);
    oscillator.start();
  });
}

export async function setAmbience(active) {
  ensureGraph();
  if (context.state === 'suspended') await context.resume();
  master.gain.cancelScheduledValues(context.currentTime);
  master.gain.exponentialRampToValueAtTime(active ? 0.4 : 0.0001, context.currentTime + 1.2);
}
