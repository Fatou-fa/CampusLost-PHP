import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/message_repository_api.dart';

final messageRepositoryApiProvider = Provider<MessageRepositoryApi>(
  (ref) => MessageRepositoryApi(ref.watch(authRepositoryProvider).api),
);

// AsyncValue distingue les états chargement, données et erreur.
final conversationsApiProvider = StreamProvider<List<Conversation>>((ref) {
  final moi = ref.watch(authUserProvider).valueOrNull;
  if (moi == null) return Stream.value(const []);
  return ref.watch(messageRepositoryApiProvider).watchConversations();
});
