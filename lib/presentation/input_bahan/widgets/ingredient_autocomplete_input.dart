import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/ingredient_classifier.dart';

/// Model representasi item saran bahan.
class IngredientSuggestion {
  const IngredientSuggestion({
    required this.name,
    this.category,
    this.imageUrl,
    this.isSelected = false,
  });

  final String name;
  final String? category;
  final String? imageUrl;
  final bool isSelected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngredientSuggestion &&
          runtimeType == other.runtimeType &&
          name.toLowerCase() == other.name.toLowerCase();

  @override
  int get hashCode => name.toLowerCase().hashCode;
}

/// Menghitung jarak Levenshtein sederhana untuk toleransi typo ringan (1 karakter).
int _levenshteinDistance(String s, String t) {
  if (s == t) return 0;
  if (s.isEmpty) return t.length;
  if (t.isEmpty) return s.length;

  final v0 = List<int>.generate(t.length + 1, (i) => i);
  final v1 = List<int>.filled(t.length + 1, 0);

  for (int i = 0; i < s.length; i++) {
    v1[0] = i + 1;
    for (int j = 0; j < t.length; j++) {
      final cost = (s.codeUnitAt(i) == t.codeUnitAt(j)) ? 0 : 1;
      v1[j + 1] = [
        v1[j] + 1,
        v0[j + 1] + 1,
        v0[j] + cost,
      ].reduce((a, b) => a < b ? a : b);
    }
    for (int j = 0; j <= t.length; j++) {
      v0[j] = v1[j];
    }
  }
  return v1[t.length];
}

/// Mengembalikan nama lengkap saran PREFIX match pertama yang cocok dengan query.
/// Mempertahankan huruf yang diketik user dan mengambil sisa kata dari nama saran.
/// Mengembalikan null jika query kosong atau tidak ada prefix match.
String? inlineCompletion(String query, List<IngredientSuggestion> suggestions) {
  final clean = query.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  if (clean.isEmpty) return null;

  for (final item in suggestions) {
    final lowerName = item.name.trim().toLowerCase();
    if (lowerName.startsWith(clean)) {
      if (item.name.length >= clean.length) {
        return query + item.name.substring(clean.length);
      }
      return item.name;
    }
  }
  return null;
}

/// Fungsi penyaring & pengurut saran bahan:
/// 1. Prefix match (diawali kata kunci)
/// 2. Contains match (mengandung kata kunci)
/// 3. Fuzzy match (toleran typo 1 huruf untuk kata kunci >= 4 huruf)
/// Maksimal mengembalikan [maxResults] saran (default 6).
List<IngredientSuggestion> filterIngredients({
  required String query,
  required List<IngredientSuggestion> allIngredients,
  Set<String>? selectedNames,
  int maxResults = 6,
}) {
  final cleanQuery = query.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  if (cleanQuery.isEmpty) return [];

  final normalizedSelected =
      selectedNames?.map((e) => e.trim().toLowerCase()).toSet() ?? {};

  final List<IngredientSuggestion> prefixMatches = [];
  final List<IngredientSuggestion> containsMatches = [];
  final List<IngredientSuggestion> fuzzyMatches = [];

  final seenNames = <String>{};

  for (final item in allIngredients) {
    final lowerName = item.name.trim().toLowerCase();
    if (seenNames.contains(lowerName)) continue;
    seenNames.add(lowerName);

    final isSelected = normalizedSelected.contains(lowerName);
    final mappedItem = IngredientSuggestion(
      name: item.name,
      category: item.category,
      imageUrl: item.imageUrl,
      isSelected: isSelected,
    );

    if (lowerName.startsWith(cleanQuery)) {
      prefixMatches.add(mappedItem);
    } else if (lowerName.contains(cleanQuery)) {
      containsMatches.add(mappedItem);
    } else if (cleanQuery.length >= 4 &&
        _levenshteinDistance(lowerName, cleanQuery) <= 1) {
      fuzzyMatches.add(mappedItem);
    }
  }

  final combined = [
    ...prefixMatches,
    ...containsMatches,
    ...fuzzyMatches,
  ];

  return combined.take(maxResults).toList();
}

