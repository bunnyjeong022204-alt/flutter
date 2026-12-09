// 일필로의 기기 안 음성 답변. Flutter(voice_web.dart)가 이 모듈을 불러 쓴다.
// 소리는 작업 스레드(supertonic_worker.js)가 이 브라우저 안에서 만들고, 여기서 Web Audio 로 튼다.
// 글을 바깥으로 보내지 않는다. 모델 파일은 이 컴퓨터의 앱 서버(/voice/)에 있으면 거기서,
// 없으면(배포된 웹) Hugging Face 에서 받는다. 어느 쪽인지는 available() 이 정한다.

const REMOTE_CHECK =
  'https://huggingface.co/supertone-oss-archive/supertonic-3/resolve/aafc6e32416a594460b32413efc49d7fe4ce6d46/onnx/tts.json';
let source = null; // 'local' | 'remote'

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
  const url = new URL('./supertonic_worker.js', import.meta.url);
  if (source === 'remote') url.searchParams.set('src', 'remote');
  worker = new Worker(url, { type: 'module' });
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

async function reachable(url) {
  try {
    const r = await fetch(url, { method: 'HEAD', cache: 'no-store' });
    return r.ok;
  } catch (_) {
    return false;
  }
}

/** 모델 파일을 받을 곳이 있는지. 이 컴퓨터의 앱 서버를 먼저, 없으면 Hugging Face 를 본다. */
export async function available() {
  if (source) return true;
  if (await reachable('/voice/supertonic-3/onnx/tts.json')) source = 'local';
  else if (await reachable(REMOTE_CHECK)) source = 'remote';
  return source !== null;
}

/** 사용자가 누른 순간에 불러 소리 장치를 열고, 모델을 미리 불러오기 시작한다. */
export function prepare() {
  audio();
  if (!source) return;
  startWorker().postMessage({ type: 'load' });
}

/** 글을 읽는다. 첫 조각부터 차례로 튼다. 소리를 만들었으면 true. */
export async function speak(text) {
  if (!source && !(await available())) return false;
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

/** 확인용: 파일을 받는 곳, 마지막으로 쓴 실행 방식(webgpu/wasm), 걸린 시간, 오류. */
export function info() {
  return JSON.stringify({ source, ...lastInfo });
}
