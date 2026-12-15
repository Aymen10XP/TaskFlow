import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:taskflow/l10n/app_strings.dart';
import 'package:taskflow/services/auth_service.dart';

void main() {
  test('Google failures have useful localized messages', () {
    const errors = {
      GoogleSignInExceptionCode.clientConfigurationError:
          'errorGoogleConfiguration',
      GoogleSignInExceptionCode.providerConfigurationError:
          'errorGoogleConfiguration',
      GoogleSignInExceptionCode.canceled: 'errorGoogleInterrupted',
      GoogleSignInExceptionCode.interrupted: 'errorGoogleInterrupted',
      GoogleSignInExceptionCode.unknownError: 'errorGoogleSignIn',
    };
    for (final entry in errors.entries) {
      final key = authErrorKey(GoogleSignInException(code: entry.key));
      expect(key, entry.value);
      for (final locale in const [Locale('fr'), Locale('en'), Locale('ar')]) {
        expect(AppStrings(locale).get(key), isNot(key));
      }
    }
  });

  test('Firebase errors retain their specific messages', () {
    expect(
      authErrorKey(FirebaseAuthException(code: 'network-request-failed')),
      'errorNetwork',
    );
    expect(
      authErrorKey(FirebaseAuthException(code: 'operation-not-allowed')),
      'errorProviderDisabled',
    );
  });
}
