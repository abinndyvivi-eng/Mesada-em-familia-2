import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MesadaApp());
}

const ink = Color(0xFF37333B);
const muted = Color(0xFF88818A);
const gold = Color(0xFFC5A45D);
const goldDark = Color(0xFFA9853F);
const goldPale = Color(0xFFFFFAEF);
const line = Color(0xFFE8D9B7);
const paper = Colors.white;

class MesadaApp extends StatelessWidget {
  const MesadaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Mesada em Família',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: paper,
          colorScheme: ColorScheme.fromSeed(seedColor: gold, surface: paper),
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
            backgroundColor: paper,
            foregroundColor: ink,
            elevation: 0,
            centerTitle: false,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            hintStyle: const TextStyle(color: Color(0xFFAAA4A9), fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: gold, width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
        home: const SplashPage(),
      );
}

class AuthService {
  static const String baseUrl =
      'https://ep-wild-dawn-bnxdu2ps.neonauth.c-10.us-east-2.aws.neon.tech/mesada/auth';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _cookieKey = 'neon_auth_cookie';

  Future<String?> _cookie() => _storage.read(key: _cookieKey);

  Future<void> _saveCookie(http.Response response) async {
    final raw = response.headers.entries
        .where((entry) => entry.key.toLowerCase() == 'set-cookie')
        .map((entry) => entry.value)
        .join(',');
    final matches = RegExp(
      r'((?:__Secure-)?(?:better-auth|neon-auth)\.session_token=[^;,\s]+)',
    ).allMatches(raw).map((match) => match.group(1)!).toList();
    if (matches.isNotEmpty) {
      await _storage.write(key: _cookieKey, value: matches.join('; '));
    }
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final cookie = await _cookie();
      if (cookie == null || cookie.isEmpty) {
        throw Exception('Sua sessão terminou. Entre novamente.');
      }
      headers['Cookie'] = cookie;
    }
    final response = await http.post(
      Uri.parse('$baseUrl/$path'),
      headers: headers,
      body: jsonEncode(body),
    );
    await _saveCookie(response);
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : (jsonDecode(response.body) as Map<String, dynamic>);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message'] ?? decoded['error'] ?? 'Não foi possível concluir o acesso.';
      throw Exception(message.toString());
    }
    return decoded;
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await _request('sign-up/email', body: {
      'name': name,
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final cookie = await _cookie();
    if (cookie == null || cookie.isEmpty) {
      throw Exception('A conta foi criada, mas a sessão não foi iniciada. Tente entrar com seu e-mail e senha.');
    }
  }

  Future<String> createOrganization(String name) async {
    final baseSlug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final slug = (baseSlug.isEmpty ? 'familia' : baseSlug) +
        '-' + DateTime.now().millisecondsSinceEpoch.toString();
    final result = await _request(
      'organization/create',
      body: {'name': name.trim(), 'slug': slug},
      authenticated: true,
    );
    final organization = result['organization'];
    final id = result['id'] ?? (organization is Map ? organization['id'] : null);
    if (id == null) {
      throw Exception('A conta foi criada, mas não conseguimos confirmar a família. Entre novamente para continuar.');
    }
    return id.toString();
  }

  Future<void> signIn({required String email, required String password}) async {
    await _request('sign-in/email', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final cookie = await _cookie();
    if (cookie == null || cookie.isEmpty) {
      throw Exception('O servidor não retornou uma sessão. Tente novamente.');
    }
  }

  Future<bool> hasSession() async {
    final cookie = await _cookie();
    if (cookie == null || cookie.isEmpty) return false;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get-session'),
        headers: {'Cookie': cookie},
      );
      if (response.statusCode == 200 && response.body.isNotEmpty && response.body != 'null') {
        final data = jsonDecode(response.body);
        return data is Map && data['user'] != null;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Future<void> signOut() async {
    final cookie = await _cookie();
    if (cookie != null) {
      try {
        await http.post(
          Uri.parse('$baseUrl/sign-out'),
          headers: {'Cookie': cookie, 'Content-Type': 'application/json'},
          body: '{}',
        );
      } catch (_) {}
    }
    await _storage.delete(key: _cookieKey);
  }
}

class FamilyLocalData {
  static Future<void> save({required String family, required String admin, required String organizationId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('family_name', family.trim());
    await prefs.setString('admin_name', admin.trim());
    await prefs.setString('organization_id', organizationId);
  }

  static Future<String> familyName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('family_name') ?? 'Minha família';
  }

  static Future<String> adminName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('admin_name') ?? 'Administrador';
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(seconds: 5))..forward();
    _continue();
  }

  Future<void> _continue() async {
    await Future.delayed(const Duration(seconds: 5));
    if (!mounted) return;
    final signedIn = await AuthService().hasSession();
    if (!mounted) return;
    if (signedIn) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomePage()));
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            final lift = Curves.easeOutBack.transform(((t - .48) / .28).clamp(0.0, 1.0));
            final titleOpacity = ((t - .76) / .2).clamp(0.0, 1.0).toDouble();
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.translate(
                    offset: Offset(0, -lift * 10),
                    child: Transform.scale(
                      scale: 0.92 + (lift * .08),
                      child: Image.asset(
                        'assets/images/porquinho-original.webp',
                        width: 270,
                        height: 225,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Opacity(
                    opacity: titleOpacity,
                    child: const Column(
                      children: [
                        Text('Mesada em Família',
                            style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
                        SizedBox(height: 7),
                        Text('CRESCENDO JUNTOS',
                            style: TextStyle(color: goldDark, fontSize: 10, letterSpacing: 2.4, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool showPassword = false;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showMessage(context, 'Digite seu e-mail e sua senha.');
      return;
    }
    setState(() => loading = true);
    try {
      await AuthService().signIn(email: email.text, password: password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomePage()));
    } catch (error) {
      if (mounted) showMessage(context, cleanError(error));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 22, 25, 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const BrandMark(),
                    const SizedBox(height: 32),
                    const Text('Bem-vindo de volta!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 8),
                    const Text('Entre para cuidar da organização da sua família.',
                        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 14)),
                    const SizedBox(height: 30),
                    const FieldLabel('E-mail'),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        hintText: 'Digite seu e-mail',
                        prefixIcon: Icon(Icons.mail_outline, color: goldDark),
                      ),
                    ),
                    const SizedBox(height: 17),
                    const FieldLabel('Senha'),
                    TextField(
                      controller: password,
                      obscureText: !showPassword,
                      decoration: InputDecoration(
                        hintText: 'Digite sua senha',
                        prefixIcon: const Icon(Icons.lock_outline, color: goldDark),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => showPassword = !showPassword),
                          icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: muted),
                        ),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showMessage(context, 'A recuperação de senha será incluída na próxima etapa.'),
                        child: const Text('Esqueci minha senha', style: TextStyle(color: goldDark, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GoldButton(text: 'Entrar', loading: loading, onPressed: _login),
                    const SizedBox(height: 13),
                    OutlinedButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateFamilyPage())),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: const BorderSide(color: gold, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Criar minha família', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 26),
                    const Text('Um espaço para cuidar, aprender e conquistar juntos.',
                        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class CreateFamilyPage extends StatefulWidget {
  const CreateFamilyPage({super.key});
  @override
  State<CreateFamilyPage> createState() => _CreateFamilyPageState();
}

class _CreateFamilyPageState extends State<CreateFamilyPage> {
  final adminName = TextEditingController();
  final familyName = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool showPassword = false;
  bool loading = false;

  @override
  void dispose() {
    adminName.dispose();
    familyName.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if ([adminName.text, familyName.text, email.text, password.text, confirm.text].any((v) => v.trim().isEmpty)) {
      showMessage(context, 'Preencha todos os campos para continuar.');
      return;
    }
    if (!email.text.contains('@')) {
      showMessage(context, 'Digite um e-mail válido.');
      return;
    }
    if (password.text.length < 8) {
      showMessage(context, 'A senha precisa ter pelo menos 8 caracteres.');
      return;
    }
    if (password.text != confirm.text) {
      showMessage(context, 'As senhas não coincidem.');
      return;
    }
    setState(() => loading = true);
    try {
      final auth = AuthService();
      await auth.signUp(name: adminName.text.trim(), email: email.text, password: password.text);
      final organizationId = await auth.createOrganization(familyName.text.trim());
      await FamilyLocalData.save(family: familyName.text, admin: adminName.text, organizationId: organizationId);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminHomePage()),
        (route) => false,
      );
    } catch (error) {
      if (mounted) showMessage(context, cleanError(error));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Criar minha família', style: TextStyle(fontWeight: FontWeight.w800))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
            children: [
              const StepHeading(step: 'PRIMEIRO ACESSO', title: 'Vamos criar seu espaço'),
              const SizedBox(height: 22),
              const FieldLabel('Seu nome'),
              TextField(controller: adminName, textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Como podemos te chamar?', prefixIcon: Icon(Icons.person_outline, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('Nome da família'),
              TextField(controller: familyName, textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Ex.: Família Oliveira', prefixIcon: Icon(Icons.home_outlined, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('E-mail do administrador principal'),
              TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false,
                  decoration: const InputDecoration(hintText: 'voce@exemplo.com', prefixIcon: Icon(Icons.mail_outline, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('Crie sua senha'),
              TextField(controller: password, obscureText: !showPassword,
                  decoration: InputDecoration(hintText: 'Mínimo de 8 caracteres', prefixIcon: const Icon(Icons.lock_outline, color: goldDark),
                    suffixIcon: IconButton(onPressed: () => setState(() => showPassword = !showPassword),
                      icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: muted)))),
              const SizedBox(height: 16),
              const FieldLabel('Confirme sua senha'),
              TextField(controller: confirm, obscureText: true,
                  decoration: const InputDecoration(hintText: 'Digite a senha novamente', prefixIcon: Icon(Icons.lock_outline, color: goldDark))),
              const SizedBox(height: 25),
              GoldButton(text: 'Criar família e continuar', loading: loading, onPressed: _create),
              const SizedBox(height: 14),
              const Text('Você será o administrador principal. Sua conta será criada com e-mail e senha.',
                  textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      );
}

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});
  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int selected = 0;
  String family = 'Minha família';
  String admin = 'Administrador';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([FamilyLocalData.familyName(), FamilyLocalData.adminName()]);
    if (mounted) setState(() { family = values[0]; admin = values[1]; });
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboard(familyName: family, adminName: admin, onOpen: _openSection),
      const ActivitiesPreviewPage(),
      ProfilePreviewPage(adminName: admin, onLogout: _logout),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const BrandMini(),
        actions: [
          IconButton(onPressed: () => showMessage(context, 'As notificações serão ativadas em uma próxima etapa.'),
              icon: const Icon(Icons.notifications_none_rounded, color: goldDark)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: pages[selected]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: goldPale,
        elevation: 2,
        selectedIndex: selected,
        onDestinationSelected: (index) => setState(() => selected = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: goldDark), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view, color: goldDark), label: 'Atividades'),
          NavigationDestination(icon: Icon(Icons.account_circle_outlined), selectedIcon: Icon(Icons.account_circle, color: goldDark), label: 'Perfil'),
        ],
      ),
    );
  }

  void _openSection(String title, IconData icon) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SectionPreviewPage(title: title, icon: icon)));
  }
}

class AdminDashboard extends StatelessWidget {
  final String familyName;
  final String adminName;
  final void Function(String, IconData) onOpen;
  const AdminDashboard({super.key, required this.familyName, required this.adminName, required this.onOpen});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('Olá, $adminName!', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 5),
          const Text('Sua família em um só lugar.', style: TextStyle(color: muted)),
          const SizedBox(height: 20),
          FamilyCard(familyName: familyName),
          const SizedBox(height: 24),
          const SectionTitle('Gerenciar família'),
          GridView.count(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.25,
            children: [
              MenuTile(icon: Icons.admin_panel_settings_outlined, title: 'Adicionar administrador', onTap: () => onOpen('Adicionar administrador', Icons.admin_panel_settings_outlined)),
              MenuTile(icon: Icons.child_care_rounded, title: 'Adicionar filho', onTap: () => onOpen('Adicionar filho', Icons.child_care_rounded)),
              MenuTile(icon: Icons.checklist_rounded, title: 'Tarefas da casa', onTap: () => onOpen('Tarefas da casa', Icons.checklist_rounded)),
              MenuTile(icon: Icons.school_outlined, title: 'Responsabilidades escolares', onTap: () => onOpen('Responsabilidades escolares', Icons.school_outlined)),
            ],
          ),
          const SizedBox(height: 23),
          const SectionTitle('Dinheiro e conquistas'),
          GridView.count(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.25,
            children: [
              MenuTile(icon: Icons.account_balance_wallet_outlined, title: 'Carteiras', onTap: () => onOpen('Carteiras', Icons.account_balance_wallet_outlined)),
              MenuTile(icon: Icons.stars_outlined, title: 'Bônus escolares', onTap: () => onOpen('Bônus escolares', Icons.stars_outlined)),
              MenuTile(icon: Icons.card_giftcard_outlined, title: 'Recompensas', onTap: () => onOpen('Recompensas', Icons.card_giftcard_outlined)),
              MenuTile(icon: Icons.receipt_long_outlined, title: 'Histórico', onTap: () => onOpen('Histórico', Icons.receipt_long_outlined)),
              MenuTile(icon: Icons.pets_outlined, title: 'Meu pet', onTap: () => onOpen('Meu pet', Icons.pets_outlined)),
              MenuTile(icon: Icons.settings_outlined, title: 'Configurações', onTap: () => onOpen('Configurações', Icons.settings_outlined)),
            ],
          ),
        ],
      );
}