/// Membangun daftar [TextSpan] dengan bagian yang cocok tampil normal
/// dan sisa bagian kata tampil tebal (bold), mirip Chrome address bar.
List<TextSpan> buildSuggestionTextSpans({
  required String fullText,
  required String query,
  required TextStyle normalStyle,
  required TextStyle boldStyle,
}) {
  final cleanQuery = query.trim().toLowerCase();
  if (cleanQuery.isEmpty) {
    return [TextSpan(text: fullText, style: boldStyle)];
  }

  final lowerText = fullText.toLowerCase();
  final index = lowerText.indexOf(cleanQuery);
  if (index == -1) {
    return [TextSpan(text: fullText, style: boldStyle)];
  }

  final spans = <TextSpan>[];
  if (index > 0) {
    spans.add(TextSpan(text: fullText.substring(0, index), style: boldStyle));
  }
  spans.add(
    TextSpan(
      text: fullText.substring(index, index + cleanQuery.length),
      style: normalStyle,
    ),
  );
  if (index + cleanQuery.length < fullText.length) {
    spans.add(
      TextSpan(
        text: fullText.substring(index + cleanQuery.length),
        style: boldStyle,
      ),
    );
  }
  return spans;
}

/// Widget input autocomplete bergaya Chrome address bar dengan dukungan multi-select / toggle:
/// - Klik saran langsung menambahkan bahan ke daftar terpilih tanpa menutup dropdown.
/// - Klik berulang pada bahan lain langsung menambahkannya secara instan.
/// - Klik bahan yang sudah terpilih = batal pilih (toggle).
/// - Kolom input tetap fokus (keyboard HP tidak tertutup).
/// - Navigasi keyboard lengkap (Panah Bawah/Atas, Enter, Esc, Backspace).
/// - Responsif & bebas overflow di semua ukuran layar (320dp+, landscape, font scaler besar).
class IngredientAutocompleteInput extends StatefulWidget {
  const IngredientAutocompleteInput({
    super.key,
    required this.allIngredients,
    required this.selectedIngredients,
    required this.onIngredientSelected,
    this.onIngredientToggled,
    required this.onManualAdd,
    this.controller,
    this.hintText = 'Ketik nama bahan anda, misalnya telur',
    this.maxSuggestions = 6,
    this.isLoading = false,
  });

  final List<IngredientSuggestion> allIngredients;
  final Set<String> selectedIngredients;
  final ValueChanged<String> onIngredientSelected;
  final void Function(String name, bool nowSelected)? onIngredientToggled;
  final ValueChanged<String> onManualAdd;
  final TextEditingController? controller;
  final String hintText;
  final int maxSuggestions;
  final bool isLoading;

  @override
  State<IngredientAutocompleteInput> createState() =>
      _IngredientAutocompleteInputState();
}

