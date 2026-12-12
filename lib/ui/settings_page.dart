import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../services/update_service.dart';
import 'common.dart';

/// Ayarlar: dil, tema, sayı biçimi, güncelleme, veri, hakkında.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final st = app.settings;
    final s = strings(context);
    final cs = Theme.of(context).colorScheme;
    const sample = 1234567.891234;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('navSettings'))),
      body: Constrained(
        maxWidth: 760,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SectionTitle(s.t('appearance'), icon: Icons.palette_outlined),
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'tr', label: Text('Türkçe')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {st.lang},
                onSelectionChanged: (v) => app.updateSettings(st.copyWith(lang: v.first)),
              ),
              const SizedBox(height: 16),
              Text(s.t('theme'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode), label: Text(s.t('dark'))),
                  ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode), label: Text(s.t('light'))),
                  ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto), label: Text(s.t('system'))),
                ],
                selected: {st.themeMode},
                onSelectionChanged: (v) => app.updateSettings(st.copyWith(themeMode: v.first)),
              ),
            ]),
          ),
          SectionTitle(s.t('numberFormat'), icon: Icons.pin_outlined),
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${s.t('decimals')}: ${st.decimals}', style: const TextStyle(fontWeight: FontWeight.w700))),
              ]),
              Slider(
                value: st.decimals.toDouble(),
                min: 0,
                max: 15,
                divisions: 15,
                label: '${st.decimals}',
                onChanged: (v) => app.updateSettings(st.copyWith(decimals: v.round())),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('trimZeros')),
                value: st.trimZeros,
                onChanged: (v) => app.updateSettings(st.copyWith(trimZeros: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('thousandsSep')),
                value: st.thousands,
                onChanged: (v) => app.updateSettings(st.copyWith(thousands: v)),
              ),
              const SizedBox(height: 4),
              Text(s.t('scientific'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<ScientificMode>(
                segments: [
                  ButtonSegment(value: ScientificMode.auto, label: Text(s.t('sciAuto'))),
                  ButtonSegment(value: ScientificMode.always, label: Text(s.t('sciAlways'))),
                  ButtonSegment(value: ScientificMode.never, label: Text(s.t('sciNever'))),
                ],
                selected: {st.scientific},
                onSelectionChanged: (v) => app.updateSettings(st.copyWith(scientific: v.first)),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
                child: Text('${s.t('preview')}: ${app.fmt(sample)}   ·   ${app.fmt(0.000000123)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
              ),
            ]),
          ),
          SectionTitle(s.t('currencySection'), icon: Icons.currency_exchange),
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('rateType'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in RateType.values)
                  ChoiceChip(
                    label: Text(rateTypeLabel(t, app.lang)),
                    selected: st.rateType == t,
                    onSelected: (_) => app.updateSettings(st.copyWith(rateType: t)),
                  ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('autoRates')),
                subtitle: Text(s.t('autoRatesDesc')),
                value: st.autoRates,
                onChanged: (v) => app.updateSettings(st.copyWith(autoRates: v)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: app.ratesLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
                title: Text(s.t('refreshRates')),
                subtitle: Text(app.ratesError ??
                    (app.currency == null
                        ? s.t('ratesNone')
                        : '${app.currency!.source} · ${s.t('rateDate')}: ${formatRateDate(app.currency!.date)} · '
                            '${app.currency!.rates.length + 1} ${s.t('currenciesLower')}')),
                onTap: app.ratesLoading ? null : () => app.refreshRates(),
              ),
            ]),
          ),
          SectionTitle(s.t('updates'), icon: Icons.system_update_alt),
          XCard(
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('autoUpdate')),
                subtitle: Text(s.t('autoUpdateDesc')),
                value: st.autoUpdate,
                onChanged: (v) => app.updateSettings(st.copyWith(autoUpdate: v)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.refresh),
                title: Text(s.t('checkUpdates')),
                subtitle: Text('${s.t('currentVersion')}: $kAppVersion (${s.t('build')} $kAppBuild)'),
                onTap: () => UpdateService.check(context),
              ),
            ]),
          ),
          SectionTitle(s.t('data'), icon: Icons.storage),
          XCard(
            child: Column(children: [
              FutureBuilder<String>(
                future: app.databasePath(),
                builder: (context, snap) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(s.t('database')),
                  subtitle: Text(snap.data ?? '…', style: const TextStyle(fontSize: 12)),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_sweep_outlined),
                title: Text(s.t('clearHistory')),
                subtitle: Text('${app.history.length} ${s.t('records')}'),
                onTap: app.history.isEmpty
                    ? null
                    : () async {
                        final ok = await _confirm(context, s.t('clearHistory'), s.t('clearHistoryConfirm'));
                        if (ok) app.clearHistory();
                      },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.restart_alt, color: cs.error),
                title: Text(s.t('resetAll')),
                subtitle: Text(s.t('resetAllDesc')),
                onTap: () async {
                  final ok = await _confirm(context, s.t('resetAll'), s.t('resetAllConfirm'));
                  if (ok) await app.resetAll();
                },
              ),
            ]),
          ),
          SectionTitle(s.t('about'), icon: Icons.info_outline),
          XCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/icon/app_icon.png', width: 52, height: 52),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('XENON UNIT CONVERTER', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                    Text(s.t('slogan')),
                    Text('v$kAppVersion · ${s.t('build')} $kAppBuild · ${s.t('dbVersion')} ${app.catalog.version}',
                        style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Text(s.t('aboutText')),
              const SizedBox(height: 8),
              Text('${app.catalog.categories.length} ${s.t('categoriesLower')} · ${app.catalog.unitCount} ${s.t('unitsLower')}',
                  style: TextStyle(color: cs.secondary, fontWeight: FontWeight.w700)),
              TextButton.icon(
                icon: const Icon(Icons.public),
                label: const Text('uguracikel.com.tr'),
                onPressed: () => launchUrl(Uri.parse('https://uguracikel.com.tr'), mode: LaunchMode.externalApplication),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<bool> _confirm(BuildContext context, String title, String body) async {
    final s = strings(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('ok'))),
        ],
      ),
    );
    return ok == true;
  }
}
