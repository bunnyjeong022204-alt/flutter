// 기기 안 음성 답변: Supertonic 3 를 이 브라우저의 작업 스레드에서 돌린다.
// 공식 웹 예제(supertone-inc/supertonic web/helper.js, MIT)를 옮겨 Float32Array 로 다듬었다.
// 모델과 onnxruntime-web 은 앱 서버가 이 컴퓨터에서 /voice/ 로 내려준다. 바깥 주소는 쓰지 않는다.
import * as ort from '/voice/ort/ort.webgpu.min.mjs';

ort.env.wasm.wasmPaths = '/voice/ort/';
ort.env.logLevel = 'error';

const BASE = '/voice/supertonic-3';
const VOICE = `${BASE}/voice_styles/F1.json`;
const LANG = 'ko';
const STEPS = 8;
const SPEED = 1.05;
const MAX_CHUNK = 120;

let engine = null;
let loading = null;
let current = 0;

async function json(path) {
  const r = await fetch(path);
  if (!r.ok) throw new Error(`${path}: ${r.status}`);
  return r.json();
}

async function sessions(providers) {
  const opts = { executionProviders: providers, graphOptimizationLevel: 'all', logSeverityLevel: 3 };
  const names = ['duration_predictor', 'text_encoder', 'vector_estimator', 'vocoder'];
  const out = [];
  for (const n of names) out.push(await ort.InferenceSession.create(`${BASE}/onnx/${n}.onnx`, opts));
  return out;
}

async function load() {
  const [cfgs, indexer, style] = await Promise.all([
    json(`${BASE}/onnx/tts.json`),
    json(`${BASE}/onnx/unicode_indexer.json`),
    json(VOICE),
  ]);
  let models;
  let provider = 'webgpu';
  try {
    if (!self.navigator || !navigator.gpu) throw new Error('no webgpu');
    models = await sessions(['webgpu']);
  } catch (_) {
    provider = 'wasm';
    models = await sessions(['wasm']);
  }
  const t = (o) => new ort.Tensor('float32', Float32Array.from(o.data.flat(Infinity)), o.dims);
  const [dp, enc, est, voc] = models;
  engine = { cfgs, indexer, dp, enc, est, voc, ttl: t(style.style_ttl), sdp: t(style.style_dp), provider };
  return provider;
}

function ensure() {
  if (!loading) {
    loading = load().catch((e) => {
      loading = null;
      throw e;
    });
  }
  return loading;
}

function preprocess(text) {
  text = text.normalize('NFKD');
  text = text.replace(/[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{1F1E6}-\u{1F1FF}]+/gu, '');
  const swap = { '–': '-', '‑': '-', '—': '-', '_': ' ', '“': '"', '”': '"', '‘': "'", '’': "'",
    '´': "'", '`': "'", '[': ' ', ']': ' ', '|': ' ', '/': ' ', '#': ' ', '→': ' ', '←': ' ', '*': ' ', '~': ' ' };
  for (const [k, v] of Object.entries(swap)) text = text.replaceAll(k, v);
  text = text.replace(/[♥☆♡©\\]/g, '');
  text = text.replace(/ ([,.!?;:'])/g, '$1');
  text = text.replace(/\s+/g, ' ').trim();
  if (!/[.!?;:,'"')\]}…。」』】〉》›»]$/.test(text)) text += '.';
  return `<${LANG}>${text}</${LANG}>`;
}

function chunks(text) {
  const out = [];
  for (const para of text.trim().split(/\n\s*\n+/)) {
    let cur = '';
    for (const s of para.trim().split(/(?<=[.!?])\s+/)) {
      if (!s) continue;
      if (cur.length + s.length + 1 <= MAX_CHUNK) cur += (cur ? ' ' : '') + s;
      else {
        if (cur) out.push(cur);
        cur = s;
      }
    }
    if (cur) out.push(cur);
  }
  return out;
}

function gaussian(n) {
  const a = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const u1 = Math.max(0.0001, Math.random());
    a[i] = Math.sqrt(-2 * Math.log(u1)) * Math.cos(2 * Math.PI * Math.random());
  }
  return a;
}

async function infer(text, id) {
  const e = engine;
  const s = preprocess(text);
  const len = s.length;
  const ids = new BigInt64Array(len);
  for (let j = 0; j < len; j++) {
    const cp = s.codePointAt(j);
    ids[j] = BigInt(cp < e.indexer.length ? e.indexer[cp] : -1);
  }
  const textIds = new ort.Tensor('int64', ids, [1, len]);
  const textMask = new ort.Tensor('float32', new Float32Array(len).fill(1), [1, 1, len]);

  const { duration } = await e.dp.run({ text_ids: textIds, style_dp: e.sdp, text_mask: textMask });
  const dur = duration.data[0] / SPEED;
  const { text_emb } = await e.enc.run({ text_ids: textIds, style_ttl: e.ttl, text_mask: textMask });

  const sr = e.cfgs.ae.sample_rate;
  const chunk = e.cfgs.ae.base_chunk_size * e.cfgs.ttl.chunk_compress_factor;
  const wavLen = Math.floor(dur * sr);
  const latentLen = Math.max(1, Math.floor((wavLen + chunk - 1) / chunk));
  const dim = e.cfgs.ttl.latent_dim * e.cfgs.ttl.chunk_compress_factor;
  let xt = gaussian(dim * latentLen);
  const latentMask = new ort.Tensor('float32', new Float32Array(latentLen).fill(1), [1, 1, latentLen]);
  const total = new ort.Tensor('float32', new Float32Array([STEPS]), [1]);

  for (let step = 0; step < STEPS; step++) {
    if (id !== current) return null;
    const out = await e.est.run({
      noisy_latent: new ort.Tensor('float32', xt, [1, dim, latentLen]),
      text_emb, style_ttl: e.ttl, latent_mask: latentMask, text_mask: textMask,
      current_step: new ort.Tensor('float32', new Float32Array([step]), [1]),
      total_step: total,
    });
    xt = Float32Array.from(out.denoised_latent.data);
  }
  const { wav_tts } = await e.voc.run({ latent: new ort.Tensor('float32', xt, [1, dim, latentLen]) });
  const wav = Float32Array.from(wav_tts.data);
  return wav.subarray(0, Math.min(wav.length, wavLen));
}

self.onmessage = async ({ data }) => {
  if (data.type === 'load') {
    try {
      const provider = await ensure();
      self.postMessage({ type: 'loaded', provider });
    } catch (e) {
      self.postMessage({ type: 'loaded', error: String(e) });
    }
    return;
  }
  if (data.type === 'cancel') {
    current = 0;
    return;
  }
  if (data.type === 'speak') {
    const id = data.id;
    current = id;
    try {
      await ensure();
      const started = performance.now();
      for (const part of chunks(data.text)) {
        if (id !== current) break;
        const wav = await infer(part, id);
        if (!wav || id !== current) break;
        self.postMessage({ type: 'chunk', id, wav, sampleRate: engine.cfgs.ae.sample_rate }, [wav.buffer]);
      }
      self.postMessage({ type: 'done', id, ok: true, ms: Math.round(performance.now() - started), provider: engine.provider });
    } catch (e) {
      self.postMessage({ type: 'done', id, ok: false, error: String(e) });
    }
  }
};
