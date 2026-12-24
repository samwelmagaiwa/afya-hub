import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/security/phone_number.dart';
import '../../../../core/storage/device_id_store.dart';

/// The answer to "send me a sign-in code": which code to check and when things happen. It never holds the number
/// or the code.
@immutable
class SignInCodeChallenge {
  const SignInCodeChallenge({required this.challengeId, required this.validFor, required this.resendAfter});

  factory SignInCodeChallenge.fromJson(JsonObject json) {
    final id = json['challengeId'];
    final valid = json['validForSeconds'];
    final resend = json['resendAfterSeconds'];
    // The values are used for timers and to build a token request, so anything odd is refused rather than trusted.
    if (id is! String || !RegExp(r'^[A-Za-z0-9-]{8,64}$').hasMatch(id)) throw const FormatException('challengeId');
    if (valid is! int || valid < 1 || valid > 3600) throw const FormatException('validForSeconds');
    if (resend is! int || resend < 0 || resend > 3600) throw const FormatException('resendAfterSeconds');
    return SignInCodeChallenge(
      challengeId: id,
      validFor: Duration(seconds: valid),
      resendAfter: Duration(seconds: resend),
    );
  }

  final String challengeId;
  final Duration validFor;
  final Duration resendAfter;

  @override
  String toString() => 'SignInCodeChallenge(<redacted>)';
}

/// First step of phone sign-in: `POST /api/v1/auth/otp/challenges`. It needs no token. The second step (the code
/// itself) goes to the identity provider through the auth gateway, not to this API.
class PhoneSignInRepository {
  PhoneSignInRepository(this._api, this._deviceIds);

  final ApiClient _api;
  final DeviceIdStore _deviceIds;

  Future<SignInCodeChallenge> requestCode(PhoneNumber phone) async {
    final deviceId = await _deviceIds.read();
    return _api.postPublicObject(
      '/api/v1/auth/otp/challenges',
      SignInCodeChallenge.fromJson,
      body: {'phoneNumber': phone.e164, 'deviceId': deviceId},
    );
  }
}
