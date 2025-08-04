import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:convert';

class FlowerDetectionPage extends StatefulWidget {
  const FlowerDetectionPage({super.key});

  @override
  State<FlowerDetectionPage> createState() => _FlowerDetectionPageState();
}

class _FlowerDetectionPageState extends State<FlowerDetectionPage> {
  File? _image;
  String _prediction = '';
  String _flowerName = '';
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  // List of common flower types for better matching
  final List<String> flowerTypes = [
    'rose', 'tulip', 'daisy', 'sunflower', 'lily', 'orchid',
    'chrysanthemum', 'dahlia', 'marigold', 'hibiscus', 'jasmine',
    'lotus', 'iris', 'daffodil', 'peony'
  ];

  Future<void> _getImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _prediction = '';
        });
        _predictFlower();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _predictFlower() async {
    if (_image == null) return;

    setState(() {
      _isLoading = true;
      _flowerName = '';
    });

    try {
      const apiKey = 'AIzaSyCPuFJeb9QsG2pbte67t5asRD62TMO904o';  // Replace with your API key
      final url = Uri.parse(
          'https://vision.googleapis.com/v1/images:annotate?key=$apiKey');

      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        url,
        body: jsonEncode({
          'requests': [
            {
              'image': {'content': base64Image},
              'features': [
                {'type': 'LABEL_DETECTION', 'maxResults': 10},
                {'type': 'WEB_DETECTION', 'maxResults': 10},
              ],
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final labels = data['responses'][0]['labelAnnotations'];
        final webDetection = data['responses'][0]['webDetection'];

        // Process labels to find flower-related descriptions
        final flowerLabels = labels.where((label) =>
            label['description'].toString().toLowerCase().contains('flower') ||
            flowerTypes.any((type) => label['description']
                .toString()
                .toLowerCase()
                .contains(type))).toList();

        // Find the most specific flower name
        String? specificFlowerName;
        for (var label in flowerLabels) {
          String description = label['description'].toString().toLowerCase();
          for (var flowerType in flowerTypes) {
            if (description.contains(flowerType)) {
              specificFlowerName = label['description'];
              break;
            }
          }
          if (specificFlowerName != null) break;
        }

        // Additional web detection for better accuracy
        if (webDetection != null && webDetection['bestGuessLabels'] != null) {
          final webLabels = webDetection['bestGuessLabels'];
          if (webLabels.isNotEmpty) {
            String webGuess = webLabels[0]['label'];
            if (flowerTypes.any((type) => 
                webGuess.toLowerCase().contains(type))) {
              specificFlowerName = webGuess;
            }
          }
        }

        setState(() {
          if (specificFlowerName != null) {
            _flowerName = specificFlowerName;
            _prediction = flowerLabels
                .map((label) =>
                    '${label['description']} (${(label['score'] * 100).toStringAsFixed(1)}%)')
                .join('\n');
          } else {
            _flowerName = 'Unknown Flower';
            _prediction = 'No specific flower type detected';
          }
        });
      } else {
        setState(() {
          _flowerName = 'Error';
          _prediction = 'Unable to predict';
        });
      }
    } catch (e) {
      setState(() {
        _flowerName = 'Error';
        _prediction = 'Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detect Flower'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_image != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _image!,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _getImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Take Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _getImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Upload Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isLoading)
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                  ),
                if (_flowerName.isNotEmpty) ...[
                  Card(
                    elevation: 4,
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Text(
                            'Detected Flower:',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _flowerName,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_prediction.isNotEmpty) ...[
                    const Text(
                      'Additional Details:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _prediction,
                      style: const TextStyle(fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
} 