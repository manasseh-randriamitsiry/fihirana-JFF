import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/core/design_system/components/app_register_row.dart';
import 'package:fihirana/core/navigation/shell_controller.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';
import 'package:fihirana/features/radio/presentation/controllers/radio_controller.dart';
import 'package:fihirana/l10n/app_localizations.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// The radio section: the gospel stations and the general Malagasy stations of
/// the Radio Browser directory that actually play, the ones the user saved, and
/// a player that keeps playing once the page is left.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  late final RadioController _controller;
  final TextEditingController _searchController = TextEditingController();
  Worker? _failureWorker;

  @override
  void initState() {
    super.initState();
    // The screen is reachable even when startup stopped early, so register the
    // feature on demand instead of assuming the graph is complete.
    if (!Get.isRegistered<RadioController>()) Get.put(RadioController());
    _controller = Get.find<RadioController>();
    // A stream that dies mid-song is reported once, then cleared.
    _failureWorker = ever<String>(_controller.playbackError, (String value) {
      if (value.isEmpty || !mounted) return;
      final AppLocalizations l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.playbackErrorPinned.value
                ? l10n.stationNotBroadcasting
                : l10n.couldNotPlayRadio,
          ),
        ),
      );
      _controller.playbackError.value = '';
      _controller.playbackErrorPinned.value = false;
    });
  }

  @override
  void dispose() {
    _failureWorker?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _tune(BuildContext context, RadioStation station) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool tunedIn = await _controller.toggle(station);
    if (tunedIn || !context.mounted) return;
    final bool offline = await _controller.refreshOfflineState();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          offline
              ? l10n.radioNeedsInternet
              : station.isPinned
                  ? l10n.stationNotBroadcasting
                  : l10n.couldNotPlayRadio,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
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
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppScale.gutter,
                AppScale.space16,
                AppScale.gutter,
                AppScale.space12,
              ),
              child: _KindSwitch(
                selected: _controller.kind.value,
                onSelected: _controller.setKind,
                l10n: l10n,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppScale.gutter,
                0,
                AppScale.gutter,
                AppScale.space12,
              ),
              child: AppSearchField(
                controller: _searchController,
                hintText: l10n.searchRadioHint,
                onChanged: _controller.setQuery,
                onClear: () {
                  _searchController.clear();
                  _controller.setQuery('');
                },
              ),
            ),
            Expanded(child: _buildBody(context, l10n, s)),
          ],
        ),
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
      // Radio is streamed: without a connection the page says so plainly
      // instead of showing the network failure.
      final bool offline = _controller.isOffline.value;
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        title: offline ? l10n.noInternetConnection : l10n.couldNotLoadRadio,
        message:
            offline ? l10n.radioNeedsInternet : _controller.errorMessage.value,
        action: FilledButton(
          onPressed: () => _controller.loadStations(refresh: true),
          child: Text(l10n.retry),
        ),
      );
    }

    if (_controller.stations.isEmpty) {
      return AppEmptyState(
        icon: Icons.radio_rounded,
        title: _controller.kind.value == RadioStationKind.gospel
            ? l10n.noGospelStations
            : l10n.noMixedStations,
      );
    }

    final List<RadioStation> stations = _controller.visibleStations;
    if (stations.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.noRadioMatches,
      );
    }

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: () => _controller.loadStations(refresh: true),
      child: ListView.separated(
        key: PageStorageKey<String>(
          'radio_stations_${_controller.kind.value.name}',
        ),
        padding: const EdgeInsets.fromLTRB(
          AppScale.gutter,
          AppScale.space8,
          AppScale.gutter,
          AppScale.space24,
        ),
        // The first row is what the list holds, and whether it is still being
        // tried.
        itemCount: stations.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: AppScale.space4),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppScale.space8),
              child: Row(
                children: [
                  Text(
                    '${stations.length}',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: s.muted),
                  ),
                  if (_controller.isVerifying.value) ...[
                    const SizedBox(width: AppScale.space8),
                    Expanded(
                      child: Text(
                        l10n.checkingRadio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: s.muted),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }
          return _buildStationRow(context, stations[index - 1], s, l10n);
        },
      ),
    );
  }

  Widget _buildStationRow(
    BuildContext context,
    RadioStation station,
    AppSurfaces s,
    AppLocalizations l10n,
  ) {
    final bool isCurrent = _controller.currentStation.value?.id == station.id;
    final bool isBuffering = isCurrent && _controller.isBuffering.value;
    final bool isPlaying = isCurrent && _controller.isPlaying.value;
    final bool isFavorite = _controller.isFavorite(station);

    return AppRegisterRow(
      key: ValueKey(station.id),
      title: station.name,
      subtitle: station.subtitle.isEmpty
          ? station.tags.take(3).join(' · ')
          : station.subtitle,
      selected: isCurrent,
      leadingWidget: _StationTile(station: station),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip:
                isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
            onPressed: () => _controller.toggleFavorite(station),
            icon: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: AppScale.iconLg,
              color: isFavorite ? s.accent : s.muted,
            ),
          ),
          if (isBuffering)
            SizedBox(
              width: AppScale.iconLg,
              height: AppScale.iconLg,
              child: CircularProgressIndicator(
                strokeWidth: AppScale.ruleBar,
                color: s.accent,
              ),
            )
          else
            Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: AppScale.iconLg,
              color: isCurrent ? s.accent : s.muted,
            ),
        ],
      ),
      onTap: () => _tune(context, station),
    );
  }
}

/// The two listings, as one control: the gospel stations the app is for, and
/// the general Malagasy ones.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({
    required this.selected,
    required this.onSelected,
    required this.l10n,
  });

  final RadioStationKind selected;
  final ValueChanged<RadioStationKind> onSelected;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final RadioStationKind kind in RadioStationKind.values) ...[
          if (kind != RadioStationKind.values.first)
            const SizedBox(width: AppScale.space8),
          Expanded(
            child: AppButton(
              label: kind == RadioStationKind.gospel
                  ? l10n.gospelRadio
                  : l10n.mixedRadio,
              tone:
                  selected == kind ? AppButtonTone.tinted : AppButtonTone.gray,
              size: AppButtonSize.small,
              onPressed: () => onSelected(kind),
            ),
          ),
        ],
      ],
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
