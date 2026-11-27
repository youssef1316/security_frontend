import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';

/// Whether [userId] is the signed-in user. Ids are compared without regard to
/// case.
bool isSelf(Ref ref, String userId) {
  final session = ref.read(sessionControllerProvider);
  return session is SessionSignedIn &&
      session.user.id.toLowerCase() == userId.toLowerCase();
}
