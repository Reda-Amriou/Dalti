/// Supabase project "Dalti" (region eu-west-1).
///
/// The publishable key is safe to ship in a mobile app: it only gives the
/// rights defined by Row Level Security and the granted SQL functions.
/// Never put the service_role key or the database password in the app.
class SupabaseConfig {
  static const url = 'https://rkmuxnkihqkpdfsxmhbj.supabase.co';
  static const publishableKey = 'sb_publishable_NUMiqfEaiQrzdakA2Mz16w_WbtPBzG2';

  /// Set to false to run fully offline on the built-in dummy data.
  static const enabled = true;
}
