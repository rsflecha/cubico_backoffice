import 'package:cubico_backoffice/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Sucesso e aviso não existem no ColorScheme: vêm da extensão AppStatusColors do tema,
/// para os ecrãs não terem cores fixas.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test("o tema traz a extensão com as cores de hoje", () {
    final status = buildTheme().extension<AppStatusColors>();
    expect(status, isNotNull);
    expect(status!.success, AppColors.success);
    expect(status.warning, AppColors.warning);
  });

  testWidgets("um ecrã sem o tema da app recebe as cores por omissão", (tester) async {
    late AppStatusColors read;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      read = AppStatusColors.of(context);
      return const SizedBox();
    })));
    expect(read.success, AppColors.success);
  });

  test("lerp passa de uma cor para a outra (mudança de tema animada)", () {
    const a = AppStatusColors(success: Color(0xFF000000), warning: Color(0xFF000000));
    const b = AppStatusColors(success: Color(0xFFFFFFFF), warning: Color(0xFFFFFFFF));
    expect(a.lerp(b, 1).success, const Color(0xFFFFFFFF));
  });
}