class ActivitiesPreviewPage extends StatelessWidget {
  const ActivitiesPreviewPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text('Atividades', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          SizedBox(height: 6),
          Text('Acompanhe as áreas da rotina familiar.', style: TextStyle(color: muted)),
          SizedBox(height: 20),
          PreviewRow(icon: Icons.checklist_rounded, title: 'Tarefas da casa', subtitle: 'Rotina da manhã, tarde e noite'),
          PreviewRow(icon: Icons.school_outlined, title: 'Responsabilidades escolares', subtitle: 'Materiais, atividades e compromissos'),
          PreviewRow(icon: Icons.stars_outlined, title: 'Bônus escolares', subtitle: 'Reconheça o esforço na escola'),
          PreviewRow(icon: Icons.card_giftcard_outlined, title: 'Recompensas', subtitle: 'Conquistas e recompensas da família'),
        ],
      );
}

class ProfilePreviewPage extends StatelessWidget {
  final String adminName;
  final VoidCallback onLogout;
  const ProfilePreviewPage({super.key, required this.adminName, required this.onLogout});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Perfil', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const CircleAvatar(radius: 28, backgroundColor: goldPale, child: Icon(Icons.person_outline, color: goldDark, size: 30)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(adminName, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16)),
                const Text('Administrador principal', style: TextStyle(color: muted, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 18),
          const PreviewRow(icon: Icons.settings_outlined, title: 'Configurações', subtitle: 'Preferências do aplicativo'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Sair da conta'),
            style: OutlinedButton.styleFrom(foregroundColor: ink, side: const BorderSide(color: line), padding: const EdgeInsets.all(15)),
          ),
        ],
      );
}

