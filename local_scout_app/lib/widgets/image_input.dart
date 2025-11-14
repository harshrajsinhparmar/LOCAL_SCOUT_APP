import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ImageInput extends StatefulWidget {
  final Function(XFile pickedImage) onSelectImage;
  const ImageInput({super.key, required this.onSelectImage});

  @override
  State<ImageInput> createState() => _ImageInputState();
}

class _ImageInputState extends State<ImageInput> {
  XFile? _imageFile;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final imageFile = await picker.pickImage(
      source: source,
      maxWidth: 600,
    );
    if (imageFile == null) return;

    setState(() {
      _imageFile = imageFile;
    });
    widget.onSelectImage(imageFile);
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Photo Library'),
              onTap: () {
                _pickImage(ImageSource.gallery);
                Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                _pickImage(ImageSource.camera);
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget imageContent =
        const Text('No Image Taken', textAlign: TextAlign.center);

    if (_imageFile != null) {
      if (kIsWeb) {
        imageContent = Image.network(_imageFile!.path,
            fit: BoxFit.cover, width: double.infinity);
      } else {
        imageContent = Image.file(File(_imageFile!.path),
            fit: BoxFit.cover, width: double.infinity);
      }
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 150,
          decoration:
              BoxDecoration(border: Border.all(width: 1, color: Colors.grey)),
          alignment: Alignment.center,
          child: imageContent,
        ),
        TextButton.icon(
          icon: const Icon(Icons.camera),
          label: const Text('Add Picture'),
          onPressed: _showImageSourceDialog,
        ),
      ],
    );
  }
}