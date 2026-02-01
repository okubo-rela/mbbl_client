import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/bubble_provider.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _images = [];
  final int _maxImages = 3;
  final int _maxTextLength = 100;
  final int _imageCharacterCost = 20;
  bool _isPosting = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  int get _currentCharacterCount {
    final textLength = _textController.text.length;
    final imageCost = _images.length * _imageCharacterCost;
    return textLength + imageCost;
  }

  bool get _canPost {
    final hasContent = _textController.text.trim().isNotEmpty || _images.isNotEmpty;
    final withinLimit = _currentCharacterCount <= _maxTextLength;
    return hasContent && withinLimit;
  }

  Future<void> _pickImageFromCamera() async {
    if (_images.length >= _maxImages) {
      _showMaxImagesError();
      return;
    }

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        setState(() {
          _images.add(image);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('カメラを開けませんでした: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    if (_images.length >= _maxImages) {
      _showMaxImagesError();
      return;
    }

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        setState(() {
          _images.add(image);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('フォトライブラリを開けませんでした: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showMaxImagesError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('最大$_maxImages枚まで添付できます'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  Future<void> _handlePost() async {
    if (!_canPost || _isPosting) return;

    setState(() {
      _isPosting = true;
    });

    try {
      // Get current location
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Convert images to base64 if needed
      List<String>? base64Images;
      if (_images.isNotEmpty) {
        base64Images = [];
        for (final image in _images) {
          final bytes = await File(image.path).readAsBytes();
          final base64 = base64Encode(bytes);
          base64Images.add(base64);
        }
      }

      if (!mounted) return;

      // Create bubble using provider
      final bubbleProvider = context.read<BubbleProvider>();
      await bubbleProvider.createBubble(
        body: _textController.text.trim(),
        breathType: 'Terra', // Default breath type
        latitude: position.latitude,
        longitude: position.longitude,
        base64Images: base64Images,
      );

      if (!mounted) return;

      // Show success message and close screen
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('投稿しました'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isPosting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('投稿に失敗しました: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
            ),
          ),
        ),
        leadingWidth: 80,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: ElevatedButton(
              onPressed: _canPost && !_isPosting ? _handlePost : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D9BF0),
                disabledBackgroundColor: const Color(0xFF1D9BF0).withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: _isPosting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Post',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profile image placeholder
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.grey[800],
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextField(
                                controller: _textController,
                                maxLines: null,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                ),
                                decoration: const InputDecoration(
                                  hintText: "What's happening?",
                                  hintStyle: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 17,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              if (_images.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _buildImageGrid(),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border(
                top: BorderSide(
                  color: Colors.grey[800]!,
                  width: 0.5,
                ),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.photo_library),
                        color: const Color(0xFF1D9BF0),
                        iconSize: 24,
                        onPressed: _pickImageFromGallery,
                      ),
                      IconButton(
                        icon: const Icon(Icons.camera_alt),
                        color: const Color(0xFF1D9BF0),
                        iconSize: 24,
                        onPressed: _pickImageFromCamera,
                      ),
                      const Spacer(),
                      Text(
                        '$_currentCharacterCount / $_maxTextLength',
                        style: TextStyle(
                          color: _currentCharacterCount > _maxTextLength
                              ? Colors.red
                              : Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageGrid() {
    if (_images.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (_images.length == 1) {
          return _buildImageItem(_images[0], 0, constraints.maxWidth, 200);
        } else if (_images.length == 2) {
          return Row(
            children: [
              Expanded(
                child: _buildImageItem(
                  _images[0],
                  0,
                  (constraints.maxWidth - 4) / 2,
                  200,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildImageItem(
                  _images[1],
                  1,
                  (constraints.maxWidth - 4) / 2,
                  200,
                ),
              ),
            ],
          );
        } else {
          return Column(
            children: [
              _buildImageItem(_images[0], 0, constraints.maxWidth, 150),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: _buildImageItem(
                      _images[1],
                      1,
                      (constraints.maxWidth - 4) / 2,
                      150,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildImageItem(
                      _images[2],
                      2,
                      (constraints.maxWidth - 4) / 2,
                      150,
                    ),
                  ),
                ],
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildImageItem(XFile image, int index, double width, double height) {
    return Stack(
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey[800],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(image.path),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => _removeImage(index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