class _IngredientAutocompleteInputState
    extends State<IngredientAutocompleteInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  final LayerLink _layerLink = LayerLink();
  final Object _tapRegionGroup = Object();

  OverlayEntry? _overlayEntry;
  List<IngredientSuggestion> _currentSuggestions = [];
  int _highlightedIndex = 0;

  String _userQuery = '';
  String _previousText = '';
  TextSelection _previousSelection = const TextSelection.collapsed(offset: 0);

  bool _internalController = false;
  bool _isApplyingCompletion = false;
  bool _isNavigatingWithArrow = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = TextEditingController();
      _internalController = true;
    }

    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    _focusNode.addListener(_handleFocusChange);
    _controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(covariant IngredientAutocompleteInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.allIngredients.length != widget.allIngredients.length ||
        oldWidget.selectedIngredients != widget.selectedIngredients) {
      if (_overlayEntry != null && _userQuery.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _syncSelectedStateOnly();
        });
      }
    }
  }

  @override
  void dispose() {
    _hideOverlay();
    _controller.removeListener(_handleControllerChange);
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    if (_internalController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      // Sembunyikan overlay hanya jika benar-benar kehilangan fokus dan bukan sedang tap di overlay
      // (TapRegion menjaga agar tap di overlay tidak memicu un-focus)
    } else if (_userQuery.isNotEmpty) {
      _showOverlay();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    // 1. ESC: tutup dropdown dan hapus pelengkap inline, sisakan hanya teks yang diketik
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_overlayEntry != null || _controller.text != _userQuery) {
        _hideOverlay();
        _isApplyingCompletion = true;
        _controller.value = TextEditingValue(
          text: _userQuery,
          selection: TextSelection.collapsed(offset: _userQuery.length),
        );
        _isApplyingCompletion = false;
        _previousText = _userQuery;
        _previousSelection = _controller.selection;
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // 2. PANAH BAWAH: pindah highlight ke saran berikutnya
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (_overlayEntry != null && _currentSuggestions.isNotEmpty) {
        final nextIndex =
            (_highlightedIndex + 1) % _currentSuggestions.length;
        _setHighlightedIndex(nextIndex);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // 3. PANAH ATAS: pindah highlight ke saran sebelumnya
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (_overlayEntry != null && _currentSuggestions.isNotEmpty) {
        final prevIndex =
            (_highlightedIndex - 1 + _currentSuggestions.length) %
                _currentSuggestions.length;
        _setHighlightedIndex(prevIndex);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // 4. ENTER atau TAB: pilih saran yang sedang tersorot lalu kembali ke mode normal
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.tab) {
      if (_overlayEntry != null &&
          _currentSuggestions.isNotEmpty &&
          _highlightedIndex >= 0 &&
          _highlightedIndex < _currentSuggestions.length) {
        _selectIngredient(_currentSuggestions[_highlightedIndex].name);
        return KeyEventResult.handled;
      } else if (_currentSuggestions.isEmpty && _userQuery.isNotEmpty) {
        _submitManual();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // 5. PANAH KANAN: terima saran yang sedang tersorot jika kursor di akhir
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      final sel = _controller.selection;
      if (_overlayEntry != null &&
          _currentSuggestions.isNotEmpty &&
          _highlightedIndex >= 0 &&
          _highlightedIndex < _currentSuggestions.length &&
          sel.isValid &&
          sel.extentOffset == _controller.text.length &&
          sel.baseOffset < _controller.text.length) {
        _selectIngredient(_currentSuggestions[_highlightedIndex].name);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    return KeyEventResult.ignored;
  }

  void _setHighlightedIndex(int index) {
    _highlightedIndex = index;
    final item = _currentSuggestions[index];

    _isNavigatingWithArrow = true;
    _controller.value = TextEditingValue(
      text: item.name,
      selection: TextSelection.collapsed(offset: item.name.length),
    );
    _isNavigatingWithArrow = false;

    _previousText = item.name;
    _previousSelection = _controller.selection;

    _overlayEntry?.markNeedsBuild();
  }

  void _handleControllerChange() {
    if (_isApplyingCompletion || _isNavigatingWithArrow) {
      _previousText = _controller.text;
      _previousSelection = _controller.selection;
      return;
    }

    final currentValue = _controller.value;
    final currentText = currentValue.text;

    // Abaikan jika teks dan selection tidak berubah sama sekali
    if (currentText == _previousText &&
        currentValue.selection == _previousSelection) {
      return;
    }

    // Hindari modifikasi controller saat keyboard virtual (IME) sedang composing
    final isComposing = currentValue.composing.isValid &&
        !currentValue.composing.isCollapsed;
    if (isComposing) {
      _previousText = currentText;
      _previousSelection = currentValue.selection;
      return;
    }

    // Deteksi apakah pengguna MENAMBAH karakter atau MENGHAPUS / BACKSPACE
    bool isCharacterAdded = false;
    if (_previousSelection.isValid && !_previousSelection.isCollapsed) {
      // Sebelumnya ada teks pelengkap yang sedang ter-highlight
      isCharacterAdded = currentText.length > _previousSelection.start;
    } else {
      isCharacterAdded = currentText.length > _previousText.length;
    }

    // Tentukan query aktual yang diketik pengguna
    if (isCharacterAdded) {
      _userQuery = currentText;
    } else {
      if (currentValue.selection.isValid &&
          currentValue.selection.isCollapsed &&
          currentValue.selection.baseOffset <= currentText.length) {
        _userQuery = currentText.substring(0, currentValue.selection.baseOffset);
      } else {
        _userQuery = currentText;
      }
    }

    _previousText = currentText;
    _previousSelection = currentValue.selection;

    if (_userQuery.trim().isEmpty) {
      _hideOverlay();
      setState(() {
        _currentSuggestions = [];
        _highlightedIndex = 0;
      });
      return;
    }

    // Filter daftar saran secara instan (in-memory)
    final suggestions = filterIngredients(
      query: _userQuery,
      allIngredients: widget.allIngredients,
      selectedNames: widget.selectedIngredients,
      maxResults: widget.maxSuggestions,
    );

    setState(() {
      _currentSuggestions = suggestions;
      _highlightedIndex = suggestions.isNotEmpty ? 0 : -1;
    });

    if (_focusNode.hasFocus) {
      _showOverlay();
    }

    // Terapkan inline completion HANYA saat user MENAMBAH karakter
    if (isCharacterAdded && suggestions.isNotEmpty) {
      final completion = inlineCompletion(_userQuery, suggestions);
      if (completion != null && completion.length > _userQuery.length) {
        _isApplyingCompletion = true;
        _controller.value = TextEditingValue(
          text: completion,
          selection: TextSelection(
            baseOffset: _userQuery.length,
            extentOffset: completion.length,
          ),
        );
        _isApplyingCompletion = false;

        _previousText = completion;
        _previousSelection = _controller.selection;
      }
    }
  }

  /// Sinkronkan status tanda 'Dipilih' tanpa memfilter ulang atau mengubah urutan item
  void _syncSelectedStateOnly() {
    final normalizedSelected =
        widget.selectedIngredients.map((e) => e.trim().toLowerCase()).toSet();

    final updated = _currentSuggestions.map((item) {
      final lowerName = item.name.trim().toLowerCase();
      final isSel = normalizedSelected.contains(lowerName);
      if (item.isSelected == isSel) return item;
      return IngredientSuggestion(
        name: item.name,
        category: item.category,
        imageUrl: item.imageUrl,
        isSelected: isSel,
      );
    }).toList();

    setState(() {
      _currentSuggestions = updated;
    });

    _overlayEntry?.markNeedsBuild();
  }

  void _showOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }

    final overlay = Overlay.of(context, debugRequiredFor: widget);
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final size = renderBox.size;
    final globalOffset = renderBox.localToGlobal(Offset.zero);
    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;
    final keyboardHeight = mediaQuery.viewInsets.bottom;

    // Hitung ruang vertikal yang tersedia di bawah input
    final availableBelow = screenHeight -
        keyboardHeight -
        (globalOffset.dy + size.height) -
        16;
    final maxHeight = math.max(
      120.0,
      math.min(220.0, availableBelow > 120 ? availableBelow : 180.0),
    );

    _overlayEntry = OverlayEntry(
      builder: (ctx) {
        return Positioned(
          width: size.width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, size.height + 6),
            child: _buildDropdownCard(maxHeight),
          ),
        );
      },
    );

    overlay.insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  /// Memilih saran bahan: menambah/toggle bahan, menutup dropdown,
  /// mengosongkan kolom input, dan menutup keyboard (kembali ke mode input normal).
  void _selectIngredient(String name) {
    final index = _currentSuggestions.indexWhere(
      (e) => e.name.toLowerCase() == name.toLowerCase(),
    );
    final bool currentSelected =
        index != -1 ? _currentSuggestions[index].isSelected : widget.selectedIngredients.contains(name);
    final bool willBeSelected = !currentSelected;

    // 1. Tutup overlay dropdown
    _hideOverlay();

    // 2. Set flag guard agar pembersihan teks tidak memicu pelengkap berulang
    _isApplyingCompletion = true;
    _controller.clear();

    // 3. Reset internal query dan daftar saran
    _userQuery = '';
    _previousText = '';
    _previousSelection = const TextSelection.collapsed(offset: 0);
    _currentSuggestions = [];
    _highlightedIndex = 0;

    if (mounted) {
      setState(() {});
    }

    // 4. Panggil callback ke halaman induk
    widget.onIngredientToggled?.call(name, willBeSelected);
    widget.onIngredientSelected(name);

    // 5. Tutup keyboard HP / unfocus agar tampilan kembali ke mode input normal bersih
    _focusNode.unfocus();

    // 6. Reset flag completion setelah frame selesai
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isApplyingCompletion = false;
    });
  }

  void _submitManual() {
    final text = _userQuery.isNotEmpty ? _userQuery.trim() : _controller.text.trim();
    if (text.isEmpty) return;

    _hideOverlay();
    _isApplyingCompletion = true;
    _controller.clear();

    _userQuery = '';
    _previousText = '';
    _previousSelection = const TextSelection.collapsed(offset: 0);
    _currentSuggestions = [];
    _highlightedIndex = 0;

    if (mounted) {
      setState(() {});
    }

    widget.onManualAdd(text);
    _focusNode.unfocus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isApplyingCompletion = false;
    });
  }

  void _clearInput() {
    _hideOverlay();
    _isApplyingCompletion = true;
    _controller.clear();

    _userQuery = '';
    _previousText = '';
    _previousSelection = const TextSelection.collapsed(offset: 0);
    _currentSuggestions = [];
    _highlightedIndex = 0;

    if (mounted) {
      setState(() {});
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isApplyingCompletion = false;
    });
  }

  Widget _buildDropdownCard(double maxHeight) {
    // FocusScope(canRequestFocus: false) mencegah klik pada dropdown merebut fokus dari TextField
    return FocusScope(
      canRequestFocus: false,
      child: TapRegion(
        groupId: _tapRegionGroup,
        child: Material(
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          color: Colors.white,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: _currentSuggestions.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      shrinkWrap: true,
                      itemCount: _currentSuggestions.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        thickness: 0.8,
                        color: Color(0xFFF1F5F9),
                      ),
                      itemBuilder: (context, index) {
                        final item = _currentSuggestions[index];
                        final isHighlighted = index == _highlightedIndex;
                        return _SuggestionTile(
                          key: ValueKey(item.name.trim().toLowerCase()),
                          item: item,
                          query: _userQuery,
                          isHighlighted: isHighlighted,
                          onTap: () => _selectIngredient(item.name),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 18,
                color: Color(0xFF9CA3AF),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bahan "$_userQuery" tidak ditemukan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _submitManual,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.add_circle_outline,
                    size: 16,
                    color: Color(0xFF0E6E4E),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Tambahkan "$_userQuery" secara manual',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0E6E4E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: (_) {
        if (_overlayEntry != null) {
          _hideOverlay();
          // Pertahankan userQuery dan hilangkan pelengkap inline jika ada
          if (_controller.text != _userQuery && _userQuery.isNotEmpty) {
            _isApplyingCompletion = true;
            _controller.value = TextEditingValue(
              text: _userQuery,
              selection: TextSelection.collapsed(offset: _userQuery.length),
            );
            _isApplyingCompletion = false;
            _previousText = _userQuery;
            _previousSelection = _controller.selection;
          }
        }
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (_currentSuggestions.isNotEmpty &&
                  _highlightedIndex >= 0 &&
                  _highlightedIndex < _currentSuggestions.length) {
                _selectIngredient(
                  _currentSuggestions[_highlightedIndex].name,
                );
              } else {
                _submitManual();
              }
            },
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              color: Color(0xFF1F2937),
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                color: Color(0xFF9CA3AF),
              ),
              prefixIcon: widget.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.search,
                      size: 22,
                      color: Color(0xFF9CA3AF),
                    ),
              suffixIcon: (_controller.text.isNotEmpty || _userQuery.isNotEmpty)
                  ? IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFF9CA3AF),
                      ),
                      onPressed: _clearInput,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget tile individual untuk tiap saran pada dropdown:
