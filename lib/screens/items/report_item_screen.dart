import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/item.dart';
import '../../providers/auth_provider.dart';
import '../../services/item_service.dart';
import '../../services/location_service.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';

class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({super.key});

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  late final TextEditingController _dateController;
  final _picker = ImagePicker();
  final _locationService = LocationService();
  final _itemService = ItemService();

  ItemType _type = ItemType.lost;
  String _category = kItemCategories.first;
  DateTime _date = DateTime.now();
  XFile? _photo;
  Uint8List? _photoBytes;
  LocationResult? _coordinates;
  bool _locating = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(text: _formatDate(_date));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(
          source: source, imageQuality: 70, maxWidth: 1024);
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = photo;
        _photoBytes = bytes;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not read that photo. Try another image.')),
        );
      }
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _pickPhoto(source);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final result = await _locationService.getCurrentLocationWithAddress();
      if (!mounted) return;
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Enable location and grant permission, then try again.')),
        );
        return;
      }
      setState(() {
        _coordinates = result;
        _locationController.text = result.address;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not get your location. Enter it manually.')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a clear photo of the item.')),
      );
      return;
    }

    final auth = context.read<AppAuthProvider>();
    final user = auth.appUser;
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await _itemService.createItem(
        LostFoundItem(
          id: '',
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _category,
          type: _type,
          locationText: _locationController.text.trim(),
          latitude: _coordinates?.latitude,
          longitude: _coordinates?.longitude,
          postedBy: user.uid,
          postedByName: user.name,
          itemDate: _date,
        ),
        photoFile: _photo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Submitted for admin review.')),
      );
      Navigator.of(context).pop();
    } on FirebaseException catch (error) {
      debugPrint('Report submit failed: [${error.code}] ${error.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_reportErrorMessage(error))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit the item: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Text('What happened?',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<ItemType>(
              segments: const [
                ButtonSegment(
                    value: ItemType.lost,
                    label: Text('Lost'),
                    icon: Icon(Icons.search)),
                ButtonSegment(
                    value: ItemType.found,
                    label: Text('Found'),
                    icon: Icon(Icons.inventory_2)),
              ],
              selected: {_type},
              onSelectionChanged: (value) =>
                  setState(() => _type = value.first),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _choosePhotoSource,
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _photoBytes == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined, size: 38),
                            SizedBox(height: 10),
                            Text('Add item photo'),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.memory(_photoBytes!, fit: BoxFit.cover),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(height: 8),
            Text('Item details',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Item name'),
              validator: (value) => validateRequired(value, 'Item name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (value) => validateRequired(value, 'Description'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: kItemCategories
                  .map((category) =>
                      DropdownMenuItem(value: category, child: Text(category)))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _category = value ?? kItemCategories.first),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 8),
            Text('Where & when',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              readOnly: true,
              onTap: _chooseDate,
              decoration: InputDecoration(
                labelText: 'Date',
                prefixIcon: const Icon(Icons.calendar_today_outlined),
                hintText: _formatDate(_date),
              ),
              controller: _dateController,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: 'Location',
                prefixIcon: const Icon(Icons.location_on_outlined),
                suffixIcon: IconButton(
                  tooltip: 'Use current location',
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ),
              validator: (value) => validateRequired(value, 'Location'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit for review'),
            ),
          ],
        ),
      ),
    );
  }
}

String _reportErrorMessage(FirebaseException error) {
  switch (error.code) {
    case 'permission-denied':
      return 'Your account profile is not ready. Sign out and sign in again.';
    case 'unauthorized':
      return 'Storage is not configured for this Firebase project.';
    case 'canceled':
      final detail = error.message;
      if (detail == null || detail.isEmpty) {
        return 'Photo upload was canceled.';
      }
      return 'Photo upload was canceled: $detail';
    default:
      return error.message ?? 'Could not submit the item. Please try again.';
  }
}

String _formatDate(DateTime value) {
  return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
