import 'package:firebase_core/firebase_core.dart';

String userMessage(Object error) {
  if (error is ArgumentError) return error.message.toString();
  if (error is StateError) return error.message;
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Access denied. Check your account or contact support.',
      'unauthenticated' ||
      'user-token-expired' ||
      'requires-recent-login' =>
        'Please sign in again to continue.',
      'unavailable' ||
      'network-request-failed' =>
        'Unable to connect. Check your internet connection and try again.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'weak-password' =>
        'Choose a stronger password with at least 8 characters.',
      'invalid-email' => 'Enter a valid email address.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'email-already-in-use' ||
      'user-disabled' =>
        'Unable to sign in or create this account. Check your details or reset your password.',
      _ => 'Unable to complete the request. Please try again.',
    };
  }
  return 'Something went wrong. Please try again.';
}