class SectionPreviewPage extends StatelessWidget {
  final String title;
  final IconData icon;
  const SectionPreviewPage({super.key, required this.title, required this.icon});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: goldPale, border: Border.all(color: line), borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                Icon(icon, color: goldDark, size: 42),
                const SizedBox(height: 12),
                Text(title, style: const TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Esta tela já está preparada para você avaliar o visual. As funções serão ativadas por etapas depois do seu teste.',
                    textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.45)),
              ]),
            ),
            const SizedBox(height: 22),
            const PreviewRow(icon: Icons.auto_awesome_outlined, title: 'Área da família', subtitle: 'A estrutura visual será refinada com seu feedback'),
          ],
        ),
      );
}

class FamilyCard extends StatelessWidget {
  final String familyName;
  const FamilyCard({super.key, required this.familyName});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: gold, width: 1.2), borderRadius: BorderRadius.circular(21)),
        child: Row(children: [
          Container(width: 49, height: 49, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.home_rounded, color: goldDark, size: 27)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(familyName, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Família cadastrada', style: TextStyle(color: muted, fontSize: 11)),
          ])),
          const Icon(Icons.verified_outlined, color: goldDark),
        ]),
      );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        Image.asset('assets/images/porquinho-original.webp', width: 190, height: 155, fit: BoxFit.contain),
        const SizedBox(height: 7),
        const Text('Mesada em Família', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
        const Text('CRESCENDO JUNTOS', style: TextStyle(letterSpacing: 2, fontSize: 9, color: goldDark, fontWeight: FontWeight.w800)),
      ]);
}

