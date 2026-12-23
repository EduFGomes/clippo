/** Leitura e gravação de `passwordResets/{id}` (regras em passwordReset.ts). */
import { type DocumentSnapshot, Timestamp } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";

import { IS_EMULATOR } from "../config";
import { db } from "../shared/admin";
import type { ResetState } from "./passwordReset";

const HOUR_MS = 60 * 60 * 1000;

/** Chave dos HMACs: um valor aleatório que ninguém precisa conhecer (docs/arquitetura.md). */
const passwordResetKey = defineSecret("PASSWORD_RESET_KEY");

export const RESET_SECRETS = IS_EMULATOR ? [] : [passwordResetKey];

export function resetKey(): string {
  if (IS_EMULATOR) return "chave-de-mentira-do-emulator";
  const key = passwordResetKey.value();
  if (!key) throw new Error("PASSWORD_RESET_KEY vazio no Secret Manager.");
  return key;
}

export const resetRef = (id: string) => db().doc(`passwordResets/${id}`);

export function readState(snap: DocumentSnapshot): ResetState | null {
  if (!snap.exists) return null;
  return {
    codeHash: snap.get("codeHash") as string | null,
    expiresAt: (snap.get("expiresAt") as Timestamp).toMillis(),
    attempts: snap.get("attempts") as number,
    sentAt: (snap.get("sentAt") as Timestamp[]).map((at) => at.toMillis()),
  };
}

export function toDoc(state: ResetState) {
  const last = Math.max(...state.sentAt);
  return {
    codeHash: state.codeHash,
    expiresAt: Timestamp.fromMillis(state.expiresAt),
    attempts: state.attempts,
    sentAt: state.sentAt.map((at) => Timestamp.fromMillis(at)),
    // Depois de uma hora o registro não serve para mais nada. O Firestore apaga sozinho
    // (política de TTL em firestore.indexes.json).
    purgeAt: Timestamp.fromMillis(last + HOUR_MS),
  };
}
