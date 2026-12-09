import 'package:flutter_test/flutter_test.dart';
import 'package:promocao_na_mao/core/versao.dart';

void main() {
  test('versão da loja mais nova: compara número a número', () {
    expect(versaoMaisNova('0.12.1', '0.12.0'), isTrue);
    expect(versaoMaisNova('0.10.0', '0.9.0'), isTrue); // como texto, "0.10" < "0.9"
    expect(versaoMaisNova('1.0', '0.99.9'), isTrue);
    expect(versaoMaisNova('0.12.0', '0.12.0'), isFalse);
    expect(versaoMaisNova('0.12', '0.12.0'), isFalse);
    expect(versaoMaisNova('0.11.3', '0.12.0'), isFalse); // a loja atrás (versão em revisão)
    expect(versaoMaisNova('', '0.12.0'), isFalse);
  });
}
