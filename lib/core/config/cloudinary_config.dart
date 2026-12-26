/// Cloudinary unsigned-upload configuration.
///
/// Live values from the Cloudinary console (free plan). Uploads use
/// the unsigned preset below — no API secret is stored in the app.
class CloudinaryConfig {
  const CloudinaryConfig._();

  /// Cloudinary cloud name (console dashboard, top-left).
  static const String cloudName = 'iysyi8as';

  /// Unsigned upload preset name. The preset is set to
  /// "Unsigned" signing mode in the Cloudinary console.
  static const String uploadPreset = 'talaash_unsigned';

  /// True once real values have been filled in above.
  static bool get isConfigured =>
      cloudName != 'PENDING' && uploadPreset != 'PENDING';
}
