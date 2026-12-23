/**
 * Regras da recuperação de senha por código, sem Firebase (testadas em passwordReset.test.ts).
 *
 * Um documento por e-mail em `passwordResets/{id}`. Nem o e-mail nem o código são guardados: o id
 * é o HMAC do e-mail e `codeHash` é o HMAC do código, com uma chave que só existe no Secret
 * Manager. Sem ela, um código de 6 números seria descoberto testando um milhão de opções.
 */
import { createHmac, randomBytes, randomInt, timingSafeEqual } from "node:crypto";

import { PASSWORD_RESET } from "../config";
import { RESET_CODE_LENGTH } from "./validation";

const HOUR_MS = 60 * 60 * 1000;

/** O que fica guardado, com os horários em milissegundos. */
export interface ResetState {
  /** Nulo = código já usado. */
  codeHash: string | null;
  expiresAt: number;
  attempts: number;
  /** Envios da última hora (para a espera e o teto). */
  sentAt: number[];
}

const hmac = (key: string, ...parts: string[]) =>
  createHmac("sha256", key).update(parts.join("\n")).digest("hex");

export const resetId = (key: string, email: string) => hmac(key, "email", email);

export const hashCode = (key: string, id: string, code: string) => hmac(key, "code", id, code);

/** Código sorteado com gerador criptográfico, com zeros à esquerda ("004217"). */
export const newCode = () =>
  randomInt(10 ** RESET_CODE_LENGTH)
    .toString()
    .padStart(RESET_CODE_LENGTH, "0");

/** Para e-mail sem conta: um valor que nenhum código de 6 números alcança. */
export const unmatchableHash = () => randomBytes(32).toString("hex");

export type SendDecision =
  | { ok: true; state: ResetState }
  | { ok: false; reason: "cooldown" | "hourly"; retryAfterSeconds: number };

/** Pode mandar outro código agora? Se pode, devolve o que gravar (o código anterior deixa de valer). */
export function planSend(current: ResetState | null, codeHash: string, now: number): SendDecision {
  const recent = (current?.sentAt ?? []).filter((at) => at > now - HOUR_MS).sort((a, b) => a - b);
  const wait = (until: number) => Math.max(1, Math.ceil((until - now) / 1000));

  if (recent.length >= PASSWORD_RESET.maxPerHour) {
    return { ok: false, reason: "hourly", retryAfterSeconds: wait(recent[0] + HOUR_MS) };
  }
  const next = (recent.at(-1) ?? 0) + PASSWORD_RESET.resendSeconds * 1000;
  if (next > now) return { ok: false, reason: "cooldown", retryAfterSeconds: wait(next) };

  return {
    ok: true,
    state: {
      codeHash,
      expiresAt: now + PASSWORD_RESET.codeTtlMinutes * 60 * 1000,
      attempts: 0,
      sentAt: [...recent, now],
    },
  };
}

export type CodeOutcome = "ok" | "wrong" | "expired" | "exhausted";

/** Confere o código. `state` é o que gravar depois (tentativa contada ou código usado). */
export function checkCode(
  current: ResetState | null,
  codeHash: string,
  now: number,
): { outcome: CodeOutcome; state: ResetState | null } {
  if (!current?.codeHash || current.expiresAt <= now) return { outcome: "expired", state: null };
  if (current.attempts >= PASSWORD_RESET.maxAttempts) return { outcome: "exhausted", state: null };

  if (timingSafeEqual(Buffer.from(current.codeHash, "hex"), Buffer.from(codeHash, "hex"))) {
    return { outcome: "ok", state: { ...current, codeHash: null } };
  }
  const attempts = current.attempts + 1;
  return {
    outcome: attempts >= PASSWORD_RESET.maxAttempts ? "exhausted" : "wrong",
    state: { ...current, attempts },
  };
}
