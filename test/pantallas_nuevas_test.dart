import 'dart:io';

import 'package:facturas_py/db/database_helper.dart';
import 'package:facturas_py/screens/bienvenida_screen.dart';
import 'package:facturas_py/screens/buscar_screen.dart';
import 'package:facturas_py/screens/categorias_screen.dart';
import 'package:facturas_py/screens/factura_form_screen.dart';
import 'package:facturas_py/models/factura.dart';
import 'package:facturas_py/utils/imagen_utils.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget app(Widget home) => MaterialApp(home: home);

void main() {
  late Directory tmp;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es', null);
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('pantallas_');
    DatabaseHelper.rutaDePrueba = '${tmp.path}/t.db';
    await DatabaseHelper.instance.cerrarParaTests();
  });

  tearDown(() async {
    await DatabaseHelper.instance.cerrarParaTests();
    await tmp.delete(recursive: true);
  });

  void telefonoAngosto(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('bienvenida: recorre las 4 páginas sin desbordes y termina', (tester) async {
    telefonoAngosto(tester);
    var termino = false;
    await tester.pumpWidget(app(BienvenidaScreen(alTerminar: () => termino = true)));
    await tester.pumpAndSettle();
    for (final titulo in ['Conectá Gemini', 'Tus datos', 'Algunos consejos']) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text(titulo), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(termino, isTrue);
    expect(await FlutterSecureStorage().read(key: 'bienvenida_vista'), '1');
  });

  testWidgets('categorías: lista, agregar y sin desbordes', (tester) async {
    telefonoAngosto(tester);
    await tester.pumpWidget(app(const CategoriasScreen()));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('Combustible'), findsOneWidget);
    await tester.tap(find.text('Nueva'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mascotas');
    await tester.tap(find.text('Guardar'));
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
    expect(find.text('Mascotas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('búsqueda: ayuda inicial sin desbordes', (tester) async {
    telefonoAngosto(tester);
    await tester.pumpWidget(app(const BuscarScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Busca en todas tus facturas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Factura fac(String numero, {String estado = EstadoFactura.revisada, String imagen = ''}) => Factura(
        fecha: '2026-11-20',
        rucEmisor: '80012345-6',
        razonSocial: 'Supermercado Stock',
        timbrado: '12345678',
        numeroFactura: numero,
        condicion: 'contado',
        gravada10: 110000,
        gravada5: 0,
        exenta: 0,
        iva10: 10000,
        iva5: 0,
        total: 110000,
        categoria: 'Alimentación',
        notas: '',
        imagenPath: imagen,
        creadoEn: '2026-11-20T10:00:00',
        estado: estado,
      );

  Future<void> esperarBase(WidgetTester tester) async {
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('formulario: avisa y no deja confirmar una factura repetida', (tester) async {
    telefonoAngosto(tester);
    final db = DatabaseHelper.instance;
    await tester.runAsync(() async {
      await db.insertFactura(fac('001-001-0000123'));
    });
    final copia = fac('1-1-123', estado: EstadoFactura.porRevisar);
    final idCopia = (await tester.runAsync(() => db.insertFactura(copia)))!;

    await tester.pumpWidget(app(FacturaFormScreen(
      facturaInicial: copia.copyWith(id: idCopia),
      esNueva: false,
    )));
    await esperarBase(tester);
    expect(find.textContaining('Factura repetida.'), findsOneWidget, reason: 'aviso arriba');

    await tester.scrollUntilVisible(find.text('Confirmar y guardar'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Confirmar y guardar'));
    await esperarBase(tester);
    expect(find.text('Factura repetida'), findsOneWidget, reason: 'diálogo al guardar');

    await tester.tap(find.text('Descartar esta').last);
    await esperarBase(tester);
    final quedan = (await tester.runAsync(() => db.getFacturasPorMes(2026, 11)))!;
    expect(quedan.length, 1);
    expect(await tester.runAsync(() => db.getFactura(idCopia)), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotar gira la foto 90 grados y la guarda', (tester) async {
    final foto = File('${tmp.path}/f.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 20)));
    final ok = (await tester.runAsync(() => rotarImagen(foto.path)))!;
    expect(ok, isTrue);
    final rotada = img.decodeImage(foto.readAsBytesSync())!;
    expect([rotada.width, rotada.height], [20, 40]);

    final noImagen = File('${tmp.path}/x.jpg')..writeAsStringSync('nada');
    expect((await tester.runAsync(() => rotarImagen(noImagen.path)))!, isFalse);
  });
}
