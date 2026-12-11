# App Privacy (rótulo de privacidade da App Store)

Respondido em 08/11/2026, conferido no código: Analytics, Crashlytics, Push (FCM), AdMob, lista compartilhada
(`lista_*` no banco) e "Fale com a gente" (`enviar_sugestao`). Sem login. Equivale ao
[formulário da Play](../seguranca-dos-dados.md).

**10/12/2026 (versão 0.13.2): o app passou a pedir o rastreamento (ATT)** para o AdMob mostrar anúncio personalizado
a quem permitir. Os dados que o Google usa para isso (Device ID/IDFA, Advertising Data, Product Interaction e
Coarse Location, todos para Third-Party Advertising) passaram a **"Tracking: Yes"**. Com o app pedindo ATT e o rótulo
dizendo "sem rastreamento", a Apple recusa a versão (diretriz 5.1.2): o rótulo muda **antes** de mandar a 0.13.2 à revisão (feito e publicado no App Store Connect em 10/12/2026).

- Privacy Policy URL: `https://www.promocaonamao.com.br/privacidade`
- "Do you or your third-party partners collect data from this app?" **Yes**

| Tipo de dado | Purposes | Linked to identity? | Tracking? |
|---|---|---|---|
| Contact Info → Email Address | App Functionality | **Yes** | No |
| Contact Info → Phone Number | App Functionality | **Yes** | No |
| Search History (a partir da 0.13.4) | Analytics, App Functionality | No | No |
| User Content → Customer Support | App Functionality | No | No |
| User Content → Other User Content | App Functionality | No | No |
| Identifiers → Device ID | App Functionality, Analytics, Third-Party Advertising | No | **Yes** |
| Usage Data → Product Interaction | Analytics, Third-Party Advertising | No | **Yes** |
| Usage Data → Advertising Data | Third-Party Advertising | No | **Yes** |
| Location → Coarse Location | Third-Party Advertising, Analytics, App Functionality, Product Personalization | No | **Yes** |
| Diagnostics → Crash Data | App Functionality | No | No |
| Diagnostics → Performance Data | App Functionality, Analytics | No | No |
| Diagnostics → Other Diagnostic Data | App Functionality, Analytics | No | No |

Não declarados, de propósito:
- **Precise Location**: o GPS só ordena os mercados por distância no aparelho; não sai do celular.
- **Search History** até a 0.13.3: o termo ia ao banco sem ser gravado. A 0.13.4 passa a contar os termos de forma
  agregada (migration 35, sem quem buscou): declarar **antes** de mandar a 0.13.4 à revisão (linha na tabela acima).
- Name, Financial, Health, Contacts, Browsing History, Purchases, Sensitive Info: não coletados.

Mudar se: entrar login → quase tudo vira "Linked: Yes"; sair o ATT → os quatro "Tracking: Yes" voltam a "No".
