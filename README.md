# Mesada em Família 2.0

Aplicativo familiar multiplataforma desenvolvido em Flutter: Android e iPhone.

## Direção visual
- Seguir as telas principais e referências visuais aprovadas pela criadora.
- Paleta clara em creme, branco, lilás e dourado suave, com cartões arredondados e sombras delicadas.
- O mascote porquinho deve usar a ilustração original da criadora. Não substituir por emoji, ícone genérico ou desenho gerado.
- Tudo relacionado ao mascote fica dentro da página **Meu pet**.
- Não existem páginas de Metas ou Brechó.

## Arquitetura
- **Neon:** autenticação, contas individuais, nomes de usuário e senhas, criação/vínculo da família e permissões de acesso.
- **Supabase:** dados e regras das funcionalidades do app, como tarefas domésticas, responsabilidades escolares, descontos, pagamentos, bônus escolares, carteira única por criança, recompensas e histórico.
- **Flutter:** interface e experiência Android/iOS.

## Regras principais
- Cada pessoa tem seu próprio acesso.
- O administrador principal cadastra o segundo administrador e as crianças, criando as credenciais individuais; não é convite por link.
- No máximo dois administradores por família.
- Cada criança tem uma única carteira e um único saldo.
- Senhas nunca são armazenadas em texto puro.
- O código da família não substitui autenticação.
- Não marcar operações como concluídas se ainda não estiverem conectadas ao backend.

## Desenvolvimento por etapas
1. Corrigir as telas principais e concluir o primeiro login.
2. Criar família e cadastrar os acessos dos membros.
3. Conectar os dados de tarefas, escola, carteira, bônus, pagamentos, recompensas e histórico.
4. Construir e testar as demais telas aos poucos, nas áreas de administrador e criança.

## Observação sobre a compilação
O workflow de CI gera os projetos nativos Android e iOS com Flutter, valida o código e produz os artefatos de teste.
