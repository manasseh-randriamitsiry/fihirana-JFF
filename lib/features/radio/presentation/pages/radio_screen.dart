import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_register_row.dart';
import 'package:fihirana/core/navigation/shell_controller.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';
import 'package:fihirana/features/radio/presentation/controllers/radio_controller.dart';
import 'package:fihirana/l10n/app_localizations.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// The radio section: the gospel stations published in the Radio Browser
/// directory, and a player that stays on the page.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  late final RadioController _controller;

  @override
  void initState() {
    super.initState();
    // The screen is reachable even when startup stopped early, so register the
    // feature on demand instead of assuming the graph is complete.
    if (!Get.isRegistered<RadioController>()) Get.put(RadioController());
    _controller = Get.find<RadioController>();
  }

  Future<void> _tune(BuildContext context, RadioStation station) async {
    final l10n = AppLocalizations.of(context);
    final tunedIn = await _controller.toggle(station);
    if (!tunedIn && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.couldNotPlayRadio)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final AppSurfaces s = AppSurfaces.of(context);

    return Obx(() {
      final RadioStation? station = _controller.currentStation.value;
      return AppPageScaffold(
        title: l10n.radio,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
          icon: const Icon(Icons.menu_rounded),
          onPressed: Get.find<ShellController>().toggleDrawer,
        ),
        actions: [
          IconButton(
            tooltip: l10n.refreshRadio,
            onPressed: _controller.isLoading.value
                ? null
                : () => _controller.loadStations(refresh: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottomBar: station == null
            ? null
            : _NowPlayingBar(
                station: station,
                isPlaying: _controller.isPlaying.value,
                isBuffering: _controller.isBuffering.value,
                onToggle: () => _controller.toggle(station),
                onStop: _controller.stop,
                stopTooltip: l10n.stopRadio,
              ),
        body: _buildBody(context, l10n, s),
      );
    });
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    AppSurfaces s,
  ) {
    if (_controller.isLoading.value && _controller.stations.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (_controller.errorMessage.value.isNotEmpty &&
        _controller.stations.isEmpty) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        title: l10n.couldNotLoadRadio,
        message: _controller.errorMessage.value,
        action: FilledButton(
          onPressed: () => _controller.loadStations(refresh: true),
          child: Text(l10n.retry),
        ),
      );
    }

    final stations = _controller.stations;
    if (stations.isEmpty) {
      return AppEmptyState(
        icon: Icons.radio_rounded,
        title: l10n.noGospelStations,
      );
    }

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: () => _controller.loadStations(refresh: true),
      child: ListView.separated(
        key: const PageStorageKey('radio_stations'),
        padding: const EdgeInsets.fromLTRB(
          AppScale.gutter,
          AppScale.space24,
          AppScale.gutter,
          AppScale.space24,
        ),
        // The first row is the count of what the list holds.
        itemCount: stations.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: AppScale.space4),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppScale.space8),
              child: Text(
                '${stations.length}',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: s.muted),
              ),
            );
          }
          return _buildStationRow(context, stations[index - 1], s);
        },
      ),
    );
  }

  Widget _buildStationRow(
    BuildContext context,
    RadioStation station,
    AppSurfaces s,
  ) {
    final bool isCurrent = _controller.currentStation.value?.id == station.id;
    final bool isBuffering = isCurrent && _controller.isBuffering.value;
    final bool isPlaying = isCurrent && _controller.isPlaying.value;

    return AppRegisterRow(
      key: ValueKey(station.id),
      title: station.name,
      subtitle: station.subtitle.isEmpty
          ? station.tags.take(3).join(' · ')
          : station.subtitle,
      selected: isCurrent,
      leadingWidget: _StationTile(station: station),
      trailing: isBuffering
          ? SizedBox(
              width: AppScale.iconLg,
              height: AppScale.iconLg,
              child: CircularProgressIndicator(
                strokeWidth: AppScale.ruleBar,
                color: s.accent,
              ),
            )
          : Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: AppScale.iconLg,
              color: isCurrent ? s.accent : s.muted,
            ),
      onTap: () => _tune(context, station),
    );
  }
}

/// The station's mark: its own favicon when it publishes one, the radio glyph
/// otherwise.
class _StationTile extends StatelessWidget {
  const _StationTile({required this.station});

  final RadioStation station;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final String? favicon = station.faviconUrl;

    return Container(
      width: AppScale.tile,
      height: AppScale.tile,
      decoration: BoxDecoration(
        color: s.paper3,
        border: Border.all(color: s.rule, width: AppScale.ruleHair),
        borderRadius: BorderRadius.circular(AppScale.radiusControl),
      ),
      clipBehavior: Clip.hardEdge,
      child: favicon == null
          ? Icon(Icons.radio_rounded, size: AppScale.iconLg, color: s.muted)
          : CachedNetworkImage(
              imageUrl: favicon,
              fit: BoxFit.cover,
              placeholder: (_, __) => const SizedBox.shrink(),
              errorWidget: (_, __, ___) => Icon(
                Icons.radio_rounded,
                size: AppScale.iconLg,
                color: s.muted,
              ),
            ),
    );
  }
}

/// What is tuned in: the station, whether it is playing, and the two controls a
/// live stream needs.
class _NowPlayingBar extends StatelessWidget {
  const _NowPlayingBar({
    required this.station,
    required this.isPlaying,
    required this.isBuffering,
    required this.onToggle,
    required this.onStop,
    required this.stopTooltip,
  });

  final RadioStation station;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onToggle;
  final VoidCallback onStop;
  final String stopTooltip;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final String subtitle = station.subtitle.isNotEmpty
        ? station.subtitle
        : station.tags.take(3).join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: s.sheet,
        border: Border(
          top: BorderSide(color: s.ruleFirm, width: AppScale.ruleHair),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppScale.gutter,
            AppScale.space8,
            AppScale.space8,
            AppScale.space8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.titleSmall?.copyWith(color: s.ink),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.bodySmall?.copyWith(color: s.muted),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: isBuffering ? null : onToggle,
                icon: isBuffering
                    ? SizedBox(
                        width: AppScale.iconLg,
                        height: AppScale.iconLg,
                        child: CircularProgressIndicator(
                          strokeWidth: AppScale.ruleBar,
                          color: s.accent,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: AppScale.iconLg,
                        color: s.accent,
                      ),
              ),
              IconButton(
                tooltip: stopTooltip,
                onPressed: onStop,
                icon: Icon(
                  Icons.stop_rounded,
                  size: AppScale.iconLg,
                  color: s.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
