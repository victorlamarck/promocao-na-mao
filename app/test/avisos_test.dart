import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:promocao_na_mao/features/avisos/avisos.dart';
import 'package:promocao_na_mao/features/avisos/meus_avisos_page.dart';
import 'package:promocao_na_mao/features/avisos/oferecer_aviso.dart';

void main() {
  test('nome do produto avisado: nome, marca e tamanho; busca sem o tamanho', () {
    final p = ProdutoAvisado.fromJson({'codigo': 'c', 'nome': 'Café', 'marca': 'Pilão', 'quantidade': 500, 'unidade': 'g'});
    expect(p.nome, 'Café Pilão 500g');
    expect(p.busca, 'Café Pilão');
    expect(ProdutoAvisado.fromJson({'codigo': 'c', 'nome': 'Óleo', 'marca': null, 'quantidade': 0.9, 'unidade': 'l'}).nome, 'Óleo 0,9l');
    expect(ProdutoAvisado.semCatalogo('x').busca, isNull);
  });

  test('o mesmo aviso não abre a tela duas vezes', () {
    expect(avisoJaAberto('a'), isFalse);
    expect(avisoJaAberto('a'), isTrue);
    expect(avisoJaAberto('b'), isFalse);
    expect(avisoJaAberto(null), isFalse); // sem identificação: abre sempre
    expect(avisoJaAberto(null), isFalse);
  });

  test('oferecer o aviso: 1 vez por dia e nunca mais depois de 2 recusas', () {
    final agora = DateTime(2026, 12, 21, 9);
    expect(deveOferecerAviso(recusas: 0, agora: agora), isTrue);
    expect(deveOferecerAviso(recusas: 1, ultimaVez: DateTime(2026, 12, 20, 23), agora: agora), isTrue);
    expect(deveOferecerAviso(recusas: 0, ultimaVez: DateTime(2026, 12, 21, 0, 5), agora: agora), isFalse);
    expect(deveOferecerAviso(recusas: 2, ultimaVez: DateTime(2026, 11, 1), agora: agora), isFalse);
  });

  testWidgets('oferecer o aviso: cabe em tela pequena com letra grande, e responde', (t) async {
    t.view.physicalSize = const Size(320, 480);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    bool? resposta;
    await t.pumpWidget(MaterialApp(
      builder: (context, filho) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: filho!),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => resposta = await showModalBottomSheet<bool>(
              context: context, isScrollControlled: true, builder: (_) => const FolhaAviso(nome: 'Café Tradicional Pilão ou Café Extra Forte Pilão')),
          child: const Text('abrir'),
        ),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('Me avise'));
    await t.tap(find.text('Me avise'));
    await t.pumpAndSettle();
    expect(resposta, isTrue);
  });

  testWidgets('sem avisos ligados: explica onde fica o sino', (t) async {
    await t.pumpWidget(const MaterialApp(home: MeusAvisosPage()));
    expect(find.text('Nenhum aviso ligado ainda.'), findsOneWidget);
  });
}