class BrandMini extends StatelessWidget {
  const BrandMini({super.key});
  @override
  Widget build(BuildContext context) => const Row(children: [
        Icon(Icons.account_balance_wallet_outlined, color: goldDark, size: 22),
        SizedBox(width: 8),
        Text('Mesada em Família', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: ink)),
      ]);
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w800)),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)),
      );
}

class StepHeading extends StatelessWidget {
  final String step;
  final String title;
  const StepHeading({super.key, required this.step, required this.title});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: goldPale, border: Border.all(color: line), borderRadius: BorderRadius.circular(30)),
            child: Text(step, style: const TextStyle(color: goldDark, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
        const SizedBox(height: 13),
        Text(title, style: const TextStyle(color: ink, fontSize: 23, fontWeight: FontWeight.w900)),
      ]);
}

class GoldButton extends StatelessWidget {
  final String text;
  final bool loading;
  final VoidCallback onPressed;
  const GoldButton({super.key, required this.text, required this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: FilledButton(
          onPressed: loading ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: goldDark,
            foregroundColor: Colors.white,
            disabledBackgroundColor: gold.withValues(alpha: .45),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: loading
              ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
      );
}

class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const MenuTile({super.key, required this.icon, required this.title, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(border: Border.all(color: line), borderRadius: BorderRadius.circular(19)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: goldDark, size: 22)),
              Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 13, height: 1.2)),
            ]),
          ),
        ),
      );
}

class PreviewRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const PreviewRow({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(17)),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: goldDark)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right, color: goldDark),
        ]),
      );
}

String cleanError(Object error) {
  final text = error.toString().replaceFirst('Exception: ', '');
  if (text.contains('email_not_found') || text.contains('INVALID_EMAIL')) return 'Confira o e-mail digitado.';
  if (text.contains('INVALID_PASSWORD') || text.contains('invalid credentials')) return 'E-mail ou senha incorretos.';
  if (text.contains('USER_ALREADY_EXISTS')) return 'Já existe uma conta com esse e-mail. Tente entrar.';
  return text;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, backgroundColor: ink),
  );
}
), '');
    final slug = '${baseSlug.isEmpty ? 'familia' : baseSlug}-${DateTime.now().millisecondsSinceEpoch}';
    final result = await _request(
      'organization/create',
      body: {'name': name.trim(), 'slug': slug},
      authenticated: true,
    );
    final organization = result['organization'];
    final id = result['id'] ?? (organization is Map ? organization['id'] : null);
    if (id == null) {
      throw Exception('A conta foi criada, mas não conseguimos confirmar a família. Entre novamente para continuar.');
    }
    return id.toString();
  }

  Future<void> signIn({required String email, required String password}) async {
    await _request('sign-in/email', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final cookie = await _cookie();
    if (cookie == null || cookie.isEmpty) {
      throw Exception('O servidor não retornou uma sessão. Tente novamente.');
    }
  }

  Future<bool> hasSession() async {
    final cookie = await _cookie();
    if (cookie == null || cookie.isEmpty) return false;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get-session'),
        headers: {'Cookie': cookie},
      );
      if (response.statusCode == 200 && response.body.isNotEmpty && response.body != 'null') {
        final data = jsonDecode(response.body);
        return data is Map && data['user'] != null;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Future<void> signOut() async {
    final cookie = await _cookie();
    if (cookie != null) {
      try {
        await http.post(
          Uri.parse('$baseUrl/sign-out'),
          headers: {'Cookie': cookie, 'Content-Type': 'application/json'},
          body: '{}',
        );
      } catch (_) {}
    }
    await _storage.delete(key: _cookieKey);
  }
}

class FamilyLocalData {
  static Future<void> save({required String family, required String admin}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('family_name', family.trim());
    await prefs.setString('admin_name', admin.trim());
  }

  static Future<String> familyName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('family_name') ?? 'Minha família';
  }

  static Future<String> adminName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('admin_name') ?? 'Administrador';
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(seconds: 5))..forward();
    _continue();
  }

  Future<void> _continue() async {
    await Future.delayed(const Duration(seconds: 5));
    if (!mounted) return;
    final signedIn = await AuthService().hasSession();
    if (!mounted) return;
    if (signedIn) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomePage()));
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            final lift = Curves.easeOutBack.transform(((t - .48) / .28).clamp(0.0, 1.0));
            final titleOpacity = ((t - .76) / .2).clamp(0.0, 1.0).toDouble();
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.translate(
                    offset: Offset(0, -lift * 10),
                    child: Transform.scale(
                      scale: 0.92 + (lift * .08),
                      child: Image.asset(
                        'assets/images/porquinho-original.webp',
                        width: 270,
                        height: 225,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Opacity(
                    opacity: titleOpacity,
                    child: const Column(
                      children: [
                        Text('Mesada em Família',
                            style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
                        SizedBox(height: 7),
                        Text('CRESCENDO JUNTOS',
                            style: TextStyle(color: goldDark, fontSize: 10, letterSpacing: 2.4, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool showPassword = false;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showMessage(context, 'Digite seu e-mail e sua senha.');
      return;
    }
    setState(() => loading = true);
    try {
      await AuthService().signIn(email: email.text, password: password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHomePage()));
    } catch (error) {
      if (mounted) showMessage(context, cleanError(error));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 22, 25, 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const BrandMark(),
                    const SizedBox(height: 32),
                    const Text('Bem-vindo de volta!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 8),
                    const Text('Entre para cuidar da organização da sua família.',
                        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 14)),
                    const SizedBox(height: 30),
                    const FieldLabel('E-mail'),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        hintText: 'Digite seu e-mail',
                        prefixIcon: Icon(Icons.mail_outline, color: goldDark),
                      ),
                    ),
                    const SizedBox(height: 17),
                    const FieldLabel('Senha'),
                    TextField(
                      controller: password,
                      obscureText: !showPassword,
                      decoration: InputDecoration(
                        hintText: 'Digite sua senha',
                        prefixIcon: const Icon(Icons.lock_outline, color: goldDark),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => showPassword = !showPassword),
                          icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: muted),
                        ),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showMessage(context, 'A recuperação de senha será incluída na próxima etapa.'),
                        child: const Text('Esqueci minha senha', style: TextStyle(color: goldDark, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GoldButton(text: 'Entrar', loading: loading, onPressed: _login),
                    const SizedBox(height: 13),
                    OutlinedButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateFamilyPage())),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: const BorderSide(color: gold, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Criar minha família', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 26),
                    const Text('Um espaço para cuidar, aprender e conquistar juntos.',
                        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class CreateFamilyPage extends StatefulWidget {
  const CreateFamilyPage({super.key});
  @override
  State<CreateFamilyPage> createState() => _CreateFamilyPageState();
}

class _CreateFamilyPageState extends State<CreateFamilyPage> {
  final adminName = TextEditingController();
  final familyName = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool showPassword = false;
  bool loading = false;

  @override
  void dispose() {
    adminName.dispose();
    familyName.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if ([adminName.text, familyName.text, email.text, password.text, confirm.text].any((v) => v.trim().isEmpty)) {
      showMessage(context, 'Preencha todos os campos para continuar.');
      return;
    }
    if (!email.text.contains('@')) {
      showMessage(context, 'Digite um e-mail válido.');
      return;
    }
    if (password.text.length < 8) {
      showMessage(context, 'A senha precisa ter pelo menos 8 caracteres.');
      return;
    }
    if (password.text != confirm.text) {
      showMessage(context, 'As senhas não coincidem.');
      return;
    }
    setState(() => loading = true);
    try {
      await AuthService().signUp(name: adminName.text.trim(), email: email.text, password: password.text);
      await FamilyLocalData.save(family: familyName.text, admin: adminName.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminHomePage()),
        (route) => false,
      );
    } catch (error) {
      if (mounted) showMessage(context, cleanError(error));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Criar minha família', style: TextStyle(fontWeight: FontWeight.w800))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
            children: [
              const StepHeading(step: 'PRIMEIRO ACESSO', title: 'Vamos criar seu espaço'),
              const SizedBox(height: 22),
              const FieldLabel('Seu nome'),
              TextField(controller: adminName, textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Como podemos te chamar?', prefixIcon: Icon(Icons.person_outline, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('Nome da família'),
              TextField(controller: familyName, textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Ex.: Família Oliveira', prefixIcon: Icon(Icons.home_outlined, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('E-mail do administrador principal'),
              TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false,
                  decoration: const InputDecoration(hintText: 'voce@exemplo.com', prefixIcon: Icon(Icons.mail_outline, color: goldDark))),
              const SizedBox(height: 16),
              const FieldLabel('Crie sua senha'),
              TextField(controller: password, obscureText: !showPassword,
                  decoration: InputDecoration(hintText: 'Mínimo de 8 caracteres', prefixIcon: const Icon(Icons.lock_outline, color: goldDark),
                    suffixIcon: IconButton(onPressed: () => setState(() => showPassword = !showPassword),
                      icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: muted)))),
              const SizedBox(height: 16),
              const FieldLabel('Confirme sua senha'),
              TextField(controller: confirm, obscureText: true,
                  decoration: const InputDecoration(hintText: 'Digite a senha novamente', prefixIcon: Icon(Icons.lock_outline, color: goldDark))),
              const SizedBox(height: 25),
              GoldButton(text: 'Criar família e continuar', loading: loading, onPressed: _create),
              const SizedBox(height: 14),
              const Text('Você será o administrador principal. Sua conta será criada com e-mail e senha.',
                  textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      );
}

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});
  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int selected = 0;
  String family = 'Minha família';
  String admin = 'Administrador';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([FamilyLocalData.familyName(), FamilyLocalData.adminName()]);
    if (mounted) setState(() { family = values[0]; admin = values[1]; });
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboard(familyName: family, adminName: admin, onOpen: _openSection),
      const ActivitiesPreviewPage(),
      ProfilePreviewPage(adminName: admin, onLogout: _logout),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const BrandMini(),
        actions: [
          IconButton(onPressed: () => showMessage(context, 'As notificações serão ativadas em uma próxima etapa.'),
              icon: const Icon(Icons.notifications_none_rounded, color: goldDark)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: pages[selected]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: goldPale,
        elevation: 2,
        selectedIndex: selected,
        onDestinationSelected: (index) => setState(() => selected = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: goldDark), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view, color: goldDark), label: 'Atividades'),
          NavigationDestination(icon: Icon(Icons.account_circle_outlined), selectedIcon: Icon(Icons.account_circle, color: goldDark), label: 'Perfil'),
        ],
      ),
    );
  }

  void _openSection(String title, IconData icon) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SectionPreviewPage(title: title, icon: icon)));
  }
}

