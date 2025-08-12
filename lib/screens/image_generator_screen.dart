import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class StabilityImageGenerator extends StatefulWidget {
  const StabilityImageGenerator({super.key});

  @override
  State<StabilityImageGenerator> createState() =>
      _StabilityImageGeneratorState();
}

class _StabilityImageGeneratorState extends State<StabilityImageGenerator> {
  final TextEditingController _promptController = TextEditingController();
  bool _isLoading = false;
  String? _generatedImagePath;
  String? _stabilityKey;

  @override
  void initState() {
    super.initState();
    _stabilityKey = dotenv.env['STABILITY_API_KEY'];

    if (_stabilityKey == null || _stabilityKey!.isEmpty) {
      _showSnackBar("Stability API token is missing in .env", Colors.red);
    }
  }

  Future<void> _generateImage() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      _showSnackBar("Please enter a prompt", Colors.orange);
      return;
    }

    if (_stabilityKey == null || _stabilityKey!.isEmpty) {
      _showSnackBar("Missing STABILITY_API_KEY in .env", Colors.red);
      return;
    }

    setState(() {
      _isLoading = true;
      _generatedImagePath = null;
    });

    try {
      final path = await _generateImageWithStability(prompt);
      if (path != null) {
        setState(() => _generatedImagePath = path);
        _showSnackBar("Image generated successfully!", Colors.green);
      } else {
        _showSnackBar("Failed to generate image.", Colors.red);
      }
    } catch (e) {
      _showSnackBar("Error: $e", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Updated for Stability AI SD3 endpoint (multipart/form-data)
  Future<String?> _generateImageWithStability(String prompt) async {
    const stabilityApiUrl =
        "https://api.stability.ai/v2beta/stable-image/generate/sd3";

    final request = http.MultipartRequest('POST', Uri.parse(stabilityApiUrl))
      ..headers['Authorization'] = "Bearer $_stabilityKey"
      ..headers['Accept'] = "application/json"
      ..fields['prompt'] = prompt
      ..fields['aspect_ratio'] = "1:1"
      ..fields['output_format'] = "png"
      ..fields['cfg_scale'] = "7"
      ..fields['seed'] = "0";

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final imageBase64 = data["image"];
      final imageBytes = base64Decode(imageBase64);

      final tempDir = await getTemporaryDirectory();
      final filePath = "${tempDir.path}/stability_generated.png";
      await File(filePath).writeAsBytes(imageBytes);
      return filePath;
    } else {
      throw Exception(
          "Stability API Error ${response.statusCode}: ${response.body}");
    }
  }

  Future<void> _saveImage() async {
    if (_generatedImagePath == null) {
      _showSnackBar("No image to save", Colors.orange);
      return;
    }

    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        await Gal.requestAccess(toAlbum: true);
      }
      final bytes = await File(_generatedImagePath!).readAsBytes();
      await Gal.putImageBytes(bytes,
          name: "stability_ai_${DateTime.now().millisecondsSinceEpoch}.png");
      _showSnackBar("Image saved to gallery!", Colors.green);
    } catch (e) {
      _showSnackBar("Error saving image: $e", Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Stability AI (SD3) Image Generator")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _promptController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Enter prompt"),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _generateImage,
              child: _isLoading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : const Text("Generate Image"),
            ),
            const SizedBox(height: 16),
            if (_generatedImagePath != null) ...[
              Image.file(File(_generatedImagePath!)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _saveImage,
                icon: const Icon(Icons.download),
                label: const Text("Save to Gallery"),
              )
            ]
          ],
        ),
      ),
    );
  }
}
