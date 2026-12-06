import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:wakelock_plus/wakelock_plus.dart';

const ink = Color(0xff26362e),
    green = Color(0xff406d52),
    cream = Color(0xfff8f8f2);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(App(prefs));
}

class App extends StatelessWidget {
  const App(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  Widget build(BuildContext c) => MaterialApp(
      title: '灶台私教',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: green, surface: cream),
          scaffoldBackgroundColor: cream,
          fontFamily: 'sans-serif'),
      home: Home(prefs));
}

class Home extends StatefulWidget {
  const Home(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List recipes = [];
  int tab = 0;
  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/recipes.json').then((v) {
      if (mounted) setState(() => recipes = jsonDecode(v));
    });
  }

  void open(Map r) => Navigator.push(
              context, MaterialPageRoute(builder: (_) => Prep(r, widget.prefs)))
          .then((_) {
        if (mounted) setState(() {});
      });
  @override
  Widget build(BuildContext c) => Scaffold(
      body: SafeArea(
          child: tab == 1
              ? Settings(widget.prefs)
              : CustomScrollView(slivers: [
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 12),
                      sliver: SliverToBoxAdapter(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('COOKING COPILOT',
                                style: TextStyle(
                                    color: green,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                    fontSize: 11)),
                            const SizedBox(height: 12),
                            const Text('今天做什么',
                                style: TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: ink)),
                            const SizedBox(height: 6),
                            Text('${recipes.length} 道菜 · 最快 15 分钟',
                                style: TextStyle(color: Colors.grey.shade600)),
                            const SizedBox(height: 24),
                            if (widget.prefs.containsKey('progress'))
                              Card(
                                  color: const Color(0xffe5eee5),
                                  child: ListTile(
                                      leading: const Icon(Icons.history,
                                          color: green),
                                      title: const Text('继续上次的烹饪'),
                                      subtitle: const Text('你的进度已经保存'),
                                      trailing: const Icon(Icons.arrow_forward),
                                      onTap: () {
                                        try {
                                          final p = jsonDecode(widget.prefs
                                              .getString('progress')!);
                                          final r = recipes.firstWhere(
                                              (x) => x['id'] == p['id']);
                                          Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (_) => Cooking(
                                                      r, widget.prefs,
                                                      resume: p)));
                                        } catch (_) {}
                                      })),
                            const SizedBox(height: 16),
                            const Text('为你准备',
                                style: TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.bold))
                          ]))),
                  SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((c, i) {
                        final r = recipes[i];
                        final icons = [
                          Icons.egg_alt_outlined,
                          Icons.eco_outlined,
                          Icons.restaurant_outlined
                        ];
                        final colors = [
                          const Color(0xfff7ded2),
                          const Color(0xffe4eed9),
                          const Color(0xfff1e3cc)
                        ];
                        return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: InkWell(
                                onTap: () => open(r),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                            color: const Color(0xffeceee6))),
                                    child: Row(children: [
                                      Container(
                                          width: 76,
                                          height: 76,
                                          decoration: BoxDecoration(
                                              color: colors[i % 3],
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          child: Icon(icons[i % 3],
                                              size: 38, color: green)),
                                      const SizedBox(width: 16),
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Text(r['name'],
                                                style: const TextStyle(
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.bold,
                                                    color: ink)),
                                            const SizedBox(height: 5),
                                            Text(r['description'],
                                                style: TextStyle(
                                                    color: Colors.grey.shade600,
                                                    fontSize: 12)),
                                            const SizedBox(height: 8),
                                            Text(
                                                '约 ${r['minutes']} 分钟  ·  ${r['difficulty']}',
                                                style: const TextStyle(
                                                    color: green,
                                                    fontSize: 12,
                                                    fontWeight:
                                                        FontWeight.w600))
                                          ])),
                                      const Icon(Icons.chevron_right,
                                          color: green)
                                    ]))));
                      }, childCount: recipes.length)))
                ])),
      bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.menu_book_outlined), label: '我的菜谱'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined), label: '设置')
          ]));
}

class Settings extends StatefulWidget {
  const Settings(this.prefs, {super.key});
  final SharedPreferences prefs;
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  late bool voice;
  late double rate;
  late int freq;
  late TextEditingController keyCtrl, endpoint, model;
  @override
  void initState() {
    super.initState();
    voice = widget.prefs.getBool('voice') ?? true;
    rate = widget.prefs.getDouble('rate') ?? 0.45;
    freq = widget.prefs.getInt('freq') ?? 2;
    keyCtrl =
        TextEditingController(text: widget.prefs.getString('apiKey') ?? '');
    endpoint = TextEditingController(
        text: widget.prefs.getString('endpoint') ??
            'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions');
    model = TextEditingController(
        text: widget.prefs.getString('model') ?? 'qwen-vl-plus');
  }

