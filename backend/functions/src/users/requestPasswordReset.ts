/**
 * requestPasswordReset — função CHAMÁVEL SEM LOGIN ("Esqueci a senha", passo 1).
 *
 * Manda para o e-mail um código de 6 números, que o verifyPasswordResetCode confere.
 *
 * Responde IGUAL exista ou não a conta, para ninguém descobrir quem usa o Clippo: a espera entre
 * envios vale para os dois casos, o envio também é conferido sem conta (Mailer.check) e a resposta
 * nunca sai antes de `minResponseMs`.
 *
 * Chamar de novo durante a espera não manda outro e-mail: devolve quanto falta, e o código já
 * enviado continua valendo.
 */
import { getAuth } from "firebase-admin/auth";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";

import { CALLABLE_OPTIONS, PASSWORD_RESET } from "../config";
import { db } from "../shared/admin";
import { MAIL_SECRETS, type MailMessage, mailer } from "../shared/mailer";
import { hashCode, newCode, planSend, resetId, unmatchableHash } from "./passwordReset";
import { passwordResetEmail } from "./passwordResetEmail";
import { RESET_SECRETS, readState, resetKey, resetRef, toDoc } from "./passwordResetStore";
import { ValidationError, normalizeEmail } from "./validation";

export interface RequestPasswordResetRequest {
  email: string;
}

export interface RequestPasswordResetResponse {
  /** Segundos até poder pedir outro. */
  resendInSeconds: number;
}

export const requestPasswordReset = onCall<
  RequestPasswordResetRequest,
  Promise<RequestPasswordResetResponse>
>({ ...CALLABLE_OPTIONS, secrets: [...MAIL_SECRETS, ...RESET_SECRETS] }, async (request) => {
  let email: string;
  try {
    email = normalizeEmail(request.data?.email);
  } catch (e) {
    if (e instanceof ValidationError) {
      throw new HttpsError("invalid-argument", e.message, { field: e.field });
    }
    throw e;
  }

  const minResponse = new Promise((resolve) => setTimeout(resolve, PASSWORD_RESET.minResponseMs));

  const key = resetKey();
  const id = resetId(key, email);
  const ref = resetRef(id);
  const code = newCode();
  const hasAccount = await accountExists(email);
  const codeHash = hasAccount ? hashCode(key, id, code) : unmatchableHash();

  // Reserva o envio antes de mandar: dois toques ao mesmo tempo não viram dois e-mails.
  const { decision, previous } = await db().runTransaction(async (tx) => {
    const current = readState(await tx.get(ref));
    const result = planSend(current, codeHash, Date.now());
    if (result.ok) tx.set(ref, toDoc(result.state));
    return { decision: result, previous: current };
  });

  if (!decision.ok) {
    throw new HttpsError(
      "resource-exhausted",
      decision.reason === "cooldown"
        ? "Espere um pouco para pedir outro código."
        : "Você pediu muitos códigos. Espere um pouco e tente de novo.",
      { reason: decision.reason, retryAfterSeconds: decision.retryAfterSeconds },
    );
  }

  try {
    if (hasAccount) await mailer().send(message(email, code));
    else await mailer().check();
  } catch (e) {
    // Só os códigos do erro: a mensagem do SMTP pode trazer o endereço da pessoa.
    const { code: errorCode, responseCode } = e as { code?: string; responseCode?: number };
    logger.error("requestPasswordReset: o e-mail não saiu", { errorCode, responseCode });
    // Desfaz a reserva: a pessoa pode tentar de novo sem esperar, e o código anterior volta a valer.
    await db().runTransaction(async (tx) => {
      if (readState(await tx.get(ref))?.codeHash !== codeHash) return;
      if (previous) tx.set(ref, toDoc(previous));
      else tx.delete(ref);
    });
    await minResponse;
    throw new HttpsError("internal", "Não deu para enviar o e-mail. Tente de novo daqui a pouco.", {
      reason: "send",
    });
  }

  await minResponse;
  return { resendInSeconds: PASSWORD_RESET.resendSeconds };
});

const message = (to: string, code: string): MailMessage => ({ to, ...passwordResetEmail(code) });

async function accountExists(email: string): Promise<boolean> {
  try {
    return !(await getAuth().getUserByEmail(email)).disabled;
  } catch (e) {
    if ((e as { code?: string }).code === "auth/user-not-found") return false;
    throw e;
  }
}