class AdminDashboard extends StatelessWidget {
  final String familyName;
  final String adminName;
  final void Function(String, IconData) onOpen;
  const AdminDashboard({super.key, required this.familyName, required this.adminName, required this.onOpen});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('Olá, $adminName!', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 5),
          const Text('Sua família em um só lugar.', style: TextStyle(color: muted)),
          const SizedBox(height: 20),
          FamilyCard(familyName: familyName),
          const SizedBox(height: 24),
          const SectionTitle('Gerenciar família'),
          GridView.count(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.25,
            children: [
              MenuTile(icon: Icons.admin_panel_settings_outlined, title: 'Adicionar administrador', onTap: () => onOpen('Adicionar administrador', Icons.admin_panel_settings_outlined)),
              MenuTile(icon: Icons.child_care_rounded, title: 'Adicionar filho', onTap: () => onOpen('Adicionar filho', Icons.child_care_rounded)),
              MenuTile(icon: Icons.checklist_rounded, title: 'Tarefas da casa', onTap: () => onOpen('Tarefas da casa', Icons.checklist_rounded)),
              MenuTile(icon: Icons.school_outlined, title: 'Responsabilidades escolares', onTap: () => onOpen('Responsabilidades escolares', Icons.school_outlined)),
            ],
          ),
          const SizedBox(height: 23),
          const SectionTitle('Dinheiro e conquistas'),
          GridView.count(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.25,
            children: [
              MenuTile(icon: Icons.account_balance_wallet_outlined, title: 'Carteiras', onTap: () => onOpen('Carteiras', Icons.account_balance_wallet_outlined)),
              MenuTile(icon: Icons.stars_outlined, title: 'Bônus escolares', onTap: () => onOpen('Bônus escolares', Icons.stars_outlined)),
              MenuTile(icon: Icons.card_giftcard_outlined, title: 'Recompensas', onTap: () => onOpen('Recompensas', Icons.card_giftcard_outlined)),
              MenuTile(icon: Icons.receipt_long_outlined, title: 'Histórico', onTap: () => onOpen('Histórico', Icons.receipt_long_outlined)),
              MenuTile(icon: Icons.pets_outlined, title: 'Meu pet', onTap: () => onOpen('Meu pet', Icons.pets_outlined)),
              MenuTile(icon: Icons.settings_outlined, title: 'Configurações', onTap: () => onOpen('Configurações', Icons.settings_outlined)),
            ],
          ),
        ],
      );
}