  @override
  void dispose() {
    keyCtrl.dispose();
    endpoint.dispose();
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) =>
      ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 20),
        const Text('设置',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('语音播报'),
            value: voice,
            onChanged: (v) {
              setState(() => voice = v);
              widget.prefs.setBool('voice', v);
            }),
        Text('语速  ${(rate * 100).round()}%'),
        Slider(
            value: rate,
            min: 0.25,
            max: 0.7,
            onChanged: (v) {
              setState(() => rate = v);
              widget.prefs.setDouble('rate', v);
            }),
        const SizedBox(height: 12),
        const Text('视觉识别频率', style: TextStyle(fontWeight: FontWeight.bold)),
        DropdownButton<int>(
            value: freq,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: 5, child: Text('省流量 · 5 秒')),
              DropdownMenuItem(value: 2, child: Text('流畅 · 2 秒')),
              DropdownMenuItem(value: 1, child: Text('极速 · 1 秒'))
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => freq = v);
                widget.prefs.setInt('freq', v);
              }
            }),
        const SizedBox(height: 18),
        const Text('视觉模型（仅内测）',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 8),
        const Text('使用兼容 OpenAI 的多模态接口。密钥保存在本机，应用直连服务商；请勿在公开发行版本中使用。',
            style: TextStyle(color: Colors.black54, fontSize: 12)),
        const SizedBox(height: 12),
        TextField(
            controller: keyCtrl,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'API Key', border: OutlineInputBorder()),
            onChanged: (v) => widget.prefs.setString('apiKey', v.trim())),
        const SizedBox(height: 12),
        TextField(
            controller: endpoint,
            decoration: const InputDecoration(
                labelText: '接口地址', border: OutlineInputBorder()),
            onChanged: (v) => widget.prefs.setString('endpoint', v.trim())),
        const SizedBox(height: 12),
        TextField(
            controller: model,
            decoration: const InputDecoration(
                labelText: '模型名称', border: OutlineInputBorder()),
            onChanged: (v) => widget.prefs.setString('model', v.trim())),
        const SizedBox(height: 24),
        OutlinedButton.icon(
            onPressed: () {
              widget.prefs.remove('progress');
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('已清空烹饪进度')));
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('清空进度'))
      ]);
}

class Prep extends StatefulWidget {
  const Prep(this.recipe, this.prefs, {super.key});
  final Map recipe;
  final SharedPreferences prefs;
  @override
  State<Prep> createState() => _PrepState();
}

class _PrepState extends State<Prep> {
  final checked = <int>{};
  @override
  Widget build(BuildContext c) {
    final r = widget.recipe;
    return Scaffold(
        appBar: AppBar(title: Text(r['name']), backgroundColor: cream),
        body: SafeArea(
            child: Column(children: [
          Expanded(
              child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                const SizedBox(height: 12),
                Text(r['description'],
                    style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 24),
                const Text('用料清单',
                    style:
                        TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...List.generate(
                    (r['ingredients'] as List).length,
                    (i) => CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: checked.contains(i),
                        onChanged: (v) => setState(() {
                              if (v == true) {
                                checked.add(i);
                              } else {
                                checked.remove(i);
                              }
                            }),
                        title: Text(r['ingredients'][i],
                            style: TextStyle(
                                decoration: checked.contains(i)
                                    ? TextDecoration.lineThrough
                                    : null,
                                color:
                                    checked.contains(i) ? Colors.grey : ink)))),
                const SizedBox(height: 20),
                const Text('器具',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(r['tools'], style: const TextStyle(color: Colors.black54))
              ])),
          Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => Cooking(r, widget.prefs))),
                      child: const Text('开始做菜',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)))))
        ])));
  }
}

Uint8List? compressFrame(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) return null;
  final scaled =
      image.width > 1280 ? img.copyResize(image, width: 1280) : image;
  return Uint8List.fromList(img.encodeJpg(scaled, quality: 65));
}

class Cooking extends StatefulWidget {
  const Cooking(this.recipe, this.prefs, {super.key, this.resume});
  final Map recipe;
  final SharedPreferences prefs;
  final dynamic resume;
  @override
  State<Cooking> createState() => _CookingState();
}

