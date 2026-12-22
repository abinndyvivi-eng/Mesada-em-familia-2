import 'package:flutter/material.dart';

void main() => runApp(const MesadaApp());

const ink = Color(0xFF40384E);
const muted = Color(0xFF8D8498);
const lilac = Color(0xFF9A83C7);
const paleLilac = Color(0xFFF0EAF8);
const cream = Color(0xFFFFFCF6);
const gold = Color(0xFFD6B56F);
const green = Color(0xFF79A88D);

class MesadaApp extends StatelessWidget {
  const MesadaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Mesada em Família',
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: lilac, surface: cream),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: ink, elevation: 0),
    ),
    home: const SplashPage(),
  );
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override State<SplashPage> createState() => _SplashPageState();
}
class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  @override void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(seconds: 5))..forward();
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
    });
  }
  @override void dispose() { controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: AnimatedBuilder(animation: controller, builder: (context, _) {
      final t = controller.value;
      final lifting = ((t - .58) / .22).clamp(0.0, 1.0);
      final shake = t > .38 && t < .62 ? (t * 95).remainder(2) == 0 ? 3.0 : -3.0 : 0.0;
      final titleOpacity = ((t - .78) / .18).clamp(0.0, 1.0);
      return Stack(alignment: Alignment.center, children: [
        Positioned(top: 90, child: Opacity(opacity: t > .72 ? 1 : 0, child: const Text('✦     ✧       ✦', style: TextStyle(color: gold, fontSize: 25)))),
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(height: 150, child: Stack(alignment: Alignment.center, children: [
            Transform.translate(offset: Offset(-76, -lifting * 42), child: Opacity(opacity: t < .08 ? 0 : 1, child: const Text('💰', style: TextStyle(fontSize: 43)))),
            Transform.translate(offset: Offset(76, -lifting * 42), child: Opacity(opacity: t < .08 ? 0 : 1, child: const Text('💰', style: TextStyle(fontSize: 43)))),
            Transform.translate(offset: Offset(shake, t < .2 ? 12 : (t > .58 ? -lifting * 4 : 0)), child: Transform.scale(scale: 1 + (t > .58 && t < .8 ? .04 : 0), child: const Text('🐷', style: TextStyle(fontSize: 100)))),
            if (t > .58) Positioned(top: 0, child: Opacity(opacity: lifting, child: const Text('✨  ✨  ✨', style: TextStyle(fontSize: 24)))),
          ])),
          const SizedBox(height: 25),
          Opacity(opacity: titleOpacity, child: const Column(children: [
            Text('Mesada em Família', style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900)),
            SizedBox(height: 7),
            Text('CRESCENDO JUNTOS', style: TextStyle(color: gold, fontSize: 10, letterSpacing: 2.4, fontWeight: FontWeight.w800)),
          ])),
        ]),
      ]);
    }),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  bool showPassword = false;
  final user = TextEditingController();
  final pass = TextEditingController();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 24, 26, 28),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          const BrandMark(),
          const SizedBox(height: 25),
          const Text('Sua família,\nseu jeitinho de crescer.', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 27, height: 1.15, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 9),
          const Text('Organize tarefas, mesada e conquistas em um só lugar.',
            textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 14)),
          const SizedBox(height: 30),
          const Text('Entrar na minha família', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 17),
          const FieldLabel('Usuário ou e-mail'),
          TextField(controller: user, decoration: fieldDecoration('Digite seu usuário ou e-mail', Icons.person_outline)),
          const SizedBox(height: 15),
          const FieldLabel('Senha'),
          TextField(controller: pass, obscureText: !showPassword, decoration: fieldDecoration('Digite sua senha',
            Icons.lock_outline, suffix: IconButton(onPressed: ()=>setState(()=>showPassword=!showPassword),
              icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: muted)))),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: ()=>notice(context, 'Redefinição de senha será conectada na próxima etapa.'),
            child: const Text('Esqueci minha senha', style: TextStyle(color: lilac, fontWeight: FontWeight.w700)))),
          const SizedBox(height: 8),
          PrimaryButton(text: 'Entrar', onTap: ()=>notice(context, 'O acesso será ativado quando conectarmos a autenticação.')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: ()=>Navigator.push(context, MaterialPageRoute(builder: (_)=>const CreateFamilyPage())),
            style: OutlinedButton.styleFrom(foregroundColor: lilac, side: const BorderSide(color: lilac), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
            child: const Text('Criar uma família', style: TextStyle(fontWeight: FontWeight.w800))),
          const SizedBox(height: 26),
          const Text('Um espaço para cuidar, aprender e conquistar juntos ✨', textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12)),
        ],
      )),
    ))),
  );
}

