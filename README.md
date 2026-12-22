# Mesada em Família 2.0

Aplicativo Android desenvolvido em Flutter e Dart.

## Direção do projeto
- Flutter (Android primeiro), interface mobile-first.
- Identidade visual baseada nas referências aprovadas: tons claros, lilás, dourado suave, cartões arredondados e mascotes.
- Interface completa desde a primeira versão; funcionalidades serão conectadas e testadas por etapas.
- Não reutilizar nem alterar o repositório da versão anterior.

## Primeira etapa
1. Login e cadastro do administrador principal.
2. Criação da família e geração de código de acesso.
3. Convite de até mais um administrador.
4. Cadastro de filhos com credenciais individuais.
5. Separação segura das áreas de administrador e criança.

## Regras importantes
- Cada criança terá uma única carteira.
- Senhas nunca serão armazenadas em texto puro.
- O código da família não substitui autenticação.
- Recursos ainda não conectados devem ser identificados como indisponíveis/em breve, sem simular operações concluídas.

## Estrutura
- `lib/main.dart`: entrada e interface inicial.
- `pubspec.yaml`: dependências Flutter.
