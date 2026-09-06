import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';

import 'pdf_service.dart';

void main() => runApp(const ImagePdfApp());

class ImagePdfApp extends StatelessWidget {
  const ImagePdfApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Фото в PDF',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff3858d6)),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xfff5f6fb),
        ),
        home: const ImageListPage(),
      );
}

class ImageListPage extends StatefulWidget {
  const ImageListPage({super.key});
  @override
  State<ImageListPage> createState() => _ImageListPageState();
}

class _ImageListPageState extends State<ImageListPage> {
  final _picker = ImagePicker();
  final _images = <XFile>[];
  bool _busy = false;
  int _nextId = 0;
  final _ids = <int>[];

  @override
  void initState() {
    super.initState();
    _restoreSelection();
  }

  Future<void> _restoreSelection() async {
    try {
      final lost = await _picker.retrieveLostData();
      if (!mounted) return;
      if (lost.files != null) _append(lost.files!);
      if (lost.exception != null) {
        _message('Не удалось восстановить выбор фотографий.');
      }
    } catch (_) {
      if (mounted) _message('Не удалось восстановить предыдущий выбор.');
    }
  }

  void _append(List<XFile> files) {
    // Limit page count to keep memory usage manageable on mobile devices.
    final accepted = files.take(50 - _images.length).toList();
    setState(() {
      _images.addAll(accepted);
      _ids.addAll(accepted.map((_) => _nextId++));
    });
    if (accepted.length != files.length) {
      _message('В один PDF можно добавить до 50 изображений.');
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final files = await _picker.pickMultiImage(
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 90,
      );
      if (mounted) _append(files);
    } catch (_) {
      if (mounted) {
        _message('Не удалось открыть изображения. Попробуйте ещё раз.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final bytes =
          await createPdf(_images.map((image) => image.path).toList());
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => DocumentPage(bytes: bytes),
      ));
    } catch (_) {
      if (mounted) {
        _message(
            'Не удалось создать PDF. Проверьте изображения или уменьшите их количество.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Фото в PDF')),
        body: SafeArea(
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ваши фотографии.\nОдин документ.',
                        style: TextStyle(
                            fontSize: 30, fontWeight: FontWeight.w700)),
                    SizedBox(height: 12),
                    Text(
                        'Выберите изображения, расставьте по порядку и сохраните PDF. Всё происходит на устройстве.'),
                  ]),
            ),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: _images.isEmpty
                  ? const Center(
                      child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.photo_library_outlined,
                            size: 72, color: Color(0xff3858d6)),
                        SizedBox(height: 16),
                        Text('Добавьте первые изображения',
                            style: TextStyle(fontSize: 18)),
                        SizedBox(height: 8),
                        Text('Каждая картинка станет отдельной страницей A4.',
                            textAlign: TextAlign.center),
                      ]),
                    ))
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _images.length,
                      onReorder: (oldIndex, newIndex) {
                        if (_busy) return;
                        setState(() {
                          if (newIndex > oldIndex) newIndex--;
                          _images.insert(newIndex, _images.removeAt(oldIndex));
                          _ids.insert(newIndex, _ids.removeAt(oldIndex));
                        });
                      },
                      itemBuilder: (context, index) => Card(
                        key: ValueKey(_ids[index]),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(File(_images[index].path),
                                width: 56,
                                height: 64,
                                cacheWidth: 160,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.broken_image_outlined)),
                          ),
                          title: Text('Страница ${index + 1}'),
                          subtitle: Text(_images[index].name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing:
                              Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'Удалить страницу ${index + 1}',
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                        _images.removeAt(index);
                                        _ids.removeAt(index);
                                      }),
                              icon: const Icon(Icons.close),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              enabled: !_busy,
                              child: const Tooltip(
                                  message: 'Перетащите для изменения порядка',
                                  child: Icon(Icons.drag_handle)),
                            ),
                          ]),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy || _images.length >= 50 ? null : _pick,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Добавить изображения'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _busy || _images.isEmpty ? null : _create,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: Text(_images.isEmpty
                          ? 'Создать PDF'
                          : 'Создать PDF · ${_images.length} стр.'),
                    ),
                  ]),
            ),
          ]),
        ),
      );
}

class DocumentPage extends StatefulWidget {
  const DocumentPage({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  State<DocumentPage> createState() => _DocumentPageState();
}

class _DocumentPageState extends State<DocumentPage> {
  static const _channel = MethodChannel('image_to_pdf/save');
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await _channel.invokeMethod<bool>('savePdf', {
        'bytes': widget.bytes,
        'name': 'photos-${DateTime.now().millisecondsSinceEpoch}.pdf',
      });
      if (mounted && saved == true) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('PDF сохранён')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Не удалось сохранить PDF. Попробуйте выбрать другую папку.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ваш PDF готов')),
        body: PdfPreview(
          build: (_) async => widget.bytes,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          allowPrinting: false,
          pdfFileName: 'photos.pdf',
        ),
        bottomNavigationBar: SafeArea(
            child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_alt),
            label: Text(_saving ? 'Сохранение…' : 'Сохранить PDF'),
          ),
        )),
      );
}
