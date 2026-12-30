import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../data/firestore_contacts_repository.dart';
import '../domain/contact_failure.dart';
import '../domain/contact_validators.dart';
import '../domain/contacts_repository.dart';
import '../domain/emergency_contact.dart';

/// Function signature for launching the phone dialer so tests can override it.
typedef PhoneDialer = Future<bool> Function(String phone);

/// Provides the [ContactsRepository] implementation.
///
/// Override in tests to inject an in-memory repository.
final contactsRepositoryProvider = Provider<ContactsRepository>((ref) {
  return FirestoreContactsRepository(ref.watch(firestoreProvider));
});

/// Opens the system phone dialer using a `tel:` URI via `url_launcher`.
final phoneDialerProvider = Provider<PhoneDialer>((ref) {
  return (String phone) async {
    final normalized = ContactValidators.normalizePhone(phone);
    if (normalized.isEmpty) return false;

    final uri = Uri(scheme: 'tel', path: normalized);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  };
});

/// Streams the signed-in user's trusted emergency contacts.
final contactsProvider = StreamProvider<List<EmergencyContact>>((ref) {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) {
    return Stream.value(const []);
  }
  return ref.watch(contactsRepositoryProvider).watchContacts(authUser.uid);
});

/// UI feedback state for contact mutations and dialer actions.
@immutable
class ContactsActionState {
  const ContactsActionState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;
}

/// Manages trusted emergency contact actions using Riverpod 3 [Notifier].
class ContactsController extends Notifier<ContactsActionState> {
  @override
  ContactsActionState build() => const ContactsActionState();

  ContactsRepository get _repository => ref.read(contactsRepositoryProvider);

  String? get _uid => ref.read(authStateProvider).asData?.value?.uid;

  void clearMessages() {
    if (state.errorMessage != null || state.successMessage != null) {
      state = const ContactsActionState();
    }
  }

  Future<bool> addContact({
    required String name,
    required String phone,
    required String relationship,
    bool isPrimary = false,
  }) async {
    final uid = _uid;
    if (uid == null) {
      state = const ContactsActionState(
        errorMessage: 'Please sign in to add emergency contacts.',
      );
      return false;
    }

    state = const ContactsActionState(isLoading: true);
    try {
      await _repository.addContact(
        uid: uid,
        name: name,
        phone: phone,
        relationship: relationship,
        isPrimary: isPrimary,
      );
      state = const ContactsActionState(
        successMessage: 'Trusted contact saved.',
      );
      return true;
    } on ContactFailure catch (e) {
      state = ContactsActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> updateContact({
    required EmergencyContact contact,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    final uid = _uid;
    if (uid == null) {
      state = const ContactsActionState(
        errorMessage: 'Please sign in to update emergency contacts.',
      );
      return false;
    }

    state = const ContactsActionState(isLoading: true);
    try {
      await _repository.updateContact(
        uid: uid,
        contact: contact,
        name: name,
        phone: phone,
        relationship: relationship,
        isPrimary: isPrimary,
      );
      state = const ContactsActionState(
        successMessage: 'Contact details updated.',
      );
      return true;
    } on ContactFailure catch (e) {
      state = ContactsActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> setPrimaryContact(EmergencyContact contact) async {
    final uid = _uid;
    if (uid == null) {
      state = const ContactsActionState(
        errorMessage: 'Please sign in to update your primary contact.',
      );
      return false;
    }

    state = const ContactsActionState(isLoading: true);
    try {
      await _repository.setPrimaryContact(uid: uid, contactId: contact.id);
      state = ContactsActionState(
        successMessage: '${contact.name} is now your primary contact.',
      );
      return true;
    } on ContactFailure catch (e) {
      state = ContactsActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> deleteContact(EmergencyContact contact) async {
    final uid = _uid;
    if (uid == null) {
      state = const ContactsActionState(
        errorMessage: 'Please sign in to remove emergency contacts.',
      );
      return false;
    }

    state = const ContactsActionState(isLoading: true);
    try {
      await _repository.deleteContact(uid: uid, contactId: contact.id);
      state = ContactsActionState(
        successMessage: '${contact.name} removed from trusted contacts.',
      );
      return true;
    } on ContactFailure catch (e) {
      state = ContactsActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> callContact(EmergencyContact contact) async {
    clearMessages();
    try {
      final launched = await ref.read(phoneDialerProvider)(contact.phone);
      if (!launched) {
        state = const ContactsActionState(
          errorMessage: 'Could not open the phone dialer on this device.',
        );
      }
      return launched;
    } catch (_) {
      state = const ContactsActionState(
        errorMessage: 'Could not open the phone dialer on this device.',
      );
      return false;
    }
  }
}

final contactsControllerProvider =
    NotifierProvider<ContactsController, ContactsActionState>(
  ContactsController.new,
);