/// - Bagian cocok tampil normal, sisa kata tampil bold.
/// - Item yang ter-highlight memiliki latar abu-abu muda + garis aksen hijau di kiri.
/// - Menampilkan badge "Dipilih" dan icon centang hijau jika bahan sudah ada di daftar terpilih.
/// - Tampilan sedikit teredup (opacity/soft background) bila sudah terpilih, namun tetap di posisinya.
/// - Aman dari RenderFlex overflow dengan [Expanded] dan [TextOverflow.ellipsis].
class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    super.key,
    required this.item,
    required this.query,
    required this.isHighlighted,
    required this.onTap,
  });

  final IngredientSuggestion item;
  final String query;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final normalStyle = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      color: item.isSelected
          ? const Color(0xFF475569)
          : const Color(0xFF1F2937),
    );

    final boldStyle = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: item.isSelected
          ? const Color(0xFF1E293B)
          : const Color(0xFF0F172A),
    );

    final spans = buildSuggestionTextSpans(
      fullText: item.name,
      query: query,
      normalStyle: normalStyle,
      boldStyle: boldStyle,
    );

    final backgroundColor = isHighlighted
        ? const Color(0xFFF1F5F9)
        : (item.isSelected ? const Color(0xFFF8FAFC) : Colors.transparent);

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border(
            left: BorderSide(
              color: isHighlighted
                  ? const Color(0xFF00B074)
                  : Colors.transparent,
              width: 3.5,
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(
              item.isSelected
                  ? Icons.check_circle_rounded
                  : Icons.restaurant_outlined,
              size: 17,
              color: item.isSelected
                  ? const Color(0xFF00B074)
                  : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(children: spans),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            if (isSeasoning(item.name, item.category))
              Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: const Color(0xFFFDE68A),
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  'Bumbu',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            if (item.isSelected)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFA7F3D0),
                    width: 0.8,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check,
                      size: 11,
                      color: Color(0xFF065F46),
                    ),
                    SizedBox(width: 2),
                    Text(
                      'Dipilih',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF065F46),
                      ),
                    ),
                  ],
                ),
              )
            else
              const Icon(
                Icons.add_circle_outline_rounded,
                size: 16,
                color: Color(0xFFCBD5E1),
              ),
          ],
        ),
      ),
    );
  }
}
