import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/spot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/spot_provider.dart';
import '../services/storage_service.dart';
import '../widgets/spot_ui.dart' show spotProvider;

class EditSpotPage extends StatefulWidget {
  final SpotModel spot;

  const EditSpotPage({super.key, required this.spot});

  @override
  State<EditSpotPage> createState() => _EditSpotPageState();
}

class _EditSpotPageState extends State<EditSpotPage> {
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

  static const Color primaryColor = Color(0xFF263746);

  String? _selectedCategory;

  final ImagePicker _picker = ImagePicker();
  final StorageService _storageService = StorageService();

  late List<String> _existingImages;

  final List<XFile> _newImages = [];
  final List<Uint8List> _newImageBytes = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    final spot = widget.spot;

    _titleController.text = spot.title;
    _descriptionController.text = spot.description;
    _addressController.text = spot.address;
    _latitudeController.text = spot.latitude.toString();
    _longitudeController.text = spot.longitude.toString();
    _isoController.text = spot.iso ?? '';
    _shutterController.text = spot.shutterSpeed ?? '';
    _apertureController.text = spot.aperture ?? '';
    _bestTimeController.text = spot.bestTime ?? '';

    _selectedCategory = spot.category;
    _existingImages = List<String>.from(spot.imageUrls);
  }

  Future<void> _pickImages() async {
    try {
      final images = await _picker.pickMultiImage(imageQuality: 80);

      if (images.isEmpty) return;

      final bytesList = <Uint8List>[];

      for (final image in images) {
        bytesList.add(await image.readAsBytes());
      }

      if (!mounted) return;

      setState(() {
        _newImages.addAll(images);
        _newImageBytes.addAll(bytesList);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
    }
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImages.removeAt(index);
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
      _newImageBytes.removeAt(index);
    });
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih kategori spot.')),
      );
      return;
    }

    if (_existingImages.isEmpty && _newImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Spot harus memiliki minimal satu foto.')),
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

    final user = context.read<AuthProvider>().user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    if (user.uid != widget.spot.userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu tidak memiliki izin untuk mengedit spot ini.'),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final spotProvider = context.read<SpotProvider>();

    setState(() {
      _isLoading = true;
    });

    bool deleteFailed = false;

    try {
      final uploadedImages = await _storageService.uploadMultipleImages(
        imageFiles: _newImages,
        spotId: widget.spot.id,
      );

      final updatedImageUrls = [..._existingImages, ...uploadedImages];

      final updatedSpot = SpotModel(
        id: widget.spot.id,
        userId: widget.spot.userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        address: _addressController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        imageUrls: updatedImageUrls,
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
        createdAt: widget.spot.createdAt,
        updatedAt: DateTime.now(),
      );

      await spotProvider.updateSpot(updatedSpot);

      final removedImages = widget.spot.imageUrls
          .where((url) => !_existingImages.contains(url))
          .toList();

      for (final imageUrl in removedImages) {
        try {
          await _storageService.deleteImage(imageUrl);
        } catch (_) {
          deleteFailed = true;
        }
      }

      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            deleteFailed
                ? 'Spot berhasil diperbarui, tetapi ada foto lama yang gagal dihapus dari penyimpanan.'
                : 'Spot berhasil diperbarui dan dikirim untuk ditinjau.',
          ),
        ),
      );

      navigator.pop(updatedSpot);
    } catch (e) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(content: Text('Gagal memperbarui spot: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label wajib diisi';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildImageItem({
    required Widget image,
    required VoidCallback onRemove,
  }) {
    return Stack(
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
        Positioned(
          right: 0,
          top: 0,
          child: IconButton(
            onPressed: _isLoading ? null : onRemove,
            icon: const Icon(Icons.cancel, color: Colors.red),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _isoController.dispose();
    _shutterController.dispose();
    _apertureController.dispose();
    _bestTimeController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Spot'),
        foregroundColor: primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi Lokasi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _buildField('Nama Spot', _titleController),
              _buildField('Deskripsi', _descriptionController, maxLines: 3),

              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  hint: const Text('Pilih kategori spot'),
                  items: _categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: _isLoading
                      ? null
                      : (value) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Kategori wajib dipilih';
                    }
                    return null;
                  },
                ),
              ),

              _buildField('Alamat', _addressController),
              _buildField(
                'Latitude',
                _latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              _buildField(
                'Longitude',
                _longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),

              const Divider(height: 32),

              const Text(
                'Parameter Kamera',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _buildField('ISO', _isoController, required: false),
              _buildField('Shutter Speed', _shutterController, required: false),
              _buildField('Aperture', _apertureController, required: false),
              _buildField(
                'Waktu Terbaik untuk Foto',
                _bestTimeController,
                required: false,
              ),

              const Divider(height: 32),

              const Text(
                'Dokumentasi Foto',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              const Text(
                'Foto lama',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),

              if (_existingImages.isEmpty)
                const Text('Belum ada foto lama yang dipertahankan.')
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(_existingImages.length, (index) {
                    return _buildImageItem(
                      image: Image(
                        image: spotProvider(_existingImages[index]),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 100,
                            height: 100,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined),
                          );
                        },
                      ),
                      onRemove: () => _removeExistingImage(index),
                    );
                  }),
                ),

              const SizedBox(height: 20),

              const Text(
                'Foto baru',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _isLoading ? null : _pickImages,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Tambah Foto dari Galeri'),
              ),

              const SizedBox(height: 12),

              if (_newImages.isNotEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(_newImages.length, (index) {
                    return _buildImageItem(
                      image: Image.memory(
                        _newImageBytes[index],
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                      onRemove: () => _removeNewImage(index),
                    );
                  }),
                ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Simpan Perubahan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
