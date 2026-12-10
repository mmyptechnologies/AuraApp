import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

import 'sound_mode.dart';

/// Bridges Aura playback state with iOS Control Center / Lock Screen
/// and Android Media Notification via `audio_service`.
class AuraBackgroundAudioHandler extends BaseAudioHandler {
  AuraBackgroundAudioHandler({
    required this.onRemotePlay,
    required this.onRemotePause,
    required this.onRemoteStop,
    required this.onRemoteSkipNext,
    required this.onRemoteSkipPrevious,
  });

  final Future<void> Function() onRemotePlay;
  final Future<void> Function() onRemotePause;
  final Future<void> Function() onRemoteStop;
  final Future<void> Function() onRemoteSkipNext;
  final Future<void> Function() onRemoteSkipPrevious;

  static Future<AuraBackgroundAudioHandler?> initSafe({
    required Future<void> Function() onRemotePlay,
    required Future<void> Function() onRemotePause,
    required Future<void> Function() onRemoteStop,
    required Future<void> Function() onRemoteSkipNext,
    required Future<void> Function() onRemoteSkipPrevious,
  }) async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      return await AudioService.init(
        builder: () => AuraBackgroundAudioHandler(
          onRemotePlay: onRemotePlay,
          onRemotePause: onRemotePause,
          onRemoteStop: onRemoteStop,
          onRemoteSkipNext: onRemoteSkipNext,
          onRemoteSkipPrevious: onRemoteSkipPrevious,
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.aura.mindbodybalance.playback',
          androidNotificationChannelName: 'Aura Soundscapes',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (e) {
      debugPrint('AudioService init skipped/unavailable: $e');
      return null;
    }
  }

  void syncState({
    required AuraMode mode,
    required bool isPlaying,
    required String circadianLabel,
  }) {
    mediaItem.add(
      MediaItem(
        id: 'aura_${mode.name}',
        album: 'Λ U R Λ • Sound for your state',
        title: mode.title,
        artist: '$circadianLabel • ${mode.subtitle}',
      ),
    );

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: isPlaying,
      ),
    );
  }

  @override
  Future<void> play() => onRemotePlay();

  @override
  Future<void> pause() => onRemotePause();

  @override
  Future<void> stop() => onRemoteStop();

  @override
  Future<void> skipToNext() => onRemoteSkipNext();

  @override
  Future<void> skipToPrevious() => onRemoteSkipPrevious();
}
