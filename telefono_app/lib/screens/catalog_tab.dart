import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/ecosystem_state.dart';
import '../widgets/catalog_search_bar.dart';
import '../widgets/weapon_card.dart';

class CatalogTab extends StatefulWidget {
  const CatalogTab({super.key});

  @override
  State<CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<CatalogTab> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _itemKeys = {};

  String _searchQuery = '';
  List<int> _matchedIndices = [];
  int _currentMatchIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _getKeyForIndex(int index) {
    return _itemKeys.putIfAbsent(index, () => GlobalKey());
  }

  void _onSearchChanged(String value, List<dynamic> weapons) {
    setState(() {
      _searchQuery = value.trim();
      _matchedIndices = _calculateMatches(_searchQuery, weapons);
      _currentMatchIndex = 0;
    });

    if (_matchedIndices.isNotEmpty) {
      _scrollToMatch(0);
    }
  }

  List<int> _calculateMatches(String query, List<dynamic> weapons) {
    if (query.isEmpty) return [];

    final q = query.toLowerCase();
    final List<int> matches = [];

    for (int i = 0; i < weapons.length; i++) {
      final w = Map<String, dynamic>.from(weapons[i] as Map);
      final nombre = (w['nombre'] ?? '').toString().toLowerCase();
      final tipo = (w['tipo'] ?? '').toString().toLowerCase();
      final desc = (w['descripcion'] ?? '').toString().toLowerCase();
      final dano = (w['dano_base'] ?? '').toString().toLowerCase();
      final escalado = (w['escalado'] ?? '').toString().toLowerCase();
      final req = (w['requisitos'] ?? '').toString().toLowerCase();
      final hab = (w['habilidad'] ?? '').toString().toLowerCase();
      final efectos = (w['efectos'] ?? '').toString().toLowerCase();

      if (nombre.contains(q) ||
          tipo.contains(q) ||
          desc.contains(q) ||
          dano.contains(q) ||
          escalado.contains(q) ||
          req.contains(q) ||
          hab.contains(q) ||
          efectos.contains(q)) {
        matches.add(i);
      }
    }
    return matches;
  }

  void _nextMatch() {
    if (_matchedIndices.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentMatchIndex = (_currentMatchIndex + 1) % _matchedIndices.length;
    });
    _scrollToMatch(_currentMatchIndex);
  }

  void _prevMatch() {
    if (_matchedIndices.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentMatchIndex = (_currentMatchIndex - 1 + _matchedIndices.length) % _matchedIndices.length;
    });
    _scrollToMatch(_currentMatchIndex);
  }

  void _clearSearch() {
    HapticFeedback.lightImpact();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _matchedIndices = [];
      _currentMatchIndex = 0;
    });
  }

  void _scrollToMatch(int matchPointer) {
    if (matchPointer < 0 || matchPointer >= _matchedIndices.length) return;
    final itemIndex = _matchedIndices[matchPointer];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _itemKeys[itemIndex];
      final currentCtx = key?.currentContext;

      if (currentCtx != null) {
        Scrollable.ensureVisible(
          currentCtx,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOutCubic,
          alignment: 0.18,
        );
      } else if (_scrollController.hasClients) {
        final estimatedOffset = (itemIndex * 128.0).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController
            .animateTo(
              estimatedOffset,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOutCubic,
            )
            .then((_) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final lateKey = _itemKeys[itemIndex];
                if (lateKey?.currentContext != null) {
                  Scrollable.ensureVisible(
                    lateKey!.currentContext!,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeInOut,
                    alignment: 0.18,
                  );
                }
              });
            });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<EcosystemState>(context);

    if (_searchQuery.isNotEmpty && _matchedIndices.isEmpty && state.weapons.isNotEmpty) {
      _matchedIndices = _calculateMatches(_searchQuery, state.weapons);
    }

    return Column(
      children: [
        if (state.isRefreshingCatalog)
          LinearProgressIndicator(
            color: state.primaryAccent,
            backgroundColor: const Color(0xFF222222),
            minHeight: 3,
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          color: state.isLowPowerMode ? const Color(0xFF140502) : const Color(0xFF16161B),
          child: Row(
            children: [
              Icon(
                state.isOfflineCacheActive ? Icons.storage : Icons.auto_stories,
                color: state.primaryAccent,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.isOfflineCacheActive
                      ? 'Archivo del Sinluz: Modo Offline (SQLite) • ${state.weapons.length} armas cargadas'
                      : 'Archivo del Sinluz: Sincronizado (${state.cachedWeaponsCount > 0 ? state.cachedWeaponsCount : state.weapons.length} en SQLite)',
                  style: TextStyle(
                    fontSize: 11,
                    color: state.isOfflineCacheActive ? state.secondaryAccent : Colors.grey.shade400,
                    fontWeight: state.isOfflineCacheActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: state.isRealtimeConnected ? 'Tiempo real conectado' : 'Modo Local / Conectando...',
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: state.isRealtimeConnected ? const Color(0xFF4CAF50) : Colors.orange,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (state.isRealtimeConnected ? const Color(0xFF4CAF50) : Colors.orange)
                            .withValues(alpha: 0.6),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final success = await state.publishViewMode('map');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Proyectando Mapa Interactivo en la Smart TV'
                                : 'Error al cambiar vista en la Smart TV',
                          ),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.primaryAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.map, size: 16),
                  label: const Text('Mapa en TV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final success = await state.publishViewMode('weapons');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Proyectando Catálogo en la Smart TV'
                                : 'Error al cambiar vista en la Smart TV',
                          ),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.surfaceCardBg,
                    foregroundColor: Colors.white,
                    side: BorderSide(color: state.cardBorderColor),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.menu_book, size: 16),
                  label: const Text('Armas en TV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
        CatalogSearchBar(
          controller: _searchController,
          query: _searchQuery,
          currentMatchIndex: _currentMatchIndex,
          totalMatches: _matchedIndices.length,
          onChanged: (val) => _onSearchChanged(val, state.weapons),
          onNextMatch: _nextMatch,
          onPrevMatch: _prevMatch,
          onClear: _clearSearch,
          state: state,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => state.fetchCatalog(),
            child: state.weapons.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.menu_book_outlined, size: 48, color: Colors.grey),
                            const SizedBox(height: 12),
                            const Text(
                              'No hay armamento cargado en el catálogo local.',
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => state.fetchCatalog(),
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Cargar Catálogo'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: state.primaryAccent,
                                foregroundColor: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    key: const PageStorageKey<String>('catalog_scroll_list'),
                    itemCount: state.weapons.length,
                    itemBuilder: (context, idx) {
                      final Map<String, dynamic> weapon = Map<String, dynamic>.from(state.weapons[idx] as Map);
                      final bool isMatched = _matchedIndices.contains(idx);
                      final bool isCurrentMatch = _matchedIndices.isNotEmpty && _matchedIndices[_currentMatchIndex] == idx;
                      final int matchRank = isMatched ? _matchedIndices.indexOf(idx) + 1 : 0;

                      return KeyedSubtree(
                        key: _getKeyForIndex(idx),
                        child: WeaponCard(
                          weapon: weapon,
                          state: state,
                          isMatched: isMatched,
                          isCurrentMatch: isCurrentMatch,
                          matchRank: matchRank,
                          totalMatches: _matchedIndices.length,
                          searchQuery: _searchQuery,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
