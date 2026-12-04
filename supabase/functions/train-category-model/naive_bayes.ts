// Naive Bayes text classifier for FinTrack auto-categorisation (M1, week 6).
//
// Trained here (Edge Function), used on the phone for offline predictions.
// The text clean-up and maths MUST match the Dart side:
//   lib/features/categories/logic/text_normalizer.dart
//   lib/features/categories/logic/naive_bayes.dart

const TASHKEEL = /[ً-ْـ]/g; // Arabic diacritics + tatweel
const ALEF = /[أإآ]/g;
const NOT_WORD = /[^\p{L}\p{N}&]+/gu;
const SPACES = /\s+/g;
const ARABIC_DIGITS = "٠١٢٣٤٥٦٧٨٩";
const ONLY_DIGITS = /^\d+$/;

/** "Uber  to CAMPUS!" → "uber to campus", "الكُشري" → "الكشري". */
export function normalizeText(input: string): string {
  let s = input.toLowerCase().replace(TASHKEEL, "");
  s = s.replace(ALEF, "ا").replaceAll("ة", "ه").replaceAll("ى", "ي");
  for (let i = 0; i < ARABIC_DIGITS.length; i++) {
    s = s.replaceAll(ARABIC_DIGITS[i], String(i));
  }
  return s.replace(NOT_WORD, " ").trim().replace(SPACES, " ");
}

export function tokenize(normalized: string): string[] {
  return normalized.length === 0 ? [] : normalized.split(" ");
}

/** Removes و, ال, بال, فال, كال, لل at the start: "والمترو" → "مترو". */
export function arabicStem(token: string): string {
  let t = token;
  if (t.length > 3 && t.startsWith("و")) t = t.substring(1);
  for (const prefix of ["بال", "فال", "كال", "لل", "ال"]) {
    if (t.length > prefix.length + 1 && t.startsWith(prefix)) {
      return t.substring(prefix.length);
    }
  }
  return t;
}

/** Words the model looks at: each word (2+ letters, not just digits) plus its Arabic stem. */
export function features(text: string): string[] {
  const out: string[] = [];
  for (const t of tokenize(normalizeText(text))) {
    if (t.length < 2 || ONLY_DIGITS.test(t)) continue;
    out.push(t);
    const stem = arabicStem(t);
    if (stem !== t) out.push(stem);
  }
  return out;
}

export interface ClassStats {
  /** Number of training examples with this category. */
  docs: number;
  /** Total word count in those examples. */
  total: number;
  /** How often each word appeared with this category. */
  words: Record<string, number>;
}

export interface NaiveBayesModel {
  version: 1;
  vocab_size: number;
  total_docs: number;
  /** category id → stats */
  classes: Record<string, ClassStats>;
}

export interface Example {
  text: string;
  /** category id */
  label: string;
}

export interface Prediction {
  label: string;
  probability: number;
}

const has = (obj: object, key: string) => Object.prototype.hasOwnProperty.call(obj, key);

export function trainModel(examples: Example[]): NaiveBayesModel {
  const classes: Record<string, ClassStats> = {};
  const vocab = new Set<string>();
  let totalDocs = 0;

  for (const ex of examples) {
    const feats = features(ex.text);
    if (feats.length === 0) continue;
    if (!has(classes, ex.label)) classes[ex.label] = { docs: 0, total: 0, words: {} };
    const c = classes[ex.label];
    c.docs++;
    totalDocs++;
    for (const f of feats) {
      c.words[f] = (has(c.words, f) ? c.words[f] : 0) + 1;
      c.total++;
      vocab.add(f);
    }
  }
  return { version: 1, vocab_size: vocab.size, total_docs: totalDocs, classes };
}

/**
 * Multinomial Naive Bayes with Laplace (+1) smoothing:
 *   score(c) = log P(c) + Σ log((count(word, c) + 1) / (total(c) + vocab))
 * Words never seen in training are ignored. Returns null when no word is known.
 */
export function predict(model: NaiveBayesModel, text: string): Prediction | null {
  if (model.total_docs === 0) return null;
  const entries = Object.entries(model.classes);
  const known = features(text).filter((f) => entries.some(([, c]) => has(c.words, f)));
  if (known.length === 0) return null;

  const scores = entries.map(([label, c]) => {
    let s = Math.log(c.docs / model.total_docs);
    for (const f of known) {
      const count = has(c.words, f) ? c.words[f] : 0;
      s += Math.log((count + 1) / (c.total + model.vocab_size));
    }
    return { label, s };
  });

  // Softmax turns log scores into probabilities that add up to 1.
  const max = Math.max(...scores.map((x) => x.s));
  const exps = scores.map((x) => ({ label: x.label, e: Math.exp(x.s - max) }));
  const sum = exps.reduce((a, x) => a + x.e, 0);
  let best = exps[0];
  for (const x of exps) if (x.e > best.e) best = x;
  return { label: best.label, probability: best.e / sum };
}

/**
 * k-fold cross-validation: train on k-1 parts, test on the remaining part,
 * repeat k times. Returns the share of examples predicted correctly (0–1).
 */
export function crossValidate(examples: Example[], k = 5): number {
  if (examples.length < k) return 0;
  let correct = 0;
  for (let fold = 0; fold < k; fold++) {
    const train = examples.filter((_, i) => i % k !== fold);
    const test = examples.filter((_, i) => i % k === fold);
    const model = trainModel(train);
    for (const ex of test) {
      if (predict(model, ex.text)?.label === ex.label) correct++;
    }
  }
  return correct / examples.length;
}
