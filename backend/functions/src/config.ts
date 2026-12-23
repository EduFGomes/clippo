/**
 * Configuração compartilhada por todas as funções.
 *
 * Regiões (D4, decidido pelo grupo em 09/11/2026; antes era tudo em us-east1):
 * - REGION: Firestore e todas as funções, em São Paulo, para o app responder rápido.
 *   A região do Firestore não muda depois de criada.
 * - STORAGE_REGION: só o bucket do Storage fica nos EUA, porque a cota gratuita
 *   do Cloud Storage só existe em us-central1, us-east1 e us-west1.
 *   Gatilhos do Storage (ex.: onVideoUploaded) precisam rodar na MESMA região do
 *   bucket, então usam STORAGE_REGION.
 */
export const REGION = "southamerica-east1";
export const STORAGE_REGION = "us-east1";

/** Limite de instâncias simultâneas por função: protege contra gasto inesperado. */
export const MAX_INSTANCES = 10;

/** Rodando no Emulator local, e não no projeto real. */
export const IS_EMULATOR = process.env.FUNCTIONS_EMULATOR === "true";

/**
 * Opções de toda Function chamável pelo app (onCall).
 *
 * enforceAppCheck: recusa chamadas sem um token válido do App Check, ou seja, que não
 * vieram do app de verdade (ex.: um script usando as chaves de firebase_options.dart).
 * Desligado no Emulator (FUNCTIONS_EMULATOR="true"), que não emite tokens do App Check.
 */
export const CALLABLE_OPTIONS = {
  enforceAppCheck: !IS_EMULATOR,
};

/**
 * Recuperação de senha por código (users/requestPasswordReset e users/verifyPasswordResetCode).
 * Limites fáceis de mudar; o tamanho do código (6) fica em users/validation.ts, igual ao do app.
 */
export const PASSWORD_RESET = {
  /** Quanto tempo o código vale. O e-mail e a tela do código dizem "10 minutos". */
  codeTtlMinutes: 10,
  /** Tentativas erradas até o código deixar de valer. */
  maxAttempts: 5,
  /** Espera entre um envio e outro para o mesmo e-mail. */
  resendSeconds: 60,
  /** Envios por hora para o mesmo e-mail. */
  maxPerHour: 5,
  /**
   * Tempo mínimo de resposta do pedido. Enviar um e-mail demora; sem isto, a resposta rápida
   * contaria que aquele e-mail não tem conta.
   */
  minResponseMs: 3000,
} as const;

/**
 * Quem envia os e-mails do Clippo (SMTP). O endereço não é segredo (aparece em todo e-mail);
 * a senha é, e fica no Secret Manager (MAIL_PASSWORD, em shared/mailer.ts).
 *
 * Um Gmail só do Clippo, com senha de app (escolhido pelo usuário em 23/12/2026; D20). Para trocar
 * de provedor SMTP: mude host, port e address, e grave a senha nova em MAIL_PASSWORD.
 */
export const MAIL = {
  host: "smtp.gmail.com",
  port: 465,
  /** Remetente e login do SMTP. Vazio = envio desligado (o app diz que não deu para enviar). */
  address: "clippo.app@gmail.com",
  name: "Clippo",
} as const;
