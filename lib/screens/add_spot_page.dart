import 'dart:math' as math;

import 'dart:typed_data';
import '../widgets/top_bar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../services/storage_service.dart';
import '../widgets/spot_ui.dart';

class AddSpotPage extends StatefulWidget {
  const AddSpotPage({super.key});

  @override
  State<AddSpotPage> createState() => _AddSpotPageState();
}

class _AddSpotPageState extends State<AddSpotPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _isoController = TextEditingController();
  final _shutterController = TextEditingController();
  final _apertureController = TextEditingController();
  final _bestTimeController = TextEditingController();

  static const List<String> _categories = [
    'Alam',
    'Pantai',
    'Arsitektur',
    'Perkotaan',
    'Bangunan Bersejarah',
    'Lainnya',
  ];

  String? _selectedCategory;

  final ImagePicker _picker = ImagePicker();
  final StorageService _storageService = StorageService();

  final List<XFile> _selectedImages = [];
  final List<Uint8List> _imageBytes = [];

  bool _isLoading = false;

  Future<void> _pickImages() async {
    try {
      final images = await _picker.pickMultiImage(imageQuality: 80);

      if (images.isEmpty) return;

      final newImageBytes = <Uint8List>[];

      for (final image in images) {
        final bytes = await image.readAsBytes();
        newImageBytes.add(bytes);
      }

      if (!mounted) return;

      setState(() {
        _selectedImages.addAll(images);
        _imageBytes.addAll(newImageBytes);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
      _imageBytes.removeAt(index);
    });
  }

  Future<void> _saveSpot() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih kategori spot.')),
      );
      return;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu foto lokasi.')),
      );
      return;
    }

    final latitude = double.tryParse(
      _latitudeController.text.trim().replaceAll(',', '.'),
    );

    final longitude = double.tryParse(
      _longitudeController.text.trim().replaceAll(',', '.'),
    );

    if (latitude == null || latitude < -90 || latitude > 90) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Latitude harus berupa angka antara -90 dan 90.'),
        ),
      );
      return;
    }

    if (longitude == null || longitude < -180 || longitude > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Longitude harus berupa angka antara -180 dan 180.'),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final spotProvider = context.read<SpotProvider>();
    final user = authProvider.user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final spotId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      final imageUrls = await _storageService.uploadMultipleImages(
        imageFiles: _selectedImages,
        spotId: spotId,
      );

      final spot = SpotModel(
        id: spotId,
        userId: user.uid,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        address: _addressController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        imageUrls: imageUrls,
        iso: _isoController.text.trim().isEmpty
            ? null
            : _isoController.text.trim(),
        shutterSpeed: _shutterController.text.trim().isEmpty
            ? null
            : _shutterController.text.trim(),
        aperture: _apertureController.text.trim().isEmpty
            ? null
            : _apertureController.text.trim(),
        bestTime: _bestTimeController.text.trim().isEmpty
            ? null
            : _bestTimeController.text.trim(),
        status: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await spotProvider.addSpot(spot);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Spot berhasil dikirim untuk ditinjau.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan spot: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  final MapController _mapController = MapController();
  int _resetCount = 0;

  static const _times = ['Pagi', 'Siang', 'Golden hour sore', 'Malam'];

  List<TextEditingController> get _controllers => [
    _titleController,
    _descriptionController,
    _addressController,
    _latitudeController,
    _longitudeController,
    _isoController,
    _shutterController,
    _apertureController,
    _bestTimeController,
  ];

  void _reset() {
    setState(() {
      for (final c in _controllers) {
        c.clear();
      }
      _selectedCategory = null;
      _selectedImages.clear();
      _imageBytes.clear();
      _resetCount++;
    });
  }

  LatLng? get _pin {
    final lat = double.tryParse(_latitudeController.text.replaceAll(',', '.'));
    final lng = double.tryParse(_longitudeController.text.replaceAll(',', '.'));
    if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
      return null;
    }
    return LatLng(lat, lng);
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (v) => v == null || v.trim().isEmpty ? '$label wajib diisi' : null
          : null,
    ),
  );

  Widget _card(String title, IconData icon, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: line, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: navy),
            const SizedBox(width: 10),
            Text(title, style: ts(17, FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );

  Widget _form() => Column(
    children: [
      _card('Upload Photo', Icons.image_outlined, [
        OutlinedButton.icon(
          onPressed: _isLoading ? null : _pickImages,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 90),
          ),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Click to browse'),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _imageBytes.length; i++)
              InputChip(
                avatar: CircleAvatar(
                  backgroundImage: MemoryImage(_imageBytes[i]),
                ),
                label: Text('Foto ${i + 1}'),
                onDeleted: _isLoading ? null : () => _removeImage(i),
              ),
          ],
        ),
      ]),
      _card('Spot Information', Icons.description_outlined, [
        _field('Nama Spot', _titleController),
        _field('Deskripsi', _descriptionController, maxLines: 3),
        KeyedSubtree(
          key: ValueKey(_resetCount),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  for (final c in _categories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _selectedCategory = v),
                validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Best Time'),
                items: [
                  for (final t in _times)
                    DropdownMenuItem(value: t, child: Text(t)),
                ],
                onChanged: (v) => _bestTimeController.text = v ?? '',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _field('ISO', _isoController, required: false),
        _field('Shutter Speed', _shutterController, required: false),
        _field('Aperture', _apertureController, required: false),
      ]),
    ],
  );

  Widget _location() => _card('Location', Icons.location_on_outlined, [
    Text('Ketuk peta untuk menaruh pin.', style: ts(12)),
    const SizedBox(height: 10),
    SizedBox(
      height: 300,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: const LatLng(-6.2, 106.8167),
            initialZoom: 11,
            onTap: (_, point) => setState(() {
              _latitudeController.text = point.latitude.toStringAsFixed(6);
              _longitudeController.text = point.longitude.toStringAsFixed(6);
            }),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.spothunt',
            ),
            if (_pin != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _pin!,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on,
                      size: 44,
                      color: Color(0xFF17C995),
                    ),
                  ),
                ],
              ),
            const SimpleAttributionWidget(
              source: Text('OpenStreetMap contributors'),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 12),
    _field('Alamat', _addressController),
    _field('Latitude', _latitudeController),
    _field('Longitude', _longitudeController),
  ]);

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      backgroundColor: pageBg,
      appBar: const TopBar(),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          vertical: 16,
          horizontal: math.max(
            16,
            (MediaQuery.sizeOf(context).width - 1400) / 2,
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _form()),
                    const SizedBox(width: 14),
                    Expanded(child: _location()),
                  ],
                )
              else ...[
                _form(),
                _location(),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _reset,
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveSpot,
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Submit Spot'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