class ActivitiesPreviewPage extends StatelessWidget {
  const ActivitiesPreviewPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text('Atividades', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          SizedBox(height: 6),
          Text('Acompanhe as áreas da rotina familiar.', style: TextStyle(color: muted)),
          SizedBox(height: 20),
          PreviewRow(icon: Icons.checklist_rounded, title: 'Tarefas da casa', subtitle: 'Rotina da manhã, tarde e noite'),
          PreviewRow(icon: Icons.school_outlined, title: 'Responsabilidades escolares', subtitle: 'Materiais, atividades e compromissos'),
          PreviewRow(icon: Icons.stars_outlined, title: 'Bônus escolares', subtitle: 'Reconheça o esforço na escola'),
          PreviewRow(icon: Icons.card_giftcard_outlined, title: 'Recompensas', subtitle: 'Conquistas e recompensas da família'),
        ],
      );
}

class ProfilePreviewPage extends StatelessWidget {
  final String adminName;
  final VoidCallback onLogout;
  const ProfilePreviewPage({super.key, required this.adminName, required this.onLogout});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Perfil', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const CircleAvatar(radius: 28, backgroundColor: goldPale, child: Icon(Icons.person_outline, color: goldDark, size: 30)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(adminName, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16)),
                const Text('Administrador principal', style: TextStyle(color: muted, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 18),
          const PreviewRow(icon: Icons.settings_outlined, title: 'Configurações', subtitle: 'Preferências do aplicativo'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Sair da conta'),
            style: OutlinedButton.styleFrom(foregroundColor: ink, side: const BorderSide(color: line), padding: const EdgeInsets.all(15)),
          ),
        ],
      );
}