class CreateFamilyPage extends StatelessWidget {
  const CreateFamilyPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Criar minha família', style: TextStyle(fontWeight: FontWeight.w800))),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(22), children: [
      const StepPill(step: 'ETAPA 1 DE 2', title: 'Vamos começar pela família'),
      const SizedBox(height: 22),
      const FieldLabel('Seu nome'),
      TextField(decoration: fieldDecoration('Como podemos te chamar?', Icons.person_outline)),
      const SizedBox(height: 16),
      const FieldLabel('Nome da família'),
      TextField(decoration: fieldDecoration('Ex.: Família Oliveira', Icons.home_outlined)),
      const SizedBox(height: 16),
      const FieldLabel('Crie seu nome de usuário'),
      TextField(decoration: fieldDecoration('Escolha um usuário', Icons.alternate_email)),
      const SizedBox(height: 16),
      const FieldLabel('Crie uma senha'),
      TextField(obscureText: true, decoration: fieldDecoration('Mínimo de 8 caracteres', Icons.lock_outline)),
      const SizedBox(height: 25),
      PrimaryButton(text: 'Continuar', onTap: ()=>notice(context, 'O cadastro será conectado à autenticação segura.')),
      const SizedBox(height: 12),
      const Text('Você será o administrador principal da família.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
    ])),
  );
}

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});
  @override Widget build(BuildContext context) => DashboardShell(
    title: 'Área do administrador', subtitle: 'Tudo organizado por aqui.',
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const FamilyCard(),
      const SizedBox(height: 18),
      const SectionTitle('Gerenciar família', trailing: 'ACESSOS'),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.18, children: [
        MenuTile(icon: Icons.admin_panel_settings_outlined, title: 'Convidar administrador', color: paleLilac, onTap: ()=>push(context,const InvitePage(isAdmin:true))),
        MenuTile(icon: Icons.child_care_rounded, title: 'Adicionar filho', color: const Color(0xFFFFF2D9), onTap: ()=>push(context,const InvitePage(isAdmin:false))),
        MenuTile(icon: Icons.checklist_rounded, title: 'Tarefas da casa', color: const Color(0xFFEAF3EC)),
        MenuTile(icon: Icons.school_outlined, title: 'Responsabilidades escolares', color: const Color(0xFFE9F0FA)),
      ]),
      const SizedBox(height: 20),
      const SectionTitle('Dinheiro e conquistas'),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.18, children: [
        MenuTile(icon: Icons.account_balance_wallet_outlined, title: 'Carteiras', color: const Color(0xFFFFF2D9)),
        MenuTile(icon: Icons.star_outline_rounded, title: 'Bônus escolares', color: paleLilac),
        MenuTile(icon: Icons.card_giftcard_outlined, title: 'Recompensas', color: const Color(0xFFEAF3EC)),
        MenuTile(icon: Icons.storefront_outlined, title: 'Brechó da família', color: const Color(0xFFE9F0FA)),
        MenuTile(icon: Icons.flag_outlined, title: 'Metas', color: paleLilac),
        MenuTile(icon: Icons.receipt_long_outlined, title: 'Histórico', color: const Color(0xFFFFF2D9)),
      ]),
      const SizedBox(height: 20),
      const SectionTitle('Personalização'),
      Row(children: [
        Expanded(child: MenuTile(icon: Icons.pets_outlined, title: 'Mascotes', color: paleLilac)),
        const SizedBox(width: 12),
        Expanded(child: MenuTile(icon: Icons.settings_outlined, title: 'Configurações', color: const Color(0xFFE9F0FA))),
      ]),
    ]),
  );
}

