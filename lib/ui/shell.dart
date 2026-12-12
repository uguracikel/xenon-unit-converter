import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../services/update_service.dart';
import 'common.dart';
import 'converter_page.dart';
import 'history_page.dart';
import 'home_page.dart';
import 'settings_page.dart';
import 'tools_page.dart';

/// Uyarlanabilir ana iskelet: telefonda alt gezinme çubuğu, Windows/geniş ekranda
/// yan gezinme + iki panelli düzen (solda liste, sağda dönüştürücü).
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  ConvRequest? _wideRequest;
  bool _updateChecked = false;

  static const double wideBreakpoint = 1000;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_updateChecked) {
      _updateChecked = true;
      final app = AppScope.read(context);
      if (app.settings.autoRates && app.ratesStale) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.refreshRates();
        });
      }
      if (app.settings.autoUpdate) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) UpdateService.check(context, silent: true);
        });
      }
    }
  }

  ConvRequest _defaultRequest(AppController app) {
    final l = app.lastConversion;
    final c = l['c'];
    if (c is String && app.catalog.category(c) != null) {
      return ConvRequest(c, fromId: l['f'] as String?, toId: l['t'] as String?, value: l['v'] as String?);
    }
    return const ConvRequest('length', fromId: 'm', toId: 'ft', value: '100');
  }

  void _open(BuildContext context, ConvRequest r) {
    final wide = MediaQuery.of(context).size.width >= wideBreakpoint;
    if (wide) {
      setState(() {
        _wideRequest = r;
        _index = 0;
      });
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConverterPage(key: ValueKey(r.key), request: r)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = strings(context);
    final wide = MediaQuery.of(context).size.width >= wideBreakpoint;

    final destinations = [
      (Icons.home_outlined, Icons.home, s.t('navHome')),
      (Icons.handyman_outlined, Icons.handyman, s.t('navTools')),
      (Icons.history_outlined, Icons.history, s.t('navHistory')),
      (Icons.settings_outlined, Icons.settings, s.t('navSettings')),
    ];

    Widget page;
    switch (_index) {
      case 1:
        page = const ToolsPage();
        break;
      case 2:
        page = const HistoryPage();
        break;
      case 3:
        page = const SettingsPage();
        break;
      default:
        if (wide) {
          final req = _wideRequest ?? _defaultRequest(app);
          page = Row(children: [
            const SizedBox(width: 440, child: HomePage(compact: true)),
            const VerticalDivider(width: 1),
            Expanded(
              child: SafeArea(
                child: ConverterPage(key: ValueKey('wide-${req.key}'), request: req, embedded: true),
              ),
            ),
          ]);
        } else {
          page = const HomePage();
        }
    }

    final content = NavScope(openConverter: _open, child: page);

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset('assets/icon/app_icon.png', width: 44, height: 44),
              ),
            ),
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: content),
        ]),
      );
    }
    return Scaffold(
      body: content,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final d in destinations) NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
        ],
      ),
    );
  }
}
