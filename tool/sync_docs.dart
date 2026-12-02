// 同步脚本：把文档仓库里的 Markdown 拷进本工程，并生成索引 index.json。
//
// 用法（在本工程根目录执行）：
//   dart run tool/sync_docs.dart
//   dart run tool/sync_docs.dart --source <文档目录> --output <输出目录>
//
// 文档有更新后重新跑一次，再重新运行 app 即可。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_knowledge_base/models/doc_index.dart';
import 'package:flutter_application_knowledge_base/sync/doc_meta.dart';
import 'package:path/path.dart' as p;

/// 分类在 app 里的显示顺序；不在这个名单里的分类排在最后。
const List<String> _categoryOrder = ['总览', 'AI', '前端', '后端'];

/// 默认值按「两个仓库是同级目录」来写：flutter_application_knowledge_base/ 和 my-ai-coding-skill/ 并排。
final String _defaultSource = p.join('..', 'my-ai-coding-skill', 'docs');
final String _defaultOutput = p.join('assets', 'docs');

Future<void> main(List<String> args) async {
  final options = _parseArgs(args);
  if (options.containsKey('help')) {
    stdout.writeln('用法: dart run tool/sync_docs.dart [--source <文档目录>] [--output <输出目录>]');
    return;
  }
  if (exitCode != 0) return;

  final source = Directory(options['source'] ?? _defaultSource);
  final output = Directory(options['output'] ?? _defaultOutput);
  if (!source.existsSync()) {
    stderr.writeln('找不到文档目录：${p.absolute(source.path)}\n可以用 --source 指定文档仓库的 docs 目录。');
    exitCode = 1;
    return;
  }

  // 1. 读取：按子文件夹归类，每个子文件夹就是一个分类。
  final docsByCategory = <String, List<File>>{};
  final markdownFiles = source
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => p.extension(file.path).toLowerCase() == '.md')
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final metas = <File, DocMeta>{};
  for (final file in markdownFiles) {
    final relative = p.relative(file.path, from: source.path);
    final parts = p.split(relative);
    final category = parts.length > 1 ? parts.first : '未分类';
    docsByCategory.putIfAbsent(category, () => []).add(file);
    metas[file] = extractDocMeta(file.readAsStringSync());
  }

  // 2. 清掉旧快照，后面重新写一遍。
  output.createSync(recursive: true);
  for (final old in output.listSync()) {
    if (old is File) old.deleteSync();
  }

  // 3. 整理并写出：分类按固定顺序排，分类内按核验日期从新到旧排。
  final categoryNames = docsByCategory.keys.toList()
    ..sort((a, b) => _categoryRank(a).compareTo(_categoryRank(b)));

  final categories = <DocCategory>[];
  final warnings = <String>[];
  var serial = 0;
  for (final name in categoryNames) {
    final files = docsByCategory[name]!
      ..sort((a, b) {
        final byDate = (metas[b]!.date ?? '').compareTo(metas[a]!.date ?? '');
        return byDate != 0 ? byDate : (metas[a]!.title ?? '').compareTo(metas[b]!.title ?? '');
      });

    final entries = <DocEntry>[];
    for (final file in files) {
      serial++;
      final fileName = p.basename(file.path);
      final meta = metas[file]!;
      if (meta.title == null) warnings.add('$fileName：没找到一级标题，暂用文件名当标题');
      if (meta.summary == null) warnings.add('$fileName：没找到简介');
      if (meta.date == null) warnings.add('$fileName：没找到核验日期');

      // 快照文件名用纯数字编号：部分平台对包内资源的中文路径支持不稳。
      final id = 'd${serial.toString().padLeft(3, '0')}';
      file.copySync(p.join(output.path, '$id.md'));
      entries.add(
        DocEntry(
          id: id,
          path: '${output.path}/$id.md'.replaceAll('\\', '/'),
          file: fileName,
          category: name,
          title: meta.title ?? p.withoutExtension(fileName),
          summary: meta.summary ?? '',
          date: meta.date,
        ),
      );
    }
    categories.add(DocCategory(name: name, docs: entries));
  }

  final index = DocIndex(generatedAt: DateTime.now(), categories: categories);
  File(
    p.join(output.path, 'index.json'),
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(index.toJson())}\n');

  // 4. 汇报结果。
  stdout.writeln('已同步 ${index.docCount} 篇文档到 ${p.relative(output.path)}：');
  for (final category in categories) {
    stdout.writeln('  ${category.name}：${category.docs.length} 篇');
  }
  for (final warning in warnings) {
    stdout.writeln('  提示：$warning');
  }
}

int _categoryRank(String name) {
  final index = _categoryOrder.indexOf(name);
  return index == -1 ? _categoryOrder.length : index;
}

Map<String, String> _parseArgs(List<String> args) {
  final options = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--help' || args[i] == '-h') {
      options['help'] = '';
    } else if ((args[i] == '--source' || args[i] == '--output') && i + 1 < args.length) {
      options[args[i].substring(2)] = args[++i];
    } else {
      stderr.writeln('无法识别的参数：${args[i]}');
      exitCode = 1;
    }
  }
  return options;
}
