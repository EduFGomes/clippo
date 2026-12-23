/**
 * O e-mail do código, na voz e nas cores do Clippo (docs/design.md). Estilos direto nas tags e
 * tabela no layout: é o que os leitores de e-mail aceitam. Cores de `ClippoBrand` e do tema claro
 * de app/lib/core/theme/clippo_tokens.dart.
 */
import { PASSWORD_RESET } from "../config";

export function passwordResetEmail(code: string): { subject: string; text: string; html: string } {
  const validity = `Ele vale por ${PASSWORD_RESET.codeTtlMinutes} minutos.`;
  const ignore = "Se não foi você, ignore este e-mail: sua senha continua a mesma.";
  const secret = "Não passe este código para ninguém. O Clippo nunca vai pedir isso por mensagem.";

  return {
    subject: "Seu código para criar outra senha",
    text: [
      "CLIPPO \\O/",
      "",
      "Seu código para criar outra senha:",
      "",
      code,
      "",
      `Digite no app. ${validity}`,
      "",
      secret,
      ignore,
      "",
    ].join("\n"),
    html: `<!doctype html>
<html lang="pt-BR">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Seu código do Clippo</title></head>
<body style="margin:0;padding:0;background:#FBF4F0;font-family:Archivo,Helvetica,Arial,sans-serif;color:#241014;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#FBF4F0;">
<tr><td align="center" style="padding:32px 16px;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:440px;background:#FFFFFF;border-radius:18px;overflow:hidden;">
<tr><td style="background:#741A2F;padding:20px 28px;font-family:Anton,Impact,'Arial Narrow',sans-serif;font-size:20px;letter-spacing:3px;color:#FFF1E8;">CLIPPO <span style="color:#FFC6A8;">\\O/</span></td></tr>
<tr><td style="padding:28px;">
<p style="margin:0 0 18px;font-size:16px;line-height:1.4;">Seu código para criar outra senha:</p>
<p style="margin:0 0 18px;font-size:36px;font-weight:700;line-height:1.2;letter-spacing:8px;color:#741A2F;">${code}</p>
<p style="margin:0 0 18px;font-size:16px;line-height:1.4;">Digite no app. ${validity}</p>
<p style="margin:0;font-size:14px;line-height:1.45;color:#6B5A5D;">${secret}<br>${ignore}</p>
</td></tr>
</table>
</td></tr>
</table>
</body>
</html>`,
  };
}
