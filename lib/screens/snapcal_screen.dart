import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logit/theme/theme.dart';

class SnapCalScreen extends StatefulWidget {
  const SnapCalScreen({super.key});

  @override
  State<SnapCalScreen> createState() => _SnapCalScreenState();
}

class _SnapCalScreenState extends State<SnapCalScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  static const String _snapCalUrl = 'https://snap-cal-gamma.vercel.app/';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
        ),
      )
      ..loadRequest(Uri.parse(_snapCalUrl));

    _setupFilePicker();
  }

  /// Wires up the native camera/gallery picker for <input type="file">
  /// elements inside the WebView. Without this, tapping "Take Photo" or
  /// "Choose from Gallery" inside an embedded WebView does nothing on
  /// Android — this is a known webview_flutter limitation, not a SnapCal
  /// bug. iOS's WKWebView handles file inputs natively, so no extra
  /// wiring is needed there.
  void _setupFilePicker() {
    if (Platform.isAndroid) {
      final androidController = _controller.platform as AndroidWebViewController;
      androidController.setOnShowFileSelector(_androidFilePicker);
    }
  }

  Future<List<String>> _androidFilePicker(FileSelectorParams params) async {
    try {
      final picker = ImagePicker();

      // If the web page's input requested the camera directly
      // (capture="environment"/"user"), open the camera.
      final wantsCamera = params.acceptTypes.any((t) => t.contains('image'))
          && params.mode == FileSelectorMode.open
          && params.isCaptureEnabled;

      final XFile? picked = wantsCamera
          ? await picker.pickImage(source: ImageSource.camera)
          : await picker.pickImage(source: ImageSource.gallery);

      if (picked == null) return [];
      return [Uri.file(picked.path).toString()];
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'SnapCal',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            Container(
              color: kBg,
              child: const Center(
                child: CircularProgressIndicator(color: kPurple),
              ),
            ),
        ],
      ),
    );
  }
}