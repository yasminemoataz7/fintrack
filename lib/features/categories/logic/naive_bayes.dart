import 'dart:math' as math;

import 'text_normalizer.dart';

// Naive Bayes text classifier (M1, week 6).
// The model is TRAINED by the Edge Function
// supabase/functions/train-category-model/naive_bayes.ts and downloaded by
// sync; this file only PREDICTS, so suggestions work offline.
// The features and maths here MUST match that TypeScript file.

final _onlyDigits = RegExp(r'^\d+$');

/// Words the model looks at: each word (2+ letters, not just digits) plus
/// its Arabic stem. "تذكرة المترو 50" → [تذكره, المترو, مترو].
List<String> modelFeatures(String text) {
  final out = <String>[];
  for (final t in tokenize(normalizeText(text))) {
    if (t.length < 2 || _onlyDigits.hasMatch(t)) continue;
    out.add(t);
    final stem = arabicStem(t);
    if (stem != t) out.add(stem);
  }
  return out;
}

class NaiveBayesPrediction {
  const NaiveBayesPrediction(this.label, this.probability);

  /// Category id.
  final String label;

  /// 0.0 – 1.0
  final double probability;
}

class ClassStats {
  const ClassStats({required this.docs, required this.total, required this.words});

  factory ClassStats.fromJson(Map<String, dynamic> j) => ClassStats(
        docs: (j['docs'] as num).toInt(),
        total: (j['total'] as num).toInt(),
        words: (j['words'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
      );

  final int docs;
  final int total;
  final Map<String, int> words;
}

class NaiveBayesModel {
  const NaiveBayesModel({
    required this.vocabSize,
    required this.totalDocs,
    required this.classes,
  });

  /// Reads the JSON stored in `category_models.model`.
  factory NaiveBayesModel.fromJson(Map<String, dynamic> j) => NaiveBayesModel(
        vocabSize: (j['vocab_size'] as num).toInt(),
        totalDocs: (j['total_docs'] as num).toInt(),
        classes: (j['classes'] as Map).map(
          (k, v) => MapEntry(k as String, ClassStats.fromJson(Map<String, dynamic>.from(v as Map))),
        ),
      );

  /// Same training as the Edge Function (used in tests).
  factory NaiveBayesModel.train(Iterable<(String text, String label)> examples) {
    final docs = <String, int>{};
    final totals = <String, int>{};
    final words = <String, Map<String, int>>{};
    final vocab = <String>{};
    var totalDocs = 0;
    for (final (text, label) in examples) {
      final feats = modelFeatures(text);
      if (feats.isEmpty) continue;
      docs[label] = (docs[label] ?? 0) + 1;
      totalDocs++;
      final w = words.putIfAbsent(label, () => <String, int>{});
      for (final f in feats) {
        w[f] = (w[f] ?? 0) + 1;
        totals[label] = (totals[label] ?? 0) + 1;
        vocab.add(f);
      }
    }
    return NaiveBayesModel(
      vocabSize: vocab.length,
      totalDocs: totalDocs,
      classes: {
        for (final label in docs.keys)
          label: ClassStats(docs: docs[label]!, total: totals[label]!, words: words[label]!),
      },
    );
  }

  final int vocabSize;

  /// Number of examples the model learned from.
  final int totalDocs;

  /// category id → stats
  final Map<String, ClassStats> classes;

  /// Multinomial Naive Bayes with Laplace (+1) smoothing:
  ///   score(c) = log P(c) + Σ log((count(word, c) + 1) / (total(c) + vocab))
  /// Unknown words are ignored; returns null when no word is known.
  NaiveBayesPrediction? predict(String text) {
    if (totalDocs == 0 || classes.isEmpty) return null;
    final known = modelFeatures(text)
        .where((f) => classes.values.any((c) => c.words.containsKey(f)))
        .toList();
    if (known.isEmpty) return null;

    final scores = <String, double>{};
    classes.forEach((label, c) {
      var s = math.log(c.docs / totalDocs);
      for (final f in known) {
        s += math.log(((c.words[f] ?? 0) + 1) / (c.total + vocabSize));
      }
      scores[label] = s;
    });

    // Softmax: turn log scores into probabilities that add up to 1.
    final maxScore = scores.values.reduce((a, b) => math.max(a, b));
    var sum = 0.0;
    String? bestLabel;
    var best = -1.0;
    scores.forEach((label, s) {
      final e = math.exp(s - maxScore);
      sum += e;
      if (e > best) {
        best = e;
        bestLabel = label;
      }
    });
    return NaiveBayesPrediction(bestLabel!, best / sum);
  }
}
