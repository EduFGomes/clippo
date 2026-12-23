/**
 * verifyPasswordResetCode — função CHAMÁVEL SEM LOGIN ("Esqueci a senha", passo 2).
 *
 * Confere o código que chegou no e-mail. Certo: o código deixa de valer e a resposta traz o
 * `oobCode` oficial do Firebase Auth, com o qual o app troca a senha direto no Auth
 * (`confirmPasswordReset`). Assim a senha nunca passa por uma Function, e a PASSWORD_POLICY vale.
 *
 * O `oobCode` é a chave para trocar a senha: nunca vai para o log.
 */
import { getAuth } from "firebase-admin/auth";
import { HttpsError, onCall } from "firebase-functions/v2/https";

import { CALLABLE_OPTIONS } from "../config";
import { db } from "../shared/admin";
import { type CodeOutcome, checkCode, hashCode, resetId } from "./passwordReset";
import { RESET_SECRETS, readState, resetKey, resetRef, toDoc } from "./passwordResetStore";
import { ValidationError, normalizeEmail, normalizeResetCode } from "./validation";

export interface VerifyPasswordResetCodeRequest {
  email: string;
  code: string;
}

export interface VerifyPasswordResetCodeResponse {
  oobCode: string;
}

const MESSAGES: Record<Exclude<CodeOutcome, "ok">, string> = {
  wrong: "Código errado. Confira o e-mail mais recente.",
  expired: "Esse código não vale mais. Peça outro.",
  exhausted: "Muitas tentativas erradas. Peça outro código.",
};

export const verifyPasswordResetCode = onCall<
  VerifyPasswordResetCodeRequest,
  Promise<VerifyPasswordResetCodeResponse>
>({ ...CALLABLE_OPTIONS, secrets: RESET_SECRETS }, async (request) => {
  let email: string;
  let code: string;
  try {
    email = normalizeEmail(request.data?.email);
    code = normalizeResetCode(request.data?.code);
  } catch (e) {
    if (e instanceof ValidationError) {
      throw new HttpsError("invalid-argument", e.message, { field: e.field });
    }
    throw e;
  }

  const key = resetKey();
  const id = resetId(key, email);
  const ref = resetRef(id);

  // Na transação, tentativas simultâneas contam uma a uma e só uma usa o código. O erro sai
  // depois dela: lançar aqui dentro desfaria a contagem.
  const outcome = await db().runTransaction(async (tx) => {
    const result = checkCode(readState(await tx.get(ref)), hashCode(key, id, code), Date.now());
    if (result.state) tx.set(ref, toDoc(result.state));
    return result.outcome;
  });
  if (outcome !== "ok") throw rejected(outcome);

  const oobCode = new URL(await resetLink(email)).searchParams.get("oobCode");
  if (!oobCode) throw new Error("generatePasswordResetLink veio sem oobCode");
  return { oobCode };
});

const rejected = (outcome: Exclude<CodeOutcome, "ok">) =>
  new HttpsError("failed-precondition", MESSAGES[outcome], { field: "code", reason: outcome });

async function resetLink(email: string): Promise<string> {
  try {
    return await getAuth().generatePasswordResetLink(email);
  } catch (e) {
    // A conta foi excluída entre o pedido e o código.
    const code = (e as { code?: string }).code;
    if (code === "auth/email-not-found" || code === "auth/user-not-found") throw rejected("expired");
    throw e;
  }
}
