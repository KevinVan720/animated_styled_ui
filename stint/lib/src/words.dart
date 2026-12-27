part of '../stint_styled.dart';

/// What only this app says. All other words are those of every Stint app.
extension _Words on StintWords {
  String _of(String en, String ar, String zh, String es) => switch (language) {
    StintLanguage.en => en,
    StintLanguage.ar => ar,
    StintLanguage.zh => zh,
    StintLanguage.es => es,
  };

  String get look => _of('Look', 'النمط', '风格', 'Estilo');
  String get color => _of('Color', 'اللون', '颜色', 'Color');
  String get ownColor => _of('Its own', 'لونه الأصلي', '默认', 'El suyo');

  String lookName(Look look) => switch (look.name) {
    'Plain' => _of('Plain', 'بسيط', '朴素', 'Sencillo'),
    'Round' => _of('Round', 'مستدير', '圆润', 'Redondo'),
    'Bloom' => _of('Bloom', 'مزهر', '绽放', 'Florido'),
    'Soft' => _of('Soft', 'ناعم', '柔和', 'Suave'),
    'Print' => _of('Print', 'مطبوع', '印刷', 'Impreso'),
    'Cut' => _of('Cut', 'مقصوص', '剪裁', 'Recortado'),
    'Sketch' => _of('Sketch', 'مرسوم', '手绘', 'Boceto'),
    final name => name,
  };

  String colorName(StintPalette palette) => switch (palette.id) {
    'own' => ownColor,
    'red' => _of('Red', 'أحمر', '红色', 'Rojo'),
    'orange' => _of('Orange', 'برتقالي', '橙色', 'Naranja'),
    'green' => _of('Green', 'أخضر', '绿色', 'Verde'),
    'blue' => _of('Blue', 'أزرق', '蓝色', 'Azul'),
    'violet' => _of('Violet', 'بنفسجي', '紫色', 'Violeta'),
    _ => palette.name,
  };
}
