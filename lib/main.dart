import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

// Variabel global untuk menyimpan daftar kamera
List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } on CameraException catch (e) {
    debugPrint('Error in fetching the cameras: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tugas Kamera Flutter',
      theme: ThemeData.dark(),
      home: const CameraApp(),
    );
  }
}

class CameraApp extends StatefulWidget {
  const CameraApp({super.key});

  @override
  State<CameraApp> createState() => _CameraAppState();
}

class _CameraAppState extends State<CameraApp> with WidgetsBindingObserver {
  CameraController? controller;
  bool _isCameraInitialized = false;
  int _selectedCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Langsung minta izin saat aplikasi dibuka
    _requestPermission();
  }

  @override
  void dispose() {
    controller?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = controller;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      onNewCameraSelected(cameras[_selectedCameraIndex]);
    }
  }

  Future<void> _requestPermission() async {
    // Meminta izin kamera dan mikrofon sekaligus
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();

    if (statuses[Permission.camera]!.isGranted &&
        statuses[Permission.microphone]!.isGranted) {
      // Jika izin diberikan, inisialisasi kamera
      if (cameras.isNotEmpty) {
        onNewCameraSelected(cameras[_selectedCameraIndex]);
      }
    } else {
      // Tampilkan pesan jika user menolak izin
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin kamera & mikrofon diperlukan!')),
        );
      }
    }
  }

  void onNewCameraSelected(CameraDescription cameraDescription) async {
    if (controller != null) {
      await controller!.dispose();
    }

    final CameraController newController = CameraController(
      cameraDescription,
      ResolutionPreset.medium,
      enableAudio: true,
    );

    controller = newController;

    try {
      await newController.initialize();
    } on CameraException catch (e) {
      debugPrint('Error initializing camera: $e');
    }

    if (mounted) {
      setState(() {
        _isCameraInitialized = controller!.value.isInitialized;
      });
    }
  }

  void _switchCamera() {
    if (cameras.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hanya ditemukan 1 kamera di perangkat ini.')),
      );
      return;
    }

    // Ganti index kamera (toggle antara 0 dan 1)
    setState(() {
      _selectedCameraIndex = (_selectedCameraIndex == 0) ? 1 : 0;
    });

    onNewCameraSelected(cameras[_selectedCameraIndex]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // FITUR 1: Camera Preview
            Container(
              color: Colors.black,
              child: Center(
                child: _isCameraInitialized && controller != null
                    ? CameraPreview(controller!)
                    : const Text(
                        "Memuat Kamera...",
                        style: TextStyle(color: Colors.white),
                      ),
              ),
            ),
            // FITUR 2: Tombol Switch Camera
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 30.0),
                child: ElevatedButton.icon(
                  onPressed: _isCameraInitialized ? _switchCamera : null,
                  icon: const Icon(Icons.cameraswitch_rounded),
                  label: const Text("Switch Camera"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}