// Edge Function: train-category-model (M1, week 6)
//
// Trains the signed-in user's Naive Bayes model from their saved category
// choices (category_feedback) and stores it in category_models. The phone
// downloads that row through normal sync and predicts offline.
//
// Deploy:  supabase functions deploy train-category-model --no-verify-jwt --use-api
// (The function checks the user itself, so it works with old and new API keys.)

import { createClient } from "npm:@supabase/supabase-js@2";
import { crossValidate, type Example, trainModel } from "./naive_bayes.ts";

/** Publishable key from the new key system, or the legacy anon key. */
function publicKey(): string {
  const keys = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS");
  if (keys) {
    try {
      const parsed = JSON.parse(keys) as Record<string, string>;
      if (parsed["default"]) return parsed["default"];
    } catch (_) {
      // fall through to the legacy key
    }
  }
  return Deno.env.get("SUPABASE_ANON_KEY") ?? "";
}

Deno.serve(async (req) => {
  const authorization = req.headers.get("Authorization");
  if (!authorization) return Response.json({ error: "Not signed in" }, { status: 401 });

  // Runs as the caller, so Row Level Security only shows their own rows.
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, publicKey(), {
    global: { headers: { Authorization: authorization } },
  });

  const { data: userData, error: userError } = await supabase.auth.getUser();
  const user = userData?.user;
  if (userError || !user) return Response.json({ error: "Not signed in" }, { status: 401 });

  const { data: rows, error } = await supabase
    .from("category_feedback")
    .select("text, chosen_category_id")
    .is("deleted_at", null)
    .order("updated_at", { ascending: false })
    .limit(5000);
  if (error) return Response.json({ error: error.message }, { status: 500 });

  const examples: Example[] = (rows ?? [])
    .filter((r) => typeof r.text === "string" && typeof r.chosen_category_id === "string")
    .map((r) => ({ text: r.text as string, label: r.chosen_category_id as string }));

  const model = trainModel(examples);
  const accuracy = examples.length >= 10 ? crossValidate(examples, 5) : null;

  const { error: saveError } = await supabase.from("category_models").upsert(
    {
      user_id: user.id,
      model,
      trained_on: model.total_docs,
      accuracy,
      updated_at: new Date().toISOString(),
    },
    { onConflict: "user_id" },
  );
  if (saveError) return Response.json({ error: saveError.message }, { status: 500 });

  return Response.json({
    trained_on: model.total_docs,
    categories: Object.keys(model.classes).length,
    accuracy,
  });
});
