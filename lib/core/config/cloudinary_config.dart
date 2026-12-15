/// Cloudinary unsigned-upload configuration.
///
/// To go live, replace the two 'PENDING' values below with the real
/// cloud name and unsigned upload preset from the Cloudinary console
/// (Settings → Upload → Upload presets). That is the only change
/// needed — uploads start working immediately after.
class CloudinaryConfig {
  const CloudinaryConfig._();

  /// Cloudinary cloud name (console dashboard, top-left).
  static const String cloudName = 'PENDING';

  /// Unsigned upload preset name. The preset must be set to
  /// "Unsigned" signing mode in the Cloudinary console.
  static const String uploadPreset = 'PENDING';

  /// True once real values have been filled in above.
  static bool get isConfigured =>
      cloudName != 'PENDING' && uploadPreset != 'PENDING';
}