class SectionPreviewPage extends StatelessWidget {
  final String title;
  final IconData icon;
  const SectionPreviewPage({super.key, required this.title, required this.icon});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: goldPale, border: Border.all(color: line), borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                Icon(icon, color: goldDark, size: 42),
                const SizedBox(height: 12),
                Text(title, style: const TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Esta tela já está preparada para você avaliar o visual. As funções serão ativadas por etapas depois do seu teste.',
                    textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.45)),
              ]),
            ),
            const SizedBox(height: 22),
            const PreviewRow(icon: Icons.auto_awesome_outlined, title: 'Área da família', subtitle: 'A estrutura visual será refinada com seu feedback'),
          ],
        ),
      );
}

class FamilyCard extends StatelessWidget {
  final String familyName;
  const FamilyCard({super.key, required this.familyName});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: gold, width: 1.2), borderRadius: BorderRadius.circular(21)),
        child: Row(children: [
          Container(width: 49, height: 49, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.home_rounded, color: goldDark, size: 27)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(familyName, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Família cadastrada', style: TextStyle(color: muted, fontSize: 11)),
          ])),
          const Icon(Icons.verified_outlined, color: goldDark),
        ]),
      );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        Image.asset('assets/images/porquinho-original.webp', width: 190, height: 155, fit: BoxFit.contain),
        const SizedBox(height: 7),
        const Text('Mesada em Família', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
        const Text('CRESCENDO JUNTOS', style: TextStyle(letterSpacing: 2, fontSize: 9, color: goldDark, fontWeight: FontWeight.w800)),
      ]);
}

class BrandMini extends StatelessWidget {
  const BrandMini({super.key});
  @override
  Widget build(BuildContext context) => const Row(children: [
        Icon(Icons.account_balance_wallet_outlined, color: goldDark, size: 22),
        SizedBox(width: 8),
        Text('Mesada em Família', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: ink)),
      ]);
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w800)),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)),
      );
}

class StepHeading extends StatelessWidget {
  final String step;
  final String title;
  const StepHeading({super.key, required this.step, required this.title});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: goldPale, border: Border.all(color: line), borderRadius: BorderRadius.circular(30)),
            child: Text(step, style: const TextStyle(color: goldDark, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
        const SizedBox(height: 13),
        Text(title, style: const TextStyle(color: ink, fontSize: 23, fontWeight: FontWeight.w900)),
      ]);
}

class GoldButton extends StatelessWidget {
  final String text;
  final bool loading;
  final VoidCallback onPressed;
  const GoldButton({super.key, required this.text, required this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: FilledButton(
          onPressed: loading ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: goldDark,
            foregroundColor: Colors.white,
            disabledBackgroundColor: gold.withValues(alpha: .45),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: loading
              ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
      );
}

class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const MenuTile({super.key, required this.icon, required this.title, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(border: Border.all(color: line), borderRadius: BorderRadius.circular(19)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: goldDark, size: 22)),
              Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 13, height: 1.2)),
            ]),
          ),
        ),
      );
}

class PreviewRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const PreviewRow({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(17)),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: goldPale, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: goldDark)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right, color: goldDark),
        ]),
      );
}

String cleanError(Object error) {
  final text = error.toString().replaceFirst('Exception: ', '');
  if (text.contains('email_not_found') || text.contains('INVALID_EMAIL')) return 'Confira o e-mail digitado.';
  if (text.contains('INVALID_PASSWORD') || text.contains('invalid credentials')) return 'E-mail ou senha incorretos.';
  if (text.contains('USER_ALREADY_EXISTS')) return 'Já existe uma conta com esse e-mail. Tente entrar.';
  return text;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, backgroundColor: ink),
  );
}
