import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message_model.dart';
import 'auth_provider.dart';
import 'messages_api_provider.dart';

// Providers « calculés » à partir de conversationsApiProvider.

/// Toutes mes conversations (liste vide pendant le chargement).
final conversationsProvider = Provider<List<Conversation>>(
  (ref) => ref.watch(conversationsApiProvider).valueOrNull ?? const [],
);

/// Mes conversations, la plus récente en haut.
final mesConversationsProvider = Provider<List<Conversation>>((ref) {
  final moi = ref.watch(authProvider);
  if (moi == null) return const [];
  final liste = ref
      .watch(conversationsProvider)
      // On n'affiche pas une conversation vide que l'autre a ouverte
      .where((c) => c.messages.isNotEmpty || c.visiteurId == moi.id)
      .toList();
  liste.sort((a, b) {
    final ha = a.dernier?.heure ?? DateTime(2000);
    final hb = b.dernier?.heure ?? DateTime(2000);
    return hb.compareTo(ha);
  });
  return liste;
});

/// Nombre total de messages non lus (badge de l'icône Messages).
final nbMessagesNonLusProvider = Provider<int>((ref) {
  final moi = ref.watch(authProvider);
  if (moi == null) return 0;
  var total = 0;
  for (final c in ref.watch(mesConversationsProvider)) {
    total += c.nonLus(moi.id);
  }
  return total;
});

/// Une conversation à partir de son id.
final conversationParIdProvider =
    Provider.family<Conversation?, String>((ref, id) {
  for (final c in ref.watch(conversationsProvider)) {
    if (c.id == id) return c;
  }
  return null;
});
