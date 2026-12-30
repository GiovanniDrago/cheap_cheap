/// Configuration for the optional hosted Supabase cloud sync backend.
///
/// This file is imported only by the cloud-enabled GitHub entry point and the
/// Supabase service. The offline F-Droid build does not reference these values.
final class CloudConfig {
  CloudConfig._();

  static const supabaseUrl = 'https://riikpjuqkgpbdarodiek.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_0WSUZ1RXR9zIzQkh4N6NhA_VJg_iMgl';
  static const emailRedirectUrl =
      'https://quiet-sunshine-c7bf57.netlify.app/?app=CheapCheap';
  static const appKey = 'cheap_cheap';
}
