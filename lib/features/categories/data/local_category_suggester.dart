import 'dart:math' as math;

import '../logic/text_normalizer.dart';
import 'category_models.dart';
import 'category_suggester.dart';
import 'keyword_rules.dart';

/// Auto-categorisation that runs on the phone (works offline):
/// 1. The user's own past choices (`category_feedback`) — strongest signal.
/// 2. Keyword rules ([keywordRules]).
/// Week 6 adds the Naive Bayes model as a third step.
class LocalCategorySuggester implements CategorySuggester {
  LocalCategorySuggester({
    required Future<List<Category>> Function() loadCategories,
    required Future<List<Map<String, dynamic>>> Function() loadFeedback,
    required Future<Object?> Function(Map<String, dynamic> row) saveFeedback,
    Map<String, List<String>> rules = keywordRules,
  })  : _loadCategories = loadCategories,
        _loadFeedback = loadFeedback,
        _saveFeedback = saveFeedback,
        _rules = {
          for (final e in rules.entries)
            e.key.toLowerCase(): [for (final k in e.value) normalizeText(k)],
        };

  final Future<List<Category>> Function() _loadCategories;
  final Future<List<Map<String, dynamic>>> Function() _loadFeedback;
  final Future<Object?> Function(Map<String, dynamic> row) _saveFeedback;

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

    return await _fromHistory(norm, tokens, byId) ?? _fromKeywords(norm, tokens, categories);
  }

  /// The user typed this (or the same merchant) before → reuse their choice.
  Future<CategorySuggestion?> _fromHistory(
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
        return CategorySuggestion(
          categoryId: chosen,
          confidence: 0.95,
          source: SuggestionSource.history,
          reason: 'you chose this for "$past" before',
        );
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
    return sameMerchant;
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
