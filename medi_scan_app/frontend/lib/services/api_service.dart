import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "ENTER_BACKEND_LINK";

  static Future<String> uploadImage(File imageFile) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/predict'),
    );

    request.files.add(
      await http.MultipartFile.fromPath('image', imageFile.path),
    );

    var response = await request.send();

    if (response.statusCode == 200) {
      return await response.stream.bytesToString();
    } else {
      throw Exception("Prediction failed");
    }
  }
}
