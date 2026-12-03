import 'category_suggester.dart';

/// First version of auto-categorisation: keyword rules (English + Arabic +
/// common Egyptian merchants). Works offline. Uses the default category ids
/// from the mock list; the real version will look ids up by name.
class KeywordCategorySuggester implements CategorySuggester {
  static const Map<String, List<String>> _rules = {
    'c-food': ['mcdonald', 'kfc', 'koshary', 'كشري', 'talabat', 'طلبات', 'pizza', 'cafe', 'coffee', 'قهوة', 'restaurant', 'مطعم', 'breakfast', 'lunch', 'dinner', 'فطار', 'غدا'],
    'c-groceries': ['carrefour', 'كارفور', 'spinneys', 'seoudi', 'kazyon', 'كازيون', 'grocery', 'supermarket', 'سوبر ماركت', 'بقالة', 'breadfast'],
    'c-transport': ['uber', 'careem', 'indriver', 'didi', 'swvl', 'metro', 'مترو', 'microbus', 'ميكروباص', 'taxi', 'تاكسي', 'bus', 'gas', 'بنزين'],
    'c-rent': ['rent', 'إيجار', 'ايجار', 'electricity', 'كهرباء', 'water bill', 'مياه'],
    'c-mobile': ['vodafone', 'فودافون', 'orange', 'اورنج', 'etisalat', 'اتصالات', 'we ', 'recharge', 'كارت شحن', 'internet', 'نت', 'باقة'],
    'c-education': ['book', 'كتاب', 'course', 'كورس', 'tuition', 'مصاريف', 'printing', 'طباعة', 'notes', 'مذكرات', 'udemy'],
    'c-fun': ['cinema', 'سينما', 'movie', 'game', 'playstation', 'بلايستيشن', 'trip', 'رحلة'],
    'c-subs': ['netflix', 'spotify', 'anghami', 'أنغامي', 'shahid', 'شاهد', 'youtube premium', 'chatgpt', 'icloud'],
    'c-health': ['pharmacy', 'صيدلية', 'doctor', 'دكتور', 'clinic', 'عيادة', 'gym', 'جيم'],
    'c-shopping': ['amazon', 'noon', 'نون', 'h&m', 'zara', 'clothes', 'هدوم', 'shoes'],
    'c-allowance': ['allowance', 'مصروف'],
    'c-freelance': ['freelance', 'upwork', 'fiverr', 'mostaql', 'مستقل'],
    'c-tutoring': ['tutoring', 'درس', 'سنتر'],
  };

  @override
  Future<CategorySuggestion?> suggest(String text) async {
    final t = text.toLowerCase().trim();
    if (t.isEmpty) return null;
    for (final entry in _rules.entries) {
      if (entry.value.any(t.contains)) {
        return CategorySuggestion(categoryId: entry.key, confidence: 0.8);
      }
    }
    return null;
  }

  @override
  Future<void> recordChoice({
    required String text,
    required String chosenCategoryId,
    String? suggestedCategoryId,
  }) async {
    // TODO(M1, week 5): insert into category_feedback via Supabase / sync queue.
  }
}