class _CookingState extends State<Cooking> with WidgetsBindingObserver {
  late int index, remaining, elapsed, total;
  bool paused = false,
      active = true,
      showCamera = true,
      busy = false,
      speaking = false,
      voiceReady = false,
      finished = false;
  int frames = 0, gen = 0, agree = 0;
  String? lastConclusion;
  String ai = '观察中…', cameraMessage = '正在打开摄像头…', micMessage = '正在准备语音';
  CameraController? camera;
  Timer? tick, observe;
  final tts = FlutterTts();
  final speech = stt.SpeechToText();
  List get steps => widget.recipe['steps'];
  Map get step => steps[index];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    WakelockPlus.enable();
    final p = widget.resume;
    index = (p?['index'] as int? ?? 0).clamp(0, steps.length - 1);
    remaining = p?['remaining'] as int? ?? (step['duration_sec'] as int);
    elapsed = p?['elapsed'] as int? ?? 0;
    total = p?['total'] as int? ?? 0;
    paused = p?['paused'] as bool? ?? false;
    setup();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !active || finished) return;
      if (!paused) {
        setState(() {
          total++;
          elapsed++;
          if (remaining > 0) {
            remaining--;
            if (remaining == 0) say('计时结束，请检查这一步是否完成。');
          }
        });
        save();
      }
    });
  }

  Future<void> setup() async {
    await tts.setLanguage('zh-CN');
    await tts.setSpeechRate(widget.prefs.getDouble('rate') ?? 0.45);
    await tts.awaitSpeakCompletion(true);
    try {
      final cams = await availableCameras();
      final back = cams.firstWhere(
          (e) => e.lensDirection == CameraLensDirection.back,
          orElse: () => cams.first);
      final ctrl = CameraController(back, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      camera = ctrl;
      setState(() => cameraMessage = '');
    } catch (_) {
      if (mounted) setState(() => cameraMessage = '摄像头不可用，请检查权限');
    }
    try {
      voiceReady = await speech.initialize(onStatus: (s) {
        if ((s == 'done' || s == 'notListening') &&
            mounted &&
            active &&
            !speaking &&
            !finished) {
          Future.delayed(const Duration(milliseconds: 700), listen);
        }
      }, onError: (_) {
        if (mounted) setState(() => micMessage = '语音不可用，可使用按钮');
      });
    } catch (_) {
      voiceReady = false;
    }
    if (mounted) {
      setState(() => micMessage = voiceReady ? '语音命令已开启' : '语音不可用，可使用按钮');
      await say(step['speech']);
      if (!mounted || finished) return;
      listen();
      observe = Timer.periodic(
          Duration(seconds: widget.prefs.getInt('freq') ?? 2),
          (_) => analyze());
    }
  }

  void listen() {
    if (!mounted ||
        !active ||
        speaking ||
        finished ||
        !voiceReady ||
        speech.isListening) return;
    try {
      speech.listen(
          localeId: 'zh_CN',
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(milliseconds: 800),
          listenOptions: stt.SpeechListenOptions(partialResults: false),
          onResult: (r) {
            if (!r.finalResult) return;
            final v = r.recognizedWords;
            if (v.contains('下一步'))
              move(1);
            else if (v.contains('上一步'))
              move(-1);
            else if (v.contains('再说一遍') || v.contains('重复'))
              say(step['speech']);
            else if (v.contains('暂停'))
              togglePause(true);
            else if (v.contains('继续')) togglePause(false);
          });
    } catch (_) {}
  }

  Future<void> say(String text) async {
    if (!(widget.prefs.getBool('voice') ?? true) || !active) return;
    speaking = true;
    try {
      await speech.stop();
      await tts.speak(text);
    } catch (_) {
    } finally {
      speaking = false;
      if (mounted && active) listen();
    }
  }

  void togglePause(bool value) {
    setState(() => paused = value);
    save();
    say(value ? '计时已暂停' : '计时继续');
  }

  void save() {
    widget.prefs.setString(
        'progress',
        jsonEncode({
          'id': widget.recipe['id'],
          'index': index,
          'remaining': remaining,
          'elapsed': elapsed,
          'total': total,
          'paused': paused
        }));
  }

  void move(int delta) {
    if (delta < 0 && index == 0) return;
    if (delta > 0 && index == steps.length - 1) {
      complete();
      return;
    }
    setState(() {
      index += delta;
      remaining = step['duration_sec'];
      elapsed = 0;
      paused = false;
      ai = '观察中…';
      gen++;
      agree = 0;
      lastConclusion = null;
    });
    save();
    say(step['speech']);
  }

  Future<void> analyze() async {
    final key = widget.prefs.getString('apiKey') ?? '';
    if (!mounted ||
        !active ||
        finished ||
        busy ||
        camera == null ||
        !camera!.value.isInitialized) return;
    if (key.isEmpty) {
      if (ai != '请在设置中配置视觉模型 API Key')
        setState(() => ai = '请在设置中配置视觉模型 API Key');
      return;
    }
    if (frames >= 300) {
      if (ai != '本次观察已达 300 帧上限') setState(() => ai = '本次观察已达 300 帧上限');
      return;
    }
    busy = true;
    final currentGen = gen;
    try {
      final file = await camera!.takePicture();
      frames++;
      final raw = await file.readAsBytes();
      try {
        await File(file.path).delete();
      } catch (_) {}
      final jpg = await compute(compressFrame, raw);
      if (jpg == null) throw Exception('图像编码失败');
      final next = index + 1 < steps.length ? steps[index + 1] : null;
      final contextData = {
        'recipe_name': widget.recipe['name'],
        'current_step_index': index,
        'current_step': step,
        'next_step': next,
        'elapsed_in_step_sec': elapsed
      };
      final url = Uri.parse(widget.prefs.getString('endpoint') ??
          'https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions');
      if (url.scheme != 'https') throw Exception('接口必须使用 HTTPS');
      final response = await http
          .post(url,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $key'
              },
              body: jsonEncode({
                'model': widget.prefs.getString('model') ?? 'qwen-vl-plus',
                'messages': [
                  {
                    'role': 'system',
                    'content':
                        '你是烹饪观察助手。仅根据画面给简短建议，无法看清时明确说明。不要推断火候或气味，不要建议食用未熟食物。严格只输出 JSON：{"step_index":整数（从0开始）, "step_done":布尔, "confidence":0到1的数字, "observation":字符串, "hint":字符串}。用户自行决定是否进入下一步。'
                  },
                  {
                    'role': 'user',
                    'content': [
                      {'type': 'text', 'text': jsonEncode(contextData)},
                      {
                        'type': 'image_url',
                        'image_url': {
                          'url': 'data:image/jpeg;base64,${base64Encode(jpg)}'
                        }
                      }
                    ]
                  }
                ],
                'temperature': 0.1
              }))
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200)
        throw Exception('服务返回 ${response.statusCode}');
      final body = jsonDecode(response.body);
      final content = (body['choices'][0]['message']['content'] as String)
          .replaceAll(RegExp(r'^```(?:json)?\s*|\s*```$'), '')
          .trim();
      final result = jsonDecode(content);
      if (result['step_index'] is! int ||
          result['step_done'] is! bool ||
          result['confidence'] is! num ||
          result['observation'] is! String ||
          result['hint'] is! String) throw Exception('识别结果格式不正确');
      if (!mounted || currentGen != gen || !active) return;
      final conclusion = '${result['step_index']}:${result['step_done']}';
      if (conclusion == lastConclusion) {
        agree++;
      } else {
        lastConclusion = conclusion;
        agree = 1;
      }
      if (agree >= 2) {
        setState(() => ai = result['step_index'] == index
            ? '${result['observation']} · ${result['hint']}'
            : '画面可能与当前步骤不一致，请自行确认');
      }
    } catch (e) {
      if (mounted && active && currentGen == gen)
        setState(() => ai = '观察暂不可用，请检查网络、密钥或模型配置');
    } finally {
      busy = false;
    }
  }

  void complete() {
    if (finished) return;
    finished = true;
    widget.prefs.remove('progress');
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => Done(widget.recipe, widget.prefs, total)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (!active) {
      if (!finished) save();
      speech.stop();
      tts.stop();
    } else {
      listen();
    }
  }

  @override
  void dispose() {
    finished = true;
    WidgetsBinding.instance.removeObserver(this);
    tick?.cancel();
    observe?.cancel();
    speech.stop();
    tts.stop();
    camera?.dispose();
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
    super.dispose();
  }

  String time(int n) =>
      '${(n ~/ 60).toString().padLeft(2, '0')}:${(n % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext c) {
    final duration = step['duration_sec'] as int;
    return Scaffold(
        backgroundColor: cream,
        body: SafeArea(
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                child: Column(children: [
                  Row(children: [
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back)),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              '${widget.recipe['name']}  ·  第 ${index + 1} 步 / 共 ${steps.length} 步',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, color: ink)),
                          const SizedBox(height: 5),
                          LinearProgressIndicator(
                              value: (index + 1) / steps.length,
                              backgroundColor: const Color(0xffe1e8df),
                              color: green,
                              borderRadius: BorderRadius.circular(8))
                        ])),
                    const SizedBox(width: 12),
                    IconButton(
                        onPressed: () =>
                            setState(() => showCamera = !showCamera),
                        icon: Icon(showCamera
                            ? Icons.videocam_outlined
                            : Icons.videocam_off_outlined)),
                    Tooltip(
                        message: micMessage,
                        child: Icon(voiceReady ? Icons.mic : Icons.mic_off,
                            color: voiceReady ? green : Colors.grey))
                  ]),
                  const SizedBox(height: 8),
                  Expanded(
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        if (showCamera)
                          Expanded(
                              flex: 3,
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                      color: const Color(0xffdfe7de),
                                      child: camera != null &&
                                              camera!.value.isInitialized
                                          ? CameraPreview(camera!)
                                          : Center(
                                              child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(12),
                                                  child: Text(cameraMessage,
                                                      textAlign: TextAlign
                                                          .center)))))),
                        if (showCamera) const SizedBox(width: 16),
                        Expanded(
                            flex: 7,
                            child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18)),
                                child: LayoutBuilder(
                                    builder: (context, box) =>
                                        SingleChildScrollView(
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                              Text('STEP ${index + 1}',
                                                  style: const TextStyle(
                                                      color: green,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      letterSpacing: 1.5,
                                                      fontSize: 11)),
                                              const SizedBox(height: 4),
                                              Text(step['action'],
                                                  style: const TextStyle(
                                                      fontSize: 26,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: ink)),
                                              const SizedBox(height: 6),
                                              Text(
                                                  '${step['heat']}  ·  ${duration > 0 ? '约 ${time(duration)}' : '无需计时'}',
                                                  style: const TextStyle(
                                                      color: green,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              const SizedBox(height: 8),
                                              Text('完成标志：${step['done_when']}',
                                                  style: const TextStyle(
                                                      color: Colors.black54)),
                                              const SizedBox(height: 10),
                                              Container(
                                                  width: double.infinity,
                                                  padding:
                                                      const EdgeInsets.all(10),
                                                  decoration: BoxDecoration(
                                                      color: const Color(
                                                          0xffeef4ec),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10)),
                                                  child: Text(ai,
                                                      style: const TextStyle(
                                                          color: ink,
                                                          fontSize: 12))),
                                              if (duration > 0) ...[
                                                const SizedBox(height: 8),
                                                Row(children: [
                                                  Text(time(remaining),
                                                      style: const TextStyle(
                                                          fontSize: 22,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: green)),
                                                  const SizedBox(width: 8),
                                                  TextButton(
                                                      onPressed: () =>
                                                          togglePause(!paused),
                                                      child: Text(
                                                          paused ? '继续' : '暂停'))
                                                ])
                                              ]
                                            ])))))
                      ])),
                  const SizedBox(height: 8),
                  Row(children: [
                    OutlinedButton(
                        onPressed: index == 0 ? null : () => move(-1),
                        child: const Text('上一步')),
                    const SizedBox(width: 10),
                    OutlinedButton(
                        onPressed: () => say(step['speech']),
                        child: const Text('再说一遍')),
                    const Spacer(),
                    FilledButton.icon(
                        onPressed: () => move(1),
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(index == steps.length - 1 ? '完成' : '下一步'))
                  ])
                ]))));
  }
}

class Done extends StatelessWidget {
  const Done(this.recipe, this.prefs, this.seconds, {super.key});
  final Map recipe;
  final SharedPreferences prefs;
  final int seconds;
  @override
  Widget build(BuildContext c) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                size: 64, color: green),
                            const SizedBox(height: 12),
                            const Text('出锅！',
                                style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.bold,
                                    color: ink)),
                            const SizedBox(height: 8),
                            Text(
                                '本次用时 ${seconds ~/ 60} 分钟 ${seconds % 60} 秒 · ${recipe['steps'].length} 个步骤全部完成'),
                            const SizedBox(height: 24),
                            Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  OutlinedButton(
                                      onPressed: () => Navigator.popUntil(
                                          c, (r) => r.isFirst),
                                      child: const Text('回首页')),
                                  FilledButton(
                                      onPressed: () =>
                                          Navigator.pushReplacement(
                                              c,
                                              MaterialPageRoute(
                                                  builder: (_) =>
                                                      Cooking(recipe, prefs))),
                                      child: const Text('再做一次'))
                                ])
                          ]))))));
}
