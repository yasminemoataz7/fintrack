// Keyword rules for auto-categorisation, keyed by the DEFAULT category name
// (the names seeded in schema.sql). English, Arabic and Egyptian brands.
// Multi-word keywords match as a phrase; single words match whole words
// (and longer words that start with them, e.g. "book" → "books").
// Add more freely — keep them lower-case.

const keywordRules = <String, List<String>>{
  'Food & Drinks': [
    'mcdonalds', 'mcdonald', 'kfc', 'burger', 'pizza', 'koshary', 'koshari', 'كشري', 'فول',
    'طعميه', 'شاورما', 'talabat', 'طلبات', 'elmenus', 'breakfast', 'lunch', 'dinner', 'فطار',
    'غدا', 'عشا', 'cafe', 'coffee', 'starbucks', 'قهوه', 'ساندوتش', 'restaurant', 'مطعم',
    'uber eats', 'snack', 'juice', 'عصير', 'حلويات', 'dessert', 'food', 'اكل', 'cilantro', 'buffalo',
  ],
  'Groceries': [
    'carrefour', 'كارفور', 'spinneys', 'seoudi', 'kazyon', 'كازيون', 'metro market', 'hyper',
    'grocery', 'groceries', 'supermarket', 'سوبر ماركت', 'بقاله', 'خضار', 'فاكهه', 'breadfast',
    'rabbit', 'instashop', 'gourmet',
  ],
  'Transport': [
    'uber', 'careem', 'indrive', 'indriver', 'didi', 'swvl', 'metro', 'مترو', 'microbus',
    'ميكروباص', 'مواصلات', 'taxi', 'تاكسي', 'bus', 'اتوبيس', 'train', 'قطار', 'gas', 'fuel',
    'بنزين', 'parking', 'ركنه', 'toktok', 'توكتوك', 'transport',
  ],
  'Rent & Housing': [
    'rent', 'ايجار', 'electricity', 'كهربا', 'كهرباء', 'water bill', 'مياه', 'gas bill', 'سكن',
    'dorm', 'hostel', 'housing',
  ],
  'Mobile & Internet': [
    'vodafone', 'فودافون', 'orange', 'اورنج', 'etisalat', 'اتصالات', 'recharge', 'شحن',
    'كارت شحن', 'internet', 'انترنت', 'نت', 'باقه', 'wifi', 'router', 'mobile data',
  ],
  'Education': [
    'book', 'كتاب', 'كتب', 'course', 'كورس', 'tuition', 'مصاريف', 'printing', 'print', 'طباعه',
    'notes', 'مذكرات', 'ملازم', 'udemy', 'coursera', 'stationery', 'ادوات', 'مكتبه', 'exam',
    'امتحان', 'university', 'جامعه',
  ],
  'Entertainment': [
    'cinema', 'سينما', 'movie', 'فيلم', 'game', 'playstation', 'بلايستيشن', 'ps5', 'steam',
    'trip', 'رحله', 'outing', 'خروجه', 'concert', 'حفله', 'bowling', 'karting',
  ],
  'Subscriptions': [
    'netflix', 'نتفليكس', 'spotify', 'سبوتيفاي', 'anghami', 'انغامي', 'shahid', 'youtube premium',
    'chatgpt', 'icloud', 'subscription', 'اشتراك', 'osn', 'watch it', 'canva',
  ],
  'Health': [
    'pharmacy', 'صيدليه', 'doctor', 'دكتور', 'clinic', 'عياده', 'hospital', 'مستشفي',
    'medicine', 'دوا', 'gym', 'جيم', 'dentist', 'اسنان', 'vezeeta',
  ],
  'Shopping': [
    'amazon', 'امازون', 'noon', 'shein', 'h&m', 'zara', 'clothes', 'هدوم', 'لبس', 'shoes',
    'جزمه', 'mall', 'مول', 'defacto', 'lc waikiki',
  ],
  'Allowance': ['allowance', 'مصروف', 'pocket money'],
  'Freelance': ['freelance', 'upwork', 'fiverr', 'mostaql', 'مستقل', 'client', 'عميل'],
  'Tutoring': ['tutoring', 'درس', 'دروس', 'سنتر', 'private lesson', 'تدريس'],
  'Gift': ['gift', 'هديه', 'عيديه', 'eidiya', 'birthday'],
};
