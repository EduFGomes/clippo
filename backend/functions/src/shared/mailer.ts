/**
 * Envio de e-mail. Quem envia só conhece a interface Mailer; trocar de provedor é mexer aqui e
 * em MAIL (config.ts).
 *
 * No Emulator nada sai de verdade: o e-mail aparece no log e na coleção `emulatorMail`
 * (http://localhost:4000 › Firestore), que os testes de ponta a ponta leem.
 *
 * Nunca escreva no log do projeto real o destinatário nem o conteúdo: eles levam o código.
 */
import { FieldValue } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { defineSecret } from "firebase-functions/params";
import { createTransport } from "nodemailer";

import { IS_EMULATOR, MAIL } from "../config";
import { db } from "./admin";

export interface MailMessage {
  to: string;
  subject: string;
  /** Versão em texto puro (leitores simples e filtros de spam). */
  text: string;
  html: string;
}

export interface Mailer {
  send(message: MailMessage): Promise<void>;
  /** Confere se dá para enviar (conexão e senha), sem mandar nada. */
  check(): Promise<void>;
}

/** Senha do SMTP (no Gmail, a "senha de app"). Grave com: firebase functions:secrets:set MAIL_PASSWORD */
const mailPassword = defineSecret("MAIL_PASSWORD");

/** Segredos que a Function que envia e-mail precisa declarar. O Emulator não usa nenhum. */
export const MAIL_SECRETS = IS_EMULATOR ? [] : [mailPassword];

class SmtpMailer implements Mailer {
  private readonly transport = createTransport({
    host: MAIL.host,
    port: MAIL.port,
    secure: true,
    auth: { user: MAIL.address, pass: mailPassword.value() },
    connectionTimeout: 10_000,
    greetingTimeout: 10_000,
    socketTimeout: 15_000,
  });

  async send(message: MailMessage): Promise<void> {
    await this.transport.sendMail({ from: { name: MAIL.name, address: MAIL.address }, ...message });
  }

  async check(): Promise<void> {
    await this.transport.verify();
  }
}

class EmulatorMailer implements Mailer {
  async send(message: MailMessage): Promise<void> {
    logger.info(`[Emulator] e-mail para ${message.to}: ${message.subject}\n${message.text}`);
    await db().collection("emulatorMail").add({ ...message, createdAt: FieldValue.serverTimestamp() });
  }

  async check(): Promise<void> {}
}

export function mailer(): Mailer {
  if (IS_EMULATOR) return new EmulatorMailer();
  if (!MAIL.address) throw new Error("MAIL.address vazio em config.ts: ninguém para enviar o e-mail.");
  return new SmtpMailer();
}