class ChildHomePage extends StatelessWidget {
  const ChildHomePage({super.key});
  @override Widget build(BuildContext context) => DashboardShell(
    title: 'Meu cantinho', subtitle: 'Cada conquista conta! ✨',
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors:[Color(0xFFE9DDF7),Color(0xFFF9EED7)]), borderRadius: BorderRadius.circular(24)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Minha carteira', style: TextStyle(color: ink, fontWeight: FontWeight.w700)),
          SizedBox(height: 8), Text('R$ 0,00', style: TextStyle(fontSize: 32, color: ink, fontWeight: FontWeight.w900)),
          Text('Seu saldo aparece aqui 💜', style: TextStyle(color: muted, fontSize: 12)),
        ])),
      const SizedBox(height: 20),
      const SectionTitle('Meu dia'),
      GridView.count(shrinkWrap:true, physics:const NeverScrollableScrollPhysics(), crossAxisCount:2, crossAxisSpacing:12, mainAxisSpacing:12, childAspectRatio:1.15, children:[
        MenuTile(icon:Icons.check_circle_outline,title:'Minhas tarefas',color:paleLilac),
        MenuTile(icon:Icons.school_outlined,title:'Escola',color:const Color(0xFFE9F0FA)),
        MenuTile(icon:Icons.flag_outlined,title:'Minhas metas',color:const Color(0xFFFFF2D9)),
        MenuTile(icon:Icons.card_giftcard_outlined,title:'Recompensas',color:const Color(0xFFEAF3EC)),
        MenuTile(icon:Icons.storefront_outlined,title:'Brechó',color:paleLilac),
        MenuTile(icon:Icons.receipt_long_outlined,title:'Meu histórico',color:const Color(0xFFFFF2D9)),
      ]),
      const SizedBox(height:20),
      const SectionTitle('Meu mascote'),
      const MascotCard(),
    ]),
  );
}

class InvitePage extends StatelessWidget {
  final bool isAdmin;
  const InvitePage({super.key, required this.isAdmin});
  @override Widget build(BuildContext context) {
    final role = isAdmin ? 'administrador' : 'filho(a)';
    return Scaffold(appBar:AppBar(title:Text(isAdmin?'Convidar administrador':'Adicionar filho',style:const TextStyle(fontWeight:FontWeight.w800))),
      body:ListView(padding:const EdgeInsets.all(22),children:[
        StepPill(step:'NOVO ACESSO',title:'Criar acesso para $role'),
        const SizedBox(height:20),
        const FieldLabel('Nome'),
        TextField(decoration:fieldDecoration('Nome completo',Icons.person_outline)),
        const SizedBox(height:15),
        const FieldLabel('Nome de usuário'),
        TextField(decoration:fieldDecoration('Será usado para entrar',Icons.alternate_email)),
        const SizedBox(height:15),
        const FieldLabel('Senha inicial'),
        TextField(obscureText:true,decoration:fieldDecoration('Crie uma senha provisória',Icons.lock_outline)),
        const SizedBox(height:15),
        const FieldLabel('Família'),
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:paleLilac,borderRadius:BorderRadius.circular(15)),child:const Row(children:[Icon(Icons.home_outlined,color:lilac),SizedBox(width:10),Text('Vinculado à família atual',style:TextStyle(color:ink,fontWeight:FontWeight.w700))])),
        const SizedBox(height:24),
        PrimaryButton(text:'Criar acesso',onTap:()=>notice(context,'A criação de contas será ativada junto com o backend seguro.')),
        const SizedBox(height:12),
        const Text('Cada pessoa terá seu próprio usuário e senha. A senha será protegida pela autenticação; não ficará visível para outros membros.',style:TextStyle(color:muted,fontSize:12,height:1.4)),
      ]));
  }
}

class DashboardShell extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const DashboardShell({super.key,required this.title,required this.subtitle,required this.child});
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const BrandMini(),actions:[IconButton(onPressed:()=>notice(context,'Notificações serão ativadas em uma próxima etapa.'),icon:const Icon(Icons.notifications_none_rounded)),const SizedBox(width:8)]),
    body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(20,8,20,28),children:[
      Text(title,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:ink)),
      const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:muted)),
      const SizedBox(height:20),child,
    ])),
    bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,elevation:5,selectedIndex:0,onDestinationSelected:(i)=>notice(context,'Esta área será conectada em etapas.'),destinations:const[
      NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'Início'),
      NavigationDestination(icon:Icon(Icons.checklist_outlined),label:'Atividades'),
      NavigationDestination(icon:Icon(Icons.account_circle_outlined),label:'Perfil'),
    ]),
  );
}

