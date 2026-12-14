/// The area of the app a signed-in user lands in.
///
/// This only decides which screens are shown (usability). It is never an authorization decision:
/// the backend checks every permission on every request.
enum UserArea {
  /// Patient features: discovery, booking, payment, consultations, follow-up.
  patient,

  /// Provider features, shown only to professionals whose verification is complete.
  provider,

  /// A professional who has registered but is not yet verified sees onboarding and verification only.
  providerOnboarding,
}

/// Maps role claims from the identity provider to an area. Unknown or missing roles fall back to the
/// least-privileged area (patient).
UserArea areaForRoles(Iterable<String> roles, {required bool professionalVerified}) {
  final set = roles.toSet();
  if (set.contains('professional')) {
    return professionalVerified ? UserArea.provider : UserArea.providerOnboarding;
  }
  return UserArea.patient;
}

/// Decides the area from what the API says about the account (the platform's role list holds staff roles only,
/// so "professional" is known from the application, not from a role). Usability only; never authorization.
///
/// A person with a patient record lands in the patient area (they can switch to the provider area from their
/// profile when [professionalStatusKnown]). Someone who only applied as a professional sees onboarding until
/// verified. Someone with neither is sent to choose how to register, which is the patient area's empty state.
UserArea areaForAccount({
  required bool hasPatientRecord,
  required bool professionalStatusKnown,
  required bool professionalVerified,
}) {
  if (hasPatientRecord) return UserArea.patient;
  if (professionalStatusKnown) {
    return professionalVerified ? UserArea.provider : UserArea.providerOnboarding;
  }
  return UserArea.patient;
}
