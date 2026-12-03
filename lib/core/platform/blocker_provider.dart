import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'blocker_channel.dart';

/// The native blocking engine. Override in tests with a fake channel.
final blockerChannelProvider = Provider<BlockerChannel>(
  (_) => BlockerChannel(),
);
