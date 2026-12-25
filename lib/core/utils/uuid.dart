import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A random version 4 UUID, e.g. "3b241101-e2bb-4255-8caf-4136c566a962".
/// Rows get their id on the phone, so they can be saved offline before
/// they reach Supabase.
String uuidV4() => _uuid.v4();