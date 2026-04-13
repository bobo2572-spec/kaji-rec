import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/family_session.dart';

final sessionProvider =
    StateProvider<FamilySession?>((ref) => null);
