import 'package:flutter/material.dart';
import 'package:praktikum_mobile_1/modules/modul_3/ui/icon_container_widget.dart';

class Praktikum3 extends StatelessWidget {
  const Praktikum3({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alignment',
      home: Scaffold(
        appBar: AppBar(title: Text('Alignment')),
        body: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KotakBiruJempolKecil(),
              SizedBox(width: 20), // jarak antar kotak
              KotakBiruJempol(),
              SizedBox(width: 20),
              KotakBiruJempolKecil(),
            ],
          ),
        ),
      ),
    );
  }
}

class KotakBiruJempol extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.blue,
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.thumb_up, color: Colors.white, size: 40),
    );
  }
}

class KotakBiruJempolKecil extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 75,
      height: 75,
      decoration: BoxDecoration(
        color: Colors.blue,
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.thumb_up, color: Colors.white, size: 40),
    );
  }
}