class FamilyCard extends StatelessWidget {
  const FamilyCard({super.key});
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:ink.withOpacity(.06),blurRadius:18,offset:const Offset(0,6))]),
    child:Row(children:[Container(width:52,height:52,decoration:BoxDecoration(color:paleLilac,borderRadius:BorderRadius.circular(17)),child:const Icon(Icons.home_rounded,color:lilac,size:28)),const SizedBox(width:13),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Minha família',style:TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:16)),SizedBox(height:4),Text('Código de acesso aparecerá aqui',style:TextStyle(color:muted,fontSize:11))])),IconButton(onPressed:()=>notice(context,'O código da família será gerado automaticamente.'),icon:const Icon(Icons.copy_rounded,color:lilac))]));
}

class MascotCard extends StatelessWidget {
  const MascotCard({super.key});
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(22)),child:const Row(children:[Text('🐷',style:TextStyle(fontSize:48)),SizedBox(width:15),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Seu porquinho companheiro',style:TextStyle(color:ink,fontWeight:FontWeight.w800)),SizedBox(height:4),Text('Cuide das suas conquistas e desbloqueie novos mascotes!',style:TextStyle(color:muted,fontSize:12))]))]));
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override Widget build(BuildContext context)=>Column(children:[
    Container(width:88,height:88,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE8DDF5),Color(0xFFFFF0D2)]),borderRadius:BorderRadius.circular(28)),child:const Center(child:Text('🐷',style:TextStyle(fontSize:48)))),
    const SizedBox(height:12),const Text('Mesada em Família',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:ink)),
    const Text('CRESCENDO JUNTOS',style:TextStyle(letterSpacing:2,fontSize:9,color:gold,fontWeight:FontWeight.w800)),
  ]);
}
class BrandMini extends StatelessWidget {
  const BrandMini({super.key});
  @override Widget build(BuildContext context)=>const Row(children:[Text('🐷',style:TextStyle(fontSize:24)),SizedBox(width:8),Text('Mesada em Família',style:TextStyle(fontSize:15,fontWeight:FontWeight.w900,color:ink))]);
}
class FieldLabel extends StatelessWidget {
  final String text; const FieldLabel(this.text,{super.key});
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:8),child:Text(text,style:const TextStyle(color:ink,fontSize:13,fontWeight:FontWeight.w800)));
}
class SectionTitle extends StatelessWidget {
  final String text; final String? trailing; const SectionTitle(this.text,{super.key,this.trailing});
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Row(children:[Expanded(child:Text(text,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:ink))),if(trailing!=null)Text(trailing!,style:const TextStyle(fontSize:9,letterSpacing:1.2,color:gold,fontWeight:FontWeight.w900))]));
}
class StepPill extends StatelessWidget {
  final String step,title; const StepPill({super.key,required this.step,required this.title});
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:6),decoration:BoxDecoration(color:paleLilac,borderRadius:BorderRadius.circular(30)),child:Text(step,style:const TextStyle(color:lilac,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1))),const SizedBox(height:13),Text(title,style:const TextStyle(color:ink,fontSize:23,fontWeight:FontWeight.w900))]);
}
class PrimaryButton extends StatelessWidget {
  final String text; final VoidCallback onTap; const PrimaryButton({super.key,required this.text,required this.onTap});
  @override Widget build(BuildContext context)=>SizedBox(height:54,child:FilledButton(onPressed:onTap,style:FilledButton.styleFrom(backgroundColor:lilac,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(17))),child:Text(text,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:15))));
}
class MenuTile extends StatelessWidget {
  final IconData icon; final String title; final Color color; final VoidCallback? onTap;
  const MenuTile({super.key,required this.icon,required this.title,required this.color,this.onTap});
  @override Widget build(BuildContext context)=>Material(color:Colors.white,borderRadius:BorderRadius.circular(20),child:InkWell(onTap:onTap??()=>notice(context,'Esta função ficará disponível em uma próxima etapa.'),borderRadius:BorderRadius.circular(20),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Container(width:43,height:43,decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(14)),child:Icon(icon,color:ink,size:23)),Text(title,style:const TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:13,height:1.2))]))));
}
InputDecoration fieldDecoration(String hint,IconData icon,{Widget? suffix})=>InputDecoration(hintText:hint,hintStyle:const TextStyle(color:Color(0xFFB2AAB9),fontSize:13),prefixIcon:Icon(icon,color:muted,size:20),suffixIcon:suffix,filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(horizontal:15,vertical:17),border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:const BorderSide(color:Color(0xFFEDE7F1))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:const BorderSide(color:lilac,width:1.5)));
void notice(BuildContext context,String message)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message),behavior:SnackBarBehavior.floating,backgroundColor:ink));
void push(BuildContext context,Widget page)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
