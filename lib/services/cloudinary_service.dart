import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/constants.dart';

class CloudinaryService {
  // Upload image to Cloudinary
  // Returns the secure URL of the uploaded image
  Future<String?> uploadImage(File imageFile) async {
    try {
      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
      );

      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
        ..fields['folder'] = 'cleanupconnect/events'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();

      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final jsonData = json.decode(responseBody);
        return jsonData['secure_url'] as String?;
      } else {
        final errorBody = await response.stream.bytesToString();
        throw Exception('Cloudinary upload failed: $errorBody');
      }
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }

  // Upload profile photo
  Future<String?> uploadProfilePhoto(File imageFile, String userId) async {
    try {
      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
      );

      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
        ..fields['folder'] = 'cleanupconnect/profiles'
        ..fields['public_id'] = 'profile_$userId'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();

      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final jsonData = json.decode(responseBody);
        return jsonData['secure_url'] as String?;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to upload profile photo: $e');
    }
  }
}