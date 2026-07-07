import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:car_shop/core/constants/api_constants.dart';

class PlacesAutocompleteField extends StatefulWidget {
  final String label;
  final String? hint;
  final Function(double lat, double lng, String address) onPlaceSelected;

  const PlacesAutocompleteField({
    super.key,
    required this.label,
    this.hint,
    required this.onPlaceSelected,
  });

  @override
  State<PlacesAutocompleteField> createState() => _PlacesAutocompleteFieldState();
}

class _PlacesAutocompleteFieldState extends State<PlacesAutocompleteField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;
  List<Prediction> _predictions = [];
  bool _isLoading = false;
  OverlayEntry? _overlayEntry;
  final _layerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus && _controller.text.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    _removeOverlay();
    _overlayEntry = _createOverlayEntry();
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  OverlayEntry _createOverlayEntry() {
    return OverlayEntry(
      builder: (context) => Positioned(
        width: 300,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 56),
          child: _PredictionsDropdown(
            predictions: _predictions,
            isLoading: _isLoading,
            onSelect: (prediction) {
              _fetchPlaceDetails(prediction.placeId);
            },
            onTapOutside: _removeOverlay,
          ),
        ),
      ),
    );
  }

  Future<void> _fetchPredictions(String input) async {
    if (input.isEmpty) {
      setState(() {
        _predictions = [];
        _removeOverlay();
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=$input'
        '&key=${ApiConstants.googlePlacesApiKey}'
        '&language=en'
        '&components=country:iq',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final predictions = (data['predictions'] as List)
              .map((p) => Prediction.fromJson(p))
              .toList();
          setState(() => _predictions = predictions);
          if (_focusNode.hasFocus) {
            _showOverlay();
          }
        } else if (data['status'] == 'ZERO_RESULTS') {
          setState(() => _predictions = []);
          _removeOverlay();
        }
      }
    } catch (e) {
      debugPrint('Error fetching predictions: $e');
      _removeOverlay();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchPlaceDetails(String placeId) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId'
        '&key=${ApiConstants.googlePlacesApiKey}'
        '&fields=geometry,formatted_address',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final result = data['result'];
          final location = result['geometry']['location'];
          final lat = location['lat'] as double;
          final lng = location['lng'] as double;
          final address = result['formatted_address'] as String;

          widget.onPlaceSelected(lat, lng, address);
          _controller.text = address;
          _removeOverlay();
        }
      }
    } catch (e) {
      debugPrint('Error fetching place details: $e');
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchPredictions(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CompositedTransformTarget(
      link: _layerLink,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.location_on_outlined),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    setState(() => _predictions = []);
                    _removeOverlay();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.colorScheme.outline,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.colorScheme.primary,
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }
}

class Prediction {
  final String placeId;
  final String description;
  final String? structuredFormatting;

  Prediction({
    required this.placeId,
    required this.description,
    this.structuredFormatting,
  });

  factory Prediction.fromJson(Map<String, dynamic> json) {
    return Prediction(
      placeId: json['place_id'] as String,
      description: json['description'] as String,
      structuredFormatting: json['structured_formatting']?.toString(),
    );
  }
}

class _PredictionsDropdown extends StatelessWidget {
  final List<Prediction> predictions;
  final bool isLoading;
  final Function(Prediction) onSelect;
  final VoidCallback onTapOutside;

  const _PredictionsDropdown({
    required this.predictions,
    required this.isLoading,
    required this.onSelect,
    required this.onTapOutside,
  });

  @override
  Widget build(BuildContext context) {
    if (predictions.isEmpty && !isLoading) return const SizedBox.shrink();

    return GestureDetector(
      onTap: onTapOutside,
      behavior: HitTestBehavior.translucent,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 250),
          child: SizedBox(
            width: 300,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: isLoading ? 1 : predictions.length,
              itemBuilder: (context, index) {
                if (isLoading) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return ListTile(
                  title: Text(predictions[index].description),
                  leading: const Icon(Icons.location_on_outlined, size: 20),
                  onTap: () => onSelect(predictions[index]),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
