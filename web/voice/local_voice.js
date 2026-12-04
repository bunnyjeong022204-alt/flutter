// 일필로의 기기 안 음성 답변. Flutter(voice_web.dart)가 이 모듈을 불러 쓴다.
// 소리는 작업 스레드(supertonic_worker.js)가 이 브라우저 안에서 만들고, 여기서 Web Audio 로 튼다.
// 글을 바깥으로 보내지 않는다. 모델 파일은 앱 서버가 이 컴퓨터에서 /voice/ 로 내려준다.

let worker = null;
let ctx = null;
let nextId = 1;
let current = 0;
let playAt = 0;
let sources = [];
const waiting = new Map();
let lastInfo = {};

function startWorker() {
  if (worker) return worker;
  worker = new Worker(new URL('./supertonic_worker.js', import.meta.url), { type: 'module' });
  worker.onmessage = ({ data }) => {
    if (data.type === 'loaded') {
      lastInfo = { ...lastInfo, provider: data.provider, loadError: data.error };
      return;
    }
    if (data.type === 'chunk') {
      if (data.id === current) play(data.wav, data.sampleRate);
      return;
    }
    if (data.type === 'done') {
      lastInfo = { ...lastInfo, ms: data.ms, provider: data.provider ?? lastInfo.provider, error: data.error };
      const done = waiting.get(data.id);
      waiting.delete(data.id);
      if (done) done(Boolean(data.ok));
    }
  };
  worker.onerror = (e) => {
    lastInfo = { ...lastInfo, error: String(e.message || e) };
    for (const done of waiting.values()) done(false);
    waiting.clear();
    worker = null;
  };
  return worker;
}

function audio() {
  if (!ctx) ctx = new AudioContext();
  if (ctx.state === 'suspended') ctx.resume();
  return ctx;
}

function play(wav, sampleRate) {
  const c = audio();
  const buffer = c.createBuffer(1, wav.length, sampleRate);
  buffer.copyToChannel(wav, 0);
  const src = c.createBufferSource();
  src.buffer = buffer;
  src.connect(c.destination);
  const at = Math.max(c.currentTime + 0.05, playAt);
  src.start(at);
  playAt = at + buffer.duration + 0.25;
  sources.push(src);
  src.onended = () => {
    sources = sources.filter((s) => s !== src);
  };
}

/** 모델 파일이 이 컴퓨터의 앱 서버에 있는지. */
export async function available() {
  try {
    const r = await fetch('/voice/supertonic-3/onnx/tts.json', { method: 'HEAD', cache: 'no-store' });
    return r.ok;
  } catch (_) {
    return false;
  }
}

/** 사용자가 누른 순간에 불러 소리 장치를 열고, 모델을 미리 불러오기 시작한다. */
export function prepare() {
  audio();
  startWorker().postMessage({ type: 'load' });
}

/** 글을 읽는다. 첫 조각부터 차례로 튼다. 소리를 만들었으면 true. */
export function speak(text) {
  stop();
  const w = startWorker();
  const id = nextId++;
  current = id;
  playAt = 0;
  return new Promise((resolve) => {
    waiting.set(id, resolve);
    w.postMessage({ type: 'speak', id, text: String(text) });
  });
}

export function stop() {
  current = 0;
  for (const s of sources) {
    try { s.stop(); } catch (_) { /* 이미 끝남 */ }
  }
  sources = [];
  playAt = 0;
  if (worker) worker.postMessage({ type: 'cancel' });
  // 멈춘 것은 실패가 아니다.
  for (const done of waiting.values()) done(true);
  waiting.clear();
}

/** 확인용: 마지막으로 쓴 실행 방식(webgpu/wasm), 걸린 시간, 오류. */
export function info() {
  return JSON.stringify(lastInfo);
}
