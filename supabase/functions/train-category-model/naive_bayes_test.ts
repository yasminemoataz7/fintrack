// Run with:  deno test supabase/functions/train-category-model/
import { deepStrictEqual as assertEquals } from "node:assert";

function assertAlmostEquals(a: number, b: number) {
  if (Math.abs(a - b) > 1e-9) throw new Error(`${a} != ${b}`);
}
import {
  arabicStem,
  crossValidate,
  type Example,
  features,
  normalizeText,
  predict,
  trainModel,
} from "./naive_bayes.ts";

Deno.test("normalizeText matches the Dart version", () => {
  assertEquals(normalizeText("  Uber  to CAMPUS!! "), "uber to campus");
  assertEquals(normalizeText("الكُشري"), "الكشري");
  assertEquals(normalizeText("أكلة"), "اكله");
  assertEquals(normalizeText("مستشفى"), "مستشفي");
  assertEquals(normalizeText("H&M ٢٥٠ جنيه"), "h&m 250 جنيه");
  assertEquals(arabicStem("والمترو"), "مترو");
  assertEquals(arabicStem("بالكارت"), "كارت");
});

Deno.test("features skip numbers and 1-letter words, add Arabic stems", () => {
  assertEquals(features("Uber 50 to Zayed"), ["uber", "to", "zayed"]);
  assertEquals(features("تذكرة المترو"), ["تذكره", "المترو", "مترو"]);
  assertEquals(features("a 1"), []);
});

const T = "transport", F = "food", G = "groceries";
const examples: Example[] = [
  { text: "ride to Zayed", label: T },
  { text: "Zayed trip home", label: T },
  { text: "uber to campus", label: T },
  { text: "careem to Maadi", label: T },
  { text: "metro ticket", label: T },
  { text: "lunch in Zayed", label: F },
  { text: "koshary lunch", label: F },
  { text: "pizza with friends", label: F },
  { text: "talabat dinner", label: F },
  { text: "coffee before class", label: F },
  { text: "carrefour weekly shopping", label: G },
  { text: "milk and bread", label: G },
  { text: "kazyon groceries", label: G },
];

Deno.test("learns a word no keyword rule knows (Zayed → mostly transport)", () => {
  const model = trainModel(examples);
  const p = predict(model, "Zayed again")!;
  assertEquals(p.label, T);
});

Deno.test("combines evidence from several words", () => {
  const model = trainModel(examples);
  assertEquals(predict(model, "lunch in Maadi")!.label, F);
  assertEquals(predict(model, "bread from carrefour")!.label, G);
});

Deno.test("unknown words → no prediction", () => {
  assertEquals(predict(trainModel(examples), "xyz qwerty"), null);
  assertEquals(predict(trainModel([]), "uber"), null);
});

Deno.test("probabilities are between 0 and 1", () => {
  const p = predict(trainModel(examples), "uber")!;
  assertEquals(p.label, T);
  if (!(p.probability > 0.5 && p.probability <= 1)) throw new Error(`bad ${p.probability}`);
});

Deno.test("words like 'constructor' don't break the model", () => {
  const model = trainModel([{ text: "constructor toString", label: T }]);
  assertEquals(model.classes[T].words["constructor"], 1);
  assertEquals(predict(model, "constructor")!.label, T);
});

Deno.test("model survives a JSON round trip (as stored in Supabase)", () => {
  const model = JSON.parse(JSON.stringify(trainModel(examples)));
  const p = predict(model, "Zayed again")!;
  assertEquals(p.label, T);
  assertAlmostEquals(p.probability, predict(trainModel(examples), "Zayed again")!.probability);
});

Deno.test("cross-validation gives an accuracy between 0 and 1", () => {
  const acc = crossValidate(examples, 5);
  if (acc < 0 || acc > 1) throw new Error(`bad accuracy ${acc}`);
});
