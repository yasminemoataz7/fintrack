import 'dart:math' as math;

import '../logic/naive_bayes.dart';
import '../logic/text_normalizer.dart';
import 'category_models.dart';
import 'category_suggester.dart';
import 'keyword_rules.dart';

/// Auto-categorisation that runs on the phone (works offline). In order:
/// 1. Exact text the user categorised before (`category_feedback`).
/// 2. The user's Naive Bayes model (trained by the Edge Function), if it has
///    learned from enough choices and is confident.
/// 3. Same merchant (first word) the user categorised before.
/// 4. Keyword rules ([keywordRules]).
class LocalCategorySuggester implements CategorySuggester {
  LocalCategorySuggester({
    required Future<List<Category>> Function() loadCategories,
    required Future<List<Map<String, dynamic>>> Function() loadFeedback,
    required Future<Object?> Function(Map<String, dynamic> row) saveFeedback,
    Future<NaiveBayesModel?> Function()? loadModel,
    void Function()? onChoiceRecorded,
    this.minModelExamples = 5,
    this.minModelConfidence = 0.5,
    Map<String, List<String>> rules = keywordRules,
  })  : _loadCategories = loadCategories,
        _loadFeedback = loadFeedback,
        _saveFeedback = saveFeedback,
        _loadModel = loadModel,
        _onChoiceRecorded = onChoiceRecorded,
        _rules = {
          for (final e in rules.entries)
            e.key.toLowerCase(): [for (final k in e.value) normalizeText(k)],
        };

  final Future<List<Category>> Function() _loadCategories;
  final Future<List<Map<String, dynamic>>> Function() _loadFeedback;
  final Future<Object?> Function(Map<String, dynamic> row) _saveFeedback;
  final Future<NaiveBayesModel?> Function()? _loadModel;
  final void Function()? _onChoiceRecorded;

  /// The model is only used once it has learned from this many choices…
  final int minModelExamples;

  /// …and only when it is at least this sure.
  final double minModelConfidence;

  /// lower-case category name → normalized keywords
  final Map<String, List<String>> _rules;

  @override
  Future<CategorySuggestion?> suggest(String text, {EntryType? type}) async {
    final norm = normalizeText(text);
    if (norm.isEmpty) return null;
    final tokens = tokenize(norm);

    final categories = (await _loadCategories())
        .where((c) => type == null || c.type == type)
        .toList();
    if (categories.isEmpty) return null;
    final byId = {for (final c in categories) c.id: c};

    final history = await _fromHistory(norm, tokens, byId);
    return history.exact ??
        await _fromModel(text, byId) ??
        history.sameMerchant ??
        _fromKeywords(norm, tokens, categories);
  }

  Future<CategorySuggestion?> _fromModel(String text, Map<String, Category> byId) async {
    final model = await _loadModel?.call();
    if (model == null || model.totalDocs < minModelExamples) return null;
    final p = model.predict(text);
    if (p == null || p.probability < minModelConfidence || !byId.containsKey(p.label)) return null;
    return CategorySuggestion(
      categoryId: p.label,
      confidence: p.probability,
      source: SuggestionSource.model,
      reason: 'learned from your ${model.totalDocs} choices',
    );
  }

  /// The user typed this (or the same merchant) before → reuse their choice.
  Future<({CategorySuggestion? exact, CategorySuggestion? sameMerchant})> _fromHistory(
    String norm,
    List<String> tokens,
    Map<String, Category> byId,
  ) async {
    final rows = [...await _loadFeedback()];
    rows.sort((a, b) => '${b['updated_at']}'.compareTo('${a['updated_at']}')); // newest first

    CategorySuggestion? sameMerchant;
    for (final row in rows) {
      final chosen = row['chosen_category_id'];
      if (chosen is! String || !byId.containsKey(chosen)) continue;
      final past = normalizeText('${row['text'] ?? ''}');
      if (past == norm) {
        final exact = CategorySuggestion(
          categoryId: chosen,
          confidence: 0.95,
          source: SuggestionSource.history,
          reason: 'you chose this for "$past" before',
        );
        return (exact: exact, sameMerchant: null);
      }
      // Same first word (usually the merchant): "talabat pizza" ~ "talabat".
      final pastTokens = tokenize(past);
      if (sameMerchant == null &&
          pastTokens.isNotEmpty &&
          pastTokens.first.length >= 3 &&
          pastTokens.first == tokens.first) {
        sameMerchant = CategorySuggestion(
          categoryId: chosen,
          confidence: 0.8,
          source: SuggestionSource.history,
          reason: 'you chose this for "$past" before',
        );
      }
    }
    return (exact: null, sameMerchant: sameMerchant);
  }

  CategorySuggestion? _fromKeywords(String norm, List<String> tokens, List<Category> categories) {
    String? bestId;
    String? bestKeyword;
    var best = 0;
    var second = 0;

    for (final c in categories) {
      final keywords = _rules[c.name.toLowerCase()];
      if (keywords == null) continue;
      var score = 0;
      String? first;
      for (final k in keywords) {
        if (keywordMatches(k, norm, tokens)) {
          score += k.contains(' ') ? 2 : 1; // phrases are more specific
          first ??= k;
        }
      }
      if (score > best) {
        second = best;
        best = score;
        bestId = c.id;
        bestKeyword = first;
      } else if (score > second) {
        second = score;
      }
    }

    if (bestId == null || best == 0) return null;
    final confidence = best > second ? math.min(0.9, 0.6 + 0.1 * best) : 0.5;
    return CategorySuggestion(
      categoryId: bestId,
      confidence: confidence,
      source: SuggestionSource.keywords,
      reason: 'matched "$bestKeyword"',
    );
  }

  @override
  Future<void> recordChoice({
    required String text,
    required String chosenCategoryId,
    String? suggestedCategoryId,
  }) async {
    if (normalizeText(text).isEmpty) return;
    await _saveFeedback({
      'text': text.trim(),
      'chosen_category_id': chosenCategoryId,
      'suggested_category_id': suggestedCategoryId,
    });
    _onChoiceRecorded?.call(); // retrain the model soon
  }
}

/// Does a normalized [keyword] appear in the normalized text?
bool keywordMatches(String keyword, String norm, List<String> tokens) {
  if (keyword.isEmpty) return false;
  if (keyword.contains(' ')) return ' $norm '.contains(' $keyword ');
  final keywordStem = arabicStem(keyword);
  for (final t in tokens) {
    if (t == keyword) return true;
    if (keyword.length >= 4 && t.startsWith(keyword)) return true; // books, ubers
    if (arabicStem(t) == keywordStem) return true; // المترو, والكشري
  }
  return false;
}
